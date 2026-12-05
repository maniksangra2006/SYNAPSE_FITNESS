import json
from datetime import datetime, timezone, timedelta
from typing import Dict, Any, List
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.models.user import User
from app.models.workout import UserProgress
from app.agents.graph import StateGraph, START, END
from app.agents.schemas import (
    WeeklyWorkoutStats,
    ProgressComparison,
    ConsistencyReport,
    ProgressAnalysisOutput,
)
from app.agents.tools import (
    get_weekly_workout_stats,
    compare_workout_performance,
    calculate_consistency,
    get_recent_form_scores,
)


class ProgressAnalysisAgent:
    """Phase 3 Agent: Real-DB analytics, consistency, plateau detection, and evidence-backed summary."""

    def __init__(self, db: AsyncSession, user: User):
        self.db = db
        self.user = user
        self.graph = self._build_graph()

    def _build_graph(self):
        sg = StateGraph(dict)
        sg.add_node("get_weekly_stats", self._node_weekly_stats)
        sg.add_node("compare_performance", self._node_compare_performance)
        sg.add_node("calculate_consistency", self._node_consistency)
        sg.add_node("generate_summary", self._node_generate_summary)

        sg.add_edge(START, "get_weekly_stats")
        sg.add_edge("get_weekly_stats", "compare_performance")
        sg.add_edge("compare_performance", "calculate_consistency")
        sg.add_edge("calculate_consistency", "generate_summary")
        sg.add_edge("generate_summary", END)
        return sg.compile()

    async def _node_weekly_stats(self, state: Dict[str, Any]) -> Dict[str, Any]:
        days = int(state.get("days", 7))
        stats = await get_weekly_workout_stats(self.db, self.user, days=days)
        form_logs = await get_recent_form_scores(self.db, self.user, limit=10)
        return {
            "weeklyStats": stats,
            "recentFormLogs": form_logs,
            "tool_calls": ["get_weekly_workout_stats()"],
        }

    async def _node_compare_performance(self, state: Dict[str, Any]) -> Dict[str, Any]:
        comparison = await compare_workout_performance(self.db, self.user)
        calls = list(state.get("tool_calls", []))
        calls.append("compare_workout_performance()")
        return {"comparison": comparison, "tool_calls": calls}

    async def _node_consistency(self, state: Dict[str, Any]) -> Dict[str, Any]:
        consistency = await calculate_consistency(self.db, self.user, days=28)
        calls = list(state.get("tool_calls", []))
        calls.append("calculate_consistency()")
        return {"consistency": consistency, "tool_calls": calls}

    async def _node_generate_summary(self, state: Dict[str, Any]) -> Dict[str, Any]:
        stats = state["weeklyStats"]
        comp = state["comparison"]
        cons = state["consistency"]
        form_logs = state["recentFormLogs"]

        has_real_data = (
            stats["completedWorkouts"] + stats["skippedWorkouts"] + stats["modifiedWorkouts"]
            + comp["previousWeekWorkouts"] + len(form_logs) + stats["activeDays"]
        ) > 0

        recommendations: List[str] = []
        if not has_real_data:
            summary = (
                "No workout history or form sessions are recorded in the database yet. "
                "Log your first workout session or complete a Vision Trainer set so Synapse can compute real volume trends, adherence, and plateau signals."
            )
            recommendations = [
                "Complete 1 workout session to establish your baseline volume.",
                "Use the AI Vision Trainer on squats or push-ups to record your baseline form score.",
            ]
        else:
            trend_msg = (
                f"Weekly volume changed by {comp['volumeDeltaPct']:+.1f}% "
                f"({comp['currentWeekVolume']} kg vs {comp['previousWeekVolume']} kg prior week). "
                f"Trend: {comp['trend']}."
            )
            cons_msg = (
                f"28-day consistency is {cons['adherencePct']}% "
                f"({cons['completedCount']} completed, {cons['modifiedCount']} modified, {cons['skippedCount']} skipped), "
                f"with an active streak of {cons['streakDays']} sessions."
            )
            plateau_msg = (
                f" Plateau alert: {cons['plateauReason']}"
                if cons["plateauDetected"]
                else " No performance plateau detected across recent sessions."
            )
            form_scores = [f["qualityScore"] for f in form_logs]
            avg_form = round(sum(form_scores) / len(form_scores), 1) if form_scores else None
            form_msg = f" Recent CV form quality averages {avg_form}/100 across {len(form_scores)} sets." if avg_form is not None else ""

            summary = f"{trend_msg} {cons_msg}{plateau_msg}{form_msg}"

            if cons["plateauDetected"]:
                recommendations.append("Increase working weight by 2.5-5% or add 1 rep per set on primary compounds.")
            if cons["skippedCount"] > 1:
                recommendations.append("Reduce session set volume by 10-15% or switch to 3x/week to improve adherence.")
            if avg_form is not None and avg_form < 80:
                recommendations.append("Focus on technical form drills before adding load; your form score dropped below 80.")
            if not recommendations:
                recommendations.append("Progressive overload is on track—maintain current split and log RPE after sets.")

            # Optional Gemini polish strictly grounded in exact numeric stats
            if settings.GEMINI_API_KEY and settings.GEMINI_API_KEY != "dev_dummy_key":
                try:
                    import google.generativeai as genai
                    genai.configure(api_key=settings.GEMINI_API_KEY)
                    model = genai.GenerativeModel("gemini-2.5-flash")
                    prompt = (
                        f"You are an evidence-based sports coach. Write a concise 2-3 sentence progress summary "
                        f"using ONLY these exact database statistics (never invent numbers): "
                        f"stats={json.dumps(stats)}, comparison={json.dumps(comp)}, consistency={json.dumps(cons)}."
                    )
                    res = model.generate_content(prompt)
                    if res.text and res.text.strip():
                        summary = res.text.strip()
                except Exception:
                    pass

        form_scores = [f["qualityScore"] for f in form_logs]
        avg_form_score = round(sum(form_scores) / len(form_scores), 1) if form_scores else None

        now = datetime.now(timezone.utc)
        snapshot = UserProgress(
            userId=self.user.id,
            periodStart=now - timedelta(days=stats["daysAnalyzed"]),
            periodEnd=now,
            completedWorkouts=stats["completedWorkouts"],
            skippedWorkouts=stats["skippedWorkouts"],
            modifiedWorkouts=stats["modifiedWorkouts"],
            totalSets=stats["totalSets"],
            totalReps=stats["totalReps"],
            totalVolume=stats["totalVolume"],
            consistencyScore=cons["adherencePct"],
            avgFormScore=avg_form_score,
            plateauDetected=cons["plateauDetected"],
            plateauDetails=cons["plateauReason"],
            summaryText=summary,
            metricsJson=json.dumps({
                "comparison": comp,
                "consistency": cons,
                "recommendations": recommendations,
            }),
        )
        self.db.add(snapshot)
        await self.db.commit()
        await self.db.refresh(snapshot)

        calls = list(state.get("tool_calls", []))
        calls.append("generate_progress_summary()")

        output = ProgressAnalysisOutput(
            hasRealData=has_real_data,
            weeklyStats=WeeklyWorkoutStats(**stats),
            comparison=ProgressComparison(**comp),
            consistency=ConsistencyReport(**cons),
            summary=summary,
            recommendations=recommendations,
            snapshotId=snapshot.id,
        )
        return {
            "result": output.model_dump(),
            "tool_calls": calls,
        }

    async def run(self, days: int = 7, trace_ctx=None) -> Dict[str, Any]:
        final_state = await self.graph.ainvoke({"days": days}, trace_ctx=trace_ctx)
        res = final_state["result"]
        res["toolCalls"] = final_state.get("tool_calls", [])
        res["executionTrace"] = final_state.get("execution_trace", [])
        return res
