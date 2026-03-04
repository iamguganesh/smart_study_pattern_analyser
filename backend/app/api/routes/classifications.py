from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.orm import Session
from typing import List, Optional
from datetime import datetime
from ...db.database import get_db
from ...models.models import User, AppClassification
from ...schemas.schemas import AppClassificationCreate, AppClassificationUpdate, AppClassificationResponse
from ..dependencies import get_current_user

router = APIRouter(prefix="/api/classifications", tags=["App Classifications"])


@router.post("", response_model=AppClassificationResponse, status_code=status.HTTP_201_CREATED)
def create_classification(
    classification_data: AppClassificationCreate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Create a new app classification."""
    # Check if classification already exists for this package
    existing = db.query(AppClassification).filter(
        AppClassification.user_id == current_user.id,
        AppClassification.package_name == classification_data.package_name
    ).first()
    
    if existing:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Classification already exists for this package. Use PUT to update."
        )
    
    new_classification = AppClassification(
        user_id=current_user.id,
        **classification_data.model_dump()
    )
    
    db.add(new_classification)
    db.commit()
    db.refresh(new_classification)
    
    return new_classification


@router.get("", response_model=List[AppClassificationResponse])
def get_classifications(
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=1000),
    category: Optional[str] = None,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get all app classifications for the current user."""
    query = db.query(AppClassification).filter(AppClassification.user_id == current_user.id)
    
    if category:
        query = query.filter(AppClassification.category == category)
    
    classifications = query.order_by(AppClassification.usage_count.desc()).offset(skip).limit(limit).all()
    return classifications


@router.get("/{classification_id}", response_model=AppClassificationResponse)
def get_classification(
    classification_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get a specific app classification."""
    classification = db.query(AppClassification).filter(
        AppClassification.id == classification_id,
        AppClassification.user_id == current_user.id
    ).first()
    
    if not classification:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Classification not found"
        )
    
    return classification


@router.put("/{classification_id}", response_model=AppClassificationResponse)
def update_classification(
    classification_id: int,
    classification_data: AppClassificationUpdate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Update an app classification."""
    classification = db.query(AppClassification).filter(
        AppClassification.id == classification_id,
        AppClassification.user_id == current_user.id
    ).first()
    
    if not classification:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Classification not found"
        )
    
    # Update fields if provided
    update_data = classification_data.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(classification, field, value)
    
    db.commit()
    db.refresh(classification)
    
    return classification


@router.delete("/{classification_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_classification(
    classification_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Delete an app classification."""
    classification = db.query(AppClassification).filter(
        AppClassification.id == classification_id,
        AppClassification.user_id == current_user.id
    ).first()
    
    if not classification:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Classification not found"
        )
    
    db.delete(classification)
    db.commit()
    
    return None


@router.post("/batch", response_model=List[AppClassificationResponse], status_code=status.HTTP_201_CREATED)
def create_classifications_batch(
    classifications_data: List[AppClassificationCreate],
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Create multiple app classifications in batch."""
    # Check for existing classifications
    package_names = [c.package_name for c in classifications_data]
    existing = db.query(AppClassification).filter(
        AppClassification.user_id == current_user.id,
        AppClassification.package_name.in_(package_names)
    ).all()
    
    existing_packages = {c.package_name for c in existing}
    
    # Filter out duplicates
    new_classifications_data = [
        c for c in classifications_data 
        if c.package_name not in existing_packages
    ]
    
    if not new_classifications_data:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="All classifications already exist"
        )
    
    # Create new classifications
    new_classifications = [
        AppClassification(user_id=current_user.id, **c.model_dump())
        for c in new_classifications_data
    ]
    
    db.add_all(new_classifications)
    db.commit()
    
    for classification in new_classifications:
        db.refresh(classification)
    
    return new_classifications
