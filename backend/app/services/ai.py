import google.generativeai as genai
from app.core.config import settings
import json
import base64

if settings.GEMINI_API_KEY and settings.GEMINI_API_KEY != "dev_dummy_key":
    try:
        genai.configure(api_key=settings.GEMINI_API_KEY)
        model = genai.GenerativeModel('gemini-2.5-flash')
        vision_model = genai.GenerativeModel('gemini-2.5-flash')
    except Exception:
        model = None
        vision_model = None
else:
    model = None
    vision_model = None

# ─── Helper function to strip markdown and load JSON safely ───────────────────
def _clean_and_parse_json(text: str) -> dict:
    cleaned = text.strip()
    if cleaned.startswith("```json"):
        cleaned = cleaned[7:]
    if cleaned.startswith("```"):
        cleaned = cleaned[3:]
    if cleaned.endswith("```"):
        cleaned = cleaned[:-3]
    return json.loads(cleaned.strip())

# ─── Algorithmic Rule-based Fallbacks (Guaranteed Reliable & Tailored) ─────────
def _generate_rule_based_workout(user_data: dict, body_part: str) -> dict:
    bp_lower = body_part.lower().strip()
    goal = (user_data.get("fitnessGoal") or "HYPERTROPHY").upper()
    exp = (user_data.get("experienceLevel") or "intermediate").lower()
    
    if any(k in bp_lower for k in ["chest", "pec"]):
        focus = [body_part, "Triceps", "Front Delts"]
        exercises = [
            ("Barbell Bench Press", "4 sets x 8-10 reps (Compound Power)"),
            ("Incline Dumbbell Press", "3 sets x 10-12 reps (Upper Chest Focus)"),
            ("Cable Chest Flyes", "3 sets x 12-15 reps (Peak Contraction)"),
            ("Weighted Dips / Pushups", "3 sets to failure (Finisher Burnout)")
        ]
    elif any(k in bp_lower for k in ["back", "lat", "pull"]):
        focus = [body_part, "Biceps", "Rear Delts"]
        exercises = [
            ("Conventional Deadlift", "4 sets x 6-8 reps (Posterior Chain Power)"),
            ("Barbell Bent-Over Row", "4 sets x 8-10 reps (Lats & Rhomboids)"),
            ("Wide-Grip Lat Pulldown", "3 sets x 10-12 reps (Upper Back Width)"),
            ("Seated Cable Row", "3 sets x 12-15 reps (Mid-Back Thickness)")
        ]
    elif any(k in bp_lower for k in ["leg", "quad", "hamstring", "glute", "calf"]):
        focus = [body_part, "Glutes", "Hamstrings", "Calves"]
        exercises = [
            ("Barbell Back Squat", "4 sets x 8 reps (Primary Compound Driver)"),
            ("Romanian Deadlift (RDL)", "3 sets x 10 reps (Hamstring Eccentric)"),
            ("Bulgarian Split Squat", "3 sets x 10 reps/leg (Unilateral Strength)"),
            ("Standing Calf Raises", "4 sets x 15 reps (Full Stretch & Lockout)")
        ]
    elif any(k in bp_lower for k in ["shoulder", "delt", "press"]):
        focus = [body_part, "Traps", "Triceps"]
        exercises = [
            ("Overhead Barbell Press (OHP)", "4 sets x 8 reps (Anterior & Medial Delts)"),
            ("Dumbbell Lateral Raise", "4 sets x 12-15 reps (Side Delt Hypertrophy)"),
            ("Face Pulls (Rope Cable)", "3 sets x 15 reps (Rear Delt & Rotator Cuff)"),
            ("Barbell Shrugs", "3 sets x 12 reps (Trapezius Peak Squeeze)")
        ]
    elif any(k in bp_lower for k in ["arm", "bicep", "tricep"]):
        focus = [body_part, "Forearms", "Brachialis"]
        exercises = [
            ("Barbell Bicep Curl", "4 sets x 10 reps (Strict Form, No Swing)"),
            ("Tricep Overhead Rope Extension", "4 sets x 12 reps (Long Head Focus)"),
            ("Hammer Curls", "3 sets x 12 reps (Brachialis & Forearm Thickness)"),
            ("Parallel Bar Dips", "3 sets x 12 reps (Triceps Horseshoe Lockout)")
        ]
    else:
        focus = [body_part, "Core Stability", "Full-Chain Conditioning"]
        exercises = [
            ("Kettlebell Swings / Thrusters", "4 sets x 12 reps (Cardio-Strength Hybrid)"),
            ("Push-ups into Renegade Rows", "3 sets x 10 reps (Upper Kinetic Chain)"),
            ("Goblet Squats", "3 sets x 12 reps (Lower Core Stability)"),
            ("Hanging Knee / Leg Raises", "3 sets x 15 reps (Transverse Abdominis)")
        ]

    content_lines = [
        f"SYNAPSE NEURAL WORKOUT: {body_part.upper()} TARGET PROTOCOL",
        f"Goal: {goal} | Calibrated for: {exp.capitalize()} Athlete\n",
    ]
    for idx, (name, sets_reps) in enumerate(exercises, 1):
        content_lines.append(f"{idx}. {name}: {sets_reps}")
    
    content_lines.append(
        "\nAI COACH PROTOCOL: Rest 90-120s between compound movements and 60s between isolation sets. Focus on a controlled 3-second eccentric phase for maximum hypertrophy."
    )

    return {
        "type": "WORKOUT",
        "content": "\n".join(content_lines),
        "focusAreas": focus,
        "estimatedDuration": "45-50 mins"
    }

