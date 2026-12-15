"""Saved properties, inquiries, reports, notifications, subscriptions, and waitlist."""

from __future__ import annotations

import os
import uuid
from typing import Any, Optional

import httpx
from fastapi import APIRouter, Depends, HTTPException, Query, Request, status
from fastapi.responses import HTMLResponse

from pydantic import BaseModel, Field

from ..core.database import get_conn, now_iso
from ..core.security import get_current_user, get_optional_user
from ..schemas.engagement import (
    GuestInquiryRequest,
    IAPVerifyRequest,
    ReportRequest,
    SavePropertyRequest,
    StripeCheckoutRequest,
    WaitlistRequest,
)
from ..services.email_service import (
    _matching_properties_for_alert,
    ensure_user_alert_pref,
    send_property_digest_for_user,
)
from ..services.serializers import serialize_property

router = APIRouter(prefix="/api", tags=["Engagement & Billing"])

SUBSCRIPTION_PLANS: list[dict[str, Any]] = [
    {
        "id": "starter",
        "name": "Starter",
        "role_target": "investor",
        "amount": 1000,
        "currency": "gbp",
        "interval": "month",
        "interval_count": 1,
        "tax_behavior": "inclusive",
        "badge": None,
        "subtitle": "Perfect for investors",
        "features": ["Unlimited property browsing", "5 AI Finder valuations / month", "Mortgage & SDLT calculators"],
    },
    {
        "id": "business",
        "name": "Business",
        "role_target": "investor",
        "amount": 2900,
        "currency": "gbp",
        "interval": "month",
        "interval_count": 1,
        "tax_behavior": "inclusive",
        "badge": "Most Popular",
        "subtitle": "Most popular",
        "features": ["Unlimited AI Property Finder", "BMV & yield deal alerts", "HM Land Registry comparables", "Priority agent support"],
    },
    {
        "id": "pro",
        "name": "Pro",
        "role_target": "investor",
        "amount": 4900,
        "currency": "gbp",
        "interval": "month",
        "interval_count": 1,
        "tax_behavior": "inclusive",
        "badge": "Best Value",
        "subtitle": "For serious investors",
        "features": ["Everything in Business", "Off-market sourcing feed", "Bulk CSV/PDF deal exports", "Dedicated account manager"],
    },
    {
        "id": "agent_pro",
        "name": "Agent Growth",
        "role_target": "agent",
        "amount": 5900,
        "currency": "gbp",
        "interval": "month",
        "interval_count": 1,
        "tax_behavior": "inclusive",
        "badge": "Most Popular",
        "subtitle": "For estate agents & sourcers",
        "features": ["Unlimited verified listings", "Featured placement in search", "Direct buyer lead CRM", "Agency branding badge"],
    },
]


@router.get("/saved-properties")
@router.get("/saved-properties/")
def list_saved_properties(current_user: dict[str, Any] = Depends(get_current_user)) -> list[dict[str, Any]]:
    with get_conn() as conn:
        rows = conn.execute(
            """
            SELECT p.* FROM properties p
            INNER JOIN saved_properties s ON s.property_id = p.id
            WHERE s.user_id = ?
            ORDER BY s.created_at DESC
            """,
            (current_user["id"],),
        ).fetchall()
        return [serialize_property(conn, r) for r in rows]


