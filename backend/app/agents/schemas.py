from pydantic import BaseModel, Field
from typing import List, Optional, Dict, Any


# ─── Phase 2: Workout Planning Agent Pydantic Structured Outputs ───────────────

class PlannedExercise(BaseModel):
    name: str
    primaryMuscle: str
    equipment: str
    sets: int = Field(ge=1, le=10)
    reps: str
    targetWeightKg: Optional[float] = None
    restSeconds: int = 90
    rpeTarget: float = 8.0
    notes: str = ""


class PlannedDay(BaseModel):
    dayLabel: str
    focus: str
    estimatedDurationMinutes: int
    totalSets: int
    estimatedVolumeScore: float
    exercises: List[PlannedExercise]


class PlanValidationReport(BaseModel):
    isValid: bool
    warnings: List[str] = Field(default_factory=list)
    equipmentCompliant: bool = True
    injurySafe: bool = True
    weeklySetCount: int = 0
    estimatedWeeklyVolume: float = 0.0


class StructuredWorkoutPlan(BaseModel):
    planName: str
    split: str
    goal: str
    experienceLevel: str
    daysPerWeek: int
    rationale: str
    days: List[PlannedDay]
    validation: Optional[PlanValidationReport] = None


# ─── Phase 3: Progress Analysis Agent Pydantic Outputs ────────────────────────

class WeeklyWorkoutStats(BaseModel):
    daysAnalyzed: int
    completedWorkouts: int
    skippedWorkouts: int
    modifiedWorkouts: int
    totalSets: int
    totalReps: int
    totalVolume: float
    avgDurationMinutes: float
    avgRpe: Optional[float] = None
    activeDays: int = 0
    totalSteps: int = 0


class ProgressComparison(BaseModel):
    currentWeekVolume: float
    previousWeekVolume: float
    volumeDeltaPct: float
    currentWeekSets: int
    previousWeekSets: int
    setsDelta: int
    currentWeekWorkouts: int
    previousWeekWorkouts: int
    trend: str  # IMPROVING, STEADY, DECLINING, INSUFFICIENT_DATA


class ConsistencyReport(BaseModel):
    adherencePct: float
    completedCount: int
    skippedCount: int
    modifiedCount: int
    streakDays: int
    plateauDetected: bool
    plateauReason: Optional[str] = None


class ProgressAnalysisOutput(BaseModel):
    hasRealData: bool
    weeklyStats: WeeklyWorkoutStats
    comparison: ProgressComparison
    consistency: ConsistencyReport
    summary: str
    recommendations: List[str] = Field(default_factory=list)
    snapshotId: Optional[str] = None


# ─── Phase 4: Vision Form Intelligence Structured Schema ──────────────────────

class FormAnalysisPayload(BaseModel):
    exercise: str
    rep_count: int = Field(ge=0)
    form_issues: List[str] = Field(default_factory=list)
    quality_score: float = Field(ge=0.0, le=100.0)
    joint_angles: Dict[str, Any] = Field(default_factory=dict)


class FormCoachingResponse(BaseModel):
    id: str
    exercise: str
    rep_count: int
    form_issues: List[str]
    quality_score: float
    explanation: str
    corrective_cues: List[str]
    historical_avg_score: Optional[float] = None


# ─── Phase 5: Nutrition Assistant Schemas ─────────────────────────────────────

class FoodItemEstimate(BaseModel):
    name: str
    portionEstimate: str
    calories: float
    protein: float
    carbs: float
    fat: float
    uncertaintyPct: float = 15.0


class MealAnalysisResponse(BaseModel):
    name: str
    calories: float
    protein: float
    carbs: float
    fat: float
    portionEstimate: str
    uncertaintyPct: float
    calorieRange: str
    confidence: float
    isEstimate: bool = True
    disclaimer: str
    items: List[FoodItemEstimate] = Field(default_factory=list)
