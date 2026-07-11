from pydantic import BaseModel
from typing import Optional
from datetime import date, datetime

class DailyActivityBase(BaseModel):
    steps: Optional[int] = 0
    distance: Optional[float] = 0.0
    activeCalories: Optional[float] = 0.0
    waterIntake: Optional[float] = 0.0
    
    consumedCalories: Optional[float] = 0.0
    consumedProtein: Optional[float] = 0.0
    consumedCarbs: Optional[float] = 0.0
    consumedFat: Optional[float] = 0.0

class DailyActivityUpdate(DailyActivityBase):
    pass

class DailyActivityResponse(DailyActivityBase):
    id: str
    userId: str
    date: date
    createdAt: datetime
    updatedAt: datetime
    
    class Config:
        from_attributes = True
