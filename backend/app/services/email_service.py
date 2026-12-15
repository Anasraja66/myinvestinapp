"""Transactional & daily property alert email delivery optimized for Gmail Primary."""

from __future__ import annotations

import html
import os
import secrets
import smtplib
from datetime import datetime, timedelta, timezone
from email.message import EmailMessage
from email.utils import formataddr, make_msgid, parseaddr
from typing import Any, Optional

from ..core.database import get_conn, now_iso
from .serializers import serialize_property


def _smtp_config() -> dict[str, Any]:
    host = os.getenv("SMTP_HOST", "").strip()
    port = int(os.getenv("SMTP_PORT", "587"))
    user = os.getenv("SMTP_USER", "").strip()
    password = os.getenv("SMTP_PASS", "").strip()
    raw_from = os.getenv("SMTP_FROM", "").strip() or user or "alerts@myinvestin.co.uk"
    display_name, addr = parseaddr(raw_from)
    if not addr:
        addr = user or "alerts@myinvestin.co.uk"
    if not display_name:
        display_name = "MyInvestIn"
    reply_to = os.getenv("SMTP_REPLY_TO", "").strip() or addr
    use_ssl = os.getenv("SMTP_USE_SSL", "0").strip() == "1" or port == 465
    return {
        "host": host,
        "port": port,
        "user": user,
        "password": password,
        "from_name": display_name,
        "from_addr": addr,
        "reply_to": reply_to,
        "use_ssl": use_ssl,
    }


def _app_url() -> str:
    return os.getenv("APP_PUBLIC_URL", "https://myinvestin.co.uk").rstrip("/")


def _api_url() -> str:
    return os.getenv("API_PUBLIC_URL", "https://myinvestin-api.onrender.com").rstrip("/")


def _log_email(
    user_id: Optional[str],
    to_email: str,
    email_type: str,
    subject: str,
    status: str,
    detail: str = "",
) -> None:
    try:
        with get_conn() as conn:
            conn.execute(
                """
                INSERT INTO email_logs (user_id, to_email, email_type, subject, status, detail, created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """,
                (user_id, to_email, email_type, subject, status, detail[:400], now_iso()),
            )
    except Exception:
        pass


def send_email_message(
    *,
    to_email: str,
    subject: str,
    text_body: str,
    html_body: str,
    email_type: str,
    user_id: Optional[str] = None,
    unsubscribe_url: Optional[str] = None,
) -> tuple[bool, str]:
    """Send a multipart/alternative email and record delivery status in email_logs."""
    cfg = _smtp_config()
    if not cfg["host"]:
        _log_email(
            user_id,
            to_email,
            email_type,
            subject,
            "skipped_no_smtp",
            "Configure SMTP_HOST, SMTP_USER, and SMTP_PASS to enable live Gmail delivery.",
        )
        return False, "skipped_no_smtp"

    msg = EmailMessage()
    domain = cfg["from_addr"].split("@")[-1] if "@" in cfg["from_addr"] else "myinvestin.co.uk"
    msg["Message-ID"] = make_msgid(domain=domain)
    msg["Subject"] = subject
    msg["From"] = formataddr((cfg["from_name"], cfg["from_addr"]))
    msg["To"] = to_email
    msg["Reply-To"] = cfg["reply_to"]
    msg["X-Auto-Response-Suppress"] = "OOF, AutoReply"
    if unsubscribe_url:
        msg["List-Unsubscribe"] = f"<{unsubscribe_url}>"
        msg["List-Unsubscribe-Post"] = "List-Unsubscribe=One-Click"

    msg.set_content(text_body)
    msg.add_alternative(html_body, subtype="html")

    try:
        if cfg["use_ssl"]:
            with smtplib.SMTP_SSL(cfg["host"], cfg["port"], timeout=12) as smtp:
                if cfg["user"] and cfg["password"]:
                    smtp.login(cfg["user"], cfg["password"])
                smtp.send_message(msg)
        else:
            with smtplib.SMTP(cfg["host"], cfg["port"], timeout=12) as smtp:
                smtp.ehlo()
                smtp.starttls()
                smtp.ehlo()
                if cfg["user"] and cfg["password"]:
                    smtp.login(cfg["user"], cfg["password"])
                smtp.send_message(msg)
        _log_email(user_id, to_email, email_type, subject, "sent")
        return True, "sent"
    except Exception as exc:
        _log_email(user_id, to_email, email_type, subject, "failed", str(exc))
        return False, "failed"


