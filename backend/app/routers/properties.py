"""Property search, CRUD, photo upload, and verification evidence endpoints."""

from __future__ import annotations

import json
import shutil
import uuid
from pathlib import Path
from typing import Any, Optional

from fastapi import APIRouter, Depends, File, Form, HTTPException, Query, UploadFile, status

from ..core.config import get_media_dir
from ..core.database import get_conn, now_iso
from ..core.security import get_current_user
from ..schemas.property import PropertyCreateRequest, PropertyUpdateRequest
from ..services.serializers import lookup_postcode_meta, serialize_property

router = APIRouter(prefix="/api", tags=["Properties"])


@router.get("/properties/")
@router.get("/properties")
def list_properties(
    listing_intent: Optional[str] = Query(default=None),
    city: Optional[str] = Query(default=None),
    search: Optional[str] = Query(default=None),
    property_type: Optional[str] = Query(default=None),
    min_bedrooms: Optional[int] = Query(default=None, ge=0),
    min_price: Optional[float] = Query(default=None, ge=0),
    max_price: Optional[float] = Query(default=None, ge=0),
    sort_by: str = Query(default="newest"),
    skip: int = Query(default=0, ge=0),
    limit: int = Query(default=12, ge=1, le=50),
) -> dict[str, Any]:
    clauses = ["is_approved = 1"]
    params: list[Any] = []
    effective_city = city or search

    if listing_intent in {"sale", "rent"}:
        clauses.append("listing_intent = ?")
        params.append(listing_intent)
    if effective_city and effective_city.strip():
        q = f"%{effective_city.strip().lower()}%"
        clauses.append("(LOWER(city) LIKE ? OR LOWER(area) LIKE ? OR LOWER(postcode) LIKE ? OR LOWER(title) LIKE ?)")
        params.extend([q, q, q, q])
    if property_type and property_type.strip():
        clauses.append("LOWER(type) = ?")
        params.append(property_type.strip().lower())
    if min_bedrooms is not None:
        clauses.append("bedrooms >= ?")
        params.append(min_bedrooms)
    if min_price is not None:
        clauses.append("price >= ?")
        params.append(min_price)
    if max_price is not None:
        clauses.append("price <= ?")
        params.append(max_price)

    order_sql = {
        "newest": "id DESC",
        "lowest_price": "price ASC",
        "highest_price": "price DESC",
    }.get(sort_by, "id DESC")
    where_sql = " AND ".join(clauses)

    with get_conn() as conn:
        total = conn.execute(f"SELECT COUNT(*) AS cnt FROM properties WHERE {where_sql}", params).fetchone()["cnt"]
        rows = conn.execute(
            f"SELECT * FROM properties WHERE {where_sql} ORDER BY {order_sql} LIMIT ? OFFSET ?",
            params + [limit, skip],
        ).fetchall()
        items = [serialize_property(conn, row) for row in rows]

    return {"total": total, "skip": skip, "limit": limit, "items": items}


@router.get("/properties/my-listings")
def my_listings(current_user: dict[str, Any] = Depends(get_current_user)) -> list[dict[str, Any]]:
    with get_conn() as conn:
        rows = conn.execute(
            "SELECT * FROM properties WHERE owner_id = ? ORDER BY id DESC",
            (current_user["id"],),
        ).fetchall()
        return [serialize_property(conn, r) for r in rows]


