import json
from sqlalchemy import text
from sqlalchemy.future import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.workout import ExerciseLibrary, Exercise
from app.models.nutrition import Food
from app.models.user import UserFitnessProfile


CURATED_EXERCISES = [
    {
        "name": "Barbell Back Squat",
        "primaryMuscle": "Quads",
        "secondaryMuscles": ["Glutes", "Hamstrings", "Core"],
        "equipmentRequired": "barbell",
        "difficulty": "intermediate",
        "movementPattern": "squat",
        "defaultSets": 4,
        "defaultReps": "6-10",
        "instructions": "Brace core, break at hips and knees simultaneously, descend until thighs are at least parallel, drive through midfoot.",
        "cues": ["Chest proud", "Knees track over toes", "Break parallel", "Drive through midfoot"],
        "commonMistakes": ["forward_lean", "knee_valgus", "shallow_depth", "heel_lift"],
        "jointAngleThresholds": {"knee_bottom_max": 100, "knee_top_min": 160, "torso_lean_min": 50, "knee_cave_max_dx": 45},
        "videoId": "ultWZbUMPL8",
    },
    {
        "name": "Bodyweight Squat",
        "primaryMuscle": "Quads",
        "secondaryMuscles": ["Glutes", "Core"],
        "equipmentRequired": "bodyweight",
        "difficulty": "beginner",
        "movementPattern": "squat",
        "defaultSets": 3,
        "defaultReps": "12-15",
        "instructions": "Stand shoulder-width apart, extend arms forward for counterbalance, sit hips back and down below parallel.",
        "cues": ["Heels flat", "Neutral spine", "Knees out"],
        "commonMistakes": ["forward_lean", "knee_valgus", "shallow_depth"],
        "jointAngleThresholds": {"knee_bottom_max": 100, "knee_top_min": 160, "torso_lean_min": 55},
        "videoId": "ultWZbUMPL8",
    },
    {
        "name": "Barbell Bench Press",
        "primaryMuscle": "Chest",
        "secondaryMuscles": ["Triceps", "Front Delts"],
        "equipmentRequired": "barbell",
        "difficulty": "intermediate",
        "movementPattern": "push",
        "defaultSets": 4,
        "defaultReps": "8-10",
        "instructions": "Retract shoulder blades, lower bar to mid-chest with 45-degree elbow tuck, press explosively to lockout.",
        "cues": ["Scapulae retracted", "45-degree elbow tuck", "Touch mid-chest", "Leg drive"],
        "commonMistakes": ["elbow_flare", "shallow_depth", "bouncing_bar"],
        "jointAngleThresholds": {"elbow_bottom_max": 95, "elbow_top_min": 160, "shoulder_flare_max": 75},
        "videoId": "SCVCLChPQFY",
    },
    {
        "name": "Push-Up",
        "primaryMuscle": "Chest",
        "secondaryMuscles": ["Triceps", "Core", "Front Delts"],
        "equipmentRequired": "bodyweight",
        "difficulty": "beginner",
        "movementPattern": "push",
        "defaultSets": 3,
        "defaultReps": "12-20",
        "instructions": "Maintain rigid plank alignment from head to heels, lower chest within two inches of floor, press to full lockout.",
        "cues": ["Tight glutes and core", "Elbows at 45 degrees", "Full range of motion"],
        "commonMistakes": ["hip_sag", "elbow_flare", "shallow_depth"],
        "jointAngleThresholds": {"elbow_bottom_max": 95, "elbow_top_min": 160, "hip_sag_min": 155},
        "videoId": "IODxDxX7oi4",
    },
    {
        "name": "Incline Dumbbell Press",
        "primaryMuscle": "Chest",
        "secondaryMuscles": ["Front Delts", "Triceps"],
        "equipmentRequired": "dumbbells",
        "difficulty": "intermediate",
        "movementPattern": "push",
        "defaultSets": 3,
        "defaultReps": "10-12",
        "instructions": "Set bench to 30 degrees, lower dumbbells slowly to upper chest level, press upward in a slight arc.",
        "cues": ["30-degree bench", "Control 3s eccentric", "Do not flare elbows"],
        "commonMistakes": ["elbow_flare", "asymmetric_press"],
        "jointAngleThresholds": {"elbow_bottom_max": 95, "elbow_top_min": 160},
        "videoId": "8iPEnn-ltC8",
    },
    {
        "name": "Conventional Deadlift",
        "primaryMuscle": "Back",
        "secondaryMuscles": ["Glutes", "Hamstrings", "Traps", "Core"],
        "equipmentRequired": "barbell",
        "difficulty": "advanced",
        "movementPattern": "hinge",
        "defaultSets": 4,
        "defaultReps": "5-6",
        "instructions": "Bar over midfoot, pull slack out of bar, brace lats and lats tight, push floor away and lock hips through.",
        "cues": ["Flat lumbar spine", "Bar hugs shins", "Lats engaged", "Hinge at hips"],
        "commonMistakes": ["rounded_back", "hips_rising_fast", "incomplete_lockout"],
        "jointAngleThresholds": {"hip_hinge_bottom_min": 55, "hip_top_min": 165, "back_neutral_min": 140},
        "videoId": "op9kVnSso6Q",
    },
    {
        "name": "Romanian Deadlift",
        "primaryMuscle": "Hamstrings",
        "secondaryMuscles": ["Glutes", "Lower Back"],
        "equipmentRequired": "dumbbells",
        "difficulty": "intermediate",
        "movementPattern": "hinge",
        "defaultSets": 3,
        "defaultReps": "10-12",
        "instructions": "Soft knee bend, push hips straight back keeping weights close to thighs until deep hamstring stretch.",
        "cues": ["Push hips back", "Soft knees", "Neutral spine"],
        "commonMistakes": ["rounded_back", "bending_knees_too_much"],
        "jointAngleThresholds": {"hip_hinge_bottom_max": 110, "hip_top_min": 165},
        "videoId": "JCXUYuzwNrM",
    },
    {
        "name": "Pull-Up",
        "primaryMuscle": "Back",
        "secondaryMuscles": ["Biceps", "Rear Delts", "Core"],
        "equipmentRequired": "pullup_bar",
        "difficulty": "intermediate",
        "movementPattern": "pull",
        "defaultSets": 3,
        "defaultReps": "6-12",
        "instructions": "Start from dead hang, depress shoulder blades, drive elbows toward hips until chin clears bar.",
        "cues": ["Dead hang start", "Lead with chest", "No kipping"],
        "commonMistakes": ["incomplete_range", "kipping_swing"],
        "jointAngleThresholds": {"elbow_top_max": 80, "elbow_bottom_min": 160},
        "videoId": "eGo4IYlbE5g",
    },
    {
        "name": "Bent-Over Barbell Row",
        "primaryMuscle": "Back",
        "secondaryMuscles": ["Biceps", "Rear Delts", "Core"],
        "equipmentRequired": "barbell",
        "difficulty": "intermediate",
        "movementPattern": "pull",
        "defaultSets": 4,
        "defaultReps": "8-10",
        "instructions": "Hinge torso ~45 degrees, pull bar to lower ribcage squeezing shoulder blades together.",
        "cues": ["Stable torso angle", "Pull to navel/ribs", "Control eccentric"],
        "commonMistakes": ["torso_jerking", "rounded_back"],
        "jointAngleThresholds": {"torso_hinge_min": 100, "torso_hinge_max": 145, "elbow_pull_max": 90},
        "videoId": "T3N-TO4reLQ",
    },
    {
        "name": "Overhead Press",
        "primaryMuscle": "Shoulders",
        "secondaryMuscles": ["Triceps", "Upper Chest", "Core"],
        "equipmentRequired": "barbell",
        "difficulty": "intermediate",
        "movementPattern": "push",
        "defaultSets": 4,
        "defaultReps": "6-10",
        "instructions": "Brace abs and glutes, press bar straight overhead moving head slightly back then through at lockout.",
        "cues": ["Glutes tight", "Vertical bar path", "Do not hyperextend lower back"],
        "commonMistakes": ["lower_back_arch", "incomplete_lockout"],
        "jointAngleThresholds": {"elbow_top_min": 165, "elbow_bottom_max": 90, "torso_lean_min": 160},
        "videoId": "2yjwXTZQDDI",
    },
    {
        "name": "Dumbbell Lateral Raise",
        "primaryMuscle": "Shoulders",
        "secondaryMuscles": ["Upper Traps"],
        "equipmentRequired": "dumbbells",
        "difficulty": "beginner",
        "movementPattern": "isolation",
        "defaultSets": 4,
        "defaultReps": "12-15",
        "instructions": "Raise dumbbells out to sides in scapular plane to shoulder height with soft elbow bend.",
        "cues": ["Lead with elbows", "Stop at shoulder height", "Avoid shrugging"],
        "commonMistakes": ["momentum_swing", "excessive_shrug"],
        "jointAngleThresholds": {"shoulder_abduction_top_min": 75, "shoulder_abduction_top_max": 105},
        "videoId": "qEwKCR5JCog",
    },
    {
        "name": "Dumbbell Bicep Curl",
        "primaryMuscle": "Biceps",
        "secondaryMuscles": ["Forearms"],
        "equipmentRequired": "dumbbells",
        "difficulty": "beginner",
        "movementPattern": "isolation",
        "defaultSets": 3,
        "defaultReps": "10-12",
        "instructions": "Keep upper arms pinned to sides, curl weights smoothly to full contraction, lower under control.",
        "cues": ["Elbows pinned", "Full extension at bottom", "No shoulder swing"],
        "commonMistakes": ["excessive_swing", "partial_rep"],
        "jointAngleThresholds": {"elbow_flex_max": 55, "elbow_extend_min": 155, "shoulder_drift_max": 25},
        "videoId": "ykJmrZ5v0Oo",
    },
    {
        "name": "Walking Lunge",
        "primaryMuscle": "Quads",
        "secondaryMuscles": ["Glutes", "Hamstrings"],
        "equipmentRequired": "bodyweight",
        "difficulty": "beginner",
        "movementPattern": "squat",
        "defaultSets": 3,
        "defaultReps": "10-12",
        "instructions": "Step forward keeping torso upright, lower back knee toward floor with front shin vertical.",
        "cues": ["90/90 knee angles", "Upright torso", "Push through front heel"],
        "commonMistakes": ["forward_lean", "knee_over_toes_excessive"],
        "jointAngleThresholds": {"knee_bottom_max": 100, "knee_top_min": 155, "torso_upright_min": 60},
        "videoId": "QOVaHwm-Q6U",
    },
    {
        "name": "Forearm Plank",
        "primaryMuscle": "Core",
        "secondaryMuscles": ["Shoulders", "Glutes"],
        "equipmentRequired": "bodyweight",
        "difficulty": "beginner",
        "movementPattern": "core",
        "defaultSets": 3,
        "defaultReps": "45-60s",
        "instructions": "Elbows under shoulders, squeeze glutes and quads, hold straight line from ears to ankles.",
        "cues": ["Brace ribs down", "Squeeze glutes", "Neutral neck"],
        "commonMistakes": ["hip_sag", "hips_too_high"],
        "jointAngleThresholds": {"body_alignment_min": 160, "body_alignment_max": 195},
        "videoId": "pvIjChbmCBY",
    },
    {
        "name": "Cable Face Pull",
        "primaryMuscle": "Rear Delts",
        "secondaryMuscles": ["Mid Traps", "Rotator Cuff"],
        "equipmentRequired": "cables",
        "difficulty": "beginner",
        "movementPattern": "pull",
        "defaultSets": 3,
        "defaultReps": "15",
        "instructions": "Pull rope attachment toward forehead while externally rotating shoulders into a double-biceps pose.",
        "cues": ["Thumbs back", "Elbows high", "Pause 1s at peak"],
        "commonMistakes": ["torso_lean_back", "low_elbows"],
        "jointAngleThresholds": {"elbow_pull_max": 95},
        "videoId": "rep-qVOkqgk",
    },
    {
        "name": "Kettlebell Goblet Squat",
        "primaryMuscle": "Quads",
        "secondaryMuscles": ["Glutes", "Core"],
        "equipmentRequired": "kettlebell",
        "difficulty": "beginner",
        "movementPattern": "squat",
        "defaultSets": 3,
        "defaultReps": "12",
        "instructions": "Hold weight tight at chest, elbows inside knees at bottom of squat, stand cleanly.",
        "cues": ["Elbows track inside knees", "Tall chest", "Full depth"],
        "commonMistakes": ["forward_lean", "shallow_depth"],
        "jointAngleThresholds": {"knee_bottom_max": 100, "knee_top_min": 160},
        "videoId": "ultWZbUMPL8",
    },
]


