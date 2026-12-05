import json
from datetime import datetime, timezone
from typing import Optional, List, Dict, Any
from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select

from app.core.database import get_db
from app.api.deps import get_current_user
from app.models.user import User, UserFitnessProfile
from app.models.workout import ExerciseLibrary, WorkoutHistory, WorkoutPlan

router = APIRouter()


# ─── Schemas ──────────────────────────────────────────────────────────────────

class FitnessProfileUpdate(BaseModel):
    fitnessGoal: Optional[str] = None
    experienceLevel: Optional[str] = None
    availableEquipment: Optional[List[str]] = None
    injuriesNotes: Optional[str] = None
    weeklyTargetDays: Optional[int] = Field(default=None, ge=1, le=7)
    sessionDurationMinutes: Optional[int] = Field(default=None, ge=15, le=180)
    preferredSplit: Optional[str] = None
    dietaryPreference: Optional[str] = None
    coachingTone: Optional[str] = None
    preferences: Optional[Dict[str, Any]] = None


class WorkoutHistoryCreate(BaseModel):
    workoutName: str
    bodyPart: Optional[str] = None
    planId: Optional[str] = None
    sessionId: Optional[str] = None
    status: str = Field(default="COMPLETED", pattern="^(COMPLETED|SKIPPED|MODIFIED)$")
    plannedSets: int = 0
    completedSets: int = 0
    completedReps: int = 0
    totalVolume: float = 0.0
    durationMinutes: int = 0
    modificationsNotes: Optional[str] = None
    exercises: List[Dict[str, Any]] = Field(default_factory=list)
    userFeedbackScore: Optional[int] = Field(default=None, ge=1, le=5)
    userFeedbackNotes: Optional[str] = None
    rpe: Optional[float] = Field(default=None, ge=1.0, le=10.0)


class WorkoutFeedbackRequest(BaseModel):
    score: int = Field(ge=1, le=5)
    notes: Optional[str] = None


class PlanApprovalRequest(BaseModel):
    decision: str = Field(pattern="^(APPROVED|REJECTED|MODIFIED)$")
    feedbackScore: Optional[int] = Field(default=None, ge=1, le=5)
    feedbackNotes: Optional[str] = None
    modifiedPlan: Optional[Dict[str, Any]] = None


# ─── Phase 1 Endpoints ────────────────────────────────────────────────────────

@router.get("/users/fitness-profile")
async def get_fitness_profile(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(UserFitnessProfile).where(UserFitnessProfile.userId == current_user.id)
    )
    profile = result.scalars().first()
    if not profile:
        equip = [e.strip() for e in (current_user.availableEquip or "bodyweight,dumbbells,barbell").split(",") if e.strip()]
        profile = UserFitnessProfile(
            userId=current_user.id,
            fitnessGoal=current_user.fitnessGoal or "HYPERTROPHY",
            experienceLevel=current_user.experienceLevel or "intermediate",
            availableEquipmentJson=json.dumps(equip),
            injuriesNotes=current_user.injuries,
        )
        db.add(profile)
        await db.commit()
        await db.refresh(profile)

    return {
        "userId": profile.userId,
        "fitnessGoal": profile.fitnessGoal,
        "experienceLevel": profile.experienceLevel,
        "availableEquipment": json.loads(profile.availableEquipmentJson or "[]"),
        "injuriesNotes": profile.injuriesNotes,
        "weeklyTargetDays": profile.weeklyTargetDays,
        "sessionDurationMinutes": profile.sessionDurationMinutes,
        "preferredSplit": profile.preferredSplit,
        "dietaryPreference": profile.dietaryPreference,
        "coachingTone": profile.coachingTone,
        "preferences": json.loads(profile.preferencesJson or "{}"),
        "updatedAt": profile.updatedAt.isoformat() if profile.updatedAt else None,
    }