def _generate_rule_based_nutrition(user_data: dict, preference: str, calories: float, protein: float, carbs: float, fat: float) -> dict:
    pref = preference.lower()
    is_veg = "veg" in pref and "non" not in pref
    
    b_cals = round(calories * 0.25)
    b_pro = round(protein * 0.25)
    l_cals = round(calories * 0.35)
    l_pro = round(protein * 0.35)
    s_cals = round(calories * 0.15)
    s_pro = round(protein * 0.15)
    d_cals = round(calories * 0.25)
    d_pro = round(protein * 0.25)

    if is_veg:
        meals = (
            f"• BREAKFAST ({b_cals} kcal | {b_pro}g P):\n"
            f"  Oatmeal with soy/almond milk, chia seeds, scoop of plant protein, and fresh blueberries.\n\n"
            f"• LUNCH ({l_cals} kcal | {l_pro}g P):\n"
            f"  Paneer / Tofu stir-fry with quinoa, mixed bell peppers, broccoli, and light olive oil.\n\n"
            f"• PRE/POST-WORKOUT SNACK ({s_cals} kcal | {s_pro}g P):\n"
            f"  Greek yogurt (or soy yogurt) with roasted almonds and a sliced banana.\n\n"
            f"• DINNER ({d_cals} kcal | {d_pro}g P):\n"
            f"  Lentil & Chickpea curry (Dal Makhani or Chana) with brown rice and a fresh spinach salad."
        )
    else:
        meals = (
            f"• BREAKFAST ({b_cals} kcal | {b_pro}g P):\n"
            f"  4 Egg White + 2 Whole Egg scramble with whole grain toast and avocado slices.\n\n"
            f"• LUNCH ({l_cals} kcal | {l_pro}g P):\n"
            f"  Grilled herb chicken breast (200g) with jasmine rice, steamed broccoli, and olive oil.\n\n"
            f"• PRE/POST-WORKOUT SNACK ({s_cals} kcal | {s_pro}g P):\n"
            f"  Whey isolate protein shake with skim milk, peanut butter, and sliced banana.\n\n"
            f"• DINNER ({d_cals} kcal | {d_pro}g P):\n"
            f"  Pan-seared Atlantic salmon or lean beef steak with roasted sweet potato wedges and asparagus."
        )

    return {
        "calories": calories,
        "protein": protein,
        "carbs": carbs,
        "fat": fat,
        "mealSuggestion": meals
    }

# ─── Workout Recommendations ──────────────────────────────────────────────────
async def get_workout_recommendation(user_data: dict, body_part: str) -> dict:
    if model:
        prompt = f"""
        You are an advanced AI fitness coach named Synapse. 
        Analyze the following user data and provide a personalized workout recommendation focusing heavily on the {body_part}.
        User Data: {json.dumps(user_data)}
        
        Return ONLY a valid JSON object with the following structure. DO NOT output any markdown, backticks, or conversational text:
        {{
          "type": "WORKOUT",
          "content": "Your personalized workout plan...",
          "focusAreas": ["{body_part}", "secondary muscle"],
          "estimatedDuration": "45 mins"
        }}
        """
        try:
            response = model.generate_content(prompt)
            return _clean_and_parse_json(response.text)
        except Exception as e:
            print(f"Gemini API error, falling back to rule engine: {e}")
            
    return _generate_rule_based_workout(user_data, body_part)

# ─── Nutrition Recommendations ────────────────────────────────────────────────
async def get_nutrition_recommendation(user_data: dict, preference: str, calories: float, protein: float, carbs: float, fat: float) -> dict:
    if model:
        prompt = f"""
        You are Synapse. Generate a daily macro recommendation for a user with these stats: {json.dumps(user_data)}.
        The user prefers {preference} meals.
        The user is targeting: {calories} kcal, {protein}g protein, {carbs}g carbs, {fat}g fat.
        
        Return ONLY a valid JSON object with the following structure:
        {{
           "calories": {calories},
           "protein": {protein},
           "carbs": {carbs},
           "fat": {fat},
           "mealSuggestion": "Detailed {preference} meal suggestion matching these macros."
        }}
        """
        try:
            response = model.generate_content(prompt)
            return _clean_and_parse_json(response.text)
        except Exception as e:
            print(f"Nutrition Gemini error, falling back to rule engine: {e}")
            
    return _generate_rule_based_nutrition(user_data, preference, calories, protein, carbs, fat)