CURATED_FOODS = [
    {"name": "Grilled Chicken Breast (100g)", "calories": 165.0, "protein": 31.0, "carbs": 0.0, "fat": 3.6, "servingSize": "100g"},
    {"name": "Cooked White Rice (1 cup)", "calories": 205.0, "protein": 4.3, "carbs": 44.5, "fat": 0.4, "servingSize": "158g"},
    {"name": "Whole Egg (1 large)", "calories": 72.0, "protein": 6.3, "carbs": 0.4, "fat": 4.8, "servingSize": "50g"},
    {"name": "Rolled Oats (1/2 cup dry)", "calories": 150.0, "protein": 5.0, "carbs": 27.0, "fat": 3.0, "servingSize": "40g"},
    {"name": "Greek Yogurt Nonfat (170g)", "calories": 100.0, "protein": 17.0, "carbs": 6.0, "fat": 0.7, "servingSize": "170g"},
    {"name": "Atlantic Salmon (100g)", "calories": 208.0, "protein": 20.0, "carbs": 0.0, "fat": 13.0, "servingSize": "100g"},
    {"name": "Paneer (100g)", "calories": 265.0, "protein": 18.3, "carbs": 1.2, "fat": 20.8, "servingSize": "100g"},
    {"name": "Whey Protein Isolate (1 scoop)", "calories": 120.0, "protein": 25.0, "carbs": 2.0, "fat": 1.0, "servingSize": "30g"},
    {"name": "Banana (1 medium)", "calories": 105.0, "protein": 1.3, "carbs": 27.0, "fat": 0.4, "servingSize": "118g"},
    {"name": "Broccoli Steamed (100g)", "calories": 35.0, "protein": 2.4, "carbs": 7.2, "fat": 0.4, "servingSize": "100g"},
    {"name": "Cooked Lentils / Dal (1 cup)", "calories": 230.0, "protein": 17.9, "carbs": 39.9, "fat": 0.8, "servingSize": "198g"},
    {"name": "Almonds (28g)", "calories": 164.0, "protein": 6.0, "carbs": 6.1, "fat": 14.2, "servingSize": "28g"},
]