def _wrap_primary_html(
    *,
    greeting: str,
    intro: str,
    cta_label: str,
    cta_url: str,
    body_html: str = "",
    footer_note: str = "",
    unsubscribe_url: Optional[str] = None,
) -> str:
    """Clean, single-column OpenRent-style layout optimized for Gmail Primary tab."""
    unsub_part = (
        f' • <a href="{html.escape(unsubscribe_url)}" style="color:#64748b;">Unsubscribe</a>'
        if unsubscribe_url
        else ""
    )
    return f"""<!DOCTYPE html>
<html lang="en">
<head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1.0"></head>
<body style="margin:0;padding:0;background-color:#f8fafc;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#0f172a;">
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background-color:#f8fafc;padding:24px 12px;">
    <tr>
      <td align="center">
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="max-width:580px;background:#ffffff;border:1px solid #e2e8f0;border-top:4px solid #08788a;border-radius:10px;overflow:hidden;">
          <tr>
            <td style="padding:22px 26px 8px 26px;text-align:center;">
              <span style="font-size:22px;font-weight:800;color:#0f172a;letter-spacing:-0.4px;">my<span style="color:#08788a;">invest</span><span style="color:#cba135;">in</span></span>
            </td>
          </tr>
          <tr>
            <td style="padding:14px 26px 24px 26px;font-size:15px;line-height:1.55;color:#1e293b;">
              <p style="margin:0 0 12px 0;">{html.escape(greeting)}</p>
              <p style="margin:0 0 18px 0;">{html.escape(intro)}</p>
              <div style="text-align:center;margin:18px 0 22px 0;">
                <a href="{html.escape(cta_url)}" style="display:inline-block;background-color:#08788a;color:#ffffff;text-decoration:none;font-weight:700;font-size:14px;padding:12px 22px;border-radius:8px;">{html.escape(cta_label)}</a>
              </div>
              {body_html}
              <p style="margin:22px 0 0 0;font-size:12px;color:#64748b;border-top:1px solid #e2e8f0;padding-top:14px;">
                {html.escape(footer_note)}{unsub_part}
              </p>
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>"""


def ensure_user_alert_pref(conn: Any, user_id: str, city: str = "London") -> dict[str, Any]:
    """Create default daily property alert preference for a user if missing."""
    row = conn.execute("SELECT * FROM email_alerts WHERE user_id = ?", (user_id,)).fetchone()
    if row:
        return dict(row)
    ts = now_iso()
    token = secrets.token_urlsafe(24)
    conn.execute(
        """
        INSERT INTO email_alerts (
            user_id, city, listing_intent, max_price, min_bedrooms,
            frequency, unsubscribe_token, last_sent_at, created_at, updated_at
        ) VALUES (?, ?, 'sale', NULL, 0, 'daily', ?, NULL, ?, ?)
        """,
        (user_id, city, token, ts, ts),
    )
    return dict(conn.execute("SELECT * FROM email_alerts WHERE user_id = ?", (user_id,)).fetchone())


def send_welcome_email(user_id: str, email: str, name: str) -> tuple[bool, str]:
    first = (name or "Investor").strip().split()[0]
    app_url = _app_url()
    subject = f"Welcome to MyInvestIn, {first}"
    text_body = (
        f"Hi {first},\n\n"
        "Your MyInvestIn account is ready. You can browse verified UK & Dubai properties, "
        "calculate SDLT & yields, and receive daily property matches.\n\n"
        f"Open MyInvestIn: {app_url}\n\n"
        "MyInvestIn Support\n"
        "support@myinvestin.co.uk"
    )
    html_body = _wrap_primary_html(
        greeting=f"Hi {first},",
        intro=(
            "Your MyInvestIn account is now active. You can browse verified UK & Dubai "
            "properties, run AI deal valuations, and manage your daily search alerts."
        ),
        cta_label="Explore Properties",
        cta_url=app_url,
        footer_note="You are receiving this account notice because you registered on MyInvestIn.",
    )
    return send_email_message(
        to_email=email,
        subject=subject,
        text_body=text_body,
        html_body=html_body,
        email_type="welcome",
        user_id=user_id,
    )


