import json
from datetime import datetime, timezone, timedelta
from typing import Dict, Any, List, Optional
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select
from sqlalchemy import func

from app.models.user import User, UserFitnessProfile
from app.models.workout import ExerciseLibrary, WorkoutHistory, WorkoutPlan, FormPerformanceLog
from app.models.activity import DailyActivity


# ─── Phase 2 Tools: Workout Planning Agent ────────────────────────────────────

async def get_user_profile(db: AsyncSession, user: User) -> Dict[str, Any]:
    res = await db.execute(select(UserFitnessProfile).where(UserFitnessProfile.userId == user.id))
    fp = res.scalars().first()
    equip = []
    if fp and fp.availableEquipmentJson:
        equip = json.loads(fp.availableEquipmentJson)
    elif user.availableEquip:
        equip = [e.strip().lower() for e in user.availableEquip.split(",") if e.strip()]
    if not equip:
        equip = ["bodyweight", "dumbbells", "barbell"]

    return {
        "userId": user.id,
        "name": f"{user.firstName or 'Athlete'} {user.lastName or ''}".strip(),
        "age": user.age or 24,
        "weightKg": user.weight or 75.0,
        "heightCm": user.height or 178.0,
        "fitnessGoal": (fp.fitnessGoal if fp else user.fitnessGoal) or "HYPERTROPHY",
        "experienceLevel": (fp.experienceLevel if fp else user.experienceLevel) or "intermediate",
        "availableEquipment": equip,
        "injuries": (fp.injuriesNotes if fp else user.injuries) or "",
        "weeklyTargetDays": fp.weeklyTargetDays if fp else 4,
        "sessionDurationMinutes": fp.sessionDurationMinutes if fp else 45,
        "preferredSplit": fp.preferredSplit if fp else "Upper Lower",
        "dietaryPreference": fp.dietaryPreference if fp else "Non-Veg",
    }


async def get_workout_history(db: AsyncSession, user: User, limit: int = 15) -> List[Dict[str, Any]]:
    res = await db.execute(
        select(WorkoutHistory)
        .where(WorkoutHistory.userId == user.id)
        .order_by(WorkoutHistory.performedAt.desc())
        .limit(limit)
    )
    rows = res.scalars().all()
    return [
        {
            "id": r.id,
            "workoutName": r.workoutName,
            "bodyPart": r.bodyPart,
            "status": r.status,
            "plannedSets": r.plannedSets,
            "completedSets": r.completedSets,
            "completedReps": r.completedReps,
            "totalVolume": r.totalVolume,
            "durationMinutes": r.durationMinutes,
            "userFeedbackScore": r.userFeedbackScore,
            "userFeedbackNotes": r.userFeedbackNotes,
            "rpe": r.rpe,
            "performedAt": r.performedAt.isoformat(),
        }
        for r in rows
    ]


async def get_available_equipment(db: AsyncSession, user: User) -> List[str]:
    profile = await get_user_profile(db, user)
    return profile["availableEquipment"]


async def get_exercise_library(
    db: AsyncSession,
    muscle: Optional[str] = None,
    equipment_list: Optional[List[str]] = None,
) -> List[Dict[str, Any]]:
    stmt = select(ExerciseLibrary)
    if muscle:
        stmt = stmt.where(ExerciseLibrary.primaryMuscle.ilike(f"%{muscle}%"))
    res = await db.execute(stmt)
    items = res.scalars().all()

    equip_set = {e.lower().strip() for e in equipment_list} if equipment_list else None
    filtered = []
    for ex in items:
        if equip_set is not None:
            eq = (ex.equipmentRequired or "bodyweight").lower()
            if eq not in equip_set and eq != "bodyweight":
                continue
        filtered.append({
            "id": ex.id,
            "name": ex.name,
            "primaryMuscle": ex.primaryMuscle,
            "secondaryMuscles": json.loads(ex.secondaryMusclesJson or "[]"),
            "equipmentRequired": ex.equipmentRequired,
            "difficulty": ex.difficulty,
            "movementPattern": ex.movementPattern,
            "defaultSets": ex.defaultSets,
            "defaultReps": ex.defaultReps,
            "cues": json.loads(ex.cuesJson or "[]"),
        })
    return filtered


def calculate_workout_volume(exercises: List[Dict[str, Any]], user_weight_kg: float = 75.0) -> Dict[str, Any]:
    total_sets = 0
    estimated_reps = 0
    total_volume = 0.0
    for ex in exercises:
        sets = int(ex.get("sets", 3))
        reps_raw = str(ex.get("reps", "10"))
        try:
            if "-" in reps_raw:
                parts = [int("".join(ch for ch in p if ch.isdigit()) or 10) for p in reps_raw.split("-")[:2]]
                avg_reps = sum(parts) // 2
            else:
                avg_reps = int("".join(ch for ch in reps_raw if ch.isdigit()) or 10)
        except Exception:
            avg_reps = 10
        load = float(ex.get("targetWeightKg") or (user_weight_kg * 0.55 if ex.get("equipment") != "bodyweight" else user_weight_kg * 0.5))
        total_sets += sets
        estimated_reps += sets * avg_reps
        total_volume += sets * avg_reps * load
    return {
        "totalSets": total_sets,
        "estimatedReps": estimated_reps,
        "estimatedVolume": round(total_volume, 1),
    }


