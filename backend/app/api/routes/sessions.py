from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.orm import Session
from sqlalchemy import func
from typing import List, Optional
from datetime import datetime
from ...db.database import get_db
from ...models.models import User, StudySession
from ...schemas.schemas import StudySessionCreate, StudySessionUpdate, StudySessionResponse, SessionStats
from ..dependencies import get_current_user

router = APIRouter(prefix="/api/sessions", tags=["Study Sessions"])


@router.post("", response_model=StudySessionResponse, status_code=status.HTTP_201_CREATED)
def create_session(
    session_data: StudySessionCreate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Create a new study session."""
    new_session = StudySession(
        user_id=current_user.id,
        start_time=session_data.start_time,
        planned_duration_minutes=session_data.planned_duration_minutes,
        break_duration_minutes=session_data.break_duration_minutes,
        status=session_data.status
    )
    
    db.add(new_session)
    db.commit()
    db.refresh(new_session)
    
    return new_session


@router.get("", response_model=List[StudySessionResponse])
def get_sessions(
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=1000),
    start_date: Optional[datetime] = None,
    end_date: Optional[datetime] = None,
    status: Optional[str] = None,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get user's study sessions with optional filters."""
    query = db.query(StudySession).filter(StudySession.user_id == current_user.id)
    
    if start_date:
        query = query.filter(StudySession.start_time >= start_date)
    if end_date:
        query = query.filter(StudySession.start_time <= end_date)
    if status:
        query = query.filter(StudySession.status == status)
    
    sessions = query.order_by(StudySession.start_time.desc()).offset(skip).limit(limit).all()
    return sessions


@router.get("/{session_id}", response_model=StudySessionResponse)
def get_session(
    session_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get a specific study session."""
    session = db.query(StudySession).filter(
        StudySession.id == session_id,
        StudySession.user_id == current_user.id
    ).first()
    
    if not session:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Session not found"
        )
    
    return session


@router.put("/{session_id}", response_model=StudySessionResponse)
def update_session(
    session_id: int,
    session_data: StudySessionUpdate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Update a study session."""
    session = db.query(StudySession).filter(
        StudySession.id == session_id,
        StudySession.user_id == current_user.id
    ).first()
    
    if not session:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Session not found"
        )
    
    # Update fields if provided
    update_data = session_data.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(session, field, value)
    
    db.commit()
    db.refresh(session)
    
    return session


@router.delete("/{session_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_session(
    session_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Delete a study session."""
    session = db.query(StudySession).filter(
        StudySession.id == session_id,
        StudySession.user_id == current_user.id
    ).first()
    
    if not session:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Session not found"
        )
    
    db.delete(session)
    db.commit()
    
    return None


@router.get("/stats/summary", response_model=SessionStats)
def get_session_stats(
    start_date: Optional[datetime] = None,
    end_date: Optional[datetime] = None,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get session statistics."""
    query = db.query(StudySession).filter(StudySession.user_id == current_user.id)
    
    if start_date:
        query = query.filter(StudySession.start_time >= start_date)
    if end_date:
        query = query.filter(StudySession.start_time <= end_date)
    
    sessions = query.all()
    
    total_sessions = len(sessions)
    total_study_minutes = sum(s.duration_minutes or 0 for s in sessions)
    completed_sessions = sum(1 for s in sessions if s.status == "completed")
    total_distractions = sum(s.distraction_count for s in sessions)
    
    # Calculate average focus score (only for sessions with focus_score)
    focus_scores = [s.focus_score for s in sessions if s.focus_score is not None]
    average_focus_score = sum(focus_scores) / len(focus_scores) if focus_scores else None
    
    # Calculate completion rate
    completion_rate = (completed_sessions / total_sessions * 100) if total_sessions > 0 else 0.0
    
    return SessionStats(
        total_sessions=total_sessions,
        total_study_minutes=total_study_minutes,
        average_focus_score=average_focus_score,
        total_distractions=total_distractions,
        completion_rate=completion_rate
    )