def send_login_alert_email(user_id: str, email: str, name: str) -> tuple[bool, str]:
    first = (name or "there").strip().split()[0]
    app_url = _app_url()
    ts_readable = datetime.now(timezone.utc).strftime("%d %b %Y, %H:%M UTC")
    subject = "New sign-in to your MyInvestIn account"
    text_body = (
        f"Hi {first},\n\n"
        f"We noticed a new sign-in to your MyInvestIn account ({email}) on {ts_readable}.\n\n"
        "If this was you, no action is needed. If you did not sign in, please change your password "
        "inside Profile -> Edit Profile -> Change Password or contact support@myinvestin.co.uk.\n\n"
        f"MyInvestIn: {app_url}"
    )
    html_body = _wrap_primary_html(
        greeting=f"Hi {first},",
        intro=(
            f"We noticed a new sign-in to your MyInvestIn account ({email}) on {ts_readable}. "
            "If this was you, no further action is needed."
        ),
        cta_label="Open MyInvestIn",
        cta_url=app_url,
        footer_note="Security notification for your MyInvestIn account. If this was not you, update your password immediately.",
    )
    return send_email_message(
        to_email=email,
        subject=subject,
        text_body=text_body,
        html_body=html_body,
        email_type="login_alert",
        user_id=user_id,
    )


def send_reset_code_email(user_id: str, email: str, code: str) -> tuple[bool, str]:
    subject = "Your MyInvestIn password reset code"
    text_body = (
        f"Your MyInvestIn password reset code is: {code}\n\n"
        "This code expires in 15 minutes. If you did not request a password reset, please ignore this message."
    )
    html_body = _wrap_primary_html(
        greeting="Hi,",
        intro=f"Use this 6-digit verification code to reset your MyInvestIn password: {code}",
        cta_label="Open MyInvestIn",
        cta_url=_app_url(),
        footer_note="This verification code expires in 15 minutes.",
    )
    return send_email_message(
        to_email=email,
        subject=subject,
        text_body=text_body,
        html_body=html_body,
        email_type="password_reset",
        user_id=user_id,
    )


def _matching_properties_for_alert(conn: Any, alert: dict[str, Any], limit: int = 5) -> list[dict[str, Any]]:
    clauses = ["is_approved = 1", "is_available = 1"]
    params: list[Any] = []
    city = (alert.get("city") or "").strip()
    if city and city.lower() not in {"all", "all uk & dubai"}:
        clauses.append("LOWER(city) LIKE ?")
        params.append(f"%{city.lower()}%")
    intent = (alert.get("listing_intent") or "sale").strip().lower()
    if intent in {"sale", "rent"}:
        clauses.append("listing_intent = ?")
        params.append(intent)
    if alert.get("max_price") is not None:
        clauses.append("price <= ?")
        params.append(float(alert["max_price"]))
    if (alert.get("min_bedrooms") or 0) > 0:
        clauses.append("bedrooms >= ?")
        params.append(int(alert["min_bedrooms"]))

    sql = f"SELECT * FROM properties WHERE {' AND '.join(clauses)} ORDER BY id DESC LIMIT ?"
    rows = conn.execute(sql, params + [limit]).fetchall()
    return [serialize_property(conn, r) for r in rows]


