import json
import time
import uuid
from datetime import datetime, timezone
from typing import Optional, Dict, Any, List
import httpx
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.models.agent import AgentTrace


class TraceContext:
    """Collects spans during an agent workflow run and persists to DB + optional Langfuse."""

    def __init__(self, workflow_name: str, user_id: str, input_summary: str = ""):
        self.trace_id = str(uuid.uuid4())
        self.workflow_name = workflow_name
        self.user_id = user_id
        self.input_summary = input_summary[:500]
        self.started_at = time.perf_counter()
        self.spans: List[Dict[str, Any]] = []
        self.metadata: Dict[str, Any] = {}

    def add_span(
        self,
        name: str,
        duration_ms: float,
        status: str = "OK",
        details: Optional[Dict[str, Any]] = None,
    ) -> None:
        self.spans.append({
            "spanId": str(uuid.uuid4())[:12],
            "name": name,
            "durationMs": round(duration_ms, 2),
            "status": status,
            "details": details or {},
            "timestamp": datetime.now(timezone.utc).isoformat(),
        })

    async def finalize(
        self,
        db: Optional[AsyncSession],
        status: str = "SUCCESS",
        output_summary: str = "",
    ) -> str:
        total_ms = round((time.perf_counter() - self.started_at) * 1000, 2)
        if db is not None:
            try:
                trace = AgentTrace(
                    traceId=self.trace_id,
                    userId=self.user_id,
                    workflowName=self.workflow_name,
                    status=status,
                    latencyMs=total_ms,
                    inputSummary=self.input_summary,
                    outputSummary=output_summary[:500],
                    spansJson=json.dumps(self.spans),
                    metadataJson=json.dumps(self.metadata),
                )
                db.add(trace)
                await db.commit()
            except Exception as e:
                print(f"[TRACE WARNING] Failed to persist trace: {e}")

        # Optional Langfuse Cloud Ingestion when keys are configured
        if settings.LANGFUSE_PUBLIC_KEY and settings.LANGFUSE_SECRET_KEY:
            try:
                payload = {
                    "batch": [
                        {
                            "id": str(uuid.uuid4()),
                            "type": "trace-create",
                            "timestamp": datetime.now(timezone.utc).isoformat(),
                            "body": {
                                "id": self.trace_id,
                                "name": self.workflow_name,
                                "userId": self.user_id,
                                "input": self.input_summary,
                                "output": output_summary[:500],
                                "metadata": {**self.metadata, "latencyMs": total_ms, "spans": self.spans},
                            },
                        }
                    ]
                }
                async with httpx.AsyncClient(timeout=3.0) as client:
                    await client.post(
                        f"{settings.LANGFUSE_HOST.rstrip('/')}/api/public/ingestion",
                        json=payload,
                        auth=(settings.LANGFUSE_PUBLIC_KEY, settings.LANGFUSE_SECRET_KEY),
                    )
            except Exception as e:
                print(f"[LANGFUSE WARNING] Skipped remote trace push: {e}")

        return self.trace_id
