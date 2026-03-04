from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.orm import Session
from sqlalchemy import func
from typing import List, Optional
from datetime import datetime, timedelta
from ...db.database import get_db
from ...models.models import User, FocusMetric
from ...schemas.schemas import FocusMetricCreate, FocusMetricResponse
from ..dependencies import get_current_user

router = APIRouter(prefix="/api/metrics", tags=["Focus Metrics"])


@router.post("", response_model=FocusMetricResponse, status_code=status.HTTP_201_CREATED)
def create_or_update_metric(
    metric_data: FocusMetricCreate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Create or update a focus metric for a specific date."""
    # Check if metric already exists for this date
    existing_metric = db.query(FocusMetric).filter(
        FocusMetric.user_id == current_user.id,
        FocusMetric.date == metric_data.date
    ).first()
    
    if existing_metric:
        # Update existing metric
        update_data = metric_data.model_dump()
        for field, value in update_data.items():
            setattr(existing_metric, field, value)
        
        db.commit()
        db.refresh(existing_metric)
        return existing_metric
    else:
        # Create new metric
        new_metric = FocusMetric(
            user_id=current_user.id,
            **metric_data.model_dump()
        )
        db.add(new_metric)
        db.commit()
        db.refresh(new_metric)
        return new_metric


@router.get("", response_model=List[FocusMetricResponse])
def get_metrics(
    start_date: Optional[str] = Query(None, pattern=r"^\d{4}-\d{2}-\d{2}$"),
    end_date: Optional[str] = Query(None, pattern=r"^\d{4}-\d{2}-\d{2}$"),
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=1000),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get focus metrics by date range."""
    query = db.query(FocusMetric).filter(FocusMetric.user_id == current_user.id)
    
    if start_date:
        query = query.filter(FocusMetric.date >= start_date)
    if end_date:
        query = query.filter(FocusMetric.date <= end_date)
    
    metrics = query.order_by(FocusMetric.date.desc()).offset(skip).limit(limit).all()
    return metrics


@router.get("/{date}", response_model=FocusMetricResponse)
def get_metric_by_date(
    date: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get focus metric for a specific date."""
    metric = db.query(FocusMetric).filter(
        FocusMetric.user_id == current_user.id,
        FocusMetric.date == date
    ).first()
    
    if not metric:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Metric not found for this date"
        )
    
    return metric


@router.get("/trends/summary")
def get_focus_trends(
    days: int = Query(7, ge=1, le=365),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get focus trends over a specified number of days."""
    # Calculate date range
    end_date = datetime.now().date()
    start_date = end_date - timedelta(days=days - 1)
    
    # Format dates as strings
    start_date_str = start_date.strftime("%Y-%m-%d")
    end_date_str = end_date.strftime("%Y-%m-%d")
    
    # Get metrics in date range
    metrics = db.query(FocusMetric).filter(
        FocusMetric.user_id == current_user.id,
        FocusMetric.date >= start_date_str,
        FocusMetric.date <= end_date_str
    ).order_by(FocusMetric.date).all()
    
    if not metrics:
        return {
            "period_days": days,
            "average_focus_index": 0.0,
            "average_study_minutes": 0,
            "total_sessions": 0,
            "total_distractions": 0,
            "trend": "no_data"
        }
    
    # Calculate averages
    avg_focus_index = sum(m.focus_index for m in metrics) / len(metrics)
    avg_study_minutes = sum(m.total_study_minutes for m in metrics) / len(metrics)
    total_sessions = sum(m.session_count for m in metrics)
    total_distractions = sum(m.distraction_count for m in metrics)
    
    # Determine trend (compare first half vs second half)
    mid_point = len(metrics) // 2
    if mid_point > 0:
        first_half_avg = sum(m.focus_index for m in metrics[:mid_point]) / mid_point
        second_half_avg = sum(m.focus_index for m in metrics[mid_point:]) / (len(metrics) - mid_point)
        
        if second_half_avg > first_half_avg * 1.05:
            trend = "improving"
        elif second_half_avg < first_half_avg * 0.95:
            trend = "declining"
        else:
            trend = "stable"
    else:
        trend = "insufficient_data"
    
    return {
        "period_days": days,
        "average_focus_index": round(avg_focus_index, 2),
        "average_study_minutes": round(avg_study_minutes),
        "total_sessions": total_sessions,
        "total_distractions": total_distractions,
        "trend": trend,
        "data_points": len(metrics)
    }
