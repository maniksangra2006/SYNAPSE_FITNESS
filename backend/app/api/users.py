from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select
from sqlalchemy import func
from datetime import datetime, timezone, timedelta
from typing import Optional, List
from pydantic import BaseModel

from app.core.database import get_db
from app.api.deps import get_current_user
from app.models.user import User, UserGoal
from app.models.nutrition import Meal
from app.schemas.user import UserResponse, UserUpdate

router = APIRouter()


# ─── Schemas ──────────────────────────────────────────────────────────────────

class GoalUpdate(BaseModel):
    dailyCalories: Optional[float] = None
    dailyProtein: Optional[float] = None
    dailyCarbs: Optional[float] = None
    dailyFat: Optional[float] = None
    weeklyWorkouts: Optional[int] = None
    targetWeight: Optional[float] = None


# ─── Helpers ──────────────────────────────────────────────────────────────────

def _calc_bmr(weight: float, height: float, age: int, gender: str = "male") -> float:
    """Mifflin-St Jeor BMR formula."""
    if gender and gender.lower() == "female":
        return 10 * weight + 6.25 * height - 5 * age - 161
    return 10 * weight + 6.25 * height - 5 * age + 5


def _activity_multiplier(level: Optional[str]) -> float:
    mapping = {
        "sedentary": 1.2,
        "light": 1.375,
        "moderate": 1.55,
        "active": 1.725,
        "very_active": 1.9,
    }
    return mapping.get((level or "moderate").lower(), 1.55)


def _calc_goal_macros(tdee: float, fitness_goal: Optional[str]) -> dict:
    """Return recommended daily macros based on fitness goal."""
    goal = (fitness_goal or "").upper()
    if goal == "FAT_LOSS":
        calories = tdee * 0.80        # 20% deficit
        protein_g = 2.2               # g per kg — high to preserve muscle (multiplied later)
    elif goal == "HYPERTROPHY":
        calories = tdee * 1.15        # 15% surplus
        protein_g = 1.8
    else:  # STRENGTH_ENDURANCE / default
        calories = tdee
        protein_g = 1.6

    # We return fixed ratios; protein g/kg is handled client-side label only
    carbs_cal = calories * 0.45
    fat_cal = calories * 0.25
    protein_cal = calories * 0.30

    return {
        "dailyCalories": round(calories),
        "dailyProtein": round(protein_cal / 4),   # 4 kcal/g
        "dailyCarbs": round(carbs_cal / 4),
        "dailyFat": round(fat_cal / 9),            # 9 kcal/g
        "weeklyWorkouts": 5 if goal == "HYPERTROPHY" else (4 if goal == "FAT_LOSS" else 3),
    }


def _check_achievements(
    total_meals: int,
    streak: int,
    best_streak: int,
    calorie_exact_hits: int,
    five_meal_days: int,
) -> List[dict]:
    badges = []
    if total_meals >= 1:
        badges.append({"id": "first_meal", "title": "First Meal", "icon": "🍽️",
                        "description": "Logged your first meal"})
    if streak >= 3:
        badges.append({"id": "protein_pro", "title": "Protein Pro", "icon": "💪",
                        "description": "Hit protein goal 3 days in a row"})
    if streak >= 7:
        badges.append({"id": "week_warrior", "title": "Week Warrior", "icon": "🏆",
                        "description": "7-day nutrition streak"})
    if streak >= 30:
        badges.append({"id": "consistent", "title": "Consistent", "icon": "⚡",
                        "description": "30-day nutrition streak"})
    if calorie_exact_hits >= 1:
        badges.append({"id": "calorie_sharp", "title": "Calorie Sharp", "icon": "🎯",
                        "description": "Hit calorie goal within ±50 kcal"})
    if five_meal_days >= 1:
        badges.append({"id": "clean_eater", "title": "Clean Eater", "icon": "🥦",
                        "description": "Logged 5+ meals in a single day"})
    if best_streak >= 14:
        badges.append({"id": "heavy_lifter", "title": "Heavy Lifter", "icon": "🏋️",
                        "description": "Maintained fitness goals for 14+ days"})
    return badges


# ─── Routes ───────────────────────────────────────────────────────────────────

@router.get("/profile", response_model=UserResponse)
async def get_profile(current_user: User = Depends(get_current_user)):
    return current_user


