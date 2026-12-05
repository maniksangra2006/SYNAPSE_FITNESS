import asyncio
import json
import os
import sys
import unittest

from fastapi.testclient import TestClient

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from app.main import app


class TestSynapseAgenticPlatform(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.client_cm = TestClient(app)
        cls.client = cls.client_cm.__enter__()

    @classmethod
    def tearDownClass(cls):
        cls.client_cm.__exit__(None, None, None)

    def test_01_health_endpoint(self):
        r = self.client.get("/health")
        self.assertEqual(r.status_code, 200)
        self.assertEqual(r.json()["status"], "ok")

    def test_02_phase1_foundation_profile_library_and_history(self):
        # Update fitness profile
        r = self.client.put(
            "/api/users/fitness-profile",
            json={
                "fitnessGoal": "HYPERTROPHY",
                "experienceLevel": "intermediate",
                "availableEquipment": ["barbell", "dumbbells", "bodyweight", "cables"],
                "weeklyTargetDays": 4,
            },
        )
        self.assertEqual(r.status_code, 200)
        self.assertEqual(r.json()["fitnessGoal"], "HYPERTROPHY")

        # Exercise library seeded
        lib_r = self.client.get("/api/workouts/library?muscle=Quads")
        self.assertEqual(lib_r.status_code, 200)
        self.assertGreaterEqual(len(lib_r.json()), 1)

        # Track completed + skipped workout history with feedback
        hist_r = self.client.post(
            "/api/workouts/history",
            json={
                "workoutName": "Lower Body Hypertrophy",
                "bodyPart": "Legs",
                "status": "COMPLETED",
                "plannedSets": 12,
                "completedSets": 12,
                "completedReps": 100,
                "totalVolume": 5200.0,
                "durationMinutes": 48,
                "userFeedbackScore": 5,
                "userFeedbackNotes": "Strong squat depth",
                "rpe": 8.0,
            },
        )
        self.assertEqual(hist_r.status_code, 201)

        skip_r = self.client.post(
            "/api/workouts/history",
            json={
                "workoutName": "Upper Pull",
                "bodyPart": "Back",
                "status": "SKIPPED",
                "plannedSets": 10,
                "completedSets": 0,
                "completedReps": 0,
                "totalVolume": 0.0,
            },
        )
        self.assertEqual(skip_r.status_code, 201)

        list_r = self.client.get("/api/workouts/history")
        self.assertEqual(list_r.status_code, 200)
        self.assertGreaterEqual(len(list_r.json()), 2)

    def test_03_phase2_workout_planning_agent_and_human_approval(self):
        plan_r = self.client.post("/api/agents/workout-plan", json={"focus": "Chest & Push"})
        self.assertEqual(plan_r.status_code, 200)
        data = plan_r.json()
        self.assertTrue(data["requiresApproval"])
        self.assertEqual(data["approvalStatus"], "PENDING_APPROVAL")
        self.assertTrue(data["plan"]["validation"]["isValid"])
        self.assertGreater(len(data["plan"]["days"]), 0)

        plan_id = data["planId"]
        app_r = self.client.post(
            f"/api/workouts/plans/{plan_id}/approve",
            json={"decision": "APPROVED", "feedbackScore": 5, "feedbackNotes": "Great push day split"},
        )
        self.assertEqual(app_r.status_code, 200)
        self.assertEqual(app_r.json()["approvalStatus"], "APPROVED")
        self.assertTrue(app_r.json()["isActive"])

    def test_04_phase3_progress_analysis_agent_real_db(self):
        r = self.client.get("/api/agents/progress-analysis?days=7")
        self.assertEqual(r.status_code, 200)
        data = r.json()
        self.assertTrue(data["hasRealData"])
        self.assertGreaterEqual(data["weeklyStats"]["completedWorkouts"], 1)
        self.assertIn("consistency", data)
        self.assertIsNotNone(data["snapshotId"])

    def test_05_phase4_vision_form_intelligence(self):
        r = self.client.post(
            "/api/vision/form-session",
            json={
                "exercise": "squat",
                "rep_count": 12,
                "form_issues": ["forward_lean"],
                "quality_score": 82,
                "joint_angles": {"min_knee": 88.5, "min_torso": 46.2},
            },
        )
        self.assertEqual(r.status_code, 200)
        data = r.json()
        self.assertEqual(data["exercise"], "squat")
        self.assertEqual(data["rep_count"], 12)
        self.assertIn("forward_lean", data["form_issues"])
        self.assertGreater(len(data["corrective_cues"]), 0)

        hist_r = self.client.get("/api/vision/form-history?exercise=squat")
        self.assertEqual(hist_r.status_code, 200)
        self.assertGreaterEqual(len(hist_r.json()), 1)

    def test_06_phase5_nutrition_assistant_uncertainty_and_correction(self):
        analyze_r = self.client.post(
            "/api/nutrition/analyze-image",
            json={"imageBase64": "", "hint": "grilled chicken rice bowl"},
        )
        self.assertEqual(analyze_r.status_code, 200)
        est = analyze_r.json()
        self.assertTrue(est["isEstimate"])
        self.assertGreater(est["uncertaintyPct"], 0)
        self.assertIn("calorieRange", est)

        # User adjusts calories/protein before saving
        save_r = self.client.post(
            "/api/nutrition/quick-log",
            json={
                "name": est["name"],
                "mealType": "Lunch",
                "calories": est["calories"] + 80,
                "protein": est["protein"] + 6,
                "carbs": est["carbs"],
                "fat": est["fat"],
                "portionEstimate": est["portionEstimate"],
                "uncertaintyPct": est["uncertaintyPct"],
                "imageAnalyzed": True,
                "originalAiEstimate": est,
            },
        )
        self.assertEqual(save_r.status_code, 201)
        self.assertTrue(save_r.json()["userCorrected"])

        today_r = self.client.get("/api/nutrition/today")
        self.assertEqual(today_r.status_code, 200)
        self.assertGreater(today_r.json()["calories"], 0)

    def test_07_phase6_fitness_rag_and_eval(self):
        q_r = self.client.post(
            "/api/rag/query",
            json={"question": "How much protein per kg should I consume for hypertrophy?"},
        )
        self.assertEqual(q_r.status_code, 200)
        q_data = q_r.json()
        self.assertTrue(q_data["grounded"])
        self.assertGreaterEqual(len(q_data["references"]), 1)

        eval_r = self.client.get("/api/rag/evaluate")
        self.assertEqual(eval_r.status_code, 200)
        self.assertGreaterEqual(eval_r.json()["hitRateAt3"], 0.8)

    def test_08_phase7_orchestrator_traces_and_evaluation(self):
        chat_r = self.client.post(
            "/api/agents/chat",
            json={"message": "What causes knee valgus in squats?", "threadId": "test_thread"},
        )
        self.assertEqual(chat_r.status_code, 200)
        self.assertEqual(chat_r.json()["agentUsed"], "FitnessRAGAgent")
        self.assertIn("traceId", chat_r.json())

        hist_r = self.client.get("/api/agents/conversations?threadId=test_thread")
        self.assertEqual(hist_r.status_code, 200)
        self.assertGreaterEqual(len(hist_r.json()), 2)

        traces_r = self.client.get("/api/observability/traces")
        self.assertEqual(traces_r.status_code, 200)
        self.assertGreaterEqual(len(traces_r.json()), 1)

        plat_eval = self.client.get("/api/observability/evaluate")
        self.assertEqual(plat_eval.status_code, 200)
        self.assertGreaterEqual(plat_eval.json()["agentEvaluation"]["passRate"], 0.75)


if __name__ == "__main__":
    unittest.main()
