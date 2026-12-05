from datetime import datetime, timezone
from sqlalchemy import Column, String, Float, Boolean, DateTime, ForeignKey, UniqueConstraint
from sqlalchemy.orm import relationship
from app.core.database import Base
from app.models.user import generate_uuid

class Food(Base):
    __tablename__ = "foods"
    
    id = Column(String, primary_key=True, default=generate_uuid)
    name = Column(String, nullable=False)
    calories = Column(Float, nullable=False)
    protein = Column(Float, nullable=False)
    carbs = Column(Float, nullable=False)
    fat = Column(Float, nullable=False)
    servingSize = Column(String, nullable=True)
    
    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updatedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))
    
    meals = relationship("MealFood", back_populates="food")

class Meal(Base):
    __tablename__ = "meals"
    
    id = Column(String, primary_key=True, default=generate_uuid)
    userId = Column(String, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    name = Column(String, nullable=False)
    mealType = Column(String, nullable=False)
    consumedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    totalCalories = Column(Float, default=0)
    totalProtein = Column(Float, default=0)
    totalCarbs = Column(Float, default=0)
    totalFat = Column(Float, default=0)
    
    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updatedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))
    
    user = relationship("User", back_populates="meals")
    foods = relationship("MealFood", back_populates="meal", cascade="all, delete-orphan")

class MealFood(Base):
    __tablename__ = "meal_foods"
    
    id = Column(String, primary_key=True, default=generate_uuid)
    mealId = Column(String, ForeignKey("meals.id", ondelete="CASCADE"), nullable=False)
    foodId = Column(String, ForeignKey("foods.id", ondelete="CASCADE"), nullable=False)
    quantity = Column(Float, nullable=False)
    
    __table_args__ = (UniqueConstraint('mealId', 'foodId', name='uix_meal_food'),)
    
    meal = relationship("Meal", back_populates="foods")
    food = relationship("Food", back_populates="meals")


class NutritionLog(Base):
    """Phase 1 & 5 structured nutrition log tracking food items, uncertainty, and user corrections."""
    __tablename__ = "nutrition_logs"

    id = Column(String, primary_key=True, default=generate_uuid)
    userId = Column(String, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    mealId = Column(String, ForeignKey("meals.id", ondelete="SET NULL"), nullable=True)
    mealName = Column(String, nullable=False)
    mealType = Column(String, nullable=False, default="Snack")
    calories = Column(Float, nullable=False, default=0.0)
    protein = Column(Float, nullable=False, default=0.0)
    carbs = Column(Float, nullable=False, default=0.0)
    fat = Column(Float, nullable=False, default=0.0)
    portionEstimate = Column(String, nullable=True)
    uncertaintyRangeJson = Column(String, default="{}")
    foodItemsJson = Column(String, default="[]")
    confidenceScore = Column(Float, default=1.0)
    imageAnalyzed = Column(Boolean, default=False)
    userCorrected = Column(Boolean, default=False)
    originalAiEstimateJson = Column(String, nullable=True)
    loggedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), index=True)
