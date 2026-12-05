from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
import json

from app.core.database import get_db
from app.api.deps import get_current_user
from app.models.user import User
from app.services.ai import (
    get_workout_recommendation,
    get_nutrition_recommendation,
    get_exercise_video,
    analyze_meal_image,
)

from pydantic import BaseModel

class WorkoutRequest(BaseModel):
    bodyPart: str

class ExerciseVideoRequest(BaseModel):
    exercise: str

class AnalyzeMealRequest(BaseModel):
    imageBase64: str  # base64 encoded JPEG/PNG

router = APIRouter()

@router.post("/recommend-workout")
async def recommend_workout(
    request: WorkoutRequest,
    current_user: User = Depends(get_current_user),
):
    # Assemble user data for AI
    user_data = {
        "age": current_user.age,
        "gender": current_user.gender,
        "fitnessGoal": current_user.fitnessGoal,
        "experienceLevel": current_user.experienceLevel,
        "activityLevel": current_user.activityLevel,
        "injuries": current_user.injuries,
        "availableEquip": current_user.availableEquip
    }
    
    recommendation = await get_workout_recommendation(user_data, request.bodyPart)
    if "error" in recommendation:
        raise HTTPException(status_code=500, detail=recommendation["error"])
        
    return recommendation

class ChatRequest(BaseModel):
    message: str

@router.post("/chat")
async def ai_chat(
    request: ChatRequest,
    current_user: User = Depends(get_current_user),
):
    from app.core.config import settings
    
    if settings.GEMINI_API_KEY and settings.GEMINI_API_KEY != "dev_dummy_key":
        try:
            import google.generativeai as genai
            genai.configure(api_key=settings.GEMINI_API_KEY)
            model = genai.GenerativeModel('gemini-2.5-flash')
            
            prompt = f"""
            You are Synapse, an elite cybernetic fitness coach. 
            The user is asking: {request.message}
            
            Provide a concise, direct answer in a sci-fi, robotic but encouraging tone.
            Disclaimer: Add a small note that this is not medical advice.
            """
            
            response = model.generate_content(prompt)
            return {"reply": response.text}
        except Exception as e:
            print(f"Chat Gemini error, falling back: {e}")

    # Intelligent cybernetic coaching response
    msg_lower = request.message.lower()
    if "squat" in msg_lower or "leg" in msg_lower:
        advice = "Maintain thoracic extension and drive through your midfoot. Ensure your knees track in line with your second toe and maintain core intra-abdominal pressure."
    elif "bench" in msg_lower or "chest" in msg_lower:
        advice = "Retract and depress your scapulae onto the bench. Maintain a 45-degree elbow tuck to optimize pectoral recruitment while safeguarding your anterior deltoids."
    elif "diet" in msg_lower or "protein" in msg_lower or "food" in msg_lower:
        advice = "Target 1.6 to 2.2 grams of protein per kilogram of body mass daily. Distribute intake evenly across 4 to 5 feeding windows with adequate hydration."
    else:
        advice = f"Query acknowledged: '{request.message}'. Maintain progressive overload across training sessions, calibrate your mechanics via the AI Vision Trainer, and monitor your nutrition matrix."

    return {
        "reply": f"SYNAPSE NEURAL COACH ADVISORY: {advice} (Note: Consult a certified fitness physician before altering workout regimens.)"
    }

class NutritionRequest(BaseModel):
    preference: str
    calories: float
    protein: float
    carbs: float
    fat: float

@router.post("/recommend-nutrition")
async def recommend_nutrition(
    request: NutritionRequest,
    current_user: User = Depends(get_current_user),
):
    user_data = {
        "weight": current_user.weight,
        "fitnessGoal": current_user.fitnessGoal,
    }
    
    recommendation = await get_nutrition_recommendation(
        user_data=user_data,
        preference=request.preference,
        calories=request.calories,
        protein=request.protein,
        carbs=request.carbs,
        fat=request.fat,
    )
    if "error" in recommendation:
        raise HTTPException(status_code=500, detail=recommendation["error"])
        
    return recommendation

@router.post("/exercise-video")
async def exercise_video(
    request: ExerciseVideoRequest,
    current_user: User = Depends(get_current_user),
):
    result = await get_exercise_video(request.exercise)
    if "error" in result:
        raise HTTPException(status_code=500, detail=result["error"])
    return result

@router.post("/analyze-meal")
async def analyze_meal(
    request: AnalyzeMealRequest,
    current_user: User = Depends(get_current_user),
):
    from app.agents.nutrition_agent import analyze_food_image
    result = await analyze_food_image(request.imageBase64)
    if "error" in result:
        raise HTTPException(status_code=500, detail=result["error"])
    return result