@router.post("/saved-properties")
def save_property(
    payload: SavePropertyRequest,
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    with get_conn() as conn:
        if not conn.execute("SELECT id FROM properties WHERE id = ?", (payload.property_id,)).fetchone():
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Property not found")
        conn.execute(
            "INSERT OR IGNORE INTO saved_properties (user_id, property_id, created_at) VALUES (?, ?, ?)",
            (current_user["id"], payload.property_id, now_iso()),
        )
    return {"success": True, "property_id": payload.property_id}


@router.delete("/saved-properties/{property_id}")
def unsave_property(
    property_id: int,
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    with get_conn() as conn:
        conn.execute(
            "DELETE FROM saved_properties WHERE user_id = ? AND property_id = ?",
            (current_user["id"], property_id),
        )
    return {"success": True, "property_id": property_id}


@router.post("/inquiries/guest", status_code=status.HTTP_201_CREATED)
def submit_inquiry(
    payload: GuestInquiryRequest,
    current_user: Optional[dict[str, Any]] = Depends(get_optional_user),
) -> dict[str, Any]:
    lead_id = f"LEAD-{uuid.uuid4().hex[:8].upper()}"
    ts = now_iso()
    with get_conn() as conn:
        prop = conn.execute("SELECT id, title, owner_id FROM properties WHERE id = ?", (payload.property_id,)).fetchone()
        if not prop:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Property not found")
        conn.execute(
            """
            INSERT INTO inquiries (
                lead_id, property_id, user_id, buyer_name, buyer_phone,
                buyer_email, message, contact_preference, status, created_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'new', ?)
            """,
            (
                lead_id, payload.property_id, current_user["id"] if current_user else None,
                payload.buyer_name.strip(), payload.buyer_phone.strip(), payload.buyer_email,
                payload.message.strip(), payload.contact_preference, ts,
            ),
        )
        conn.execute(
            "INSERT INTO notifications (user_id, category, title, subtitle, is_read, created_at) VALUES (?, 'message', ?, ?, 0, ?)",
            (prop["owner_id"], "New viewing enquiry", f"{payload.buyer_name} enquired about {prop['title']}", ts),
        )
    return {"lead_id": lead_id, "status": "submitted"}


@router.get("/inquiries/my-leads")
def my_leads(current_user: dict[str, Any] = Depends(get_current_user)) -> list[dict[str, Any]]:
    with get_conn() as conn:
        rows = conn.execute(
            """
            SELECT i.*, p.title AS property_title, p.city AS property_city, p.price AS property_price
            FROM inquiries i
            INNER JOIN properties p ON p.id = i.property_id
            WHERE i.user_id = ? OR p.owner_id = ?
            ORDER BY i.id DESC
            """,
            (current_user["id"], current_user["id"]),
        ).fetchall()
        return [dict(r) for r in rows]


class LeadReplyPayload(BaseModel):
    reply_text: str = Field(min_length=2)


@router.patch("/inquiries/{lead_id}/reply")
def reply_to_lead(
    lead_id: str,
    payload: LeadReplyPayload,
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    """Allow listing owner/agent or admin to reply to a buyer enquiry."""
    with get_conn() as conn:
        row = conn.execute(
            """
            SELECT i.lead_id, i.user_id AS buyer_user_id, p.owner_id, p.title
            FROM inquiries i
            INNER JOIN properties p ON p.id = i.property_id
            WHERE i.lead_id = ?
            """,
            (lead_id,),
        ).fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="Lead not found")
        if row["owner_id"] != current_user["id"] and current_user.get("role") != "admin":
            raise HTTPException(status_code=403, detail="Only listing owner/agent can reply")
        conn.execute(
            "UPDATE inquiries SET status = 'replied', reply_text = ? WHERE lead_id = ?",
            (payload.reply_text.strip(), lead_id),
        )
        if row["buyer_user_id"]:
            conn.execute(
                "INSERT INTO notifications (user_id, category, title, subtitle, is_read, created_at) VALUES (?, 'message', ?, ?, 0, ?)",
                (row["buyer_user_id"], "Enquiry reply received", f"Update on {row['title']}: {payload.reply_text.strip()[:70]}", now_iso()),
            )
    return {"lead_id": lead_id, "status": "replied", "reply_text": payload.reply_text.strip()}


@router.post("/reports", status_code=status.HTTP_201_CREATED)
def report_listing(payload: ReportRequest) -> dict[str, Any]:
    ref = f"RPT-{uuid.uuid4().hex[:8].upper()}"
    with get_conn() as conn:
        conn.execute(
            "INSERT INTO reports (reference, property_id, reason, created_at) VALUES (?, ?, ?, ?)",
            (ref, payload.property_id, payload.reason.strip(), now_iso()),
        )
    return {"reference": ref, "status": "received"}


@router.get("/notifications")
def list_notifications(current_user: Optional[dict[str, Any]] = Depends(get_optional_user)) -> list[dict[str, Any]]:
    with get_conn() as conn:
        if current_user:
            rows = conn.execute(
                "SELECT * FROM notifications WHERE user_id IS NULL OR user_id = ? ORDER BY id DESC",
                (current_user["id"],),
            ).fetchall()
        else:
            rows = conn.execute("SELECT * FROM notifications WHERE user_id IS NULL ORDER BY id DESC").fetchall()
        return [dict(r) for r in rows]


@router.patch("/notifications/read-all")
def mark_all_notifications_read(
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    with get_conn() as conn:
        conn.execute(
            "UPDATE notifications SET is_read = 1 WHERE user_id = ?",
            (current_user["id"],),
        )
    return {"success": True}


@router.patch("/notifications/{notif_id}/read")
def mark_notification_read(
    notif_id: int,
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    with get_conn() as conn:
        row = conn.execute("SELECT id, user_id FROM notifications WHERE id = ?", (notif_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Notification not found")
        if row["user_id"] is not None and row["user_id"] != current_user["id"]:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Cannot update another user's notification")
        conn.execute("UPDATE notifications SET is_read = 1 WHERE id = ?", (notif_id,))
    return {"success": True, "id": notif_id}


@router.get("/stripe/catalog")
def stripe_catalog() -> list[dict[str, Any]]:
    return SUBSCRIPTION_PLANS


@router.post("/stripe/checkout")
def stripe_checkout(
    payload: StripeCheckoutRequest,
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    plan = next((p for p in SUBSCRIPTION_PLANS if p["id"] == payload.plan_id), SUBSCRIPTION_PLANS[1])
    stripe_key = os.getenv("STRIPE_SECRET_KEY", "").strip()
    app_url = os.getenv("APP_PUBLIC_URL", "https://myinvestin.co.uk").rstrip("/")

    if stripe_key:
        try:
            res = httpx.post(
                "https://api.stripe.com/v1/checkout/sessions",
                auth=(stripe_key, ""),
                data={
                    "mode": "subscription",
                    "customer_email": current_user["email"],
                    "success_url": f"{app_url}/?checkout=success&plan={plan['id']}",
                    "cancel_url": f"{app_url}/?checkout=cancelled",
                    "line_items[0][price_data][currency]": plan["currency"],
                    "line_items[0][price_data][unit_amount]": str(plan["amount"]),
                    "line_items[0][price_data][recurring][interval]": plan["interval"],
                    "line_items[0][price_data][product_data][name]": f"MyInvestIn {plan['name']}",
                    "line_items[0][quantity]": "1",
                    "metadata[user_id]": current_user["id"],
                    "metadata[plan_id]": plan["id"],
                },
                timeout=12.0,
            )
            if res.status_code in {200, 201}:
                session = res.json()
                return {
                    "live": True,
                    "checkout_url": session.get("url", ""),
                    "plan": plan,
                }
        except Exception:
            pass

    return {
        "live": False,
        "checkout_url": "",
        "message": "Live billing requires STRIPE_SECRET_KEY on backend or Google Play / Apple IAP.",
        "plan": plan,
    }


@router.post("/subscriptions/verify-iap")
def verify_iap(
    payload: IAPVerifyRequest,
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    with get_conn() as conn:
        conn.execute(
            "UPDATE users SET subscription_status = 'active', subscription_plan = ?, updated_at = ? WHERE id = ?",
            (payload.product_id, now_iso(), current_user["id"]),
        )
    return {"verified": True, "platform": payload.platform, "subscription_status": "active", "plan": payload.product_id}


@router.post("/waitlist")
def join_waitlist(payload: WaitlistRequest) -> dict[str, Any]:
    with get_conn() as conn:
        conn.execute(
            "INSERT OR IGNORE INTO waitlist (email, consent, created_at) VALUES (?, ?, ?)",
            (payload.email.strip().lower(), 1 if payload.consent else 0, now_iso()),
        )
    return {"success": True}


class EmailAlertUpdateRequest(BaseModel):
    city: str = Field(default="London", min_length=1, max_length=80)
    listing_intent: str = Field(default="sale", pattern="^(sale|rent|all)$")
    max_price: Optional[float] = Field(default=None, ge=0)
    min_bedrooms: int = Field(default=0, ge=0, le=15)
    frequency: str = Field(default="daily", pattern="^(daily|off)$")


@router.get("/alerts/preferences")
def get_alert_preferences(current_user: dict[str, Any] = Depends(get_current_user)) -> dict[str, Any]:
    with get_conn() as conn:
        pref = ensure_user_alert_pref(conn, current_user["id"])
    return {
        "city": pref["city"],
        "listing_intent": pref["listing_intent"],
        "max_price": pref["max_price"],
        "min_bedrooms": pref["min_bedrooms"],
        "frequency": pref["frequency"],
        "email": current_user["email"],
        "last_sent_at": pref.get("last_sent_at"),
    }


@router.put("/alerts/preferences")
def update_alert_preferences(
    payload: EmailAlertUpdateRequest,
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    with get_conn() as conn:
        ensure_user_alert_pref(conn, current_user["id"])
        conn.execute(
            """
            UPDATE email_alerts
            SET city = ?, listing_intent = ?, max_price = ?, min_bedrooms = ?, frequency = ?, updated_at = ?
            WHERE user_id = ?
            """,
            (
                payload.city.strip(),
                payload.listing_intent,
                payload.max_price,
                payload.min_bedrooms,
                payload.frequency,
                now_iso(),
                current_user["id"],
            ),
        )
        pref = dict(
            conn.execute("SELECT * FROM email_alerts WHERE user_id = ?", (current_user["id"],)).fetchone()
        )
    return {
        "city": pref["city"],
        "listing_intent": pref["listing_intent"],
        "max_price": pref["max_price"],
        "min_bedrooms": pref["min_bedrooms"],
        "frequency": pref["frequency"],
        "email": current_user["email"],
        "last_sent_at": pref.get("last_sent_at"),
    }


@router.post("/alerts/send-test")
def send_test_property_alert(
    request: Request,
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    with get_conn() as conn:
        alert = ensure_user_alert_pref(conn, current_user["id"])
        props = _matching_properties_for_alert(conn, alert, limit=5)
    if not props:
        return {"sent": False, "status": "no_matches", "matched_count": 0, "to_email": current_user["email"]}

    base_url = str(request.base_url).rstrip("/")
    ok, status_str = send_property_digest_for_user(current_user, alert, props, base_api_url=base_url)
    return {
        "sent": ok,
        "status": status_str,
        "matched_count": len(props),
        "to_email": current_user["email"],
    }


@router.get("/alerts/unsubscribe", response_class=HTMLResponse)
def unsubscribe_alerts(token: str = Query(..., min_length=8)) -> HTMLResponse:
    with get_conn() as conn:
        row = conn.execute("SELECT id FROM email_alerts WHERE unsubscribe_token = ?", (token,)).fetchone()
        if row:
            conn.execute(
                "UPDATE email_alerts SET frequency = 'off', updated_at = ? WHERE id = ?",
                (now_iso(), row["id"]),
            )
    return HTMLResponse(
        """<!DOCTYPE html>
<html lang="en">
<head><meta charset="UTF-8"><title>MyInvestIn Email Preferences</title></head>
<body style="font-family:system-ui,sans-serif;background:#f8fafc;padding:40px;text-align:center;color:#0f172a;">
  <div style="max-width:460px;margin:0 auto;background:#fff;padding:28px;border-radius:14px;border:1px solid #e2e8f0;">
    <h2 style="color:#08788a;margin-top:0;">Daily property alerts paused</h2>
    <p style="color:#475569;">You have been unsubscribed from MyInvestIn daily property alert emails. You can re-enable them anytime inside the app under Profile &rarr; Daily Property Emails.</p>
  </div>
</body>
</html>"""
    )
