from datetime import datetime, timezone
from sqlalchemy import Column, String, Integer, Float, DateTime, ForeignKey, Text
from app.core.database import Base
from app.models.user import generate_uuid


class ConversationMessage(Base):
    """Phase 7 persistent multi-turn conversation history across agent workflows."""
    __tablename__ = "conversation_messages"

    id = Column(String, primary_key=True, default=generate_uuid)
    userId = Column(String, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    threadId = Column(String, nullable=False, index=True, default="default")
    role = Column(String, nullable=False)  # user, assistant, tool
    content = Column(Text, nullable=False)
    agentUsed = Column(String, nullable=True)
    toolCallsJson = Column(Text, default="[]")
    metadataJson = Column(Text, default="{}")
    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), index=True)


class AgentTrace(Base):
    """Phase 7 observability trace store (mirrors Langfuse traces & spans)."""
    __tablename__ = "agent_traces"

    id = Column(String, primary_key=True, default=generate_uuid)
    traceId = Column(String, unique=True, nullable=False, index=True)
    userId = Column(String, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    workflowName = Column(String, nullable=False, index=True)
    status = Column(String, nullable=False, default="SUCCESS")
    latencyMs = Column(Float, default=0.0)
    inputSummary = Column(Text, nullable=True)
    outputSummary = Column(Text, nullable=True)
    spansJson = Column(Text, default="[]")
    metadataJson = Column(Text, default="{}")
    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), index=True)


class FitnessKnowledgeChunk(Base):
    """Phase 6 chunked RAG fitness knowledge base entries with vector embedding."""
    __tablename__ = "fitness_knowledge_chunks"

    id = Column(String, primary_key=True, default=generate_uuid)
    docId = Column(String, nullable=False, index=True)
    title = Column(String, nullable=False)
    category = Column(String, nullable=False, index=True)
    source = Column(String, nullable=False)
    content = Column(Text, nullable=False)
    chunkIndex = Column(Integer, default=0)
    embeddingJson = Column(Text, nullable=False, default="[]")
    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
