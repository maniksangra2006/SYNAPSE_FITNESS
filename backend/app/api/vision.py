import json
from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select

from app.core.database import get_db
from app.api.deps import get_current_user
from app.models.user import User
from app.models.workout import FormPerformanceLog
from app.agents.schemas import FormAnalysisPayload
from app.agents.vision_coach import process_form_session
from app.observability.tracing import TraceContext

router = APIRouter()


@router.post("/form-session")
@router.post("/coach-feedback")
async def submit_form_session(
    payload: FormAnalysisPayload,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    trace = TraceContext("vision_form_coaching", current_user.id, payload.exercise)
    result = await process_form_session(db, current_user, payload)
    trace.add_span("process_form_session", 1.0, details={"exercise": payload.exercise, "score": payload.quality_score})
    await trace.finalize(db, status="SUCCESS", output_summary=result.explanation)
    return result.model_dump()


@router.get("/form-history")
async def get_form_history(
    exercise: str | None = Query(default=None),
    limit: int = Query(default=20, ge=1, le=100),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    stmt = select(FormPerformanceLog).where(FormPerformanceLog.userId == current_user.id)
    if exercise:
        stmt = stmt.where(FormPerformanceLog.exercise == exercise.lower().strip())
    res = await db.execute(stmt.order_by(FormPerformanceLog.performedAt.desc()).limit(limit))
    rows = res.scalars().all()
    return [
        {
            "id": r.id,
            "exercise": r.exercise,
            "rep_count": r.repCount,
            "form_issues": json.loads(r.formIssuesJson or "[]"),
            "quality_score": r.qualityScore,
            "joint_angles": json.loads(r.jointAnglesJson or "{}"),
            "coachingFeedback": r.coachingFeedback,
            "correctiveCues": json.loads(r.correctiveCuesJson or "[]"),
            "performedAt": r.performedAt.isoformat(),
        }
        for r in rows
    ]