# ─── Curated, verified YouTube tutorial video IDs for common exercises ────────
EXERCISE_VIDEO_MAP = {
    "bench press": "SCVCLChPQFY",
    "squat": "ultWZbUMPL8",
    "squats": "ultWZbUMPL8",
    "deadlift": "op9kVnSso6Q",
    "pull up": "eGo4IYlbE5g",
    "pull-up": "eGo4IYlbE5g",
    "pullup": "eGo4IYlbE5g",
    "push up": "IODxDxX7oi4",
    "push-up": "IODxDxX7oi4",
    "pushup": "IODxDxX7oi4",
    "shoulder press": "qEwKCR5JCog",
    "overhead press": "2yjwXTZQDDI",
    "bicep curl": "ykJmrZ5v0Oo",
    "biceps curl": "ykJmrZ5v0Oo",
    "tricep dip": "6kALZikXxLc",
    "tricep extension": "nRiJVZDpdL0",
    "lat pulldown": "CAwf7n6Luuc",
    "barbell row": "T3N-TO4reLQ",
    "bent over row": "T3N-TO4reLQ",
    "lunge": "QOVaHwm-Q6U",
    "lunges": "QOVaHwm-Q6U",
    "plank": "pvIjChbmCBY",
    "romanian deadlift": "JCXUYuzwNrM",
    "rdl": "JCXUYuzwNrM",
    "leg press": "IZxyjW7MPJQ",
    "calf raise": "gwLzBJYoWlQ",
    "crunch": "Xyd_fa5zoEU",
    "crunches": "Xyd_fa5zoEU",
    "dumbbell fly": "eozdVDA78K0",
    "chest fly": "eozdVDA78K0",
    "incline bench press": "8iPEnn-ltC8",
    "cable row": "GZbfZ033f74",
    "hip thrust": "xDmFkJxPzeM",
    "leg curl": "1Tq3QdYUuHs",
    "leg extension": "YyvSfVjQeL0",
    "face pull": "rep-qVOkqgk",
    "dips": "yew_Z5mJGfE",
    "mountain climber": "nmwgirgXLYM",
    "burpee": "dZgVxmf6jkA",
    "burpees": "dZgVxmf6jkA",
    "jumping jack": "c4DAnQ6DtF8",
    "jumping jacks": "c4DAnQ6DtF8",
}

async def get_exercise_video(exercise: str) -> dict:
    key = exercise.lower().strip()
    if key in EXERCISE_VIDEO_MAP:
        return {"videoId": EXERCISE_VIDEO_MAP[key], "source": "curated"}

    for map_key, video_id in EXERCISE_VIDEO_MAP.items():
        if map_key in key or key in map_key:
            return {"videoId": video_id, "source": "fuzzy"}

    # Word-level match
    key_words = set(key.split())
    for map_key, video_id in EXERCISE_VIDEO_MAP.items():
        map_words = set(map_key.split())
        if key_words.intersection(map_words):
            return {"videoId": video_id, "source": "keyword_match"}

    if model:
        try:
            exercise_list = list(EXERCISE_VIDEO_MAP.keys())
            prompt = f'From {exercise_list}, which is closest to "{exercise}"? Return ONLY the exact name.'
            response = model.generate_content(prompt)
            matched = response.text.strip().lower().strip('"').strip("'")
            if matched in EXERCISE_VIDEO_MAP:
                return {"videoId": EXERCISE_VIDEO_MAP[matched], "source": "ai_match"}
        except Exception as e:
            print(f"Gemini fallback error: {e}")

    return {"videoId": "ultWZbUMPL8", "source": "default", "note": "Showing general exercise technique"}

# ─── Meal Analysis ────────────────────────────────────────────────────────────
async def analyze_meal_image(image_base64: str) -> dict:
    """Use Gemini Vision to analyze a food photo and return estimated macros."""
    if vision_model:
        prompt = """
        You are a professional nutritionist AI. Analyze this food image carefully.
        Identify all visible food items and estimate the total nutritional content for the entire meal shown.
        
        Return ONLY a valid JSON object with these exact keys. DO NOT output any markdown, backticks, or text:
        {
          "name": "descriptive meal name (e.g. Grilled Chicken with Rice)",
          "calories": 450,
          "protein": 35,
          "carbs": 48,
          "fat": 12
        }
        """
        try:
            image_data = base64.b64decode(image_base64)
            image_part = {"mime_type": "image/jpeg", "data": image_data}
            response = vision_model.generate_content([prompt, image_part])
            return _clean_and_parse_json(response.text)
        except Exception as e:
            print(f"Meal analysis error: {e}")

    # Fallback meal estimation if vision model offline
    return {
        "name": "Healthy Balanced Meal",
        "calories": 520,
        "protein": 38,
        "carbs": 55,
        "fat": 14
    }
