from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.orm import Session
from sqlalchemy import func
from typing import List, Optional
from datetime import datetime
from ...db.database import get_db
from ...models.models import User, AppUsageRecord, StudySession
from ...schemas.schemas import AppUsageCreate, AppUsageResponse, UsageStats
from ..dependencies import get_current_user

router = APIRouter(prefix="/api/usage", tags=["App Usage"])


@router.post("", response_model=AppUsageResponse, status_code=status.HTTP_201_CREATED)
def create_usage_record(
    usage_data: AppUsageCreate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Create a new app usage record."""
    # Verify the session belongs to the current user
    session = db.query(StudySession).filter(
        StudySession.id == usage_data.session_id,
        StudySession.user_id == current_user.id
    ).first()
    
    if not session:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Session not found"
        )
    
    new_usage = AppUsageRecord(**usage_data.model_dump())
    db.add(new_usage)
    db.commit()
    db.refresh(new_usage)
    
    return new_usage


@router.post("/batch", response_model=List[AppUsageResponse], status_code=status.HTTP_201_CREATED)
def create_usage_records_batch(
    usage_data_list: List[AppUsageCreate],
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Create multiple app usage records in batch."""
    # Get all unique session IDs
    session_ids = list(set(usage.session_id for usage in usage_data_list))
    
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
    
    # Create all usage records
    new_usages = [AppUsageRecord(**usage.model_dump()) for usage in usage_data_list]
    db.add_all(new_usages)
    db.commit()
    
    for usage in new_usages:
        db.refresh(usage)
    
    return new_usages


@router.get("", response_model=List[AppUsageResponse])
def get_usage_records(
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=1000),
    session_id: Optional[int] = None,
    start_date: Optional[datetime] = None,
    end_date: Optional[datetime] = None,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get app usage records with optional filters."""
    # Join with StudySession to filter by user
    query = db.query(AppUsageRecord).join(StudySession).filter(
        StudySession.user_id == current_user.id
    )
    
    if session_id:
        query = query.filter(AppUsageRecord.session_id == session_id)
    if start_date:
        query = query.filter(AppUsageRecord.start_time >= start_date)
    if end_date:
        query = query.filter(AppUsageRecord.start_time <= end_date)
    
    usage_records = query.order_by(AppUsageRecord.start_time.desc()).offset(skip).limit(limit).all()
    return usage_records


@router.get("/stats", response_model=UsageStats)
def get_usage_stats(
    start_date: Optional[datetime] = None,
    end_date: Optional[datetime] = None,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get app usage statistics."""
    query = db.query(AppUsageRecord).join(StudySession).filter(
        StudySession.user_id == current_user.id
    )
    
    if start_date:
        query = query.filter(AppUsageRecord.start_time >= start_date)
    if end_date:
        query = query.filter(AppUsageRecord.start_time <= end_date)
    
    usage_records = query.all()
    
    # Calculate top apps
    app_usage = {}
    for record in usage_records:
        app_name = record.app_name or record.package_name
        duration = record.duration_seconds or 0
        if app_name in app_usage:
            app_usage[app_name] += duration
        else:
            app_usage[app_name] = duration
    
    top_apps = sorted(
        [{"app_name": name, "duration_seconds": duration} for name, duration in app_usage.items()],
        key=lambda x: x["duration_seconds"],
        reverse=True
    )[:10]
    
    # Calculate category breakdown
    category_breakdown = {}
    for record in usage_records:
        category = record.category or "unknown"
        duration = record.duration_seconds or 0
        if category in category_breakdown:
            category_breakdown[category] += duration
        else:
            category_breakdown[category] = duration
    
    total_usage_seconds = sum(record.duration_seconds or 0 for record in usage_records)
    
    return UsageStats(
        top_apps=top_apps,
        category_breakdown=category_breakdown,
        total_usage_seconds=total_usage_seconds
    )


@router.delete("/{usage_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_usage_record(
    usage_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Delete an app usage record."""
    usage = db.query(AppUsageRecord).join(StudySession).filter(
        AppUsageRecord.id == usage_id,
        StudySession.user_id == current_user.id
    ).first()
    
    if not usage:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Usage record not found"
        )
    
    db.delete(usage)
    db.commit()
    
    return None
