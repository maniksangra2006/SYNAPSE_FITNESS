import json
from datetime import datetime, timezone
from typing import Optional, List, Dict, Any
from fastapi import APIRouter, Depends, Query, status
from pydantic import BaseModel
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select

from app.core.database import get_db
from app.api.deps import get_current_user
from app.models.user import User
from app.models.nutrition import Meal, MealFood, Food, NutritionLog
from app.schemas.nutrition import MealCreate, FoodCreate
from app.agents.nutrition_agent import (
    analyze_food_image,
    get_nutrition_information,
    save_meal_log,
    get_daily_nutrition_summary,
)


class QuickLogCreate(BaseModel):
    name: str
    mealType: str = "Snack"
    calories: float
    protein: float
    carbs: float
    fat: float
    portionEstimate: Optional[str] = None
    uncertaintyPct: float = 0.0
    foodItems: List[Dict[str, Any]] = []
    imageAnalyzed: bool = False
    originalAiEstimate: Optional[Dict[str, Any]] = None


class AnalyzeFoodRequest(BaseModel):
    imageBase64: str
    hint: Optional[str] = None


router = APIRouter()


@router.post("/meals", status_code=status.HTTP_201_CREATED)
async def log_meal(
    meal_data: MealCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    new_meal = Meal(
        userId=current_user.id,
        name=meal_data.name,
        mealType=meal_data.mealType,
        consumedAt=datetime.now(timezone.utc),
    )
    db.add(new_meal)
    await db.flush()

    total_calories = 0.0
    total_protein = 0.0
    total_carbs = 0.0
    total_fat = 0.0

    for food_item in meal_data.foods:
        result = await db.execute(select(Food).where(Food.id == food_item.foodId))
        food = result.scalars().first()
        if food:
            total_calories += food.calories * food_item.quantity
            total_protein += food.protein * food_item.quantity
            total_carbs += food.carbs * food_item.quantity
            total_fat += food.fat * food_item.quantity
            db.add(MealFood(mealId=new_meal.id, foodId=food_item.foodId, quantity=food_item.quantity))

    new_meal.totalCalories = total_calories
    new_meal.totalProtein = total_protein
    new_meal.totalCarbs = total_carbs
    new_meal.totalFat = total_fat

    db.add(NutritionLog(
        userId=current_user.id,
        mealId=new_meal.id,
        mealName=meal_data.name,
        mealType=meal_data.mealType,
        calories=total_calories,
        protein=total_protein,
        carbs=total_carbs,
        fat=total_fat,
        loggedAt=datetime.now(timezone.utc),
    ))
    await db.commit()
    return {"message": "Meal logged successfully", "mealId": new_meal.id}


@router.post("/foods", status_code=status.HTTP_201_CREATED)
async def create_food(
    food_data: FoodCreate,
    db: AsyncSession = Depends(get_db),
):
    new_food = Food(**food_data.model_dump())
    db.add(new_food)
    await db.commit()
    await db.refresh(new_food)
    return new_food


@router.get("/foods/search")
async def search_foods(
    q: str = Query(default="", min_length=0),
    db: AsyncSession = Depends(get_db),
):
    return await get_nutrition_information(db, q)


@router.post("/analyze-image")
async def analyze_meal_photo(
    data: AnalyzeFoodRequest,
    current_user: User = Depends(get_current_user),
):
    return await analyze_food_image(data.imageBase64, hint=data.hint)


@router.post("/quick-log", status_code=status.HTTP_201_CREATED)
async def quick_log_meal(
    data: QuickLogCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Log meal with optional AI estimate provenance & user correction tracking."""
    saved = await save_meal_log(
        db=db,
        user=current_user,
        meal_name=data.name,
        meal_type=data.mealType,
        calories=data.calories,
        protein=data.protein,
        carbs=data.carbs,
        fat=data.fat,
        portion_estimate=data.portionEstimate,
        uncertainty_pct=data.uncertaintyPct,
        food_items=data.foodItems,
        image_analyzed=data.imageAnalyzed,
        original_ai_estimate=data.originalAiEstimate,
    )
    return {
        "message": "Meal logged successfully",
        "mealId": saved["mealId"],
        "logId": saved["logId"],
        "userCorrected": saved["userCorrected"],
    }


@router.get("/today")
async def get_today_nutrition(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    return await get_daily_nutrition_summary(db, current_user)


@router.get("/history")
async def get_meal_history(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Return last 20 logged meals with uncertainty/correction metadata."""
    log_res = await db.execute(
        select(NutritionLog)
        .where(NutritionLog.userId == current_user.id)
        .order_by(NutritionLog.loggedAt.desc())
        .limit(20)
    )
    logs = log_res.scalars().all()
    if logs:
        return [
            {
                "id": l.id,
                "name": l.mealName,
                "mealType": l.mealType,
                "calories": l.calories,
                "protein": l.protein,
                "carbs": l.carbs,
                "fat": l.fat,
                "portionEstimate": l.portionEstimate,
                "uncertainty": json.loads(l.uncertaintyRangeJson or "{}"),
                "imageAnalyzed": l.imageAnalyzed,
                "userCorrected": l.userCorrected,
                "consumedAt": l.loggedAt.isoformat(),
            }
            for l in logs
        ]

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
