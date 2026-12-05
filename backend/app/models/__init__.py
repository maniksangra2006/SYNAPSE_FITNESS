from app.core.database import Base
from .user import User, UserGoal, Notification, AIRecommendation, UserFitnessProfile
from .workout import (
    Exercise,
    ExerciseLibrary,
    WorkoutPlan,
    WorkoutSession,
    ExerciseLog,
    WorkoutHistory,
    UserProgress,
    FormPerformanceLog,
)
from .nutrition import Food, Meal, MealFood, NutritionLog
from .activity import DailyActivity
from .agent import ConversationMessage, AgentTrace, FitnessKnowledgeChunk

# All models must be imported here for Alembic and create_all() properly.
