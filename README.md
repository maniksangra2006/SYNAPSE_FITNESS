# 🧠 Synapse Fitness AI

> **Agentic AI Fitness Companion • Real-Time ML Kit Form Intelligence • Grounded RAG Knowledge Base • Nutrition Uncertainty Tracking**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.115.6-009688?logo=fastapi&logoColor=white)](https://fastapi.tiangolo.com)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-15%20%2B%20pgvector-4169E1?logo=postgresql&logoColor=white)](https://www.postgresql.org)
[![Qdrant](https://img.shields.io/badge/Qdrant-Vector%20Store-DC244C)](https://qdrant.tech)
[![Gemini AI](https://img.shields.io/badge/Gemini-2.5%20Flash%20%26%20Vision-4285F4?logo=google&logoColor=white)](https://deepmind.google/technologies/gemini/)
[![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)](https://www.docker.com)

**Synapse Fitness AI** is an agentic fitness platform combining a **Flutter** mobile client (**Riverpod + GoRouter + Google ML Kit**) with a **FastAPI** multi-agent backend backed by **PostgreSQL (`pgvector`) / SQLite fallback**, **Qdrant**, and **Google Gemini 2.5 Flash**.

The system orchestrates multi-step coaching workflows via a LangGraph-pattern `StateGraph` engine: retrieving persistent fitness profiles and workout history, validating equipment/injury safety, requiring human-in-the-loop approval before saving plans, tracking real-DB progress plateaus, coaching biomechanical exercise form from on-device ML Kit joint angles, estimating meal macros with explicit portion uncertainty, and answering training/nutrition questions with cited sports-science references.

---

## ⚡ System Architecture

```mermaid
flowchart TD
    subgraph Mobile["Mobile Client (Flutter + Riverpod)"]
        UI[Cybernetic Dark UI & GoRouter] --> DIO[Dio Client + Auth & 404 Fallback Interceptor]
        CAM[ML Kit Pose Detection] --> FORM[FormAnalyzerService & Rep Counter]
        FORM -->|"Structured CV JSON (reps, issues, score, angles)"| DIO
        MEAL_CAM[Camera / Gallery] --> DIO
    end

    subgraph Orchestrator["FastAPI Agentic Backend"]
        API[Dual-Mounted REST Routers /api & /] --> ORCH[FitnessOrchestrator StateGraph]
        ORCH --> PLANNER[WorkoutPlanningAgent]
        ORCH --> PROGRESS[ProgressAnalysisAgent]
        ORCH --> NUTR[NutritionAssistantAgent]
        ORCH --> RAG[Fitness RAG Pipeline]
        API --> VISION[VisionFormCoach]
        ORCH --> TRACE[TraceContext / Langfuse Observability]
    end

    subgraph Data["Persistence & Vector Search"]
        PG[(PostgreSQL / SQLite Fallback)]
        QD[(Qdrant Vector Store)]
    end

    DIO --> API
    PLANNER --> PG
    PROGRESS --> PG
    NUTR --> PG
    VISION --> PG
    RAG --> PG
    RAG --> QD
    TRACE --> PG
```

---

## 🚀 7-Phase Implementation Roadmap

### Phase 1 — Structured AI Data Foundation
* **Database Models**:
  * `user_fitness_profiles` ([`backend/app/models/user.py`](backend/app/models/user.py)): goals, experience level, available equipment, injuries, preferred split, coaching tone, and preferences JSON.
  * `exercise_library` ([`backend/app/models/workout.py`](backend/app/models/workout.py)): seeded exercise catalog ([`backend/app/services/seed.py`](backend/app/services/seed.py)) with primary/secondary muscles, equipment requirements, cues, common mistakes, and joint-angle thresholds.
  * `workout_plans` & `workout_history` ([`backend/app/models/workout.py`](backend/app/models/workout.py)): tracks `COMPLETED`, `SKIPPED`, and `MODIFIED` sessions, sets, reps, volume, RPE, and user feedback scores.
  * `user_progress` & `nutrition_logs` ([`backend/app/models/workout.py`](backend/app/models/workout.py), [`backend/app/models/nutrition.py`](backend/app/models/nutrition.py)).
* **APIs**: [`backend/app/api/foundation.py`](backend/app/api/foundation.py) (`GET/PUT /users/fitness-profile`, `GET /workouts/library`, `POST/GET /workouts/history`, `GET /workouts/plans`, `POST /workouts/plans/{id}/feedback`, `POST /workouts/plans/{id}/approve`).

### Phase 2 — Workout Planning Agent
* **Implementation**: [`backend/app/agents/workout_planner.py`](backend/app/agents/workout_planner.py), [`backend/app/agents/graph.py`](backend/app/agents/graph.py), [`backend/app/agents/schemas.py`](backend/app/agents/schemas.py).
* **Capabilities**:
  * `StateGraph` pipeline: `fitness_coordinator` &rarr; `retrieve_user_profile` &rarr; `analyze_workout_history` &rarr; `generate_workout_plan` &rarr; `validate_plan` &rarr; `prepare_approval`.
  * Supports **Gemini Function Calling** tool execution + Pydantic structured validation (`StructuredWorkoutPlan`, `PlanValidationReport`) with deterministic fallback when `GEMINI_API_KEY` is not set.
  * **Tools** ([`backend/app/agents/tools.py`](backend/app/agents/tools.py)): `get_user_profile()`, `get_workout_history()`, `get_available_equipment()`, `get_exercise_library()`, `calculate_workout_volume()`, `save_workout_plan()`.
  * **Human-in-the-Loop Approval**: Drafts persist as `PENDING_APPROVAL` and are activated only after explicit user approval in the UI (`APPROVE & SAVE` / `REJECT`).

### Phase 3 — Progress Analysis Agent
* **Implementation**: [`backend/app/agents/progress_coach.py`](backend/app/agents/progress_coach.py).
* **Capabilities**:
  * Grounded strictly in database telemetry (`workout_history`, `daily_activities`, `form_performance_logs`) — returns `hasRealData: false` when empty rather than fabricating stats.
  * **Tools**: `get_weekly_workout_stats()`, `compare_workout_performance()`, `calculate_consistency()`, and evidence-backed summary synthesis persisted to `user_progress`.
  * Detects training plateaus (<2% volume variance across recent sessions) and computes 28-day adherence %.

### Phase 4 — Upgraded Exercise Form Intelligence
* **On-Device ML Kit**: [`lib/features/computer_vision/domain/services/form_analyzer_service.dart`](lib/features/computer_vision/domain/services/form_analyzer_service.dart) evaluates 30+ exercises with joint-angle tracking and emits structured CV telemetry:
  ```json
  {
    "exercise": "squat",
    "rep_count": 12,
    "form_issues": ["forward_lean"],
    "quality_score": 82,
    "joint_angles": {"min_knee_angle": 88.5, "min_torso_angle": 46.2}
  }
  ```
* **AI Coaching & Telemetry Persistence**: [`backend/app/agents/vision_coach.py`](backend/app/agents/vision_coach.py) and [`backend/app/api/vision.py`](backend/app/api/vision.py) store `FormPerformanceLog` records (`POST /vision/form-session`, `GET /vision/form-history`) and generate biomechanical explanations, corrective cues, and historical averages displayed in [`ai_vision_trainer_screen.dart`](lib/features/computer_vision/presentation/screens/ai_vision_trainer_screen.dart).

### Phase 5 — Nutrition Assistant
* **Implementation**: [`backend/app/agents/nutrition_agent.py`](backend/app/agents/nutrition_agent.py), [`backend/app/api/nutrition.py`](backend/app/api/nutrition.py), [`add_meal_screen.dart`](lib/features/nutrition/presentation/screens/add_meal_screen.dart).
* **Tools**: `analyze_food_image()`, `get_nutrition_information()`, `save_meal_log()`, `get_daily_nutrition_summary()`.
* **Uncertainty & User Calibration**: Photo estimates explicitly report portion range (`~380g ± 70g`), calorie range, uncertainty %, and editable fields. Logs record `userCorrected` and `originalAiEstimateJson` in `nutrition_logs`.

### Phase 6 — Fitness RAG Knowledge Base
* **Implementation**: [`backend/app/rag/corpus.py`](backend/app/rag/corpus.py), [`backend/app/rag/chunker.py`](backend/app/rag/chunker.py), [`backend/app/rag/vector_store.py`](backend/app/rag/vector_store.py), [`backend/app/api/rag.py`](backend/app/api/rag.py).
* **Pipeline**: Overlapping word chunking, 128-dim semantic embeddings (with optional Gemini `text-embedding-004`), cosine-similarity retrieval (Qdrant REST integration when `QDRANT_URL` is configured + SQLite/PostgreSQL storage in `fitness_knowledge_chunks`), grounded answer synthesis with citations, and automated RAG evaluation (`GET /rag/evaluate` reporting `hitRateAt3`, `mrr`, `avgGroundedness`).

### Phase 7 — Orchestration, Tracing, Evaluation & Deployment
* **Unified Orchestrator**: [`backend/app/agents/orchestrator.py`](backend/app/agents/orchestrator.py) classifies user intent across Workout Planning, Progress Analysis, Nutrition, and RAG while loading user preferences and persisting multi-turn threads in `conversation_messages`.
* **Observability & Tracing**: [`backend/app/observability/tracing.py`](backend/app/observability/tracing.py) captures spans and latencies into `agent_traces` (`GET /observability/traces`, `GET /observability/metrics`) with optional Langfuse Cloud ingestion (`LANGFUSE_PUBLIC_KEY` / `LANGFUSE_SECRET_KEY`).
* **Evaluation Dataset**: [`backend/tests/eval_dataset.json`](backend/tests/eval_dataset.json) & [`backend/app/observability/evaluator.py`](backend/app/observability/evaluator.py) (`GET /observability/evaluate`).

---

## 📂 Repository Structure

```text
SYNAPSE_FITNESS-main/
├── Dockerfile                        # Root container image (port $PORT)
├── render.yaml                       # Render deployment blueprint
├── railway.json                      # Railway deployment spec
├── docker-compose.yml                # pgvector Postgres + Qdrant + FastAPI AI backend
├── pubspec.yaml                      # Flutter packages (Riverpod, GoRouter, Dio, ML Kit, TTS)
├── lib/
│   ├── main.dart                     # App entrypoint
│   ├── router/app_router.dart        # GoRouter navigation & routes
│   ├── core/
│   │   ├── network/
│   │   │   ├── dio_client.dart       # Render cloud client + emulator/legacy 404 fallback
│   │   │   └── auth_interceptor.dart # Bearer JWT attachment & refresh flow
│   │   └── theme/
│   │       ├── app_theme.dart        # Cybernetic dark theme (#0F1210, #1A1D1A, #39FF14)
│   │       └── neu_widgets.dart      # Shared UI primitives matching cybernetic theme
│   └── features/
│       ├── ai_coach/                 # 4-tab Agentic AI Hub (Chat, Planner, Progress, RAG)
│       ├── auth/                     # Splash, Login/Register, OTP & demo login support
│       ├── computer_vision/          # ML Kit pose skeleton, form analyzer, tutorials
│       ├── nutrition/                # Meal photo scan with uncertainty, manual log, macro dashboard
│       ├── profile/                  # BMR/TDEE stats, goals, streaks, badges, fitness profile
│       └── workout/                  # Dashboard, activity metrics, workout logging, history
└── backend/
    ├── Dockerfile                    # Backend container image
    ├── requirements.txt              # FastAPI, SQLAlchemy, asyncpg, aiosqlite, Gemini SDK, httpx
    ├── alembic/                      # Database migration config
    ├── tests/
    │   ├── test_api.py               # End-to-end tests covering Phases 1–7
    │   └── eval_dataset.json         # Agent & RAG evaluation cases
    └── app/
        ├── main.py                   # FastAPI lifespan, auto-seeding, dual router mounting
        ├── core/                     # Config settings, async SQLAlchemy engine, JWT/bcrypt
        ├── models/                   # User, UserFitnessProfile, Workout*, Nutrition*, Agent*
        ├── schemas/                  # Auth, User, Workout, Nutrition, Activity schemas
        ├── api/                      # auth, users, workouts, nutrition, activity, ai, analytics,
        │                             # foundation, vision, rag, agents
        ├── agents/                   # graph, schemas, tools, orchestrator, workout_planner,
        │                             # progress_coach, vision_coach, nutrition_agent
        ├── rag/                      # corpus, chunker, vector_store
        ├── observability/            # tracing (Langfuse-compatible), evaluator
        └── services/                 # seed, email (Brevo/SMTP), legacy AI helpers
```

---

## 🛠️ Local Setup & Running

### 1. Backend (FastAPI + SQLite / PostgreSQL)

#### Option A: Python Virtual Environment (Quickest)
```bash
cd backend
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```
* By default, `backend/app/core/config.py` falls back cleanly to SQLite (`sqlite+aiosqlite:///./fitai.db`) if PostgreSQL is unreachable, and seeds curated exercises, foods, the fitness RAG index, and a verified demo user (`demo@synapse.ai` / `password123`).

#### Option B: Docker Compose (`pgvector` + `Qdrant` + `Backend`)
```bash
docker-compose up -d --build
```
Starts PostgreSQL 15 (`pgvector/pgvector:pg15` on `5432`), Qdrant (`6333`), and the FastAPI backend (`8000`).

#### Optional Environment Variables (`backend/.env`)
```env
DATABASE_URL="sqlite+aiosqlite:///./fitai.db"
GEMINI_API_KEY="your_gemini_api_key"       # Enables live Gemini 2.5 Flash function calling & vision
QDRANT_URL="http://localhost:6333"         # Optional Qdrant vector backend
LANGFUSE_PUBLIC_KEY=""                     # Optional Langfuse tracing
LANGFUSE_SECRET_KEY=""
LANGFUSE_HOST="https://cloud.langfuse.com"
BREVO_API_KEY=""                           # Optional transactional OTP email
```

---

### 2. Mobile App (Flutter)

```bash
flutter pub get
flutter run
```

#### Networking & Backend URL
* Configured in [`lib/core/network/dio_client.dart`](lib/core/network/dio_client.dart) to target `https://synapse-fitness.onrender.com`.
* When Render has not yet deployed newly added routes (`404`), `_PhaseRouteFallbackInterceptor` automatically falls back to `http://10.0.2.2:8000` on Android emulators or adapts legacy Render endpoints.

#### Building Android Release APKs
```bash
# Universal APK (~116 MB):
flutter build apk --release

# Smaller per-ABI APKs (use app-arm64-v8a-release.apk for modern phones):
flutter build apk --split-per-abi

# Install onto connected Android phone/emulator:
adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

---

## 🧪 Testing & Verification

### Backend End-to-End Tests (Phases 1–7)
```bash
cd backend
./venv/bin/python -m unittest tests/test_api.py -v
```
Covers health check, fitness profiles & exercise library, workout history tracking, workout planning agent + human approval, DB-grounded progress analysis, structured vision form coaching, meal uncertainty + user correction logging, RAG retrieval + evaluation, and unified orchestrator + tracing.

### Frontend Static Analysis
```bash
flutter analyze --no-pub
```

---

## ☁️ Cloud Deployment (Render)
1. Repository includes both root [`Dockerfile`](Dockerfile), [`backend/Dockerfile`](backend/Dockerfile), and [`render.yaml`](render.yaml).
2. Connect the repository to a Web Service on **Render**, set optional `GEMINI_API_KEY` and `DATABASE_URL` environment variables, and deploy from `main`.
3. Startup runs non-blocking schema checks (`create_all` + `ensure_schema_columns`) and automatically falls back to SQLite if an external database times out after 5 seconds.
