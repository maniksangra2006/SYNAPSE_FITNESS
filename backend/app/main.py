from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.core.config import settings
from app.core.database import engine, Base
import app.models
from app.api import auth, users, workouts, nutrition, ai, analytics, activity

@asynccontextmanager
async def lifespan(app: FastAPI):
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    
    # Auto-seed verified demo user for presentations
    from app.core.database import AsyncSessionLocal
    from app.models.user import User
    from app.core.security import get_password_hash
    from sqlalchemy.future import select

    async with AsyncSessionLocal() as session:
        result = await session.execute(select(User).where(User.email == "demo@synapse.ai"))
        if not result.scalars().first():
            demo_user = User(
                id="demo-user-001",
                email="demo@synapse.ai",
                passwordHash=get_password_hash("password123"),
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
            session.add(demo_user)
            await session.commit()
    yield

app = FastAPI(
    title=settings.PROJECT_NAME,
    openapi_url=f"{settings.API_V1_STR}/openapi.json",
    description="Enterprise Neural Fitness Platform Backend",
    version="1.0.0",
    lifespan=lifespan
)

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.get("/health")
async def health_check():
    return {"status": "ok", "message": "Synapse FastAPI Backend is running!"}

# Include routers with /api prefix AND directly without prefix so both /activity/... and /api/activity/... work
for pfx in [settings.API_V1_STR, ""]:
    app.include_router(auth.router, prefix=f"{pfx}/auth", tags=["auth"])
    app.include_router(users.router, prefix=f"{pfx}/users", tags=["users"])
    app.include_router(workouts.router, prefix=f"{pfx}/workouts", tags=["workouts"])
    app.include_router(nutrition.router, prefix=f"{pfx}/nutrition", tags=["nutrition"])
    app.include_router(activity.router, prefix=f"{pfx}/activity", tags=["activity"])
    app.include_router(ai.router, prefix=f"{pfx}/ai", tags=["ai"])
    app.include_router(analytics.router, prefix=f"{pfx}/analytics", tags=["analytics"])