async def save_workout_plan(
    db: AsyncSession,
    user: User,
    plan_dict: Dict[str, Any],
    approval_status: str = "PENDING_APPROVAL",
) -> Dict[str, Any]:
    plan = WorkoutPlan(
        userId=user.id,
        name=plan_dict.get("planName", "Synapse AI Plan"),
        split=plan_dict.get("split", "Custom"),
        description=plan_dict.get("rationale", ""),
        goal=plan_dict.get("goal", "HYPERTROPHY"),
        experienceLevel=plan_dict.get("experienceLevel", "intermediate"),
        equipmentUsedJson=json.dumps(plan_dict.get("equipmentUsed", [])),
        planJson=json.dumps(plan_dict),
        approvalStatus=approval_status,
        isActive=(approval_status == "APPROVED"),
    )
    db.add(plan)
    await db.commit()
    await db.refresh(plan)
    return {
        "planId": plan.id,
        "approvalStatus": plan.approvalStatus,
        "isActive": plan.isActive,
    }


# ─── Phase 3 Tools: Progress Analysis Agent (Strictly DB-Grounded) ────────────

async def get_weekly_workout_stats(db: AsyncSession, user: User, days: int = 7) -> Dict[str, Any]:
    now = datetime.now(timezone.utc)
    cutoff = now - timedelta(days=days)
    res = await db.execute(
        select(WorkoutHistory).where(
            WorkoutHistory.userId == user.id,
            WorkoutHistory.performedAt >= cutoff,
        )
    )
    rows = res.scalars().all()
    completed = [r for r in rows if r.status == "COMPLETED"]
    skipped = [r for r in rows if r.status == "SKIPPED"]
    modified = [r for r in rows if r.status == "MODIFIED"]

    total_sets = sum(r.completedSets or 0 for r in rows)
    total_reps = sum(r.completedReps or 0 for r in rows)
    total_volume = round(sum(r.totalVolume or 0.0 for r in rows), 1)
    durations = [r.durationMinutes for r in rows if r.durationMinutes]
    rpes = [r.rpe for r in rows if r.rpe is not None]

    # Pull real daily activity steps
    act_res = await db.execute(
        select(
            func.coalesce(func.sum(DailyActivity.steps), 0),
            func.count(DailyActivity.id),
        ).where(
            DailyActivity.userId == user.id,
            DailyActivity.date >= cutoff.date(),
        )
    )
    act_row = act_res.one()

    return {
        "daysAnalyzed": days,
        "completedWorkouts": len(completed),
        "skippedWorkouts": len(skipped),
        "modifiedWorkouts": len(modified),
        "totalSets": total_sets,
        "totalReps": total_reps,
        "totalVolume": total_volume,
        "avgDurationMinutes": round(sum(durations) / len(durations), 1) if durations else 0.0,
        "avgRpe": round(sum(rpes) / len(rpes), 1) if rpes else None,
        "activeDays": int(act_row[1] or 0),
        "totalSteps": int(act_row[0] or 0),
    }


async def compare_workout_performance(db: AsyncSession, user: User) -> Dict[str, Any]:
    now = datetime.now(timezone.utc)
    cur_start = now - timedelta(days=7)
    prev_start = now - timedelta(days=14)

    res = await db.execute(
        select(WorkoutHistory).where(
            WorkoutHistory.userId == user.id,
            WorkoutHistory.performedAt >= prev_start,
        )
    )
    rows = res.scalars().all()

    cur_rows = []
    prev_rows = []
    for r in rows:
        dt = r.performedAt
        if dt.tzinfo is None:
            dt = dt.replace(tzinfo=timezone.utc)
        if dt >= cur_start:
            cur_rows.append(r)
        else:
            prev_rows.append(r)

    cur_vol = round(sum(r.totalVolume or 0.0 for r in cur_rows), 1)
    prev_vol = round(sum(r.totalVolume or 0.0 for r in prev_rows), 1)
    cur_sets = sum(r.completedSets or 0 for r in cur_rows)
    prev_sets = sum(r.completedSets or 0 for r in prev_rows)

    if not cur_rows and not prev_rows:
        trend = "INSUFFICIENT_DATA"
        delta_pct = 0.0
    elif prev_vol == 0:
        trend = "IMPROVING" if cur_vol > 0 else "INSUFFICIENT_DATA"
        delta_pct = 100.0 if cur_vol > 0 else 0.0
    else:
        delta_pct = round(((cur_vol - prev_vol) / prev_vol) * 100, 1)
        if delta_pct > 3.0:
            trend = "IMPROVING"
        elif delta_pct < -5.0:
            trend = "DECLINING"
        else:
            trend = "STEADY"

    return {
        "currentWeekVolume": cur_vol,
        "previousWeekVolume": prev_vol,
        "volumeDeltaPct": delta_pct,
        "currentWeekSets": cur_sets,
        "previousWeekSets": prev_sets,
        "setsDelta": cur_sets - prev_sets,
        "currentWeekWorkouts": len(cur_rows),
        "previousWeekWorkouts": len(prev_rows),
        "trend": trend,
    }


