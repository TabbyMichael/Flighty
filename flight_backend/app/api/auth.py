from fastapi import APIRouter, Depends, HTTPException, status, Request
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy.orm import Session
from typing import Optional

from app.schemas.user import UserCreate, UserLogin, Token, UserResponse
from app.models.user import User
from app.database.database import get_db
from app.core.rate_limiter import limiter
from app.core.rate_limit_config import (
    AUTH_RATE_LIMIT,
    AUTH_SIGNUP_RATE_LIMIT,
    AUTH_LOGIN_RATE_LIMIT,
    AUTH_REFRESH_RATE_LIMIT
)
from app.core.security import hash_password, verify_password, create_access_token
from app.core.security import decode_access_token  # Add this import

router = APIRouter()

@router.post("/signup", response_model=Token)
@limiter.limit(AUTH_SIGNUP_RATE_LIMIT)
def signup(request: Request, user: UserCreate, db: Session = Depends(get_db)):
    existing_user = db.query(User).filter(User.email == user.email).first()
    if existing_user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="User with this email already exists",
        )

    db_user = User(
        email=user.email,
        full_name=user.full_name,
        password_hash=hash_password(user.password),
    )
    db.add(db_user)
    db.commit()
    db.refresh(db_user)

    access_token = create_access_token({"sub": db_user.id})
    return {"access_token": access_token, "token_type": "bearer"}

@router.post("/login", response_model=Token)
@limiter.limit(AUTH_LOGIN_RATE_LIMIT)
def login(request: Request, form_data: OAuth2PasswordRequestForm = Depends(), db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == form_data.username).first()
    if not user or not verify_password(form_data.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid credentials",
            headers={"WWW-Authenticate": "Bearer"},
        )

    access_token = create_access_token({"sub": user.id})
    return {"access_token": access_token, "token_type": "bearer"}

@router.post("/refresh", response_model=Token)
@limiter.limit(AUTH_REFRESH_RATE_LIMIT)
def refresh_token(request: Request):
    # Refresh token logic
    return {"access_token": "new_placeholder_token", "token_type": "bearer"}

# Add new endpoint to get user profile
@router.get("/profile", response_model=UserResponse)
@limiter.limit(AUTH_RATE_LIMIT)
def get_profile(request: Request, db: Session = Depends(get_db)):
    # Extract token from Authorization header
    auth_header = request.headers.get("Authorization")
    if not auth_header or not auth_header.startswith("Bearer "):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid authentication credentials",
        )
    
    token = auth_header.split(" ")[1]
    
    try:
        # Decode the token to get user ID
        payload = decode_access_token(token)
        user_id = payload.get("sub")
        if user_id is None:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid authentication credentials",
            )
    except Exception:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid authentication credentials",
        )
    
    # Fetch user from database
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found",
        )
    
    return UserResponse(
        id=user.id,
        email=user.email,
        full_name=user.full_name,
        profile_picture_url=user.profile_picture_url if hasattr(user, 'profile_picture_url') else None
    )
