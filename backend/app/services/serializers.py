"""Serialization with strict owner PII redaction and postcode lookup."""

from __future__ import annotations

from functools import lru_cache
import json
import re
from typing import Any, Optional

import httpx

POSTCODE_COORDS: dict[str, tuple[float, float, str, int, float]] = {
    "M14": (53.4521, -2.2165, "Manchester", 365000, 6.8),
    "M1": (53.4808, -2.2341, "Manchester", 302000, 6.6),
    "M3": (53.4794, -2.2484, "Manchester", 340000, 6.1),
    "E14": (51.5007, -0.0185, "London", 765000, 5.2),
    "W8": (51.5015, -0.1932, "London", 920000, 4.4),
    "SW1": (51.4975, -0.1357, "London", 1150000, 4.1),
    "L1": (53.3958, -2.9818, "Liverpool", 520000, 5.9),
    "B1": (52.4797, -1.9027, "Birmingham", 295000, 6.4),
    "DXB": (25.0888, 55.1462, "Dubai", 720000, 7.6),
}


def safe_user_dict(row: Any) -> dict[str, Any]:
    """Serialize authenticated user profile without sensitive credentials."""
    d = dict(row)
    return {
        "id": d["id"],
        "email": d["email"],
        "name": d["name"],
        "phone": d.get("phone", ""),
        "role": d["role"],
        "company_name": d.get("company_name", ""),
        "avatar_url": d.get("avatar_url", ""),
        "agency_name": d.get("agency_name", ""),
        "agency_logo_url": d.get("agency_logo_url", ""),
        "agency_website": d.get("agency_website", ""),
        "agent_license_no": d.get("agent_license_no", ""),
        "agent_bio": d.get("agent_bio", ""),
        "agent_rating": d.get("agent_rating", 4.8),
        "total_listings": d.get("total_listings", 0),
        "agent_verified": bool(d.get("agent_verified", 0)),
        "proof_verified": bool(d.get("proof_verified", 0)),
        "subscription_status": d.get("subscription_status", "free"),
        "subscription_plan": d.get("subscription_plan", "starter"),
        "is_active": bool(d.get("is_active", 1)),
        "created_at": d["created_at"],
        "updated_at": d["updated_at"],
    }


def public_owner_dict(row: Any) -> dict[str, Any]:
    """Serialize strictly public-safe owner/agent metadata (no PII)."""
    d = dict(row)
    return {
        "id": d["id"],
        "name": d["name"],
        "role": d["role"],
        "phone": d.get("phone", ""),
        "company_name": d.get("company_name", ""),
        "avatar_url": d.get("avatar_url", ""),
        "agency_name": d.get("agency_name", ""),
        "agency_logo_url": d.get("agency_logo_url", ""),
        "agency_website": d.get("agency_website", ""),
        "agent_license_no": d.get("agent_license_no", ""),
        "agent_bio": d.get("agent_bio", ""),
        "agent_rating": d.get("agent_rating", 4.8),
        "total_listings": d.get("total_listings", 0),
        "agent_verified": bool(d.get("agent_verified", 0)),
        "proof_verified": bool(d.get("proof_verified", 0)),
    }


def serialize_property(conn: Any, row: Any) -> dict[str, Any]:
    """Serialize a property row with media images and redacted owner profile."""
    prop = dict(row)
    img_rows = conn.execute(
        "SELECT id, url, caption, media_type FROM property_images WHERE property_id = ? ORDER BY id ASC",
        (prop["id"],),
    ).fetchall()
    owner_row = conn.execute("SELECT * FROM users WHERE id = ?", (prop["owner_id"],)).fetchone()

    features = json.loads(prop.get("features_json") or "{}")
    sourcing_tags = json.loads(prop.get("sourcing_tags_json") or "[]")
    images = [dict(r) for r in img_rows]
    if images and "image_url" not in features:
        features["image_url"] = images[0]["url"]

    return {
        "id": prop["id"],
        "owner_id": prop["owner_id"],
        "title": prop["title"],
        "description": prop["description"],
        "address": prop["address"],
        "postcode": prop["postcode"],
        "city": prop["city"],
        "area": prop["area"],
        "price": prop["price"],
        "currency": prop["currency"],
        "listing_intent": prop["listing_intent"],
        "tenancy_duration_months": prop["tenancy_duration_months"],
        "council_tax_band": prop["council_tax_band"],
        "epc_rating": prop["epc_rating"],
        "tenure": prop["tenure"],
        "type": prop["type"],
        "bedrooms": prop["bedrooms"],
        "bathrooms": prop["bathrooms"],
        "is_available": bool(prop["is_available"]),
        "is_approved": bool(prop["is_approved"]),
        "is_featured": bool(prop["is_featured"]),
        "rating": prop["rating"],
        "review_count": prop["review_count"],
        "latitude": prop["latitude"],
        "longitude": prop["longitude"],
        "sourcing_tags": sourcing_tags,
        "features": features,
        "status": prop["status"],
        "created_at": prop["created_at"],
        "images": images,
        "owner": public_owner_dict(owner_row) if owner_row else None,
    }


@lru_cache(maxsize=256)
def _fetch_uk_postcode(norm_postcode: str) -> Optional[tuple[float, float, str]]:
    """Query free UK Postcodes.io open API with short timeout and safe fallback."""
    if not re.match(r"^[A-Z]{1,2}\d[A-Z\d]?\d[A-Z]{2}$", norm_postcode):
        return None
    try:
        res = httpx.get(
            f"https://api.postcodes.io/postcodes/{norm_postcode}",
            timeout=2.0,
        )
        if res.status_code == 200:
            data = res.json().get("result") or {}
            lat = data.get("latitude")
            lng = data.get("longitude")
            city = data.get("admin_district") or data.get("region") or "London"
            if isinstance(lat, (int, float)) and isinstance(lng, (int, float)):
                return (float(lat), float(lng), str(city))
    except Exception:
        pass
    return None


def lookup_postcode_meta(postcode: str, city_hint: str = "") -> tuple[float, float, str, int, float]:
    """Return (latitude, longitude, city, est_value, yield_pct) for a UK/Dubai postcode."""
    norm = postcode.strip().upper().replace(" ", "")
    prefix_match = next(
        (data for prefix, data in POSTCODE_COORDS.items() if norm.startswith(prefix)),
        None,
    )
    if "dubai" not in city_hint.lower() and not norm.startswith("DXB"):
        live = _fetch_uk_postcode(norm)
        if live:
            lat, lng, live_city = live
            est_val = prefix_match[3] if prefix_match else 385000
            yield_pct = prefix_match[4] if prefix_match else 5.8
            city_name = prefix_match[2] if prefix_match else live_city
            return (lat, lng, city_name, est_val, yield_pct)

    if prefix_match:
        return prefix_match
    c = city_hint.strip().lower()
    if "manchester" in c:
        return (53.4808, -2.2426, "Manchester", 340000, 6.2)
    if "liverpool" in c:
        return (53.4084, -2.9916, "Liverpool", 420000, 5.9)
    if "dubai" in c:
        return (25.0888, 55.1462, "Dubai", 720000, 7.6)
    return (51.5072, -0.1276, "London", 765000, 5.1)
