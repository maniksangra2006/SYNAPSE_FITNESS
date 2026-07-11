from pydantic import BaseModel, EmailStr
from typing import Optional
from datetime import datetime

class UserBase(BaseModel):
    email: EmailStr
    firstName: Optional[str] = None
    lastName: Optional[str] = None
    height: Optional[float] = None
    weight: Optional[float] = None
    age: Optional[int] = None
    gender: Optional[str] = None
    activityLevel: Optional[str] = None
    fitnessGoal: Optional[str] = None
    experienceLevel: Optional[str] = None
    injuries: Optional[str] = None
    availableEquip: Optional[str] = None

class UserResponse(UserBase):
    id: str
    isEmailVerified: bool
    createdAt: datetime
    updatedAt: datetime
    
    class Config:
        from_attributes = True

class UserUpdate(BaseModel):
    firstName: Optional[str] = None
    lastName: Optional[str] = None
    height: Optional[float] = None
    weight: Optional[float] = None
    age: Optional[int] = None
    gender: Optional[str] = None
    activityLevel: Optional[str] = None
    fitnessGoal: Optional[str] = None
    experienceLevel: Optional[str] = None
    injuries: Optional[str] = None
    availableEquip: Optional[str] = None
