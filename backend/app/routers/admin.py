"""Admin moderation, user verification, reports, and platform analytics endpoints."""

from __future__ import annotations

from typing import Any

from fastapi import APIRouter, Depends, HTTPException, Request, status
from pydantic import BaseModel

from ..core.database import get_conn, now_iso
from ..core.security import get_current_user
from ..services.email_service import run_daily_digests
from ..services.serializers import safe_user_dict, serialize_property

router = APIRouter(prefix="/api/admin", tags=["Admin Dashboard"])


def require_admin(current_user: dict[str, Any] = Depends(get_current_user)) -> dict[str, Any]:
    """Ensure the caller holds the admin role."""
    if current_user.get("role") != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Admin privileges required",
        )
    return current_user


class ApprovalUpdate(BaseModel):
    is_approved: bool
    is_featured: bool | None = None
    status: str | None = None


class VerifyUserUpdate(BaseModel):
    agent_verified: bool | None = None
    proof_verified: bool | None = None
    is_active: bool | None = None


class LeadReplyUpdate(BaseModel):
    reply_text: str


@router.get("/overview")
def admin_overview(_: dict[str, Any] = Depends(require_admin)) -> dict[str, Any]:
    with get_conn() as conn:
        users_count = conn.execute("SELECT COUNT(*) FROM users").fetchone()[0]
        agents_count = conn.execute("SELECT COUNT(*) FROM users WHERE role IN ('agent', 'owner')").fetchone()[0]
        total_props = conn.execute("SELECT COUNT(*) FROM properties").fetchone()[0]
        live_props = conn.execute("SELECT COUNT(*) FROM properties WHERE is_approved = 1").fetchone()[0]
        pending_props = conn.execute("SELECT COUNT(*) FROM properties WHERE is_approved = 0").fetchone()[0]
        inquiries_count = conn.execute("SELECT COUNT(*) FROM inquiries").fetchone()[0]
        reports_count = conn.execute("SELECT COUNT(*) FROM reports").fetchone()[0]
        evidence_count = conn.execute("SELECT COUNT(*) FROM listing_evidence").fetchone()[0]
    return {
        "total_users": users_count,
        "agents_and_owners": agents_count,
        "total_properties": total_props,
        "live_properties": live_props,
        "pending_properties": pending_props,
        "total_inquiries": inquiries_count,
        "total_reports": reports_count,
        "evidence_uploads": evidence_count,
    }


@router.get("/users")
def admin_list_users(_: dict[str, Any] = Depends(require_admin)) -> list[dict[str, Any]]:
    with get_conn() as conn:
        rows = conn.execute("SELECT * FROM users ORDER BY created_at DESC").fetchall()
        return [safe_user_dict(r) for r in rows]


@router.patch("/users/{user_id}")
def admin_update_user(
    user_id: str,
    payload: VerifyUserUpdate,
    _: dict[str, Any] = Depends(require_admin),
) -> dict[str, Any]:
    updates: dict[str, Any] = {}
    if payload.agent_verified is not None:
        updates["agent_verified"] = 1 if payload.agent_verified else 0
    if payload.proof_verified is not None:
        updates["proof_verified"] = 1 if payload.proof_verified else 0
    if payload.is_active is not None:
        updates["is_active"] = 1 if payload.is_active else 0
    if updates:
        updates["updated_at"] = now_iso()
        cols = ", ".join(f"{k} = ?" for k in updates)
        with get_conn() as conn:
            conn.execute(f"UPDATE users SET {cols} WHERE id = ?", list(updates.values()) + [user_id])
            row = conn.execute("SELECT * FROM users WHERE id = ?", (user_id,)).fetchone()
            if not row:
                raise HTTPException(status_code=404, detail="User not found")
            return safe_user_dict(row)
    raise HTTPException(status_code=400, detail="No updates supplied")


@router.get("/properties")
def admin_list_properties(_: dict[str, Any] = Depends(require_admin)) -> list[dict[str, Any]]:
    with get_conn() as conn:
        rows = conn.execute("SELECT * FROM properties ORDER BY id DESC").fetchall()
        return [serialize_property(conn, r) for r in rows]


@router.patch("/properties/{property_id}/approval")
def admin_approve_property(
    property_id: int,
    payload: ApprovalUpdate,
    _: dict[str, Any] = Depends(require_admin),
) -> dict[str, Any]:
    with get_conn() as conn:
        row = conn.execute("SELECT * FROM properties WHERE id = ?", (property_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="Property not found")
        new_status = payload.status or ("live" if payload.is_approved else "pending_review")
        featured_val = row["is_featured"] if payload.is_featured is None else (1 if payload.is_featured else 0)
        conn.execute(
            "UPDATE properties SET is_approved = ?, is_featured = ?, status = ? WHERE id = ?",
            (1 if payload.is_approved else 0, featured_val, new_status, property_id),
        )
        updated = conn.execute("SELECT * FROM properties WHERE id = ?", (property_id,)).fetchone()
        return serialize_property(conn, updated)


@router.get("/reports")
def admin_list_reports(_: dict[str, Any] = Depends(require_admin)) -> list[dict[str, Any]]:
    with get_conn() as conn:
        rows = conn.execute(
            """
            SELECT r.*, p.title AS property_title, p.city AS property_city
            FROM reports r
            LEFT JOIN properties p ON p.id = r.property_id
            ORDER BY r.id DESC
            """
        ).fetchall()
        return [dict(r) for r in rows]


@router.get("/evidence")
def admin_list_evidence(_: dict[str, Any] = Depends(require_admin)) -> list[dict[str, Any]]:
    with get_conn() as conn:
        rows = conn.execute(
            """
            SELECT e.*, u.name AS user_name, u.email AS user_email, p.title AS property_title
            FROM listing_evidence e
            LEFT JOIN users u ON u.id = e.user_id
            LEFT JOIN properties p ON p.id = e.property_id
            ORDER BY e.id DESC
            """
        ).fetchall()
        return [dict(r) for r in rows]


@router.post("/alerts/send-digests")
def admin_send_daily_digests(
    request: Request,
    _: dict[str, Any] = Depends(require_admin),
) -> dict[str, int]:
    """Trigger daily property alert email digests for all opted-in users."""
    return run_daily_digests(force=True, base_api_url=str(request.base_url).rstrip("/"))


@router.get("/email-logs")
def admin_email_logs(_: dict[str, Any] = Depends(require_admin)) -> list[dict[str, Any]]:
    with get_conn() as conn:
        rows = conn.execute(
            "SELECT * FROM email_logs ORDER BY id DESC LIMIT 50"
        ).fetchall()
        return [dict(r) for r in rows]
