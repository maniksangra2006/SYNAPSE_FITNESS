from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select

from app.core.database import get_db
from app.api.deps import get_current_user
from app.models.user import User

router = APIRouter()

@router.get("/progress")
async def get_progress(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    # Mock data for analytics
    return {
        "weeklyWorkouts": 4,
        "streak": 12,
        "volume": 15400,
        "muscleDistribution": {
            "chest": 30,
            "back": 20,
            "legs": 40,
            "arms": 10
        }
    }
