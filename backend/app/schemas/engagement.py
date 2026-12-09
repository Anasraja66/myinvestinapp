"""Saved properties, inquiries, reports, waitlist, and subscription schemas."""

from __future__ import annotations

from typing import Optional

from pydantic import BaseModel, Field


class GuestInquiryRequest(BaseModel):
    property_id: int
    buyer_name: str = Field(min_length=1)
    buyer_phone: str = Field(min_length=4)
    buyer_email: Optional[str] = None
    message: str = Field(min_length=3)
    contact_preference: str = "call"


class ReportRequest(BaseModel):
    property_id: int
    reason: str = Field(min_length=3)


class SavePropertyRequest(BaseModel):
    property_id: int


class WaitlistRequest(BaseModel):
    email: str
    consent: bool = True


class StripeCheckoutRequest(BaseModel):
    plan_id: str = "business"


class IAPVerifyRequest(BaseModel):
    platform: str = Field(pattern="^(ios|android)$")
    product_id: str
    receipt_token: str
