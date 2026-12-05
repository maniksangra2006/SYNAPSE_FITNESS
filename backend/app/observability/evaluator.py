import json
import os
from typing import Dict, Any
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.user import User
from app.agents.workout_planner import WorkoutPlanningAgent
from app.agents.orchestrator import FitnessOrchestrator
from app.rag.vector_store import evaluate_rag_pipeline


async def run_platform_evaluation(db: AsyncSession, user: User) -> Dict[str, Any]:
    dataset_path = os.path.join(
        os.path.dirname(os.path.dirname(os.path.dirname(__file__))),
        "tests",
        "eval_dataset.json",
    )
    if os.path.exists(dataset_path):
        with open(dataset_path, "r") as f:
            cases = json.load(f)
    else:
        cases = []

    agent_results = []
    passed = 0
    for case in cases:
        if case["category"] == "workout_planning":
            planner = WorkoutPlanningAgent(db, user)
            res = await planner.run(focus=case["input"])
            ok = bool(res.get("requiresApproval")) and bool(res["plan"]["validation"]["isValid"])
        else:
            orch = FitnessOrchestrator(db, user)
            res = await orch.run(case["input"], thread_id="eval_thread")
            ok = res.get("agentUsed") == case["expectedAgent"]
        if ok:
            passed += 1
        agent_results.append({
            "id": case["id"],
            "passed": ok,
            "expectedAgent": case["expectedAgent"],
        })

    rag_eval = await evaluate_rag_pipeline(db)

    return {
        "agentEvaluation": {
            "total": len(cases),
            "passed": passed,
            "passRate": round(passed / max(1, len(cases)), 3),
            "cases": agent_results,
        },
        "ragEvaluation": rag_eval,
    }
