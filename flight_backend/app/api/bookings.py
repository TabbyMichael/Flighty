from fastapi import APIRouter, Query, Depends, Request
from sqlalchemy.orm import Session
from app.schemas.booking import BookingCreate, BookingResponse, BookingListResponse, PassengerInfo
from app.core.rate_limiter import limiter
from app.core.rate_limit_config import (
    BOOKINGS_RATE_LIMIT,
    BOOKINGS_CREATE_RATE_LIMIT,
    BOOKINGS_LIST_RATE_LIMIT,
    BOOKINGS_DETAIL_RATE_LIMIT
)
from app.database.database import get_db
from app.models.booking import Booking
from datetime import datetime
import uuid

router = APIRouter()

@router.post("/", response_model=BookingResponse)
@limiter.limit(BOOKINGS_CREATE_RATE_LIMIT)
def create_booking(request: Request, booking: BookingCreate, db: Session = Depends(get_db)):
    """
    Create a new booking.
    """
    # Generate a unique PNR (6-character alphanumeric code)
    import random
    import string
    pnr = ''.join(random.choices(string.ascii_uppercase + string.digits, k=6))
    
    # Create booking in database
    db_booking = Booking(
        id=uuid.uuid4(),
        pnr=pnr,
        flight_id=booking.flight_id,
        passenger=booking.passenger.dict(),
        extras=booking.extras,
        total_price=booking.total_price,
        currency=booking.currency,
        status="confirmed",
        raw_payload=booking.dict()
    )
    
    db.add(db_booking)
    db.commit()
    db.refresh(db_booking)
    
    return BookingResponse(
        id=str(db_booking.id),
        pnr=db_booking.pnr,
        flight_id=db_booking.flight_id,
        passenger=PassengerInfo(**db_booking.passenger),
        extras=db_booking.extras,
        total_price=float(db_booking.total_price),
        currency=db_booking.currency,
        status=db_booking.status,
        created_at=db_booking.created_at
    )

@router.get("/", response_model=BookingListResponse)
@limiter.limit(BOOKINGS_LIST_RATE_LIMIT)
def list_bookings(request: Request, email: str = Query(..., description="User email"), db: Session = Depends(get_db)):
    """
    List bookings for a specific user.
    """
    # Query bookings from database by email
    # Note: In a real implementation, we would join with users table or have user_id in bookings
    # For now, we'll filter by email in the passenger data
    db_bookings = db.query(Booking).all()
    
    # Filter by email (this is a simplified approach)
    bookings = []
    for db_booking in db_bookings:
        if db_booking.passenger.get('email') == email:
            bookings.append(BookingResponse(
                id=str(db_booking.id),
                pnr=db_booking.pnr,
                flight_id=db_booking.flight_id,
                passenger=PassengerInfo(**db_booking.passenger),
                extras=db_booking.extras,
                total_price=float(db_booking.total_price),
                currency=db_booking.currency,
                status=db_booking.status,
                created_at=db_booking.created_at
            ))
    
    return BookingListResponse(bookings=bookings)

@router.get("/{pnr}", response_model=BookingResponse)
@limiter.limit(BOOKINGS_DETAIL_RATE_LIMIT)
def get_booking(pnr: str, request: Request, db: Session = Depends(get_db)):
    """
    Get details for a specific booking.
    """
    # Fetch booking from database by PNR
    db_booking = db.query(Booking).filter(Booking.pnr == pnr).first()
    
    if not db_booking:
        from fastapi import HTTPException
        raise HTTPException(status_code=404, detail="Booking not found")
    
    return BookingResponse(
        id=str(db_booking.id),
        pnr=db_booking.pnr,
        flight_id=db_booking.flight_id,
        passenger=PassengerInfo(**db_booking.passenger),
        extras=db_booking.extras,
        total_price=float(db_booking.total_price),
        currency=db_booking.currency,
        status=db_booking.status,
        created_at=db_booking.created_at
    )