@router.get("/properties/{property_id}")
def get_property(property_id: int) -> dict[str, Any]:
    with get_conn() as conn:
        row = conn.execute("SELECT * FROM properties WHERE id = ?", (property_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Property not found")
        return serialize_property(conn, row)


@router.post("/properties", status_code=status.HTTP_201_CREATED)
@router.post("/properties/", status_code=status.HTTP_201_CREATED)
def create_property(
    payload: PropertyCreateRequest,
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    ts = now_iso()
    lat, lng = payload.latitude, payload.longitude
    if lat is None or lng is None:
        lat, lng, _, _, _ = lookup_postcode_meta(payload.postcode, payload.city)

    area = payload.area.strip() or payload.city.strip()
    is_admin = current_user.get("role") == "admin"
    approved_val = 1 if is_admin else 0
    listing_status = "live" if is_admin else "pending_review"
    with get_conn() as conn:
        cur = conn.execute(
            """
            INSERT INTO properties (
                owner_id, title, description, address, postcode, city, area,
                price, currency, listing_intent, tenancy_duration_months,
                council_tax_band, epc_rating, tenure, type, bedrooms, bathrooms,
                is_available, is_approved, is_featured, latitude, longitude,
                sourcing_tags_json, features_json, status, created_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, 0, ?, ?, ?, ?, ?, ?)
            """,
            (
                current_user["id"], payload.title.strip(), payload.description.strip(),
                payload.address.strip(), payload.postcode.strip().upper(),
                payload.city.strip(), area, payload.price, payload.currency,
                payload.listing_intent, payload.tenancy_duration_months,
                payload.council_tax_band, payload.epc_rating, payload.tenure,
                payload.type, payload.bedrooms, payload.bathrooms, approved_val, lat, lng,
                json.dumps(payload.sourcing_tags), json.dumps(payload.features), listing_status, ts,
            ),
        )
        prop_id = cur.lastrowid
        conn.execute(
            "UPDATE users SET total_listings = total_listings + 1, updated_at = ? WHERE id = ?",
            (ts, current_user["id"]),
        )
        row = conn.execute("SELECT * FROM properties WHERE id = ?", (prop_id,)).fetchone()
        return serialize_property(conn, row)


@router.put("/properties/{property_id}")
def update_property(
    property_id: int,
    payload: PropertyUpdateRequest,
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    with get_conn() as conn:
        row = conn.execute("SELECT * FROM properties WHERE id = ?", (property_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Property not found")
        if row["owner_id"] != current_user["id"]:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not property owner")

        updates: dict[str, Any] = {}
        for k, v in payload.model_dump().items():
            if v is not None:
                if k == "features":
                    updates["features_json"] = json.dumps(v)
                elif k == "is_available":
                    updates["is_available"] = 1 if v else 0
                else:
                    updates[k] = v

        if updates:
            cols = ", ".join(f"{k} = ?" for k in updates)
            conn.execute(f"UPDATE properties SET {cols} WHERE id = ?", list(updates.values()) + [property_id])
        updated = conn.execute("SELECT * FROM properties WHERE id = ?", (property_id,)).fetchone()
        return serialize_property(conn, updated)


@router.delete("/properties/{property_id}")
def delete_property(
    property_id: int,
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    with get_conn() as conn:
        row = conn.execute("SELECT * FROM properties WHERE id = ?", (property_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Property not found")
        if row["owner_id"] != current_user["id"] and current_user.get("role") != "admin":
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not property owner")
        conn.execute("DELETE FROM properties WHERE id = ?", (property_id,))
        conn.execute(
            "UPDATE users SET total_listings = CASE WHEN total_listings > 0 THEN total_listings - 1 ELSE 0 END, updated_at = ? WHERE id = ?",
            (now_iso(), row["owner_id"]),
        )

    media_dir = get_media_dir()
    shutil.rmtree(media_dir / "properties" / str(property_id), ignore_errors=True)
    shutil.rmtree(media_dir / "evidence" / str(property_id), ignore_errors=True)
    return {"deleted": True, "id": property_id}


@router.post("/properties/{property_id}/images")
async def upload_property_images(
    property_id: int,
    files: list[UploadFile] = File(...),
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    with get_conn() as conn:
        row = conn.execute("SELECT * FROM properties WHERE id = ?", (property_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Property not found")
        if row["owner_id"] != current_user["id"]:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not property owner")

    prop_dir = get_media_dir() / "properties" / str(property_id)
    prop_dir.mkdir(parents=True, exist_ok=True)
    saved_urls: list[str] = []
    ts = now_iso()

    for upload in files:
        content = await upload.read()
        if len(content) > 10 * 1024 * 1024:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="File exceeds 10 MB limit")
        ext = Path(upload.filename or "photo.jpg").suffix.lower() or ".jpg"
        fname = f"{uuid.uuid4().hex[:12]}{ext}"
        (prop_dir / fname).write_bytes(content)
        url = f"/media/properties/{property_id}/{fname}"
        saved_urls.append(url)
        with get_conn() as conn:
            conn.execute(
                "INSERT INTO property_images (property_id, url, caption, media_type, created_at) VALUES (?, ?, ?, 'image', ?)",
                (property_id, url, upload.filename or "", ts),
            )

    return {"property_id": property_id, "uploaded": saved_urls}


@router.post("/listing-evidence")
async def upload_listing_evidence(
    property_id: int = Form(...),
    file: UploadFile = File(...),
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    content = await file.read()
    if len(content) > 10 * 1024 * 1024:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Document exceeds 10 MB limit")

    ev_dir = get_media_dir() / "evidence" / str(property_id)
    ev_dir.mkdir(parents=True, exist_ok=True)
    ext = Path(file.filename or "doc.pdf").suffix.lower() or ".pdf"
    ref = f"EVD-{uuid.uuid4().hex[:8].upper()}"
    file_path = ev_dir / f"{ref}{ext}"
    file_path.write_bytes(content)

    with get_conn() as conn:
        conn.execute(
            """
            INSERT INTO listing_evidence (reference, property_id, user_id, filename, file_path, created_at)
            VALUES (?, ?, ?, ?, ?, ?)
            """,
            (ref, property_id, current_user["id"], file.filename or f"{ref}{ext}", str(file_path), now_iso()),
        )

    return {"reference": ref, "status": "received_for_review"}