async def calculate_consistency(db: AsyncSession, user: User, days: int = 28) -> Dict[str, Any]:
    cutoff = datetime.now(timezone.utc) - timedelta(days=days)
    res = await db.execute(
        select(WorkoutHistory)
        .where(WorkoutHistory.userId == user.id, WorkoutHistory.performedAt >= cutoff)
        .order_by(WorkoutHistory.performedAt.desc())
    )
    rows = res.scalars().all()
    completed = sum(1 for r in rows if r.status == "COMPLETED")
    skipped = sum(1 for r in rows if r.status == "SKIPPED")
    modified = sum(1 for r in rows if r.status == "MODIFIED")
    total = len(rows)

    adherence = round(((completed + 0.75 * modified) / total) * 100, 1) if total > 0 else 0.0

    # Streak of distinct days with COMPLETED or MODIFIED workouts
    dates = sorted({
        (r.performedAt.replace(tzinfo=timezone.utc) if r.performedAt.tzinfo is None else r.performedAt).date()
        for r in rows if r.status in ("COMPLETED", "MODIFIED")
    }, reverse=True)
    streak = 0
    if dates:
        today = datetime.now(timezone.utc).date()
        expected = today if dates[0] == today else dates[0]
        for d in dates:
            if (expected - d).days <= 2:  # Allow rest day between workouts
                streak += 1
                expected = d
            else:
                break

    # Real plateau detection: 3+ recent workouts with zero upward volume progress (<2% change across last 3 sessions)
    plateau_detected = False
    plateau_reason = None
    completed_vols = [r.totalVolume for r in rows if r.status in ("COMPLETED", "MODIFIED") and (r.totalVolume or 0) > 0]
    if len(completed_vols) >= 3:
        recent3 = completed_vols[:3]
        max_v, min_v = max(recent3), min(recent3)
        if max_v > 0 and ((max_v - min_v) / max_v) < 0.02:
            plateau_detected = True
            plateau_reason = (
                f"Last 3 sessions hovered around {round(sum(recent3)/3, 1)} kg-volume with <2% progression."
            )

    return {
        "adherencePct": adherence,
        "completedCount": completed,
        "skippedCount": skipped,
        "modifiedCount": modified,
        "streakDays": streak,
        "plateauDetected": plateau_detected,
        "plateauReason": plateau_reason,
    }


async def get_recent_form_scores(db: AsyncSession, user: User, limit: int = 10) -> List[Dict[str, Any]]:
    res = await db.execute(
        select(FormPerformanceLog)
        .where(FormPerformanceLog.userId == user.id)
        .order_by(FormPerformanceLog.performedAt.desc())
        .limit(limit)
    )
    rows = res.scalars().all()
    return [
        {
            "exercise": r.exercise,
            "repCount": r.repCount,
            "qualityScore": r.qualityScore,
            "formIssues": json.loads(r.formIssuesJson or "[]"),
            "performedAt": r.performedAt.isoformat(),
        }
        for r in rows
    ]


# ─── Gemini Function Calling Declarations (Phase 2) ───────────────────────────

def get_gemini_planner_tool_declarations():
    """Returns function declarations for Gemini function calling when API key is live."""
    try:
        import google.generativeai as genai
        return [
            genai.protos.Tool(
                function_declarations=[
                    genai.protos.FunctionDeclaration(
                        name="get_user_profile",
                        description="Retrieve user's fitness goal, experience level, injuries, and preferred split.",
                        parameters=genai.protos.Schema(type=genai.protos.Type.OBJECT, properties={}),
                    ),
                    genai.protos.FunctionDeclaration(
                        name="get_workout_history",
                        description="Retrieve user's recent completed, skipped, and modified workouts and user feedback.",
                        parameters=genai.protos.Schema(type=genai.protos.Type.OBJECT, properties={}),
                    ),
                    genai.protos.FunctionDeclaration(
                        name="get_available_equipment",
                        description="List equipment available to the user.",
                        parameters=genai.protos.Schema(type=genai.protos.Type.OBJECT, properties={}),
                    ),
                    genai.protos.FunctionDeclaration(
                        name="get_exercise_library",
                        description="Fetch exercises filtered optionally by primary muscle group.",
                        parameters=genai.protos.Schema(
                            type=genai.protos.Type.OBJECT,
                            properties={
                                "muscle": genai.protos.Schema(type=genai.protos.Type.STRING),
                            },
                        ),
                    ),
                ]
            )
        ]
    except Exception:
        return None
