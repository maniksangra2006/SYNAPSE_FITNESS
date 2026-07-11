from datetime import datetime, timezone
from sqlalchemy import Column, String, Float, Integer, DateTime, ForeignKey, UniqueConstraint, Date
from sqlalchemy.orm import relationship
from app.core.database import Base
from app.models.user import generate_uuid

class DailyActivity(Base):
    __tablename__ = "daily_activities"
    
    id = Column(String, primary_key=True, default=generate_uuid)
    userId = Column(String, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    date = Column(Date, nullable=False)
    
    steps = Column(Integer, default=0)
    distance = Column(Float, default=0.0) # In kilometers or miles
    activeCalories = Column(Float, default=0.0)
    waterIntake = Column(Float, default=0.0) # In liters or glasses
    
    consumedCalories = Column(Float, default=0.0)
    consumedProtein = Column(Float, default=0.0)
    consumedCarbs = Column(Float, default=0.0)
    consumedFat = Column(Float, default=0.0)
    
    createdAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updatedAt = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))
    
    __table_args__ = (UniqueConstraint('userId', 'date', name='uix_user_date_activity'),)
    
    user = relationship("User", backref="dailyActivities")
