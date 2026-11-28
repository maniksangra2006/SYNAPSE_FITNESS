from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select

from app.core.database import get_db
from app.api.deps import get_current_user
from app.models.user import User

from sqlalchemy import func
from app.models.workout import WorkoutSession
from app.models.activity import DailyActivity

router = APIRouter()

@router.get("/progress")
async def get_progress(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    sessions_res = await db.execute(
        select(func.count(WorkoutSession.id)).where(WorkoutSession.userId == current_user.id)
    )
    session_count = sessions_res.scalar() or 0
    
    activity_res = await db.execute(
        select(
            func.coalesce(func.sum(DailyActivity.steps), 0),
            func.coalesce(func.sum(DailyActivity.activeCalories), 0),
            func.count(DailyActivity.id)
        ).where(DailyActivity.userId == current_user.id)
    )
    act_row = activity_res.one()
    total_steps = act_row[0]
    total_active_cals = act_row[1]
    days_active = act_row[2]

    return {
        "weeklyWorkouts": session_count,
        "streak": days_active,
        "volume": int(total_active_cals),
        "totalSteps": total_steps,
    }
