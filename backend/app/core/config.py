from pydantic_settings import BaseSettings, SettingsConfigDict
from typing import Optional

class Settings(BaseSettings):
    PROJECT_NAME: str = "Synapse FastAPI Backend"
    API_V1_STR: str = "/api"
    
    # Database (defaults to local SQLite if PostgreSQL is not set)
    DATABASE_URL: str = "sqlite+aiosqlite:///./fitai.db"
    
    # JWT
    JWT_SECRET: str = "synapse_dev_secret_key_1234567890abcdef"
    JWT_REFRESH_SECRET: str = "synapse_dev_refresh_secret_1234567890abcdef"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 1440
    REFRESH_TOKEN_EXPIRE_DAYS: int = 30
    
    # Email
    SMTP_USER: str = "dev@synapse.ai"
    SMTP_PASS: str = "devpass"
    BREVO_API_KEY: Optional[str] = None
    
    # Gemini AI
    GEMINI_API_KEY: str = "dev_dummy_key"

    # Optional Vector Store & Observability (Phase 6 & 7)
    QDRANT_URL: Optional[str] = None
    QDRANT_API_KEY: Optional[str] = None
    LANGFUSE_PUBLIC_KEY: Optional[str] = None
    LANGFUSE_SECRET_KEY: Optional[str] = None
    LANGFUSE_HOST: str = "https://cloud.langfuse.com"

    # This pulls from the .env file if available, otherwise uses defaults
    model_config = SettingsConfigDict(env_file=".env", case_sensitive=True, extra="ignore")

settings = Settings()

# Convert synchronous Postgres URL (or Render's postgres://) to asyncpg format
if settings.DATABASE_URL.startswith("postgres://"):
    settings.DATABASE_URL = settings.DATABASE_URL.replace("postgres://", "postgresql+asyncpg://", 1)
elif settings.DATABASE_URL.startswith("postgresql://"):
    settings.DATABASE_URL = settings.DATABASE_URL.replace("postgresql://", "postgresql+asyncpg://", 1)
