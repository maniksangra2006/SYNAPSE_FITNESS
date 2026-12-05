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

class ExerciseLibrary(Base):
    """Structured Phase 1 exercise metadata, muscle groups, equipment, and Phase 4 joint thresholds."""
    __tablename__ = "exercise_library"

    id = Column(String, primary_key=True, default=generate_uuid)
    name = Column(String, unique=True, nullable=False, index=True)
    primaryMuscle = Column(String, nullable=False, index=True)
    secondaryMusclesJson = Column(String, default="[]")
    equipmentRequired = Column(String, nullable=False, default="bodyweight")
    difficulty = Column(String, nullable=False, default="intermediate")
    movementPattern = Column(String, nullable=False, default="compound")  # squat, hinge, push, pull, carry, core, isolation
    defaultSets = Column(Integer, default=3)
    defaultReps = Column(String, default="8-12")
    instructions = Column(String, nullable=True)
    cuesJson = Column(String, default="[]")
    commonMistakesJson = Column(String, default="[]")
    jointAngleThresholdsJson = Column(String, default="{}")
    videoId = Column(String, nullable=True)

    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updatedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))


class WorkoutPlan(Base):
    __tablename__ = "workout_plans"
    
    id = Column(String, primary_key=True, default=generate_uuid)
    userId = Column(String, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    name = Column(String, nullable=False)
    split = Column(String, nullable=True)
    description = Column(String, nullable=True)
    goal = Column(String, nullable=True)
    experienceLevel = Column(String, nullable=True)
    equipmentUsedJson = Column(String, default="[]")
    planJson = Column(String, default="{}")
    approvalStatus = Column(String, default="APPROVED")  # PENDING_APPROVAL, APPROVED, MODIFIED, REJECTED
    feedbackScore = Column(Integer, nullable=True)  # 1-5 rating
    feedbackNotes = Column(String, nullable=True)
    isActive = Column(Boolean, default=True)
    
    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updatedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))
    
    user = relationship("User", back_populates="workoutPlans")
    sessions = relationship("WorkoutSession", back_populates="plan")


class WorkoutHistory(Base):
    """Tracks completed, skipped, and modified workouts along with volume and user feedback."""
    __tablename__ = "workout_history"

    id = Column(String, primary_key=True, default=generate_uuid)
    userId = Column(String, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    planId = Column(String, ForeignKey("workout_plans.id", ondelete="SET NULL"), nullable=True)
    sessionId = Column(String, ForeignKey("workout_sessions.id", ondelete="SET NULL"), nullable=True)
    workoutName = Column(String, nullable=False)
    bodyPart = Column(String, nullable=True)
    status = Column(String, nullable=False, default="COMPLETED")  # COMPLETED, SKIPPED, MODIFIED
    plannedSets = Column(Integer, default=0)
    completedSets = Column(Integer, default=0)
    completedReps = Column(Integer, default=0)
    totalVolume = Column(Float, default=0.0)  # sum(sets * reps * weight)
    durationMinutes = Column(Integer, default=0)
    modificationsNotes = Column(String, nullable=True)
    exercisesJson = Column(String, default="[]")
    userFeedbackScore = Column(Integer, nullable=True)  # 1-5
    userFeedbackNotes = Column(String, nullable=True)
    rpe = Column(Float, nullable=True)  # 1-10 perceived exertion
    performedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), index=True)

    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))


class UserProgress(Base):
    """Persisted weekly / periodic progress analytics snapshots."""
    __tablename__ = "user_progress"

    id = Column(String, primary_key=True, default=generate_uuid)
    userId = Column(String, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    periodStart = Column(DateTime(timezone=True), nullable=False)
    periodEnd = Column(DateTime(timezone=True), nullable=False)
    completedWorkouts = Column(Integer, default=0)
    skippedWorkouts = Column(Integer, default=0)
    modifiedWorkouts = Column(Integer, default=0)
    totalSets = Column(Integer, default=0)
    totalReps = Column(Integer, default=0)
    totalVolume = Column(Float, default=0.0)
    consistencyScore = Column(Float, default=0.0)
    avgFormScore = Column(Float, nullable=True)
    plateauDetected = Column(Boolean, default=False)
    plateauDetails = Column(String, nullable=True)
    summaryText = Column(String, nullable=True)
    metricsJson = Column(String, default="{}")

    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))


class FormPerformanceLog(Base):
    """Phase 4 structured computer vision exercise form telemetry and AI coaching feedback."""
    __tablename__ = "form_performance_logs"

    id = Column(String, primary_key=True, default=generate_uuid)
    userId = Column(String, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    exercise = Column(String, nullable=False, index=True)
    repCount = Column(Integer, default=0)
    formIssuesJson = Column(String, default="[]")
    qualityScore = Column(Float, default=100.0)
    jointAnglesJson = Column(String, default="{}")
    coachingFeedback = Column(String, nullable=True)
    correctiveCuesJson = Column(String, default="[]")
    performedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), index=True)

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
