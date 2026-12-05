import json
from typing import Dict, Any, List
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.models.user import User
from app.agents.graph import StateGraph, START, END
from app.agents.schemas import (
    PlannedExercise,
    PlannedDay,
    PlanValidationReport,
    StructuredWorkoutPlan,
)
from app.agents.tools import (
    get_user_profile,
    get_workout_history,
    get_available_equipment,
    get_exercise_library,
    calculate_workout_volume,
    save_workout_plan,
    get_gemini_planner_tool_declarations,
)


class WorkoutPlanningAgent:
    """Phase 2 Agent: LangGraph StateGraph + Gemini Function Calling + Pydantic Validation + Human Approval."""

    def __init__(self, db: AsyncSession, user: User):
        self.db = db
        self.user = user
        self.graph = self._build_graph()

    def _build_graph(self):
        sg = StateGraph(dict)
        sg.add_node("fitness_coordinator", self._node_coordinator)
        sg.add_node("retrieve_user_profile", self._node_retrieve_profile)
        sg.add_node("analyze_workout_history", self._node_analyze_history)
        sg.add_node("generate_workout_plan", self._node_generate_plan)
        sg.add_node("validate_plan", self._node_validate_plan)
        sg.add_node("prepare_approval", self._node_prepare_approval)

        sg.add_edge(START, "fitness_coordinator")
        sg.add_edge("fitness_coordinator", "retrieve_user_profile")
        sg.add_edge("retrieve_user_profile", "analyze_workout_history")
        sg.add_edge("analyze_workout_history", "generate_workout_plan")
        sg.add_edge("generate_workout_plan", "validate_plan")
        sg.add_edge("validate_plan", "prepare_approval")
        sg.add_edge("prepare_approval", END)
        return sg.compile()

    async def _node_coordinator(self, state: Dict[str, Any]) -> Dict[str, Any]:
        req_focus = (state.get("focus") or "Full Program").strip()
        return {
            "tool_calls": ["fitness_coordinator:initialized"],
            "requestedFocus": req_focus,
        }

    async def _node_retrieve_profile(self, state: Dict[str, Any]) -> Dict[str, Any]:
        profile = await get_user_profile(self.db, self.user)
        equipment = await get_available_equipment(self.db, self.user)
        library = await get_exercise_library(self.db, equipment_list=equipment)
        calls = list(state.get("tool_calls", []))
        calls.extend(["get_user_profile()", "get_available_equipment()", "get_exercise_library()"])
        return {
            "profile": profile,
            "equipment": equipment,
            "exerciseLibrary": library,
            "tool_calls": calls,
        }

    async def _node_analyze_history(self, state: Dict[str, Any]) -> Dict[str, Any]:
        history = await get_workout_history(self.db, self.user, limit=15)
        completed = [h for h in history if h["status"] == "COMPLETED"]
        skipped = [h for h in history if h["status"] == "SKIPPED"]
        ratings = [h["userFeedbackScore"] for h in history if h.get("userFeedbackScore")]
        avg_rating = round(sum(ratings) / len(ratings), 1) if ratings else None

        calls = list(state.get("tool_calls", []))
        calls.append("get_workout_history()")
        return {
            "history": history,
            "historyInsights": {
                "recentCount": len(history),
                "completedCount": len(completed),
                "skippedCount": len(skipped),
                "avgFeedbackScore": avg_rating,
                "volumeAdjustment": 0.9 if len(skipped) > len(completed) and history else 1.0,
            },
            "tool_calls": calls,
        }

    async def _try_gemini_function_calling(self, state: Dict[str, Any]) -> StructuredWorkoutPlan | None:
        if not settings.GEMINI_API_KEY or settings.GEMINI_API_KEY == "dev_dummy_key":
            return None
        try:
            import google.generativeai as genai
            genai.configure(api_key=settings.GEMINI_API_KEY)
            tools = get_gemini_planner_tool_declarations()
            model = genai.GenerativeModel("gemini-2.5-flash", tools=tools)
            chat = model.start_chat()

            profile = state["profile"]
            focus = state["requestedFocus"]
            insights = state["historyInsights"]
            prompt = (
                f"Create a personalized structured workout plan focusing on '{focus}'. "
                f"Call get_user_profile, get_available_equipment, get_workout_history, and get_exercise_library first if needed, "
                f"then return ONLY valid JSON matching StructuredWorkoutPlan schema: "
                f"{{planName, split, goal, experienceLevel, daysPerWeek, rationale, days: [{{dayLabel, focus, estimatedDurationMinutes, totalSets, estimatedVolumeScore, exercises: [{{name, primaryMuscle, equipment, sets, reps, targetWeightKg, restSeconds, rpeTarget, notes}}]}}]}}. "
                f"User context: goal={profile['fitnessGoal']}, experience={profile['experienceLevel']}, equipment={profile['availableEquipment']}, "
                f"injuries='{profile['injuries']}', historyInsights={json.dumps(insights)}."
            )
            response = chat.send_message(prompt)
            # Execute up to 3 rounds of Gemini tool function calls
            for _ in range(3):
                parts = response.candidates[0].content.parts
                fn_calls = [p.function_call for p in parts if getattr(p, "function_call", None) and p.function_call.name]
                if not fn_calls:
                    break
                tool_responses = []
                for fc in fn_calls:
                    name = fc.name
                    if name == "get_user_profile":
                        out = state["profile"]
                    elif name == "get_workout_history":
                        out = {"history": state["history"][:8], "insights": state["historyInsights"]}
                    elif name == "get_available_equipment":
                        out = {"equipment": state["equipment"]}
                    elif name == "get_exercise_library":
                        muscle = dict(fc.args).get("muscle") if fc.args else None
                        out = {"exercises": await get_exercise_library(self.db, muscle=muscle, equipment_list=state["equipment"])}
                    else:
                        out = {"status": "unknown_tool"}
                    state["tool_calls"].append(f"gemini_tool:{name}()")
                    tool_responses.append(
                        genai.protos.Part(
                            function_response=genai.protos.FunctionResponse(name=name, response={"result": out})
                        )
                    )
                response = chat.send_message(tool_responses)

            raw_text = response.text.strip()
            if raw_text.startswith("```json"):
                raw_text = raw_text[7:]
            if raw_text.startswith("```"):
                raw_text = raw_text[3:]
            if raw_text.endswith("```"):
                raw_text = raw_text[:-3]
            data = json.loads(raw_text.strip())
            return StructuredWorkoutPlan(**data)
        except Exception as e:
            print(f"[PLANNER] Gemini function calling fallback triggered: {e}")
            return None

    async def _node_generate_plan(self, state: Dict[str, Any]) -> Dict[str, Any]:
        gemini_plan = await self._try_gemini_function_calling(state)
        if gemini_plan is not None:
            return {"draftPlan": gemini_plan.model_dump()}

        # Deterministic personalized plan grounded in ExerciseLibrary + UserProfile + WorkoutHistory
        profile = state["profile"]
        equipment = [e.lower() for e in state["equipment"]]
        library = state["exerciseLibrary"]
        focus = state["requestedFocus"].lower()
        goal = (profile.get("fitnessGoal") or "HYPERTROPHY").upper()
        exp = (profile.get("experienceLevel") or "intermediate").lower()
        injuries = (profile.get("injuries") or "").lower()
        vol_scale = state["historyInsights"].get("volumeAdjustment", 1.0)
        days_target = int(profile.get("weeklyTargetDays") or 4)
        duration = int(profile.get("sessionDurationMinutes") or 45)
        weight_kg = float(profile.get("weightKg") or 75.0)

        rep_scheme = "4-6" if goal == "STRENGTH" else ("12-15" if goal in ("FAT_LOSS", "ENDURANCE") else "8-12")
        rest_sec = 150 if goal == "STRENGTH" else (60 if goal == "FAT_LOSS" else 90)
        base_sets = 4 if exp != "beginner" else 3
        if vol_scale < 1.0:
            base_sets = max(2, base_sets - 1)

        def pick_exercises(muscles: List[str], max_count: int = 4) -> List[PlannedExercise]:
            chosen: List[PlannedExercise] = []
            for ex in library:
                if any(m.lower() in ex["primaryMuscle"].lower() for m in muscles):
                    # Injury safety filter
                    ex_name_l = ex["name"].lower()
                    if "knee" in injuries and "squat" in ex_name_l:
                        continue
                    if "back" in injuries and "conventional deadlift" in ex_name_l:
                        continue
                    if "shoulder" in injuries and "overhead press" in ex_name_l:
                        continue
                    chosen.append(PlannedExercise(
                        name=ex["name"],
                        primaryMuscle=ex["primaryMuscle"],
                        equipment=ex["equipmentRequired"],
                        sets=base_sets,
                        reps=rep_scheme if ex["movementPattern"] != "core" else ex["defaultReps"],
                        targetWeightKg=round(weight_kg * 0.5, 1) if ex["equipmentRequired"] != "bodyweight" else None,
                        restSeconds=rest_sec,
                        rpeTarget=8.0 if goal != "STRENGTH" else 8.5,
                        notes=", ".join(ex.get("cues", [])[:2]),
                    ))
                if len(chosen) >= max_count:
                    break
            if not chosen:
                chosen.append(PlannedExercise(
                    name="Bodyweight Squat",
                    primaryMuscle="Quads",
                    equipment="bodyweight",
                    sets=3,
                    reps="12-15",
                    restSeconds=60,
                    rpeTarget=7.5,
                    notes="Controlled tempo, upright torso",
                ))
            return chosen

        if any(k in focus for k in ["chest", "push", "upper"]):
            day_templates = [
                ("Day 1", "Chest & Push Power", ["Chest", "Shoulders"]),
                ("Day 2", "Upper Push & Arms", ["Chest", "Shoulders", "Biceps"]),
            ]
        elif any(k in focus for k in ["leg", "lower", "squat"]):
            day_templates = [
                ("Day 1", "Quad & Posterior Chain", ["Quads", "Hamstrings"]),
                ("Day 2", "Unilateral Lower & Core", ["Quads", "Core"]),
            ]
        elif any(k in focus for k in ["back", "pull"]):
            day_templates = [
                ("Day 1", "Back Thickness & Pull", ["Back", "Rear Delts", "Biceps"]),
            ]
        else:
            day_templates = [
                ("Day 1", "Upper Push (Chest & Shoulders)", ["Chest", "Shoulders"]),
                ("Day 2", "Lower Body & Core", ["Quads", "Hamstrings", "Core"]),
                ("Day 3", "Upper Pull (Back & Biceps)", ["Back", "Rear Delts", "Biceps"]),
                ("Day 4", "Full-Chain Conditioning", ["Quads", "Chest", "Back", "Core"]),
            ][:days_target]

        planned_days: List[PlannedDay] = []
        calls = list(state.get("tool_calls", []))
        calls.append("calculate_workout_volume()")

        for label, d_focus, muscles in day_templates:
            ex_list = pick_exercises(muscles, max_count=4)
            vol_metrics = calculate_workout_volume([e.model_dump() for e in ex_list], user_weight_kg=weight_kg)
            planned_days.append(PlannedDay(
                dayLabel=label,
                focus=d_focus,
                estimatedDurationMinutes=duration,
                totalSets=vol_metrics["totalSets"],
                estimatedVolumeScore=vol_metrics["estimatedVolume"],
                exercises=ex_list,
            ))

        rationale = (
            f"Tailored for {goal} ({exp} level) using your available equipment ({', '.join(equipment)}). "
            f"Analyzed {state['historyInsights']['recentCount']} recent sessions"
            + (f" (adjusted volume slightly after {state['historyInsights']['skippedCount']} skipped workouts)." if vol_scale < 1.0 else ".")
        )

        structured = StructuredWorkoutPlan(
            planName=f"Synapse {state['requestedFocus'].title()} Protocol",
            split=profile.get("preferredSplit") or "Custom Split",
            goal=goal,
            experienceLevel=exp,
            daysPerWeek=len(planned_days),
            rationale=rationale,
            days=planned_days,
        )
        return {
            "draftPlan": structured.model_dump(),
            "tool_calls": calls,
        }

    async def _node_validate_plan(self, state: Dict[str, Any]) -> Dict[str, Any]:
        plan_dict = dict(state["draftPlan"])
        avail_equip = {e.lower().strip() for e in state["equipment"]} | {"bodyweight"}
        injuries = (state["profile"].get("injuries") or "").lower()

        warnings: List[str] = []
        equip_ok = True
        injury_ok = True
        weekly_sets = 0
        weekly_volume = 0.0

        for day in plan_dict.get("days", []):
            weekly_sets += day.get("totalSets", 0)
            weekly_volume += day.get("estimatedVolumeScore", 0.0)
            for ex in day.get("exercises", []):
                eq = (ex.get("equipment") or "bodyweight").lower()
                if eq not in avail_equip:
                    equip_ok = False
                    warnings.append(f"Exercise '{ex['name']}' requires '{eq}' not listed in available equipment.")
                if "knee" in injuries and "squat" in ex["name"].lower():
                    injury_ok = False
                    warnings.append(f"Check knee tolerance for '{ex['name']}'.")

        if weekly_sets > 120:
            warnings.append(f"High weekly set volume ({weekly_sets} sets); monitor recovery.")

        report = PlanValidationReport(
            isValid=(equip_ok and injury_ok and weekly_sets > 0),
            warnings=warnings,
            equipmentCompliant=equip_ok,
            injurySafe=injury_ok,
            weeklySetCount=weekly_sets,
            estimatedWeeklyVolume=round(weekly_volume, 1),
        )
        plan_dict["validation"] = report.model_dump()
        plan_dict["equipmentUsed"] = state["equipment"]
        return {"draftPlan": plan_dict}

    async def _node_prepare_approval(self, state: Dict[str, Any]) -> Dict[str, Any]:
        """Saves plan with PENDING_APPROVAL until human explicitly approves (Phase 7 requirement)."""
        saved = await save_workout_plan(
            self.db,
            self.user,
            state["draftPlan"],
            approval_status="PENDING_APPROVAL",
        )
        calls = list(state.get("tool_calls", []))
        calls.append("save_workout_plan(PENDING_APPROVAL)")
        return {
            "savedDraft": saved,
            "requiresApproval": True,
            "tool_calls": calls,
        }

    async def run(self, focus: str = "Full Program", trace_ctx=None) -> Dict[str, Any]:
        final_state = await self.graph.ainvoke({"focus": focus}, trace_ctx=trace_ctx)
        return {
            "planId": final_state["savedDraft"]["planId"],
            "approvalStatus": final_state["savedDraft"]["approvalStatus"],
            "requiresApproval": final_state["requiresApproval"],
            "plan": final_state["draftPlan"],
            "historyInsights": final_state["historyInsights"],
            "toolCalls": final_state.get("tool_calls", []),
            "executionTrace": final_state.get("execution_trace", []),
        }
