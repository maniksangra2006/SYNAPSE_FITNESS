from typing import Optional
from fastapi import APIRouter, Depends, Query
from pydantic import BaseModel
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.api.deps import get_current_user
from app.models.user import User
from app.rag.vector_store import (
    answer_fitness_question,
    ensure_knowledge_base_indexed,
    evaluate_rag_pipeline,
)
from app.observability.tracing import TraceContext

router = APIRouter()


class RagQueryRequest(BaseModel):
    question: str
    topK: int = 3
    category: Optional[str] = None


@router.post("/query")
async def rag_query(
    payload: RagQueryRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    trace = TraceContext("fitness_rag_query", current_user.id, payload.question)
    res = await answer_fitness_question(db, payload.question, top_k=payload.topK, category=payload.category)
    trace.add_span("vector_retrieval_and_synthesis", 1.0, details={"refs": len(res.get("references", []))})
    await trace.finalize(db, status="SUCCESS", output_summary=res.get("answer", ""))
    return res


@router.post("/reindex")
async def rag_reindex(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    count = await ensure_knowledge_base_indexed(db)
    return {"message": "Fitness knowledge base indexed", "chunkCount": count}


@router.get("/evaluate")
@router.post("/evaluate")
async def rag_evaluate(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    return await evaluate_rag_pipeline(db)