async def ensure_schema_columns(conn) -> None:
    """Safely add new columns to pre-existing tables without breaking SQLite or PostgreSQL."""
    alterations = [
        ("workout_plans", "goal", "VARCHAR"),
        ("workout_plans", "experienceLevel", "VARCHAR"),
        ("workout_plans", "equipmentUsedJson", "VARCHAR DEFAULT '[]'"),
        ("workout_plans", "planJson", "VARCHAR DEFAULT '{}'"),
        ("workout_plans", "approvalStatus", "VARCHAR DEFAULT 'APPROVED'"),
        ("workout_plans", "feedbackScore", "INTEGER"),
        ("workout_plans", "feedbackNotes", "VARCHAR"),
    ]
    for table, col, col_type in alterations:
        try:
            await conn.execute(text(f"ALTER TABLE {table} ADD COLUMN {col} {col_type}"))
        except Exception:
            # Column already exists
            pass


async def seed_initial_data(session: AsyncSession) -> None:
    """Seed exercise_library, exercises, foods, and demo user fitness profile if missing."""
    # Seed ExerciseLibrary
    existing_lib = await session.execute(select(ExerciseLibrary.name))
    existing_names = set(existing_lib.scalars().all())
    for item in CURATED_EXERCISES:
        if item["name"] not in existing_names:
            session.add(ExerciseLibrary(
                name=item["name"],
                primaryMuscle=item["primaryMuscle"],
                secondaryMusclesJson=json.dumps(item["secondaryMuscles"]),
                equipmentRequired=item["equipmentRequired"],
                difficulty=item["difficulty"],
                movementPattern=item["movementPattern"],
                defaultSets=item["defaultSets"],
                defaultReps=item["defaultReps"],
                instructions=item["instructions"],
                cuesJson=json.dumps(item["cues"]),
                commonMistakesJson=json.dumps(item["commonMistakes"]),
                jointAngleThresholdsJson=json.dumps(item["jointAngleThresholds"]),
                videoId=item["videoId"],
            ))

    # Keep legacy exercises table populated too for ExerciseLog foreign keys
    existing_ex = await session.execute(select(Exercise.name))
    existing_ex_names = set(existing_ex.scalars().all())
    for item in CURATED_EXERCISES:
        if item["name"] not in existing_ex_names:
            session.add(Exercise(
                name=item["name"],
                targetMuscle=item["primaryMuscle"],
                secondaryMuscles=", ".join(item["secondaryMuscles"]),
                equipment=item["equipmentRequired"],
                difficulty=item["difficulty"],
                instructions=item["instructions"],
                commonMistakes=", ".join(item["commonMistakes"]),
            ))

    # Seed curated foods
    existing_foods = await session.execute(select(Food.name))
    existing_food_names = set(existing_foods.scalars().all())
    for f in CURATED_FOODS:
        if f["name"] not in existing_food_names:
            session.add(Food(**f))

    # Ensure demo user has a UserFitnessProfile
    demo_fp = await session.execute(select(UserFitnessProfile).where(UserFitnessProfile.userId == "demo-user-001"))
    if not demo_fp.scalars().first():
        # Verify demo user exists first
        from app.models.user import User
        u_res = await session.execute(select(User).where(User.id == "demo-user-001"))
        if u_res.scalars().first():
            session.add(UserFitnessProfile(
                userId="demo-user-001",
                fitnessGoal="HYPERTROPHY",
                experienceLevel="intermediate",
                availableEquipmentJson=json.dumps(["barbell", "dumbbells", "bodyweight", "cables", "pullup_bar"]),
                weeklyTargetDays=4,
                sessionDurationMinutes=50,
                preferredSplit="Upper Lower",
                dietaryPreference="Non-Veg",
            ))

    await session.commit()