@router.put("/profile", response_model=UserResponse)
async def update_profile(
    profile_data: UserUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    update_data = profile_data.model_dump(exclude_unset=True)
    for key, value in update_data.items():
        setattr(current_user, key, value)
    await db.commit()
    await db.refresh(current_user)
    return current_user


@router.get("/goals")
async def get_goals(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Return user's saved custom goals, or empty if not set."""
    result = await db.execute(
        select(UserGoal).where(UserGoal.userId == current_user.id)
    )
    goal = result.scalars().first()
    if not goal:
        return {}
    return {
        "targetWeight": goal.targetWeight,
        "weeklyWorkouts": goal.weeklyWorkout,
        "dailyCalories": goal.dailyCalories,
        "dailyProtein": goal.dailyProtein,
    }


@router.put("/goals")
async def upsert_goals(
    data: GoalUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Create or update custom nutrition/workout goals."""
    result = await db.execute(
        select(UserGoal).where(UserGoal.userId == current_user.id)
    )
    goal = result.scalars().first()
    if not goal:
        goal = UserGoal(userId=current_user.id)
        db.add(goal)

    if data.dailyCalories is not None:
        goal.dailyCalories = data.dailyCalories
    if data.dailyProtein is not None:
        goal.dailyProtein = data.dailyProtein
    if data.weeklyWorkouts is not None:
        goal.weeklyWorkout = data.weeklyWorkouts
    if data.targetWeight is not None:
        goal.targetWeight = data.targetWeight

    await db.commit()
    await db.refresh(goal)
    return {"message": "Goals updated successfully"}


@router.get("/profile/summary")
async def get_profile_summary(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Full profile summary: body stats, goal progress, streak, achievements,
    and recent meals. All computed server-side — no extra DB tables needed.
    """
    user = current_user

    # ── Body stats ─────────────────────────────────────────────────────────
    bmi = None
    tdee = None
    if user.weight and user.height:
        h_m = user.height / 100
        bmi = round(user.weight / (h_m ** 2), 1)
        if user.age:
            bmr = _calc_bmr(user.weight, user.height, user.age, user.gender or "male")
            tdee = round(bmr * _activity_multiplier(user.activityLevel))

    # ── Recommended macros ────────────────────────────────────────────────
    recommended = _calc_goal_macros(tdee or 2000, user.fitnessGoal)

    # ── Custom goals (override recommended if set) ─────────────────────────
    result = await db.execute(
        select(UserGoal).where(UserGoal.userId == current_user.id)
    )
    saved_goal = result.scalars().first()
    goals = {
        "dailyCalories": (saved_goal.dailyCalories if saved_goal and saved_goal.dailyCalories else recommended["dailyCalories"]),
        "dailyProtein": (saved_goal.dailyProtein if saved_goal and saved_goal.dailyProtein else recommended["dailyProtein"]),
        "dailyCarbs": recommended["dailyCarbs"],
        "dailyFat": recommended["dailyFat"],
        "weeklyWorkouts": (saved_goal.weeklyWorkout if saved_goal and saved_goal.weeklyWorkout else recommended["weeklyWorkouts"]),
        "targetWeight": (saved_goal.targetWeight if saved_goal else None),
    }

    # ── Today's nutrition ─────────────────────────────────────────────────
    today_start = datetime.now(timezone.utc).replace(hour=0, minute=0, second=0, microsecond=0)
    today_result = await db.execute(
        select(
            func.coalesce(func.sum(Meal.totalCalories), 0),
            func.coalesce(func.sum(Meal.totalProtein), 0),
            func.coalesce(func.sum(Meal.totalCarbs), 0),
            func.coalesce(func.sum(Meal.totalFat), 0),
            func.count(Meal.id),
        ).where(
            Meal.userId == current_user.id,
            Meal.consumedAt >= today_start,
        )
    )
    today_row = today_result.one()
    today = {
        "calories": round(float(today_row[0]), 1),
        "protein": round(float(today_row[1]), 1),
        "carbs": round(float(today_row[2]), 1),
        "fat": round(float(today_row[3]), 1),
        "mealsLogged": int(today_row[4]),
    }

    # ── Streak (last 30 days, daily rollup) ────────────────────────────────
    thirty_days_ago = today_start - timedelta(days=30)
    meals_result = await db.execute(
        select(
            func.date(Meal.consumedAt).label("day"),
            func.sum(Meal.totalCalories).label("cal"),
            func.sum(Meal.totalProtein).label("prot"),
            func.count(Meal.id).label("meal_count"),
        )
        .where(
            Meal.userId == current_user.id,
            Meal.consumedAt >= thirty_days_ago,
        )
        .group_by(func.date(Meal.consumedAt))
        .order_by(func.date(Meal.consumedAt).desc())
    )
    daily_rows = meals_result.all()

    cal_target = goals["dailyCalories"]
    prot_target = goals["dailyProtein"]

    current_streak = 0
    best_streak = 0
    temp_streak = 0
    calorie_exact_hits = 0
    five_meal_days = 0
    total_meals_count = 0

    for row in daily_rows:
        cal = float(row[1] or 0)
        prot = float(row[2] or 0)
        count = int(row[3] or 0)
        total_meals_count += count

        goal_met = cal >= cal_target * 0.8 and prot >= prot_target * 0.8
        if goal_met:
            temp_streak += 1
            best_streak = max(best_streak, temp_streak)
        else:
            temp_streak = 0

        if abs(cal - cal_target) <= 50:
            calorie_exact_hits += 1
        if count >= 5:
            five_meal_days += 1

    # current streak = consecutive days from today backwards
    today_date = datetime.now(timezone.utc).date()
    day_map = {row[0]: row for row in daily_rows}
    d = today_date
    while True:
        row = day_map.get(d)
        if row:
            cal = float(row[1] or 0)
            prot = float(row[2] or 0)
            if cal >= cal_target * 0.8 and prot >= prot_target * 0.8:
                current_streak += 1
                d -= timedelta(days=1)
            else:
                break
        else:
            break

    # ── All-time total meals ───────────────────────────────────────────────
    all_meals_result = await db.execute(
        select(func.count(Meal.id)).where(Meal.userId == current_user.id)
    )
    all_time_meals = int(all_meals_result.scalar() or 0)

    # ── Recent meals ──────────────────────────────────────────────────────
    recent_result = await db.execute(
        select(Meal)
        .where(Meal.userId == current_user.id)
        .order_by(Meal.consumedAt.desc())
        .limit(5)
    )
    recent_meals = [
        {
            "name": m.name,
            "mealType": m.mealType,
            "calories": m.totalCalories,
            "protein": m.totalProtein,
            "consumedAt": m.consumedAt.isoformat(),
        }
        for m in recent_result.scalars().all()
    ]

    # ── Achievements ──────────────────────────────────────────────────────
    achievements = _check_achievements(
        total_meals=all_time_meals,
        streak=current_streak,
        best_streak=best_streak,
        calorie_exact_hits=calorie_exact_hits,
        five_meal_days=five_meal_days,
    )

    # ── Goal progress list ────────────────────────────────────────────────
    goal_progress = [
        {
            "key": "calories",
            "label": "Calories",
            "unit": "kcal",
            "current": today["calories"],
            "target": goals["dailyCalories"],
            "met": today["calories"] >= goals["dailyCalories"] * 0.8,
        },
        {
            "key": "protein",
            "label": "Protein",
            "unit": "g",
            "current": today["protein"],
            "target": goals["dailyProtein"],
            "met": today["protein"] >= goals["dailyProtein"] * 0.8,
        },
        {
            "key": "carbs",
            "label": "Carbs",
            "unit": "g",
            "current": today["carbs"],
            "target": goals["dailyCarbs"],
            "met": today["carbs"] >= goals["dailyCarbs"] * 0.8,
        },
        {
            "key": "fat",
            "label": "Fat",
            "unit": "g",
            "current": today["fat"],
            "target": goals["dailyFat"],
            "met": today["fat"] >= goals["dailyFat"] * 0.8,
        },
    ]

    return {
        "profile": {
            "firstName": user.firstName,
            "lastName": user.lastName,
            "email": user.email,
            "age": user.age,
            "weight": user.weight,
            "height": user.height,
            "gender": user.gender,
            "activityLevel": user.activityLevel,
            "fitnessGoal": user.fitnessGoal,
            "bmi": bmi,
            "tdee": tdee,
            "bmiCategory": (
                "Underweight" if bmi and bmi < 18.5
                else "Normal" if bmi and bmi < 25
                else "Overweight" if bmi and bmi < 30
                else "Obese" if bmi
                else None
            ),
        },
        "goals": goals,
        "recommended": recommended,
        "today": today,
        "streak": {
            "current": current_streak,
            "best": best_streak,
        },
        "achievements": achievements,
        "goalProgress": goal_progress,
        "recentMeals": recent_meals,
        "allTimeMeals": all_time_meals,
    }
