from pydantic import BaseModel
from typing import Optional, List
from datetime import datetime

class ExerciseLogBase(BaseModel):
    exerciseId: str
    sets: int
    reps: int
    weight: Optional[float] = None
    restTime: Optional[int] = None

class ExerciseLogCreate(ExerciseLogBase):
    pass

class WorkoutSessionCreate(BaseModel):
    name: str
    planId: Optional[str] = None
    logs: List[ExerciseLogCreate]

class WorkoutPlanCreate(BaseModel):
    name: str
    split: Optional[str] = None
    description: Optional[str] = None
