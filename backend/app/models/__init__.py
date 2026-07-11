from app.core.database import Base
from .user import User, UserGoal, Notification, AIRecommendation
from .workout import Exercise, WorkoutPlan, WorkoutSession, ExerciseLog
from .nutrition import Food, Meal, MealFood
from .activity import DailyActivity

# All models must be imported here for Alembic to auto-generate migrations properly.
