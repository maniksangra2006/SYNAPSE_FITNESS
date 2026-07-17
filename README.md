# 🧠 Synapse Fitness AI
> **Neural Fitness, Real-time Computer Vision & Smart Nutrition Coaching Platform**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.115.6-009688?logo=fastapi&logoColor=white)](https://fastapi.tiangolo.com)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-15-4169E1?logo=postgresql&logoColor=white)](https://www.postgresql.org)
[![Docker](https://img.shields.io/badge/Docker-Supported-2496ED?logo=docker&logoColor=white)](https://www.docker.com)
[![Generative AI](https://img.shields.io/badge/Gemini%20AI-Pro%20%26%20Vision-4285F4?logo=google&logoColor=white)](https://deepmind.google/technologies/gemini/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](https://opensource.org/licenses/MIT)

**Synapse Fitness AI** is a production-grade, feature-rich fitness and health companion ecosystem. It combines an ultra-modern mobile frontend built with **Flutter (Clean Architecture + Riverpod)** with a scalable, high-performance **Python FastAPI** backend backed by a **PostgreSQL** database. 

The platform harnesses the power of Google's **Gemini AI models** for real-time computer vision form correction, visual food macro estimation, automated meal plans, and personalized workout scheduling.

---

## ⚡ System Architecture

Synapse's architecture decouples raw clientside processing (on-device pose estimation) from heavy AI calculations, authentication validation, and storage.

```mermaid
graph TD
    subgraph "Mobile Frontend (Flutter)"
        A[GoRouter] --> B[Riverpod Providers]
        B --> C[Dio Client with Auth Interceptor]
        D[ML Kit Pose Detection] -->|Local Frame Parsing| E[Form Metrics & TTS Audio Guidance]
        F[Camera & Image Picker] -->|Capture Food Photo| C
    end

    subgraph "API Server (FastAPI)"
        C -->|Secure HTTPS / REST| G[FastAPI Router]
        G -->|Dependency Injection| H[JWT Auth and OTP Middleware]
        G -->|Asynchronous Queries| I[SQLAlchemy ORM]
        G -->|Service Delegation| J[Generative AI Service]
        G -->|Email Notification| K[FastAPI Mail Service]
    end

    subgraph "Persistence and Models"
        I -->|Database Migrations via Alembic| L[(PostgreSQL Database)]
    end

    subgraph "Generative Models"
        J -->|JSON Schemas and Images| M[Gemini Pro / Gemini Vision API]
    end
```

---

## 📱 Core Features & Capabilities

### 1. 📷 Real-Time AI Vision Trainer (Computer Vision)
* **Local Stance Detection**: Tracks 33 skeletal landmarks using ML Kit Pose Detection on-device. No frame-by-frame network overhead.
* **Intelligent Angle Analytics**: Computes real-time angular metrics (e.g. knee-to-hip alignment, back posture, range of motion) to analyze stance accuracy.
* **TTS Voice Coach**: Real-time auditory guidance using Text-To-Speech ([flutter_tts](https://pub.dev/packages/flutter_tts)) to nudge posture adjustments during exercises.
* **Extensive Stance Catalog**: Analyzes squats, lunges, curls, bench presses, shoulder raises, pull-ups, deadlifts, and planks.
* **Modes**: Switch dynamically between *Analyze Form* (rep tracking with active visual feedback) and *Learn Posture* (video tutorials).

### 2. 🥦 Smart Nutrition Matrix (AI Vision Scan & Logging)
* **Gemini Vision AI Analysis**: Capture or upload a photo of your meal. The backend uses the Gemini Vision model to recognize ingredients, calculate proportions, and output nutrition estimations.
* **Structured Macro Tracking**: Estimates Calorie, Protein, Carbohydrate, and Fat values.
* **Visual Macro Compliance Rings**: Progress indicators mapping today's consumed nutrients against computed targets.

### 3. 🔥 Cybernetic Profile Dashboard (Streaks & Gamified Achievements)
* **BMR & TDEE Computations**: Automatically calculates Basal Metabolic Rate and Total Daily Energy Expenditure using Mifflin-St Jeor formulas.
* **Dynamic Streak Tracking**: Tracks consecutive active days based on calorie and protein compliance.
* **Gamified Badges**: Unlocks unique achievement badges (e.g. *Protein Pro*, *Calorie Sharp*, *Clean Eater*, *Week Warrior*) dynamically from database logs.

### 4. 🤖 AI Coach Planner
* **Tailored Workouts**: Generates a muscle-targeted workout split matching injury history, goals, and equipment.
* **Macro-Matched Meal Plans**: Creates complete daily meal blueprints (veg/non-veg) fitting the user's targeted calorie budget.

---

## 📂 Workspace Structure & Code Tour

The project is structured with modern Clean Architecture principles for the frontend, and a modular router-service pattern for the FastAPI backend:

### 📱 Frontend Layout (`lib/`)
* **[lib/main.dart](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/lib/main.dart)**: Entrypoint initializing routing, services, and Riverpod root container.
* **[lib/router/](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/lib/router/)**: Declarative app routing configuration.
  * **[app_router.dart](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/lib/router/app_router.dart)**: Defines routes and Auth guards redirecting unauthenticated users to the login screen.
* **[lib/core/](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/lib/core/)**: Shared utilities, theme templates, and base services.
  * **[dio_client.dart](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/lib/core/network/dio_client.dart)**: HTTP Client configuration using Dio.
  * **[auth_interceptor.dart](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/lib/core/network/auth_interceptor.dart)**: Intercepts outgoing requests to attach Bearer JWT tokens and handles automated token refreshes.
  * **[app_theme.dart](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/lib/core/theme/app_theme.dart)**: Configures the premium visual design system (Glassmorphism dark theme, custom responsive grid layouts, custom transition animations).
* **[lib/features/](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/lib/features/)**: Functional feature domains (Data Repository -> Presentation Provider -> View Screens).
  * **[computer_vision/](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/lib/features/computer_vision/)**: Form estimation, ML Kit models, and the live camera views.
  * **[auth/](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/lib/features/auth/)**: User onboarding, login, register, and SMTP email OTP validation views.
  * **[ai_coach/](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/lib/features/ai_coach/)**: Workout & meal program generation views.
  * **[nutrition/](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/lib/features/nutrition/)**: Image uploads, food scanning, macro tracker, and history lists.
  * **[profile/](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/lib/features/profile/)**: Badges, compliance graphs, streaks, and user settings.
  * **[workout/](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/lib/features/workout/)**: Custom training programs, rep counts, and calendars.

### 🐍 Backend Layout (`backend/`)
* **[backend/app/main.py](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/backend/app/main.py)**: ASGI entrypoint configuring middlewares, CORS policies, health check, and route attachments.
* **[backend/app/core/](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/backend/app/core/)**: Database connections, configurations, and core security modules.
  * **[config.py](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/backend/app/core/config.py)**: Reads environment variables and schema settings.
  * **[database.py](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/backend/app/core/database.py)**: Configures the asynchronous SQLAlchemy engine session.
  * **[security.py](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/backend/app/core/security.py)**: Generates and parses JWT Access/Refresh tokens and handles password hashing.
* **[backend/app/models/](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/backend/app/models/)**: Declarative SQLAlchemy Database models (Users, Workouts, Activities, Nutrition logs).
* **[backend/app/schemas/](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/backend/app/schemas/)**: Pydantic models for incoming request parsing and response serialization.
* **[backend/app/api/](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/backend/app/api/)**: REST route controllers separated by domain tag.
* **[backend/app/services/](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/backend/app/services/)**: External service integrators.
  * **[ai.py](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/backend/app/services/ai.py)**: Integrates Google Generative AI (Gemini Pro/Vision) for coaching plans and nutrition picture parsing.
  * **[email.py](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/backend/app/services/email.py)**: Dispatches SMTP email notifications containing login OTPs.

---

## 🛠️ Local Installation & Setup

### Prerequisites
* Flutter SDK (v3.x or higher)
* Python 3.11+
* PostgreSQL 15+ (or run via Docker-Compose)
* Gemini API Key ([Get one here](https://aistudio.google.com/))
* SMTP Details (Gmail App Password or custom SMTP provider)

---

### Step 1: Clone the Project
```bash
git clone https://github.com/your-username/fit_AI.git
cd fit_AI
```

---

### Step 2: Spin Up Backend (FastAPI)

#### A. Traditional Setup (Virtual Env)
1. **Navigate to backend and create virtual environment**:
   ```bash
   cd backend
   python3 -m venv venv
   source venv/bin/activate
   ```
2. **Install requirements**:
   ```bash
   pip install -r requirements.txt
   ```
3. **Configure Environment variables**: Create a `.env` file inside the `backend/` folder:
   ```env
   PROJECT_NAME="Synapse Fitness AI"
   API_V1_STR="/api/v1"
   
   # PostgreSQL Connection
   DATABASE_URL="postgresql+asyncpg://fitai_user:fitai_password@localhost:5432/fitai_db"
   
   # JWT & Security
   JWT_SECRET="generate_a_random_jwt_secret_hex"
   JWT_REFRESH_SECRET="generate_a_random_refresh_secret_hex"
   ACCESS_TOKEN_EXPIRE_MINUTES=60
   
   # Google Gemini API
   GEMINI_API_KEY="AIzaSyYourGeminiAPIKeyHere"
   
   # SMTP Email Details for OTP
   SMTP_HOST="smtp.gmail.com"
   SMTP_PORT=587
   SMTP_USER="your-email@gmail.com"
   SMTP_PASS="your-gmail-app-password"
   SMTP_FROM="your-email@gmail.com"
   ```
4. **Run DB Migrations**: Run Alembic migrations to initialize database schema:
   ```bash
   alembic upgrade head
   ```
5. **Start server**:
   ```bash
   uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
   ```

#### B. Docker Setup
Use Docker-compose to spin up PostgreSQL and FastAPI simultaneously:
```bash
docker-compose up -d --build
```
> [!NOTE]
> The backend container uses the configurations from your `backend/.env` file. Keep this configured!

---

### Step 3: Run Mobile Client (Flutter)

1. **Verify target simulator or device connection**:
   ```bash
   flutter devices
   ```
2. **Update API Base Url**:
   * For the Android Emulator, update the `baseUrl` in **[dio_client.dart](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/lib/core/network/dio_client.dart)** to point to `http://10.0.2.2:8000/api/v1`.
   * For iOS Simulator or physical devices on the same Wi-Fi, update to `http://YOUR_LOCAL_IP:8000/api/v1`.
3. **Install dependencies**:
   ```bash
   flutter pub get
   ```
4. **Generate Code models**: Generates Freezed and JSON serializable classes:
   ```bash
   flutter pub run build_runner build --delete-conflicting-outputs
   ```
5. **Run the App**:
   ```bash
   flutter run
   ```

---

## 🧪 Testing & Verification

### Backend Tests
Verify database connections, security models, and route responses:
```bash
cd backend
pytest
```

### Frontend Static Analysis & Tests
Maintain code styling guidelines:
```bash
flutter analyze
flutter test
```

---

## ⚡ Cloud Deployment (Railway Ready)

This repository includes a preconfigured **[railway.json](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/railway.json)** specification file.

1. Create a project in your **Railway Console**.
2. Connect this repository clone to your Railway Project.
3. Railway automatically recognizes the docker config file inside the backend directory.
4. Bind a **PostgreSQL Database** addon service inside Railway.
5. Set environment variables on the backend service page (`DATABASE_URL` -> `${{Postgres.DATABASE_URL}}`, `GEMINI_API_KEY`, etc.).
6. The app will build automatically and host your API securely!

---

## 📄 License
This project is licensed under the MIT License. See [LICENSE](LICENSE) for details.
