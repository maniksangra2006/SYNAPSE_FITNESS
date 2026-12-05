import uuid
from datetime import datetime, timezone
from sqlalchemy import Column, String, Float, Integer, Boolean, DateTime, ForeignKey, UniqueConstraint
from sqlalchemy.orm import relationship
from app.core.database import Base

def generate_uuid():
    return str(uuid.uuid4())

class User(Base):
    __tablename__ = "users"

    id = Column(String, primary_key=True, default=generate_uuid)
    email = Column(String, unique=True, index=True, nullable=False)
    passwordHash = Column(String, nullable=False)
    firstName = Column(String, nullable=True)
    lastName = Column(String, nullable=True)
    height = Column(Float, nullable=True)
    weight = Column(Float, nullable=True)
    age = Column(Integer, nullable=True)
    gender = Column(String, nullable=True)
    activityLevel = Column(String, nullable=True)
    fitnessGoal = Column(String, nullable=True)
    experienceLevel = Column(String, nullable=True)
    injuries = Column(String, nullable=True)
    availableEquip = Column(String, nullable=True)
    
    otp = Column(String, nullable=True)
    otpExpiry = Column(DateTime(timezone=True), nullable=True)
    isEmailVerified = Column(Boolean, default=False)
    
    refreshToken = Column(String, nullable=True)
    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updatedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))

    # Relationships
    goals = relationship("UserGoal", back_populates="user", cascade="all, delete-orphan")
    workoutPlans = relationship("WorkoutPlan", back_populates="user", cascade="all, delete-orphan")
    workoutSessions = relationship("WorkoutSession", back_populates="user", cascade="all, delete-orphan")
    meals = relationship("Meal", back_populates="user", cascade="all, delete-orphan")
    notifications = relationship("Notification", back_populates="user", cascade="all, delete-orphan")
    aiRecommendations = relationship("AIRecommendation", back_populates="user", cascade="all, delete-orphan")
    fitnessProfile = relationship("UserFitnessProfile", back_populates="user", uselist=False, cascade="all, delete-orphan")


class UserFitnessProfile(Base):
    """Structured user fitness goals, experience, equipment, and persistent agent preferences."""
    __tablename__ = "user_fitness_profiles"

    id = Column(String, primary_key=True, default=generate_uuid)
    userId = Column(String, ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False, index=True)
    fitnessGoal = Column(String, default="HYPERTROPHY")  # HYPERTROPHY, FAT_LOSS, STRENGTH, ENDURANCE, GENERAL_FITNESS
    experienceLevel = Column(String, default="intermediate")  # beginner, intermediate, advanced
    availableEquipmentJson = Column(String, default='["bodyweight", "dumbbells", "barbell"]')
    injuriesNotes = Column(String, nullable=True)
    weeklyTargetDays = Column(Integer, default=4)
    sessionDurationMinutes = Column(Integer, default=45)
    preferredSplit = Column(String, default="Push Pull Legs")
    dietaryPreference = Column(String, default="Non-Veg")
    coachingTone = Column(String, default="encouraging_technical")
    preferencesJson = Column(String, default="{}")

    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updatedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))

    user = relationship("User", back_populates="fitnessProfile")

class UserGoal(Base):
    __tablename__ = "user_goals"
    
    id = Column(String, primary_key=True, default=generate_uuid)
    userId = Column(String, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    targetWeight = Column(Float, nullable=True)
    weeklyWorkout = Column(Integer, nullable=True)
    dailyCalories = Column(Float, nullable=True)
    dailyProtein = Column(Float, nullable=True)
    
    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updatedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))
    
    user = relationship("User", back_populates="goals")

class Notification(Base):
    __tablename__ = "notifications"
    
    id = Column(String, primary_key=True, default=generate_uuid)
    userId = Column(String, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    title = Column(String, nullable=False)
    body = Column(String, nullable=False)
    type = Column(String, nullable=False)
    isRead = Column(Boolean, default=False)
    
    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updatedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))
    
    user = relationship("User", back_populates="notifications")

class AIRecommendation(Base):
    __tablename__ = "ai_recommendations"
    
    id = Column(String, primary_key=True, default=generate_uuid)
    userId = Column(String, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    type = Column(String, nullable=False)
    content = Column(String, nullable=False)
    
    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updatedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))
    
    user = relationship("User", back_populates="aiRecommendations")
