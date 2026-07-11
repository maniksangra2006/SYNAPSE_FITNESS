from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select
from datetime import date
from typing import List

from app.core.database import get_db
from app.api.deps import get_current_user
from app.models.user import User
from app.models.activity import DailyActivity
from app.schemas.activity import DailyActivityResponse, DailyActivityUpdate

router = APIRouter()

@router.get("/today", response_model=DailyActivityResponse)
async def get_today_activity(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    today = date.today()
    result = await db.execute(
        select(DailyActivity).where(
            DailyActivity.userId == current_user.id,
            DailyActivity.date == today
        )
    )
    activity = result.scalar_one_or_none()
    
    if not activity:
        activity = DailyActivity(userId=current_user.id, date=today)
        db.add(activity)
        await db.commit()
        await db.refresh(activity)
        
    return activity

@router.get("/history", response_model=List[DailyActivityResponse])
async def get_activity_history(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    result = await db.execute(
        select(DailyActivity)
        .where(DailyActivity.userId == current_user.id)
        .order_by(DailyActivity.date.desc())
    )
    history = result.scalars().all()
    return history

@router.put("/today", response_model=DailyActivityResponse)
async def update_today_activity(
    activity_data: DailyActivityUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    today = date.today()
    result = await db.execute(
        select(DailyActivity).where(
            DailyActivity.userId == current_user.id,
            DailyActivity.date == today
        )
    )
    activity = result.scalar_one_or_none()
    
    if not activity:
        activity = DailyActivity(userId=current_user.id, date=today)
        db.add(activity)
    
    update_data = activity_data.model_dump(exclude_unset=True)
    for key, value in update_data.items():
        setattr(activity, key, value)
        
    await db.commit()
    await db.refresh(activity)
    
    return activity
