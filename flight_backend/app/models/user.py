from sqlalchemy import Column, String, Enum
from enum import Enum as PyEnum
from .base import Base, BaseModel

class UserRole(PyEnum):
    USER = "user"
    ADMIN = "admin"

class User(Base, BaseModel):
    __tablename__ = "users"
    
    email = Column(String, unique=True, index=True, nullable=False)
    password_hash = Column(String, nullable=False)
    full_name = Column(String)
    role = Column(Enum(UserRole), default=UserRole.USER)
    profile_picture_url = Column(String, nullable=True)  # Add this line