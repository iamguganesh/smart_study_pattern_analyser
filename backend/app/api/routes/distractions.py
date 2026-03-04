from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.orm import Session
from typing import List, Optional
from datetime import datetime
from collections import defaultdict
from ...db.database import get_db
from ...models.models import User, DistractionEvent, StudySession
from ...schemas.schemas import DistractionEventCreate, DistractionEventResponse, DistractionAnalytics
from ..dependencies import get_current_user

router = APIRouter(prefix="/api/distractions", tags=["Distraction Events"])


@router.post("", response_model=DistractionEventResponse, status_code=status.HTTP_201_CREATED)
def create_distraction_event(
    event_data: DistractionEventCreate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Create a new distraction event."""
    # Verify the session belongs to the current user
    session = db.query(StudySession).filter(
        StudySession.id == event_data.session_id,
        StudySession.user_id == current_user.id
    ).first()
    
    if not session:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Session not found"
        )
    
    new_event = DistractionEvent(**event_data.model_dump())
    db.add(new_event)
    db.commit()
    db.refresh(new_event)
    
    return new_event


@router.post("/batch", response_model=List[DistractionEventResponse], status_code=status.HTTP_201_CREATED)
def create_distraction_events_batch(
    events_data: List[DistractionEventCreate],
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Create multiple distraction events in batch."""
    # Get all unique session IDs
    session_ids = list(set(event.session_id for event in events_data))
    
    # Verify all sessions belong to the current user
    sessions = db.query(StudySession).filter(
        StudySession.id.in_(session_ids),
        StudySession.user_id == current_user.id
    ).all()
    
    if len(sessions) != len(session_ids):
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="One or more sessions not found"
        )
    
    # Create all events
    new_events = [DistractionEvent(**event.model_dump()) for event in events_data]
    db.add_all(new_events)
    db.commit()
    
    for event in new_events:
        db.refresh(event)
    
    return new_events


@router.get("", response_model=List[DistractionEventResponse])
def get_distraction_events(
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=1000),
    session_id: Optional[int] = None,
    start_date: Optional[datetime] = None,
    end_date: Optional[datetime] = None,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get distraction events with optional filters."""
    # Join with StudySession to filter by user
    query = db.query(DistractionEvent).join(StudySession).filter(
        StudySession.user_id == current_user.id
    )
    
    if session_id:
        query = query.filter(DistractionEvent.session_id == session_id)
    if start_date:
        query = query.filter(DistractionEvent.timestamp >= start_date)
    if end_date:
        query = query.filter(DistractionEvent.timestamp <= end_date)
    
    events = query.order_by(DistractionEvent.timestamp.desc()).offset(skip).limit(limit).all()
    return events


@router.get("/analytics", response_model=DistractionAnalytics)
def get_distraction_analytics(
    start_date: Optional[datetime] = None,
    end_date: Optional[datetime] = None,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get distraction analytics."""
    query = db.query(DistractionEvent).join(StudySession).filter(
        StudySession.user_id == current_user.id
    )
    
    if start_date:
        query = query.filter(DistractionEvent.timestamp >= start_date)
    if end_date:
        query = query.filter(DistractionEvent.timestamp <= end_date)
    
    events = query.all()
    
    # Calculate distractions by hour
    distractions_by_hour = defaultdict(int)
    for event in events:
        hour = event.timestamp.hour
        distractions_by_hour[hour] += 1
    
    # Convert to regular dict with string keys
    distractions_by_hour_dict = {str(hour): count for hour, count in distractions_by_hour.items()}
    
    # Calculate top distracting apps
    app_counts = defaultdict(int)
    for event in events:
        app_counts[event.app_name] += 1
    
    top_distracting_apps = sorted(
        [{"app_name": app, "count": count} for app, count in app_counts.items()],
        key=lambda x: x["count"],
        reverse=True
    )[:10]
    
    return DistractionAnalytics(
        distractions_by_hour=distractions_by_hour_dict,
        top_distracting_apps=top_distracting_apps,
        total_distractions=len(events)
    )


@router.delete("/{event_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_distraction_event(
    event_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Delete a distraction event."""
    event = db.query(DistractionEvent).join(StudySession).filter(
        DistractionEvent.id == event_id,
        StudySession.user_id == current_user.id
    ).first()
    
    if not event:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Distraction event not found"
        )
    
    db.delete(event)
    db.commit()
    
    return None
