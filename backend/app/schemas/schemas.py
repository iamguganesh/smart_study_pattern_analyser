from pydantic import BaseModel, EmailStr, Field
from typing import Optional, List
from datetime import datetime


# ============= User Schemas =============

class UserCreate(BaseModel):
    """Schema for user registration."""
    email: EmailStr
    password: str = Field(..., min_length=8)


class UserResponse(BaseModel):
    """Schema for user response."""
    id: str
    email: str
    created_at: datetime
    
    class Config:
        from_attributes = True


class Token(BaseModel):
    """Schema for authentication tokens."""
    access_token: str
    refresh_token: str
    token_type: str = "bearer"


class TokenRefresh(BaseModel):
    """Schema for token refresh request."""
    refresh_token: str


# ============= Study Session Schemas =============

class StudySessionCreate(BaseModel):
    """Schema for creating a study session."""
    start_time: datetime
    planned_duration_minutes: int = Field(..., gt=0)
    break_duration_minutes: int = Field(..., ge=0)
    status: str = Field(default="active", pattern="^(active|break|completed|cancelled)$")


class StudySessionUpdate(BaseModel):
    """Schema for updating a study session."""
    end_time: Optional[datetime] = None
    duration_minutes: Optional[int] = None
    status: Optional[str] = Field(None, pattern="^(active|break|completed|cancelled)$")
    focus_score: Optional[float] = Field(None, ge=0, le=100)
    distraction_count: Optional[int] = Field(None, ge=0)
    app_switch_count: Optional[int] = Field(None, ge=0)


class StudySessionResponse(BaseModel):
    """Schema for study session response."""
    id: int
    user_id: str
    start_time: datetime
    end_time: Optional[datetime]
    duration_minutes: Optional[int]
    planned_duration_minutes: int
    break_duration_minutes: int
    status: str
    focus_score: Optional[float]
    distraction_count: int
    app_switch_count: int
    created_at: datetime
    
    class Config:
        from_attributes = True


# ============= App Usage Schemas =============

class AppUsageCreate(BaseModel):
    """Schema for creating an app usage record."""
    session_id: int
    package_name: str
    app_name: Optional[str] = None
    category: Optional[str] = Field(None, pattern="^(study|distraction|neutral|break)$")
    start_time: datetime
    end_time: Optional[datetime] = None
    duration_seconds: Optional[int] = Field(None, ge=0)
    is_distraction: bool = False


class AppUsageResponse(BaseModel):
    """Schema for app usage response."""
    id: int
    session_id: int
    package_name: str
    app_name: Optional[str]
    category: Optional[str]
    start_time: datetime
    end_time: Optional[datetime]
    duration_seconds: Optional[int]
    is_distraction: bool
    
    class Config:
        from_attributes = True


# ============= Focus Metric Schemas =============

class FocusMetricCreate(BaseModel):
    """Schema for creating/updating a focus metric."""
    date: str = Field(..., pattern=r"^\d{4}-\d{2}-\d{2}$")
    total_study_minutes: int = Field(default=0, ge=0)
    total_break_minutes: int = Field(default=0, ge=0)
    focus_index: float = Field(default=0.0, ge=0, le=100)
    distraction_count: int = Field(default=0, ge=0)
    app_switch_count: int = Field(default=0, ge=0)
    session_count: int = Field(default=0, ge=0)
    anomaly_score: Optional[float] = None
    lstm_prediction: Optional[float] = None


class FocusMetricResponse(BaseModel):
    """Schema for focus metric response."""
    id: int
    user_id: str
    date: str
    total_study_minutes: int
    total_break_minutes: int
    focus_index: float
    distraction_count: int
    app_switch_count: int
    session_count: int
    anomaly_score: Optional[float]
    lstm_prediction: Optional[float]
    created_at: datetime
    
    class Config:
        from_attributes = True


# ============= Distraction Event Schemas =============

class DistractionEventCreate(BaseModel):
    """Schema for creating a distraction event."""
    session_id: int
    app_name: str
    timestamp: datetime
    duration_seconds: int = Field(default=0, ge=0)


class DistractionEventResponse(BaseModel):
    """Schema for distraction event response."""
    id: int
    session_id: int
    app_name: str
    timestamp: datetime
    duration_seconds: int
    
    class Config:
        from_attributes = True


# ============= App Classification Schemas =============

class AppClassificationCreate(BaseModel):
    """Schema for creating an app classification."""
    package_name: str
    app_name: Optional[str] = None
    category: str = Field(..., pattern="^(study|distraction|neutral|break)$")
    is_auto_detected: bool = True


class AppClassificationUpdate(BaseModel):
    """Schema for updating an app classification."""
    app_name: Optional[str] = None
    category: Optional[str] = Field(None, pattern="^(study|distraction|neutral|break)$")
    is_auto_detected: Optional[bool] = None


class AppClassificationResponse(BaseModel):
    """Schema for app classification response."""
    id: int
    user_id: str
    package_name: str
    app_name: Optional[str]
    category: str
    is_auto_detected: bool
    last_used: Optional[datetime]
    usage_count: int
    created_at: datetime
    
    class Config:
        from_attributes = True


# ============= Statistics Schemas =============

class SessionStats(BaseModel):
    """Schema for session statistics."""
    total_sessions: int
    total_study_minutes: int
    average_focus_score: Optional[float]
    total_distractions: int
    completion_rate: float


class UsageStats(BaseModel):
    """Schema for usage statistics."""
    top_apps: List[dict]
    category_breakdown: dict
    total_usage_seconds: int


class DistractionAnalytics(BaseModel):
    """Schema for distraction analytics."""
    distractions_by_hour: dict
    top_distracting_apps: List[dict]
    total_distractions: int
