from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select

from app.core.database import get_db
from app.api.deps import get_current_user
from app.models.user import User
from app.models.workout import WorkoutSession, ExerciseLog, WorkoutPlan
from app.schemas.workout import WorkoutSessionCreate, WorkoutPlanCreate

router = APIRouter()

@router.post("/sessions", status_code=status.HTTP_201_CREATED)
async def create_session(
    session_data: WorkoutSessionCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    new_session = WorkoutSession(
        userId=current_user.id,
        name=session_data.name,
        planId=session_data.planId
    )
    db.add(new_session)
    await db.flush() # To get the session ID
    
    for log in session_data.logs:
        exercise_log = ExerciseLog(
            sessionId=new_session.id,
            exerciseId=log.exerciseId,
            sets=log.sets,
            reps=log.reps,
            weight=log.weight,
            restTime=log.restTime
        )
        db.add(exercise_log)
        
    await db.commit()
    return {"message": "Workout session logged successfully"}

@router.get("/sessions")
async def get_sessions(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    result = await db.execute(select(WorkoutSession).where(WorkoutSession.userId == current_user.id))
    return result.scalars().all()

@router.post("/plans", status_code=status.HTTP_201_CREATED)
async def create_plan(
    plan_data: WorkoutPlanCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    new_plan = WorkoutPlan(
        userId=current_user.id,
        name=plan_data.name,
        split=plan_data.split,
        description=plan_data.description
    )
    db.add(new_plan)
    await db.commit()
    await db.refresh(new_plan)
    return new_plan
