from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select
from sqlalchemy import func
from datetime import datetime, timezone, date
from pydantic import BaseModel
from typing import Optional

from app.core.database import get_db
from app.api.deps import get_current_user
from app.models.user import User
from app.models.nutrition import Meal, MealFood, Food
from app.schemas.nutrition import MealCreate, FoodCreate

class QuickLogCreate(BaseModel):
    name: str
    mealType: str = "Snack"
    calories: float
    protein: float
    carbs: float
    fat: float

router = APIRouter()

@router.post("/meals", status_code=status.HTTP_201_CREATED)
async def log_meal(
    meal_data: MealCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    new_meal = Meal(
        userId=current_user.id,
        name=meal_data.name,
        mealType=meal_data.mealType,
        consumedAt=datetime.now(timezone.utc)
    )
    db.add(new_meal)
    await db.flush()
    
    total_calories = 0
    total_protein = 0
    total_carbs = 0
    total_fat = 0
    
    for food_item in meal_data.foods:
        # Fetch the food to calculate totals
        result = await db.execute(select(Food).where(Food.id == food_item.foodId))
        food = result.scalars().first()
        
        if food:
            total_calories += food.calories * food_item.quantity
            total_protein += food.protein * food_item.quantity
            total_carbs += food.carbs * food_item.quantity
            total_fat += food.fat * food_item.quantity
            
            meal_food = MealFood(
                mealId=new_meal.id,
                foodId=food_item.foodId,
                quantity=food_item.quantity
            )
            db.add(meal_food)
            
    new_meal.totalCalories = total_calories
    new_meal.totalProtein = total_protein
    new_meal.totalCarbs = total_carbs
    new_meal.totalFat = total_fat
    
    await db.commit()
    return {"message": "Meal logged successfully", "mealId": new_meal.id}

@router.post("/foods", status_code=status.HTTP_201_CREATED)
async def create_food(
    food_data: FoodCreate,
    db: AsyncSession = Depends(get_db)
):
    new_food = Food(**food_data.model_dump())
    db.add(new_food)
    await db.commit()
    await db.refresh(new_food)
    return new_food

@router.post("/quick-log", status_code=status.HTTP_201_CREATED)
async def quick_log_meal(
    data: QuickLogCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Fast path: log a meal with direct macro values (no food ID needed)."""
    new_meal = Meal(
        userId=current_user.id,
        name=data.name,
        mealType=data.mealType,
        consumedAt=datetime.now(timezone.utc),
        totalCalories=data.calories,
        totalProtein=data.protein,
        totalCarbs=data.carbs,
        totalFat=data.fat,
    )
    db.add(new_meal)
    await db.commit()
    await db.refresh(new_meal)
    return {"message": "Meal logged successfully", "mealId": new_meal.id}

@router.get("/today")
async def get_today_nutrition(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Return today's summed macros for the current user."""
    today_start = datetime.now(timezone.utc).replace(hour=0, minute=0, second=0, microsecond=0)
    result = await db.execute(
        select(
            func.coalesce(func.sum(Meal.totalCalories), 0),
            func.coalesce(func.sum(Meal.totalProtein), 0),
            func.coalesce(func.sum(Meal.totalCarbs), 0),
            func.coalesce(func.sum(Meal.totalFat), 0),
        ).where(
            Meal.userId == current_user.id,
            Meal.consumedAt >= today_start
        )
    )
    row = result.one()
    return {
        "calories": round(row[0], 1),
        "protein": round(row[1], 1),
        "carbs": round(row[2], 1),
        "fat": round(row[3], 1),
    }

@router.get("/history")
async def get_meal_history(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Return last 20 logged meals for the current user."""
    result = await db.execute(
        select(Meal)
        .where(Meal.userId == current_user.id)
        .order_by(Meal.consumedAt.desc())
        .limit(20)
    )
    meals = result.scalars().all()
    return [
        {
            "id": m.id,
            "name": m.name,
            "mealType": m.mealType,
            "calories": m.totalCalories,
            "protein": m.totalProtein,
            "carbs": m.totalCarbs,
            "fat": m.totalFat,
            "consumedAt": m.consumedAt.isoformat(),
        }
        for m in meals
    ]
