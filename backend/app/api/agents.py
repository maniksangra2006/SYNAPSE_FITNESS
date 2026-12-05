import json
from typing import Optional
from fastapi import APIRouter, Depends, Query
from pydantic import BaseModel
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select
from sqlalchemy import func

from app.core.database import get_db
from app.api.deps import get_current_user
from app.models.user import User
from app.models.agent import ConversationMessage, AgentTrace
from app.agents.workout_planner import WorkoutPlanningAgent
from app.agents.progress_coach import ProgressAnalysisAgent
from app.agents.orchestrator import FitnessOrchestrator
from app.observability.tracing import TraceContext
from app.observability.evaluator import run_platform_evaluation

router = APIRouter()


class PlanRequest(BaseModel):
    focus: str = "Full Program"


class OrchestratorChatRequest(BaseModel):
    message: str
    threadId: str = "default"


@router.post("/agents/workout-plan")
async def run_workout_planning_agent(
    payload: PlanRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    trace = TraceContext("workout_planning_agent", current_user.id, payload.focus)
    agent = WorkoutPlanningAgent(db, current_user)
    res = await agent.run(focus=payload.focus, trace_ctx=trace)
    trace_id = await trace.finalize(db, status="SUCCESS", output_summary=f"Draft plan {res['planId']} created")
    res["traceId"] = trace_id
    return res


@router.get("/agents/progress-analysis")
@router.post("/agents/progress-analysis")
async def run_progress_analysis_agent(
    days: int = Query(default=7, ge=1, le=90),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    trace = TraceContext("progress_analysis_agent", current_user.id, f"days={days}")
    agent = ProgressAnalysisAgent(db, current_user)
    res = await agent.run(days=days, trace_ctx=trace)
    trace_id = await trace.finalize(db, status="SUCCESS", output_summary=res.get("summary", ""))
    res["traceId"] = trace_id
    return res


@router.post("/agents/chat")
async def run_agent_orchestrator_chat(
    payload: OrchestratorChatRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    trace = TraceContext("fitness_orchestrator_chat", current_user.id, payload.message)
    orch = FitnessOrchestrator(db, current_user)
    res = await orch.run(payload.message, thread_id=payload.threadId, trace_ctx=trace)
    trace_id = await trace.finalize(db, status="SUCCESS", output_summary=res.get("reply", ""))
    res["traceId"] = trace_id
    return res


@router.get("/agents/conversations")
async def get_conversation_history(
    threadId: str = Query(default="default"),
    limit: int = Query(default=30, ge=1, le=100),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    res = await db.execute(
        select(ConversationMessage)
        .where(ConversationMessage.userId == current_user.id, ConversationMessage.threadId == threadId)
        .order_by(ConversationMessage.createdAt.asc())
        .limit(limit)
    )
    rows = res.scalars().all()
    return [
        {
            "id": m.id,
            "threadId": m.threadId,
            "role": m.role,
            "content": m.content,
            "agentUsed": m.agentUsed,
            "toolCalls": json.loads(m.toolCallsJson or "[]"),
            "createdAt": m.createdAt.isoformat(),
        }
        for m in rows
    ]


@router.get("/observability/traces")
async def list_agent_traces(
    limit: int = Query(default=25, ge=1, le=100),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    res = await db.execute(
        select(AgentTrace)
        .where(AgentTrace.userId == current_user.id)
        .order_by(AgentTrace.createdAt.desc())
        .limit(limit)
    )
    rows = res.scalars().all()
    return [
        {
            "traceId": t.traceId,
            "workflowName": t.workflowName,
            "status": t.status,
            "latencyMs": t.latencyMs,
            "inputSummary": t.inputSummary,
            "outputSummary": t.outputSummary,
            "spans": json.loads(t.spansJson or "[]"),
            "createdAt": t.createdAt.isoformat(),
        }
        for t in rows
    ]


@router.get("/observability/metrics")
async def get_observability_metrics(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    res = await db.execute(
        select(
            func.count(AgentTrace.id),
            func.coalesce(func.avg(AgentTrace.latencyMs), 0.0),
        ).where(AgentTrace.userId == current_user.id)
    )
    row = res.one()
    return {
        "totalTraces": int(row[0] or 0),
        "avgLatencyMs": round(float(row[1] or 0.0), 2),
        "status": "HEALTHY",
    }


@router.post("/observability/evaluate")
@router.get("/observability/evaluate")
async def run_evaluation_suite(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    return await run_platform_evaluation(db, current_user)
