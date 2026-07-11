from datetime import datetime, timezone
from sqlalchemy import Column, String, Float, Integer, Boolean, DateTime, ForeignKey
from sqlalchemy.orm import relationship
from app.core.database import Base
from app.models.user import generate_uuid

class Exercise(Base):
    __tablename__ = "exercises"

    id = Column(String, primary_key=True, default=generate_uuid)
    name = Column(String, nullable=False)
    targetMuscle = Column(String, nullable=False)
    secondaryMuscles = Column(String, nullable=True)
    equipment = Column(String, nullable=False)
    difficulty = Column(String, nullable=False)
    gifUrl = Column(String, nullable=True)
    videoUrl = Column(String, nullable=True)
    instructions = Column(String, nullable=True)
    commonMistakes = Column(String, nullable=True)

    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updatedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))

    exerciseLogs = relationship("ExerciseLog", back_populates="exercise")

class WorkoutPlan(Base):
    __tablename__ = "workout_plans"
    
    id = Column(String, primary_key=True, default=generate_uuid)
    userId = Column(String, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    name = Column(String, nullable=False)
    split = Column(String, nullable=True)
    description = Column(String, nullable=True)
    isActive = Column(Boolean, default=True)
    
    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updatedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))
    
    user = relationship("User", back_populates="workoutPlans")
    sessions = relationship("WorkoutSession", back_populates="plan")

class WorkoutSession(Base):
    __tablename__ = "workout_sessions"
    
    id = Column(String, primary_key=True, default=generate_uuid)
    userId = Column(String, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    planId = Column(String, ForeignKey("workout_plans.id", ondelete="SET NULL"), nullable=True)
    name = Column(String, nullable=False)
    status = Column(String, default="PENDING") # PENDING, IN_PROGRESS, COMPLETED
    startedAt = Column(DateTime(timezone=True), nullable=True)
    completedAt = Column(DateTime(timezone=True), nullable=True)
    
    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updatedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))
    
    user = relationship("User", back_populates="workoutSessions")
    plan = relationship("WorkoutPlan", back_populates="sessions")
    logs = relationship("ExerciseLog", back_populates="session", cascade="all, delete-orphan")

class ExerciseLog(Base):
    __tablename__ = "exercise_logs"
    
    id = Column(String, primary_key=True, default=generate_uuid)
    sessionId = Column(String, ForeignKey("workout_sessions.id", ondelete="CASCADE"), nullable=False)
    exerciseId = Column(String, ForeignKey("exercises.id"), nullable=False)
    sets = Column(Integer, nullable=False)
    reps = Column(Integer, nullable=False)
    weight = Column(Float, nullable=True)
    restTime = Column(Integer, nullable=True)
    formScore = Column(Float, nullable=True)
    
    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updatedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))
    
    session = relationship("WorkoutSession", back_populates="logs")
    exercise = relationship("Exercise", back_populates="exerciseLogs")
