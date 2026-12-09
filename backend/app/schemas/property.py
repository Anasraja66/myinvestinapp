"""Property listing creation, update, and AI lookup schemas."""

from __future__ import annotations

from typing import Any, Optional

from pydantic import BaseModel, Field


class PropertyCreateRequest(BaseModel):
    title: str = Field(min_length=3)
    description: str = Field(min_length=10)
    listing_intent: str = Field(default="sale", pattern="^(sale|rent)$")
    type: str = "Apartment"
    price: float = Field(gt=0)
    bedrooms: int = Field(ge=0, default=1)
    bathrooms: int = Field(ge=0, default=1)
    address: str
    city: str
    postcode: str
    area: str = ""
    currency: str = "GBP"
    tenure: str = ""
    epc_rating: str = ""
    council_tax_band: str = ""
    tenancy_duration_months: Optional[int] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    features: dict[str, Any] = Field(default_factory=dict)
    sourcing_tags: list[str] = Field(default_factory=list)


class PropertyUpdateRequest(BaseModel):
    title: Optional[str] = None
    description: Optional[str] = None
    price: Optional[float] = Field(default=None, gt=0)
    is_available: Optional[bool] = None
    tenure: Optional[str] = None
    epc_rating: Optional[str] = None
    council_tax_band: Optional[str] = None
    features: Optional[dict[str, Any]] = None


class AnalyzeLinkRequest(BaseModel):
    url: str = Field(min_length=2)
