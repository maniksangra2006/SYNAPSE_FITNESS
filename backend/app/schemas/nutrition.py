from pydantic import BaseModel
from typing import Optional, List
from datetime import datetime

class MealFoodCreate(BaseModel):
    foodId: str
    quantity: float

class MealCreate(BaseModel):
    name: str
    mealType: str
    foods: List[MealFoodCreate]

class FoodCreate(BaseModel):
    name: str
    calories: float
    protein: float
    carbs: float
    fat: float
    servingSize: Optional[str] = None
