import json
from typing import Dict, Any, List
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select

from app.core.config import settings
from app.models.user import User
from app.models.workout import FormPerformanceLog, ExerciseLibrary
from app.agents.schemas import FormAnalysisPayload, FormCoachingResponse


ISSUE_CUES_DB: Dict[str, Dict[str, Any]] = {
    "forward_lean": {
        "explanation": "Excessive forward torso lean shifts load from the quadriceps to the lumbar spine.",
        "cues": [
            "Keep your chest proud and gaze slightly forward throughout the descent.",
            "Brace your core before initiating the rep and elevate heels slightly if ankle mobility is tight.",
        ],
    },
    "knee_valgus": {
        "explanation": "Inward knee collapse increases medial knee stress during concentric drive.",
        "cues": [
            "Actively screw your feet into the floor and push knees outward over your second toe.",
            "Warm up glute medius with banded lateral walks before heavy sets.",
        ],
    },
    "shallow_depth": {
        "explanation": "Stopping above target joint angle reduces target muscle recruitment and ROM stimulus.",
        "cues": [
            "Control a 2-3 second descent until hip crease reaches knee height.",
            "Reduce load by 10% if needed to achieve full range of motion cleanly.",
        ],
    },
    "elbow_flare": {
        "explanation": "Flaring elbows past 75 degrees places excessive shear stress on the anterior shoulder capsule.",
        "cues": [
            "Tuck elbows roughly 45 degrees relative to your torso.",
            "Retract and depress your shoulder blades firmly before pressing.",
        ],
    },
    "hip_sag": {
        "explanation": "Allowing hips to drop breaks spinal neutrality and overloads the lower back.",
        "cues": [
            "Squeeze your glutes and tuck your tailbone slightly toward your ribs.",
            "Maintain tension through quads and serratus throughout the entire set.",
        ],
    },
    "excessive_swing": {
        "explanation": "Using torso momentum steals mechanical tension from the target muscle.",
        "cues": [
            "Pin upper arms tightly to your ribcage and keep shoulders stationary.",
            "Pause briefly at the bottom to eliminate momentum.",
        ],
    },
    "rounded_back": {
        "explanation": "Lumbar flexion under axial load compromises spinal disc stability.",
        "cues": [
            "Pull slack out of the bar, pack your lats into your back pockets, and flatten your back before lifting.",
            "Drop weight 15% until neutral spine is maintained on every rep.",
        ],
    },
}


async def process_form_session(
    db: AsyncSession,
    user: User,
    payload: FormAnalysisPayload,
) -> FormCoachingResponse:
    # Check ExerciseLibrary thresholds
    lib_res = await db.execute(
        select(ExerciseLibrary).where(ExerciseLibrary.name.ilike(f"%{payload.exercise}%"))
    )
    lib_ex = lib_res.scalars().first()

    explanations: List[str] = []
    cues: List[str] = []
    for issue in payload.form_issues:
        key = issue.lower().strip().replace(" ", "_")
        info = ISSUE_CUES_DB.get(key)
        if info:
            explanations.append(info["explanation"])
            cues.extend(info["cues"])
        else:
            explanations.append(f"Detected form deviation: {issue.replace('_', ' ')}.")
            cues.append(f"Focus on controlled tempo to correct {issue.replace('_', ' ')}.")

    if not payload.form_issues:
        explanation_text = (
            f"Clean execution across {payload.rep_count} reps of {payload.exercise} "
            f"with a quality score of {payload.quality_score:.0f}/100. Mechanics look stable."
        )
        cues = json.loads(lib_ex.cuesJson) if (lib_ex and lib_ex.cuesJson) else [
            "Maintain consistent rep tempo and breathing.",
            "Ready for gradual progressive overload.",
        ]
    else:
        explanation_text = " ".join(explanations)

    # Optional Gemini coaching polish
    if settings.GEMINI_API_KEY and settings.GEMINI_API_KEY != "dev_dummy_key" and payload.form_issues:
        try:
            import google.generativeai as genai
            genai.configure(api_key=settings.GEMINI_API_KEY)
            model = genai.GenerativeModel("gemini-2.5-flash")
            prompt = (
                f"Given this computer vision form telemetry: {payload.model_dump_json()}, "
                f"give a concise 2-sentence biomechanical explanation and return JSON: "
                f'{{"explanation": "...", "cues": ["cue1", "cue2"]}}.'
            )
            res = model.generate_content(prompt)
            raw = res.text.strip().strip("`")
            if raw.startswith("json"):
                raw = raw[4:]
            parsed = json.loads(raw.strip())
            if parsed.get("explanation"):
                explanation_text = parsed["explanation"]
            if isinstance(parsed.get("cues"), list) and parsed["cues"]:
                cues = [str(c) for c in parsed["cues"]][:4]
        except Exception:
            pass

    log = FormPerformanceLog(
        userId=user.id,
        exercise=payload.exercise.lower().strip(),
        repCount=payload.rep_count,
        formIssuesJson=json.dumps(payload.form_issues),
        qualityScore=payload.quality_score,
        jointAnglesJson=json.dumps(payload.joint_angles),
        coachingFeedback=explanation_text,
        correctiveCuesJson=json.dumps(cues[:4]),
    )
    db.add(log)
    await db.commit()
    await db.refresh(log)

    hist_res = await db.execute(
        select(FormPerformanceLog).where(
            FormPerformanceLog.userId == user.id,
            FormPerformanceLog.exercise == payload.exercise.lower().strip(),
        )
    )
    all_scores = [r.qualityScore for r in hist_res.scalars().all()]
    hist_avg = round(sum(all_scores) / len(all_scores), 1) if all_scores else None

    return FormCoachingResponse(
        id=log.id,
        exercise=log.exercise,
        rep_count=log.repCount,
        form_issues=payload.form_issues,
        quality_score=log.qualityScore,
        explanation=explanation_text,
        corrective_cues=cues[:4],
        historical_avg_score=hist_avg,
    )
