"""Authentication and user profile request schemas."""

from __future__ import annotations

from typing import Optional

from pydantic import BaseModel, Field


class RegisterRequest(BaseModel):
    email: str
    password: str = Field(min_length=6)
    name: str = Field(min_length=1)
    phone: str = ""
    role: str = Field(default="buyer", pattern="^(buyer|owner|agent|dual)$")
    firebase_uid: Optional[str] = None


class LoginRequest(BaseModel):
    email: str
    password: str


class UserUpdateRequest(BaseModel):
    name: Optional[str] = None
    phone: Optional[str] = None
    company_name: Optional[str] = None
    agency_name: Optional[str] = None
    agency_website: Optional[str] = None
    agent_license_no: Optional[str] = None
    agent_bio: Optional[str] = None