@router.put("/users/fitness-profile")
async def update_fitness_profile(
    payload: FitnessProfileUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(UserFitnessProfile).where(UserFitnessProfile.userId == current_user.id)
    )
    profile = result.scalars().first()
    if not profile:
        profile = UserFitnessProfile(userId=current_user.id)
        db.add(profile)

    if payload.fitnessGoal is not None:
        profile.fitnessGoal = payload.fitnessGoal
        current_user.fitnessGoal = payload.fitnessGoal
    if payload.experienceLevel is not None:
        profile.experienceLevel = payload.experienceLevel
        current_user.experienceLevel = payload.experienceLevel
    if payload.availableEquipment is not None:
        profile.availableEquipmentJson = json.dumps(payload.availableEquipment)
        current_user.availableEquip = ", ".join(payload.availableEquipment)
    if payload.injuriesNotes is not None:
        profile.injuriesNotes = payload.injuriesNotes
        current_user.injuries = payload.injuriesNotes
    if payload.weeklyTargetDays is not None:
        profile.weeklyTargetDays = payload.weeklyTargetDays
    if payload.sessionDurationMinutes is not None:
        profile.sessionDurationMinutes = payload.sessionDurationMinutes
    if payload.preferredSplit is not None:
        profile.preferredSplit = payload.preferredSplit
    if payload.dietaryPreference is not None:
        profile.dietaryPreference = payload.dietaryPreference
    if payload.coachingTone is not None:
        profile.coachingTone = payload.coachingTone
    if payload.preferences is not None:
        existing_prefs = json.loads(profile.preferencesJson or "{}")
        existing_prefs.update(payload.preferences)
        profile.preferencesJson = json.dumps(existing_prefs)

    await db.commit()
    await db.refresh(profile)
    return {
        "message": "Fitness profile updated",
        "fitnessGoal": profile.fitnessGoal,
        "experienceLevel": profile.experienceLevel,
        "availableEquipment": json.loads(profile.availableEquipmentJson or "[]"),
        "weeklyTargetDays": profile.weeklyTargetDays,
        "preferredSplit": profile.preferredSplit,
        "dietaryPreference": profile.dietaryPreference,
    }


@router.get("/workouts/library")
async def get_exercise_library(
    muscle: Optional[str] = Query(default=None),
    equipment: Optional[str] = Query(default=None),
    difficulty: Optional[str] = Query(default=None),
    db: AsyncSession = Depends(get_db),
):
    stmt = select(ExerciseLibrary)
    if muscle:
        stmt = stmt.where(ExerciseLibrary.primaryMuscle.ilike(f"%{muscle}%"))
    if equipment:
        stmt = stmt.where(ExerciseLibrary.equipmentRequired.ilike(f"%{equipment}%"))
    if difficulty:
        stmt = stmt.where(ExerciseLibrary.difficulty.ilike(f"%{difficulty}%"))

    res = await db.execute(stmt.order_by(ExerciseLibrary.primaryMuscle, ExerciseLibrary.name))
    items = res.scalars().all()
    return [
        {
            "id": ex.id,
            "name": ex.name,
            "primaryMuscle": ex.primaryMuscle,
            "secondaryMuscles": json.loads(ex.secondaryMusclesJson or "[]"),
            "equipmentRequired": ex.equipmentRequired,
            "difficulty": ex.difficulty,
            "movementPattern": ex.movementPattern,
            "defaultSets": ex.defaultSets,
            "defaultReps": ex.defaultReps,
            "instructions": ex.instructions,
            "cues": json.loads(ex.cuesJson or "[]"),
            "commonMistakes": json.loads(ex.commonMistakesJson or "[]"),
            "jointAngleThresholds": json.loads(ex.jointAngleThresholdsJson or "{}"),
            "videoId": ex.videoId,
        }
        for ex in items
    ]


