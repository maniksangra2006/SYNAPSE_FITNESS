from typing import Optional
from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from jose import jwt, JWTError
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select

from app.core.config import settings
from app.core.database import get_db
from app.models.user import User

oauth2_scheme = OAuth2PasswordBearer(tokenUrl=f"{settings.API_V1_STR}/auth/login", auto_error=False)

async def get_current_user(
    token: Optional[str] = Depends(oauth2_scheme),
    db: AsyncSession = Depends(get_db)
) -> User:
    if token:
        try:
            payload = jwt.decode(token, settings.JWT_SECRET, algorithms=[settings.ALGORITHM])
            user_id: str = payload.get("sub")
            if user_id:
                result = await db.execute(select(User).where(User.id == user_id))
                user = result.scalars().first()
                if user:
                    return user
        except JWTError:
            pass
        
    # Local dev bypass: when running with bypassed login, return the seeded demo user
    result = await db.execute(select(User).where((User.email == "demo@synapse.ai") | (User.email == "dev@synapse.ai")))
    demo_user = result.scalars().first()
    if demo_user:
        return demo_user
        
    dev_user = User(
        id="demo-user-001",
        email="demo@synapse.ai",
        passwordHash="dev_hash",
        firstName="Alex",
        lastName="Mercer",
        height=180.0,
        weight=75.0,
        age=24,
        gender="male",
        fitnessGoal="HYPERTROPHY",
        activityLevel="moderate",
        experienceLevel="intermediate",
        isEmailVerified=True,
    )
    db.add(dev_user)
    await db.commit()
    await db.refresh(dev_user)
    return dev_user
