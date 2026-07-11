import google.generativeai as genai
from app.core.config import settings
import json
import base64

genai.configure(api_key=settings.GEMINI_API_KEY)
model = genai.GenerativeModel('gemini-2.5-flash')
vision_model = genai.GenerativeModel('gemini-2.5-flash')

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

# ─── Workout Recommendations ──────────────────────────────────────────────────
async def get_workout_recommendation(user_data: dict, body_part: str) -> dict:
    prompt = f"""
    You are an advanced AI fitness coach named Synapse. 
    Analyze the following user data and provide a personalized workout recommendation focusing heavily on the {body_part}.
    User Data: {json.dumps(user_data)}
    
    Return ONLY a valid JSON object with the following structure. DO NOT output any markdown, backticks, or conversational text. Output purely the JSON object:
    {{
      "type": "WORKOUT",
      "content": "Your personalized workout plan...",
      "focusAreas": ["{body_part}", "secondary muscle"],
      "estimatedDuration": "45 mins"
    }}
    """
    
    response = model.generate_content(prompt)
    try:
        return _clean_and_parse_json(response.text)
    except Exception as e:
        print(f"Error parsing Gemini response: {e}\nResponse text was: {response.text}")
        return {"error": "Failed to generate recommendation"}

# ─── Nutrition Recommendations ────────────────────────────────────────────────
async def get_nutrition_recommendation(user_data: dict, preference: str, calories: float, protein: float, carbs: float, fat: float) -> dict:
    prompt = f"""
    You are Synapse. Generate a daily macro recommendation for a user with these stats: {json.dumps(user_data)}.
    The user prefers {preference} meals.
    The user is targeting: {calories} kcal, {protein}g protein, {carbs}g carbs, {fat}g fat.
    
    Return ONLY a valid JSON object with the following structure. DO NOT output any markdown or conversational text.
    {{
       "calories": {calories},
       "protein": {protein},
       "carbs": {carbs},
       "fat": {fat},
       "mealSuggestion": "Detailed {preference} meal suggestion matching these macros."
    }}
    """
    response = model.generate_content(prompt)
    try:
        return _clean_and_parse_json(response.text)
    except Exception as e:
        print(f"Nutrition generation error: {e}\nResponse text: {response.text}")
        return {"error": "Failed to generate nutrition"}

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

    exercise_list = list(EXERCISE_VIDEO_MAP.keys())
    prompt = f"""
    A user wants a tutorial for: "{exercise}".
    From this list of exercises: {exercise_list}
    Pick the CLOSEST matching exercise name. Return ONLY its exact name as a plain string, nothing else.
    """
    try:
        response = model.generate_content(prompt)
        matched = response.text.strip().lower().strip('"').strip("'")
        if matched in EXERCISE_VIDEO_MAP:
            return {"videoId": EXERCISE_VIDEO_MAP[matched], "source": "ai_match"}
    except Exception as e:
        print(f"Gemini fallback error: {e}")

    return {"videoId": "SCVCLChPQFY", "source": "default", "note": "No exact match found, showing a general tutorial"}

# ─── Meal Analysis ────────────────────────────────────────────────────────────
async def analyze_meal_image(image_base64: str) -> dict:
    """Use Gemini Vision to analyze a food photo and return estimated macros."""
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
    
    All numeric values should be in grams (except calories which is kcal).
    Be as accurate as possible based on typical serving sizes.
    """
    try:
        image_data = base64.b64decode(image_base64)
        image_part = {"mime_type": "image/jpeg", "data": image_data}
        response = vision_model.generate_content([prompt, image_part])
        return _clean_and_parse_json(response.text)
    except Exception as e:
        print(f"Meal analysis error: {e}")
        return {"error": f"Failed to analyze meal: {str(e)}"}
