import asyncio
from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.core.config import settings
from app.core.database import engine, Base, AsyncSessionLocal
import app.models
from app.api import auth, users, workouts, nutrition, ai, analytics, activity, foundation, vision, rag, agents

@asynccontextmanager
async def lifespan(app: FastAPI):
    import app.core.database as db_mod
    from app.services.seed import ensure_schema_columns, seed_initial_data
    from app.rag.vector_store import ensure_knowledge_base_indexed

    try:
        async with asyncio.timeout(5):
            async with db_mod.engine.begin() as conn:
                await conn.run_sync(Base.metadata.create_all)
                await ensure_schema_columns(conn)
    except Exception as e:
        print(f"[STARTUP WARNING] Primary database failed: {e}. Falling back to SQLite.")
        from sqlalchemy.ext.asyncio import create_async_engine, async_sessionmaker, AsyncSession
        db_mod.engine = create_async_engine("sqlite+aiosqlite:///./fitai.db", echo=False, future=True)
        db_mod.AsyncSessionLocal = async_sessionmaker(
            bind=db_mod.engine,
            class_=AsyncSession,
            expire_on_commit=False,
            autoflush=False
        )
        async with db_mod.engine.begin() as conn:
            await conn.run_sync(Base.metadata.create_all)
            await ensure_schema_columns(conn)
    
    # Auto-seed verified demo user, ExerciseLibrary, Foods, and Fitness RAG index
    from app.models.user import User
    from app.core.security import get_password_hash
    from sqlalchemy.future import select

    try:
        async with db_mod.AsyncSessionLocal() as session:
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
            await seed_initial_data(session)
            await ensure_knowledge_base_indexed(session)
    except Exception as e:
        print(f"[STARTUP WARNING] Initial seeding failed: {e}")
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

@app.get("/")
@app.get("/health")
@app.get("/api/health")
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
    app.include_router(foundation.router, prefix=f"{pfx}", tags=["foundation"])
    app.include_router(vision.router, prefix=f"{pfx}/vision", tags=["vision"])
    app.include_router(rag.router, prefix=f"{pfx}/rag", tags=["rag"])
    app.include_router(agents.router, prefix=f"{pfx}", tags=["agents"])