@router.post("/workouts/history", status_code=status.HTTP_201_CREATED)
async def log_workout_history(
    payload: WorkoutHistoryCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    entry = WorkoutHistory(
        userId=current_user.id,
        planId=payload.planId,
        sessionId=payload.sessionId,
        workoutName=payload.workoutName,
        bodyPart=payload.bodyPart,
        status=payload.status,
        plannedSets=payload.plannedSets,
        completedSets=payload.completedSets,
        completedReps=payload.completedReps,
        totalVolume=payload.totalVolume,
        durationMinutes=payload.durationMinutes,
        modificationsNotes=payload.modificationsNotes,
        exercisesJson=json.dumps(payload.exercises),
        userFeedbackScore=payload.userFeedbackScore,
        userFeedbackNotes=payload.userFeedbackNotes,
        rpe=payload.rpe,
        performedAt=datetime.now(timezone.utc),
    )
    db.add(entry)
    await db.commit()
    await db.refresh(entry)
    return {
        "id": entry.id,
        "workoutName": entry.workoutName,
        "status": entry.status,
        "completedSets": entry.completedSets,
        "completedReps": entry.completedReps,
        "totalVolume": entry.totalVolume,
        "performedAt": entry.performedAt.isoformat(),
    }


@router.get("/workouts/history")
async def get_workout_history(
    limit: int = Query(default=25, ge=1, le=100),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    res = await db.execute(
        select(WorkoutHistory)
        .where(WorkoutHistory.userId == current_user.id)
        .order_by(WorkoutHistory.performedAt.desc())
        .limit(limit)
    )
    rows = res.scalars().all()
    return [
        {
            "id": r.id,
            "planId": r.planId,
            "workoutName": r.workoutName,
            "bodyPart": r.bodyPart,
            "status": r.status,
            "plannedSets": r.plannedSets,
            "completedSets": r.completedSets,
            "completedReps": r.completedReps,
            "totalVolume": r.totalVolume,
            "durationMinutes": r.durationMinutes,
            "modificationsNotes": r.modificationsNotes,
            "exercises": json.loads(r.exercisesJson or "[]"),
            "userFeedbackScore": r.userFeedbackScore,
            "userFeedbackNotes": r.userFeedbackNotes,
            "rpe": r.rpe,
            "performedAt": r.performedAt.isoformat(),
        }
        for r in rows
    ]


@router.get("/workouts/plans")
async def list_workout_plans(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    res = await db.execute(
        select(WorkoutPlan)
        .where(WorkoutPlan.userId == current_user.id)
        .order_by(WorkoutPlan.createdAt.desc())
        .limit(20)
    )
    plans = res.scalars().all()
    return [
        {
            "id": p.id,
            "name": p.name,
            "split": p.split,
            "description": p.description,
            "goal": p.goal,
            "experienceLevel": p.experienceLevel,
            "equipmentUsed": json.loads(p.equipmentUsedJson or "[]"),
            "plan": json.loads(p.planJson or "{}"),
            "approvalStatus": p.approvalStatus,
            "feedbackScore": p.feedbackScore,
            "feedbackNotes": p.feedbackNotes,
            "isActive": p.isActive,
            "createdAt": p.createdAt.isoformat() if p.createdAt else None,
        }
        for p in plans
    ]


@router.post("/workouts/plans/{plan_id}/feedback")
async def submit_plan_feedback(
    plan_id: str,
    payload: WorkoutFeedbackRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    res = await db.execute(
        select(WorkoutPlan).where(WorkoutPlan.id == plan_id, WorkoutPlan.userId == current_user.id)
    )
    plan = res.scalars().first()
    if not plan:
        raise HTTPException(status_code=404, detail="Workout plan not found")
    plan.feedbackScore = payload.score
    plan.feedbackNotes = payload.notes
    await db.commit()
    return {"message": "Plan feedback recorded", "planId": plan.id, "feedbackScore": plan.feedbackScore}


@router.post("/workouts/plans/{plan_id}/approve")
async def approve_or_modify_plan(
    plan_id: str,
    payload: PlanApprovalRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    res = await db.execute(
        select(WorkoutPlan).where(WorkoutPlan.id == plan_id, WorkoutPlan.userId == current_user.id)
    )
    plan = res.scalars().first()
    if not plan:
        raise HTTPException(status_code=404, detail="Workout plan not found")

    plan.approvalStatus = payload.decision
    plan.isActive = payload.decision in ("APPROVED", "MODIFIED")
    if payload.feedbackScore is not None:
        plan.feedbackScore = payload.feedbackScore
    if payload.feedbackNotes is not None:
        plan.feedbackNotes = payload.feedbackNotes
    if payload.modifiedPlan is not None:
        plan.planJson = json.dumps(payload.modifiedPlan)

    await db.commit()
    await db.refresh(plan)
    return {
        "id": plan.id,
        "approvalStatus": plan.approvalStatus,
        "isActive": plan.isActive,
        "plan": json.loads(plan.planJson or "{}"),
    }
