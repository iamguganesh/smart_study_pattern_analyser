from sqlalchemy import Column, Integer, String, Float, Boolean, DateTime, ForeignKey, UniqueConstraint
from sqlalchemy.orm import relationship
from datetime import datetime
import uuid
from ..db.database import Base


class User(Base):
    """User model for authentication and data ownership."""
    __tablename__ = "users"
    
    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    email = Column(String(255), unique=True, nullable=False, index=True)
    hashed_password = Column(String(255), nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    
    # Relationships
    study_sessions = relationship("StudySession", back_populates="user", cascade="all, delete-orphan")
    focus_metrics = relationship("FocusMetric", back_populates="user", cascade="all, delete-orphan")
    app_classifications = relationship("AppClassification", back_populates="user", cascade="all, delete-orphan")


class StudySession(Base):
    """Study session model matching Flutter's StudySessionModel."""
    __tablename__ = "study_sessions"
    
    id = Column(Integer, primary_key=True, autoincrement=True)
    user_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    start_time = Column(DateTime, nullable=False, index=True)
    end_time = Column(DateTime, nullable=True)
    duration_minutes = Column(Integer, nullable=True)
    planned_duration_minutes = Column(Integer, nullable=False)
    break_duration_minutes = Column(Integer, nullable=False)
    status = Column(String(20), nullable=False)  # 'active', 'break', 'completed', 'cancelled'
    focus_score = Column(Float, nullable=True)
    distraction_count = Column(Integer, default=0)
    app_switch_count = Column(Integer, default=0)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    
    # Relationships
    user = relationship("User", back_populates="study_sessions")
    app_usage_records = relationship("AppUsageRecord", back_populates="session", cascade="all, delete-orphan")
    distraction_events = relationship("DistractionEvent", back_populates="session", cascade="all, delete-orphan")


class AppUsageRecord(Base):
    """App usage record model matching Flutter's AppUsageModel."""
    __tablename__ = "app_usage_records"
    
    id = Column(Integer, primary_key=True, autoincrement=True)
    session_id = Column(Integer, ForeignKey("study_sessions.id", ondelete="CASCADE"), nullable=False, index=True)
    package_name = Column(String(255), nullable=False)
    app_name = Column(String(255), nullable=True)
    category = Column(String(50), nullable=True)  # 'study', 'distraction', 'neutral', 'break'
    start_time = Column(DateTime, nullable=False)
    end_time = Column(DateTime, nullable=True)
    duration_seconds = Column(Integer, nullable=True)
    is_distraction = Column(Boolean, default=False)
    
    # Relationships
    session = relationship("StudySession", back_populates="app_usage_records")


class FocusMetric(Base):
    """Focus metric model matching Flutter's FocusMetricModel."""
    __tablename__ = "focus_metrics"
    
    id = Column(Integer, primary_key=True, autoincrement=True)
    user_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    date = Column(String(10), nullable=False, index=True)  # Format: YYYY-MM-DD
    total_study_minutes = Column(Integer, default=0)
    total_break_minutes = Column(Integer, default=0)
    focus_index = Column(Float, default=0.0)
    distraction_count = Column(Integer, default=0)
    app_switch_count = Column(Integer, default=0)
    session_count = Column(Integer, default=0)
    anomaly_score = Column(Float, nullable=True)
    lstm_prediction = Column(Float, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    
    # Unique constraint: one metric per user per day
    __table_args__ = (UniqueConstraint('user_id', 'date', name='uq_user_date'),)
    
    # Relationships
    user = relationship("User", back_populates="focus_metrics")


class DistractionEvent(Base):
    """Distraction event model matching Flutter's DistractionEventModel."""
    __tablename__ = "distraction_events"
    
    id = Column(Integer, primary_key=True, autoincrement=True)
    session_id = Column(Integer, ForeignKey("study_sessions.id", ondelete="CASCADE"), nullable=False, index=True)
    app_name = Column(String(255), nullable=False)
    timestamp = Column(DateTime, nullable=False, index=True)
    duration_seconds = Column(Integer, default=0)
    
    # Relationships
    session = relationship("StudySession", back_populates="distraction_events")


class AppClassification(Base):
    """App classification model matching Flutter's AppClassificationModel."""
    __tablename__ = "app_classifications"
    
    id = Column(Integer, primary_key=True, autoincrement=True)
    user_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    package_name = Column(String(255), nullable=False)
    app_name = Column(String(255), nullable=True)
    category = Column(String(50), nullable=False)  # 'study', 'distraction', 'neutral', 'break'
    is_auto_detected = Column(Boolean, default=True)
    last_used = Column(DateTime, nullable=True)
    usage_count = Column(Integer, default=0)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    
    # Unique constraint: one classification per user per package
    __table_args__ = (UniqueConstraint('user_id', 'package_name', name='uq_user_package'),)
    
    # Relationships
    user = relationship("User", back_populates="app_classifications")