def send_property_digest_for_user(
    user_row: dict[str, Any],
    alert: dict[str, Any],
    props: list[dict[str, Any]],
    base_api_url: Optional[str] = None,
) -> tuple[bool, str]:
    if not props:
        return False, "no_matches"

    first = (user_row.get("name") or "Investor").strip().split()[0]
    city_label = (alert.get("city") or "UK & Dubai").strip() or "UK & Dubai"
    app_url = _app_url()
    api_url = (base_api_url or _api_url()).rstrip("/")
    unsub_url = f"{api_url}/api/alerts/unsubscribe?token={alert['unsubscribe_token']}"

    subject = f"New properties found for your search: {city_label}"
    lines = [
        f"Hi {first},",
        "",
        f"We found {len(props)} properties matching your saved {city_label} search:",
        "",
    ]
    cards_html: list[str] = []
    for p in props:
        currency_sym = "AED " if str(p.get("currency", "GBP")).upper() == "AED" else "£"
        price_val = f"{currency_sym}{float(p.get('price', 0)):,.0f}"
        if p.get("listing_intent") == "rent":
            price_val += " pcm"
        prop_url = f"{app_url}/property-details?id={p['id']}"
        lines.append(f"- {p['title']} ({p['city']}, {p['postcode']}) - {price_val} -> {prop_url}")

        imgs = p.get("images") or []
        img_src = ""
        if imgs:
            raw_u = imgs[0].get("url", "")
            img_src = raw_u if raw_u.startswith("http") else f"{api_url}{raw_u}"
        img_tag = (
            f'<td width="110" valign="top" style="padding-right:12px;">'
            f'<img src="{html.escape(img_src)}" width="110" height="82" alt="{html.escape(p["title"])}" '
            f'style="display:block;border-radius:8px;object-fit:cover;" /></td>'
            if img_src
            else ""
        )
        cards_html.append(
            f"""<table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="border:1px solid #e2e8f0;border-radius:10px;margin-bottom:12px;background:#ffffff;">
              <tr>
                <td style="padding:12px;">
                  <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                    <tr>
                      {img_tag}
                      <td valign="top">
                        <div style="font-size:15px;font-weight:800;color:#08788a;margin-bottom:4px;">{html.escape(price_val)}</div>
                        <div style="font-size:14px;font-weight:700;color:#0f172a;margin-bottom:4px;">{html.escape(p['title'])}</div>
                        <div style="font-size:12.5px;color:#64748b;margin-bottom:6px;">{p.get('bedrooms', 1)} Bed {html.escape(p.get('type', 'Property'))} • {html.escape(p['city'])} ({html.escape(p['postcode'])})</div>
                        <a href="{html.escape(prop_url)}" style="font-size:12.5px;font-weight:700;color:#08788a;text-decoration:none;">View details &rarr;</a>
                      </td>
                    </tr>
                  </table>
                </td>
              </tr>
            </table>"""
        )

    lines.extend(["", f"View all properties: {app_url}", f"Unsubscribe: {unsub_url}"])
    html_body = _wrap_primary_html(
        greeting=f"Hi {first},",
        intro=f"We found {len(props)} properties that match your saved {city_label} search.",
        cta_label="View All Matching Properties",
        cta_url=app_url,
        body_html="".join(cards_html),
        footer_note=f"Daily search alert for {city_label} from MyInvestIn.",
        unsubscribe_url=unsub_url,
    )
    return send_email_message(
        to_email=user_row["email"],
        subject=subject,
        text_body="\n".join(lines),
        html_body=html_body,
        email_type="daily_digest",
        user_id=user_row["id"],
        unsubscribe_url=unsub_url,
    )


def run_daily_digests(force: bool = False, base_api_url: Optional[str] = None) -> dict[str, int]:
    """Send daily property alert digests to opted-in active users."""
    now = datetime.now(timezone.utc)
    cutoff = now - timedelta(hours=20)
    stats = {"processed": 0, "sent": 0, "skipped_no_smtp": 0, "failed": 0, "skipped_recent_or_empty": 0}

    with get_conn() as conn:
        rows = conn.execute(
            """
            SELECT u.*, a.id AS alert_id, a.city AS alert_city, a.listing_intent AS alert_intent,
                   a.max_price AS alert_max_price, a.min_bedrooms AS alert_min_bedrooms,
                   a.frequency AS alert_frequency, a.unsubscribe_token AS alert_unsub,
                   a.last_sent_at AS alert_last_sent
            FROM users u
            INNER JOIN email_alerts a ON a.user_id = u.id
            WHERE u.is_active = 1 AND a.frequency != 'off'
            """
        ).fetchall()

        for r in rows:
            stats["processed"] += 1
            last_sent = r["alert_last_sent"]
            if not force and last_sent:
                try:
                    if datetime.fromisoformat(last_sent) > cutoff:
                        stats["skipped_recent_or_empty"] += 1
                        continue
                except ValueError:
                    pass

            alert = {
                "city": r["alert_city"],
                "listing_intent": r["alert_intent"],
                "max_price": r["alert_max_price"],
                "min_bedrooms": r["alert_min_bedrooms"],
                "unsubscribe_token": r["alert_unsub"],
            }
            props = _matching_properties_for_alert(conn, alert, limit=5)
            if not props:
                stats["skipped_recent_or_empty"] += 1
                continue

            ok, status_str = send_property_digest_for_user(dict(r), alert, props, base_api_url=base_api_url)
            if ok:
                stats["sent"] += 1
                conn.execute(
                    "UPDATE email_alerts SET last_sent_at = ?, updated_at = ? WHERE id = ?",
                    (now_iso(), now_iso(), r["alert_id"]),
                )
            elif status_str == "skipped_no_smtp":
                stats["skipped_no_smtp"] += 1
            else:
                stats["failed"] += 1

    return stats
