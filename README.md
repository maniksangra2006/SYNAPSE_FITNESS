# 🧠 Synapse Fitness AI
> **Neural Fitness, Real-time Computer Vision & Smart Nutrition Coaching Platform**

Synapse is a production-ready, feature-rich fitness companion application built with a modern mobile frontend in **Flutter** and a scalable **Python FastAPI** backend powered by a **PostgreSQL** database. The platform leverages state-of-the-art **Gemini AI** models for computer vision form correction, automated meal macro estimation, and hyper-personalized fitness coaching.

---

## 📱 Core Features

### 1. 📷 Real-Time AI Vision Trainer (Computer Vision)
* **Real-time Pose Detection**: Inspects 33 skeletal joint landmarks on-device utilizing ML Kit.
* **Form Feedback & Voice Guidance**: Computes real-time angular metrics to coach users. Guides users on correct stance (e.g., knee travel relative to ankles, back alignment, range of motion).
* **Wide Exercise Matrix**: Detects flat/incline/decline bench press, curls, shrugs, lateral raises, squats, lunges, deadlifts, lat pulldowns, pull-ups, planks, and more.
* **Trainer Modes**: Choose between *Analyze Form* (interactive on-camera rep tracking) or *Learn Posture* (search-based curated video guides).

### 2. 🥦 Smart Nutrition Matrix (Dual-Entry & AI Vision)
* **Gemini Vision AI Scan**: Snap or upload a photo of your meal. The backend uses Gemini Pro Vision to identify dishes and estimate Calories, Protein, Carbs, and Fats instantly.
* **Manual Input**: Quick log macro values directly if nutritional facts are already known.
* **Compliance Progress**: Compares daily macro totals against targets using clean progress indicators.

### 3. 🔥 Cybernetic Profile Dashboard (Streaks & Achievements)
* **Mifflin-St Jeor Calibrations**: Automatically calculates BMR and TDEE (Total Daily Energy Expenditure) server-side based on weight, height, age, and activity level.
* **Macro Compliance Rings**: Displays live rings matching today's macro goals.
* **Active Streak Tracking**: Tracks consecutive active days where you meet calorie and protein targets.
* **Gamified Badges**: Unlocks achievement badges dynamically (e.g., *Protein Pro*, *Calorie Sharp*, *Clean Eater*, *Week Warrior*) based on database logs.

### 4. 🤖 AI Coach Planner
* **Tailored Workouts**: Generates a muscle-targeted workout plan matching user metrics, injuries, and available equipment.
* **Macro-Matched Meal Plans**: Creates daily vegetarian or non-vegetarian nutrition plans matching target calories.

---

## 🛠️ Technical Architecture & Stack

### Frontend (Mobile App)
* **Framework**: Flutter (Dart)
* **State Management**: Riverpod (StateNotifier)
* **Routing**: GoRouter (Declarative routing with auth status redirect guards)
* **Device APIs**: Camera API, accelerometer sensors (for rep backup), pedometer, and secure local storage.
* **Aesthetics**: Glassmorphism dark theme, custom responsive grid layouts, custom transition animations.

### Backend (API Server)
* **Framework**: FastAPI (Python 3.11)
* **ORM**: SQLAlchemy (Asynchronous database queries)
* **Database**: PostgreSQL (Containerized or managed)
* **Migrations**: Alembic
* **Authentication**: JWT Access & Refresh tokens with SMTP email OTP verification.
* **AI Engine**: Google Generative AI (Gemini Pro & Gemini Vision APIs).

---

## 🚀 Running the Project Locally

### 1. Backend Setup (FastAPI)
1. Navigate to the `backend/` directory:
   ```bash
   cd backend
   ```
2. Create a virtual environment and activate it:
   ```bash
   python3 -m venv venv
   source venv/bin/activate
   ```
3. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```
4. Create a `.env` file in the `backend/` directory based on the following keys:
   ```env
   DATABASE_URL="postgresql+asyncpg://user:pass@localhost:5432/synapse_db"
   JWT_SECRET="your_jwt_secret"
   JWT_REFRESH_SECRET="your_refresh_secret"
   GEMINI_API_KEY="your_gemini_api_key"
   SMTP_USER="your_email@gmail.com"
   SMTP_PASS="your_gmail_app_password"
   ```
5. Run Alembic migrations to build the tables:
   ```bash
   alembic upgrade head
   ```
6. Run the FastAPI development server:
   ```bash
   uvicorn app.main:app --reload
   ```

### 2. Frontend Setup (Flutter)
1. Verify target simulator/emulator is running.
2. Update the `baseUrl` in [dio_client.dart](file:///Users/maniksangra/AndroidStudioProjects/fit_AI/lib/core/network/dio_client.dart) to match your local server IP (e.g. `http://10.0.2.2:8000/api` for Android Emulator).
3. Fetch dependencies and run:
   ```bash
   flutter pub get
   flutter run
   ```

---

## 📦 Docker Containerization
You can spin up the FastAPI backend and a PostgreSQL database in local containers with one command:
```bash
docker-compose up -d --build
```

---

## ⚡ Deployment (Railway)
This project is configured with zero-config deployment support via **Railway**:
1. Push your repository clone to GitHub.
2. Link your repository inside your **Railway** dashboard.
3. Railway automatically detects `railway.json` and builds the docker image using the `backend/Dockerfile` with correct build context.
4. Bind a PostgreSQL service to the backend, set `DATABASE_URL` to `${{Postgres.DATABASE_URL}}`, specify your environmental keys, and you are live!
