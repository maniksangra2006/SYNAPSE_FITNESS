import json
from typing import Dict, Any, List
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select

from app.models.user import User
from app.models.agent import ConversationMessage
from app.agents.graph import StateGraph, START, END
from app.agents.tools import get_user_profile
from app.agents.workout_planner import WorkoutPlanningAgent
from app.agents.progress_coach import ProgressAnalysisAgent
from app.agents.nutrition_agent import get_daily_nutrition_summary
from app.rag.vector_store import answer_fitness_question


class FitnessOrchestrator:
    """
    Phase 7 Unified LangGraph Orchestrator.
    Routes user queries across Workout Planning, Progress Analysis, Nutrition Coach,
    and Grounded Fitness RAG while persisting conversation history and user preferences.
    """

    def __init__(self, db: AsyncSession, user: User):
        self.db = db
        self.user = user
        self.graph = self._build_graph()

    def _build_graph(self):
        sg = StateGraph(dict)
        sg.add_node("load_memory_and_prefs", self._node_load_memory)
        sg.add_node("classify_intent", self._node_classify_intent)
        sg.add_node("route_workout_planner", self._node_workout_planner)
        sg.add_node("route_progress_coach", self._node_progress_coach)
        sg.add_node("route_nutrition_assistant", self._node_nutrition)
        sg.add_node("route_rag_knowledge", self._node_rag)
        sg.add_node("persist_conversation", self._node_persist)

        sg.add_edge(START, "load_memory_and_prefs")
        sg.add_edge("load_memory_and_prefs", "classify_intent")
        sg.add_conditional_edges(
            "classify_intent",
            self._route_selector,
            {
                "workout_plan": "route_workout_planner",
                "progress": "route_progress_coach",
                "nutrition": "route_nutrition_assistant",
                "rag": "route_rag_knowledge",
            },
        )
        sg.add_edge("route_workout_planner", "persist_conversation")
        sg.add_edge("route_progress_coach", "persist_conversation")
        sg.add_edge("route_nutrition_assistant", "persist_conversation")
        sg.add_edge("route_rag_knowledge", "persist_conversation")
        sg.add_edge("persist_conversation", END)
        return sg.compile()

    async def _node_load_memory(self, state: Dict[str, Any]) -> Dict[str, Any]:
        thread_id = state.get("threadId", "default")
        profile = await get_user_profile(self.db, self.user)
        hist_res = await self.db.execute(
            select(ConversationMessage)
            .where(ConversationMessage.userId == self.user.id, ConversationMessage.threadId == thread_id)
            .order_by(ConversationMessage.createdAt.desc())
            .limit(10)
        )
        msgs = list(reversed(hist_res.scalars().all()))
        return {
            "profile": profile,
            "history": [{"role": m.role, "content": m.content, "agentUsed": m.agentUsed} for m in msgs],
            "tool_calls": ["load_user_preferences()", "load_conversation_history()"],
        }

    async def _node_classify_intent(self, state: Dict[str, Any]) -> Dict[str, Any]:
        msg = (state.get("message") or "").lower()
        if any(k in msg for k in ["plan", "workout routine", "schedule", "program", "split", "generate workout"]):
            intent = "workout_plan"
        elif any(k in msg for k in ["progress", "plateau", "consistency", "weekly", "stats", "streak", "compare"]):
            intent = "progress"
        elif any(k in msg for k in ["calorie", "macro", "protein", "meal", "eat", "nutrition", "diet", "today food"]):
            intent = "nutrition"
        else:
            intent = "rag"
        return {"intent": intent}

    def _route_selector(self, state: Dict[str, Any]) -> str:
        return state.get("intent", "rag")

    async def _node_workout_planner(self, state: Dict[str, Any]) -> Dict[str, Any]:
        agent = WorkoutPlanningAgent(self.db, self.user)
        res = await agent.run(focus=state.get("message", "Full Program"))
        plan = res["plan"]
        reply = (
            f"Prepared draft plan **{plan['planName']}** ({plan['daysPerWeek']} days, {plan['goal']} focus). "
            f"{plan['rationale']} This draft is awaiting your approval before activation."
        )
        calls = list(state.get("tool_calls", [])) + res.get("toolCalls", [])
        return {
            "agentUsed": "WorkoutPlanningAgent",
            "reply": reply,
            "structuredData": res,
            "references": [],
            "tool_calls": calls,
        }

    async def _node_progress_coach(self, state: Dict[str, Any]) -> Dict[str, Any]:
        agent = ProgressAnalysisAgent(self.db, self.user)
        res = await agent.run(days=7)
        calls = list(state.get("tool_calls", [])) + res.get("toolCalls", [])
        return {
            "agentUsed": "ProgressAnalysisAgent",
            "reply": res["summary"],
            "structuredData": res,
            "references": [],
            "tool_calls": calls,
        }

    async def _node_nutrition(self, state: Dict[str, Any]) -> Dict[str, Any]:
        summary = await get_daily_nutrition_summary(self.db, self.user)
        rag_res = await answer_fitness_question(self.db, state.get("message", "nutrition protein guidelines"), top_k=2, category="nutrition")
        reply = (
            f"Today's Nutrition Status: {summary['calories']}/{summary['calorieTarget']} kcal | "
            f"Protein: {summary['protein']}/{summary['proteinTarget']}g ({summary['remainingProtein']}g remaining).\n\n"
            f"{rag_res['answer']}"
        )
        calls = list(state.get("tool_calls", [])) + ["get_daily_nutrition_summary()", "rag_nutrition_lookup()"]
        return {
            "agentUsed": "NutritionAssistantAgent",
            "reply": reply,
            "structuredData": summary,
            "references": rag_res.get("references", []),
            "tool_calls": calls,
        }

    async def _node_rag(self, state: Dict[str, Any]) -> Dict[str, Any]:
        rag_res = await answer_fitness_question(self.db, state.get("message", ""), top_k=3)
        calls = list(state.get("tool_calls", [])) + ["fitness_rag_retrieve()"]
        return {
            "agentUsed": "FitnessRAGAgent",
            "reply": rag_res["answer"],
            "structuredData": None,
            "references": rag_res.get("references", []),
            "tool_calls": calls,
        }

    async def _node_persist(self, state: Dict[str, Any]) -> Dict[str, Any]:
        thread_id = state.get("threadId", "default")
        self.db.add(ConversationMessage(
            userId=self.user.id,
            threadId=thread_id,
            role="user",
            content=state.get("message", ""),
            agentUsed=state.get("agentUsed"),
        ))
        self.db.add(ConversationMessage(
            userId=self.user.id,
            threadId=thread_id,
            role="assistant",
            content=state.get("reply", ""),
            agentUsed=state.get("agentUsed"),
            toolCallsJson=json.dumps(state.get("tool_calls", [])),
            metadataJson=json.dumps({"referencesCount": len(state.get("references", []))}),
        ))
        await self.db.commit()
        return {}

    async def run(self, message: str, thread_id: str = "default", trace_ctx=None) -> Dict[str, Any]:
        final_state = await self.graph.ainvoke({"message": message, "threadId": thread_id}, trace_ctx=trace_ctx)
        return {
            "threadId": thread_id,
            "agentUsed": final_state.get("agentUsed"),
            "intent": final_state.get("intent"),
            "reply": final_state.get("reply"),
            "references": final_state.get("references", []),
            "structuredData": final_state.get("structuredData"),
            "toolCalls": final_state.get("tool_calls", []),
            "executionTrace": final_state.get("execution_trace", []),
        }
