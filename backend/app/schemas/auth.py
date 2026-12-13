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


class ChangePasswordRequest(BaseModel):
    current_password: str = Field(min_length=1)
    new_password: str = Field(min_length=6)


class ForgotPasswordRequest(BaseModel):
    email: str


class ResetPasswordRequest(BaseModel):
    email: str
    code: str = Field(min_length=4)
    new_password: str = Field(min_length=6)


class DeleteAccountRequest(BaseModel):
    password: str = Field(min_length=1)
