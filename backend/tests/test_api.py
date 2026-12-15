"""End-to-end API tests for MyInvestIn FastAPI backend."""

from __future__ import annotations

import os
from pathlib import Path

import pytest
from fastapi.testclient import TestClient


@pytest.fixture()
def client(tmp_path: Path):
    db_file = tmp_path / "test_myinvestin.db"
    media_dir = tmp_path / "media"
    os.environ["MYINVESTIN_DB_PATH"] = str(db_file)
    os.environ["MYINVESTIN_MEDIA_DIR"] = str(media_dir)
    os.environ["MYINVESTIN_ENABLE_SCHEDULER"] = "0"
    from app.core.database import init_db
    from app.main import app

    init_db()
    with TestClient(app) as test_client:
        yield test_client


def test_health_and_seeded_properties_redact_pii(client: TestClient):
    r = client.get("/api/health")
    assert r.status_code == 200
    assert r.json()["status"] == "ok"

    res = client.get("/api/properties/?listing_intent=sale&limit=12&skip=0")
    assert res.status_code == 200
    data = res.json()
    assert data["total"] >= 5
    first = data["items"][0]
    assert "owner" in first
    for forbidden in ("password_hash", "government_id_number", "residential_address", "firebase_uid"):
        assert forbidden not in first["owner"]


def test_auth_save_inquiry_and_listing_flow(client: TestClient):
    reg = client.post(
        "/api/auth/register",
        json={
            "email": "test.investor@example.com",
            "password": "Password123",
            "name": "Test Investor",
            "phone": "+447700900111",
            "role": "buyer",
        },
    )
    assert reg.status_code == 201
    token = reg.json()["access_token"]
    headers = {"Authorization": f"Bearer {token}"}

    me = client.get("/api/auth/me", headers=headers)
    assert me.status_code == 200
    assert me.json()["email"] == "test.investor@example.com"

    # Save and unsave property
    save = client.post("/api/saved-properties", json={"property_id": 1}, headers=headers)
    assert save.status_code == 200
    saved_list = client.get("/api/saved-properties", headers=headers)
    assert any(p["id"] == 1 for p in saved_list.json())

    # Submit inquiry and verify leads
    inq = client.post(
        "/api/inquiries/guest",
        json={
            "property_id": 1,
            "buyer_name": "Test Investor",
            "buyer_phone": "+447700900111",
            "message": "Interested in viewing this weekend.",
        },
        headers=headers,
    )
    assert inq.status_code == 201
    leads = client.get("/api/inquiries/my-leads", headers=headers)
    assert len(leads.json()) >= 1

    # Create property + upload photo + evidence
    created = client.post(
        "/api/properties",
        json={
            "title": "Test BMV 2 Bed Flat",
            "description": "Strong yield investment opportunity near Piccadilly.",
            "listing_intent": "sale",
            "type": "Apartment",
            "price": 245000,
            "bedrooms": 2,
            "bathrooms": 1,
            "address": "10 Portland Street",
            "city": "Manchester",
            "postcode": "M1 4GX",
        },
        headers=headers,
    )
    assert created.status_code == 201
    prop_id = created.json()["id"]
    assert created.json()["is_approved"] is False
    assert created.json()["status"] == "pending_review"

    # Hidden from public feed until admin approves
    pub_before = client.get("/api/properties/?limit=50").json()["items"]
    assert all(p["id"] != prop_id for p in pub_before)

    # Admin approves the property
    adm = client.post("/api/auth/login", json={"email": "admin@myinvestin.co.uk", "password": "Admin2026!"}).json()
    adm_hdr = {"Authorization": f"Bearer {adm['access_token']}"}
    appr = client.patch(f"/api/admin/properties/{prop_id}/approval", json={"is_approved": True}, headers=adm_hdr)
    assert appr.status_code == 200
    assert appr.json()["is_approved"] is True

    pub_after = client.get("/api/properties/?limit=50").json()["items"]
    assert any(p["id"] == prop_id for p in pub_after)

    img = client.post(
        f"/api/properties/{prop_id}/images",
        files=[("files", ("living.jpg", b"fake-jpeg-bytes", "image/jpeg"))],
        headers=headers,
    )
    assert img.status_code == 200
    assert len(img.json()["uploaded"]) == 1

    ev = client.post(
        "/api/listing-evidence",
        data={"property_id": str(prop_id)},
        files={"file": ("deed.pdf", b"%PDF-1.4 fake", "application/pdf")},
        headers=headers,
    )
    assert ev.status_code == 200
    assert ev.json()["reference"].startswith("EVD-")


def test_ai_finder_and_catalog(client: TestClient):
    ai = client.post("/api/analyze-link", json={"url": "M14 5TQ"})
    assert ai.status_code == 200
    body = ai.json()
    assert body["postcode"] == "M14 5TQ"
    assert len(body["comps"]) >= 3

    cat = client.get("/api/stripe/catalog")
    assert cat.status_code == 200
    assert len(cat.json()) >= 3

    geo = client.get("/api/postcode?postcode=E14%209GE")
    assert geo.status_code == 200
    assert geo.json()["city"] == "London"

    notifs = client.get("/api/notifications")
    assert notifs.status_code == 200
    assert len(notifs.json()) >= 1

    rpt = client.post("/api/reports", json={"property_id": 1, "reason": "Price check"})
    assert rpt.status_code == 201
    assert rpt.json()["reference"].startswith("RPT-")

    wl = client.post("/api/waitlist", json={"email": "app@example.com", "consent": True})
    assert wl.status_code == 200
    assert wl.json()["success"] is True


def test_admin_portal_and_agent_reply(client: TestClient):
    # Admin web dashboard page loads
    portal = client.get("/admin")
    assert portal.status_code == 200
    assert "Admin Dashboard" in portal.text

    # Non-admin blocked from /api/admin/overview
    buyer_login = client.post("/api/auth/login", json={"email": "investor@myinvestin.co.uk", "password": "Invest2026!"})
    assert buyer_login.status_code == 200
    buyer_hdr = {"Authorization": f"Bearer {buyer_login.json()['access_token']}"}
    assert client.get("/api/admin/overview", headers=buyer_hdr).status_code == 403

    # Admin logs in and moderates property
    admin_login = client.post("/api/auth/login", json={"email": "admin@myinvestin.co.uk", "password": "Admin2026!"})
    assert admin_login.status_code == 200
    admin_hdr = {"Authorization": f"Bearer {admin_login.json()['access_token']}"}
    ov = client.get("/api/admin/overview", headers=admin_hdr)
    assert ov.status_code == 200
    assert ov.json()["total_properties"] >= 5

    # Agent logs in and replies to a buyer inquiry on agent's property #1
    inq = client.post(
        "/api/inquiries/guest",
        json={"property_id": 1, "buyer_name": "Ali", "buyer_phone": "+447700900555", "message": "Viewing request"},
    )
    assert inq.status_code == 201
    lead_id = inq.json()["lead_id"]

    agent_login = client.post("/api/auth/login", json={"email": "agent@myinvestin.co.uk", "password": "Invest2026!"})
    assert agent_login.status_code == 200
    agent_hdr = {"Authorization": f"Bearer {agent_login.json()['access_token']}"}
    rep = client.patch(f"/api/inquiries/{lead_id}/reply", json={"reply_text": "Available tomorrow 3pm"}, headers=agent_hdr)
    assert rep.status_code == 200
    assert rep.json()["status"] == "replied"


def test_change_password_and_delete_account(client: TestClient):
    reg = client.post(
        "/api/auth/register",
        json={
            "email": "delete.me@example.com",
            "password": "OldPassword1",
            "name": "Temp User",
            "phone": "+447700900999",
            "role": "buyer",
        },
    )
    assert reg.status_code == 201
    headers = {"Authorization": f"Bearer {reg.json()['access_token']}"}

    # Wrong current password fails
    bad_cp = client.post(
        "/api/auth/change-password",
        json={"current_password": "WrongPassword", "new_password": "NewPassword2"},
        headers=headers,
    )
    assert bad_cp.status_code == 400

    # Correct current password succeeds and login works with new password
    ok_cp = client.post(
        "/api/auth/change-password",
        json={"current_password": "OldPassword1", "new_password": "NewPassword2"},
        headers=headers,
    )
    assert ok_cp.status_code == 200
    assert client.post("/api/auth/login", json={"email": "delete.me@example.com", "password": "NewPassword2"}).status_code == 200

    # Forgot password endpoint records request cleanly
    fp = client.post("/api/auth/forgot-password", json={"email": "delete.me@example.com"})
    assert fp.status_code == 200
    assert fp.json()["success"] is True

    # Delete account requires matching password
    bad_del = client.post("/api/auth/delete-account", json={"password": "WrongPassword"}, headers=headers)
    assert bad_del.status_code == 400

    ok_del = client.post("/api/auth/delete-account", json={"password": "NewPassword2"}, headers=headers)
    assert ok_del.status_code == 200
    assert ok_del.json()["deleted"] is True

    # Token is no longer valid after account deletion
    assert client.get("/api/auth/me", headers=headers).status_code == 401


def test_property_delete_and_notifications_read(client: TestClient):
    agent = client.post(
        "/api/auth/login",
        json={"email": "agent@myinvestin.co.uk", "password": "Invest2026!"},
    ).json()
    hdr = {"Authorization": f"Bearer {agent['access_token']}"}

    created = client.post(
        "/api/properties",
        json={
            "title": "Deletable Investment Flat",
            "description": "Short-term test listing for edit and delete verification.",
            "listing_intent": "sale",
            "type": "Apartment",
            "price": 195000,
            "bedrooms": 1,
            "bathrooms": 1,
            "address": "22 Market Street",
            "city": "Leeds",
            "postcode": "LS1 6DT",
        },
        headers=hdr,
    )
    assert created.status_code == 201
    prop_id = created.json()["id"]

    # Create inquiry on own property to generate a user-scoped notification
    client.post(
        "/api/inquiries/guest",
        json={"property_id": prop_id, "buyer_name": "Sara", "buyer_phone": "+447700900321", "message": "Viewing"},
    )
    notifs = client.get("/api/notifications", headers=hdr).json()
    assert len(notifs) >= 1

    mark_all = client.patch("/api/notifications/read-all", headers=hdr)
    assert mark_all.status_code == 200
    after = client.get("/api/notifications", headers=hdr).json()
    assert all(n["is_read"] == 1 for n in after if n["user_id"] == agent["user"]["id"])

    # Owner deletes their listing
    deleted = client.delete(f"/api/properties/{prop_id}", headers=hdr)
    assert deleted.status_code == 200
    assert deleted.json()["deleted"] is True
    assert client.get(f"/api/properties/{prop_id}").status_code == 404


def test_login_email_logs_and_daily_property_alerts(client: TestClient):
    inv = client.post(
        "/api/auth/login",
        json={"email": "investor@myinvestin.co.uk", "password": "Invest2026!"},
    )
    assert inv.status_code == 200
    hdr = {"Authorization": f"Bearer {inv.json()['access_token']}"}

    # Alert preference defaults to daily London and can be updated
    pref = client.get("/api/alerts/preferences", headers=hdr)
    assert pref.status_code == 200
    assert pref.json()["frequency"] == "daily"

    upd = client.put(
        "/api/alerts/preferences",
        json={"city": "London", "listing_intent": "sale", "min_bedrooms": 1, "frequency": "daily"},
        headers=hdr,
    )
    assert upd.status_code == 200
    assert upd.json()["city"] == "London"

    sample = client.post("/api/alerts/send-test", headers=hdr)
    assert sample.status_code == 200
    assert sample.json()["matched_count"] >= 1
    assert sample.json()["to_email"] == "investor@myinvestin.co.uk"

    # Admin can inspect email logs (login_alert + daily_digest logged) and trigger digests
    adm = client.post("/api/auth/login", json={"email": "admin@myinvestin.co.uk", "password": "Admin2026!"}).json()
    adm_hdr = {"Authorization": f"Bearer {adm['access_token']}"}
    dig = client.post("/api/admin/alerts/send-digests", headers=adm_hdr)
    assert dig.status_code == 200
    assert dig.json()["processed"] >= 1

    logs = client.get("/api/admin/email-logs", headers=adm_hdr).json()
    types = {item["email_type"] for item in logs}
    assert "login_alert" in types
    assert "daily_digest" in types


def test_postgres_sql_translator_and_compat_row(monkeypatch):
    from app.core.config import get_database_url, is_postgres
    from app.core.database import _CompatRow, _translate_sqlite_to_pg

    monkeypatch.setenv("DATABASE_URL", "postgres://u:p@db.example.com:5432/myinvestin")
    assert get_database_url() == "postgresql://u:p@db.example.com:5432/myinvestin"
    assert is_postgres() is True

    pg_sql, wants_id = _translate_sqlite_to_pg(
        "INSERT INTO properties (owner_id, title) VALUES (?, '?literal')"
    )
    assert wants_id is True
    assert "%s" in pg_sql and "'?literal'" in pg_sql
    assert pg_sql.endswith("RETURNING id")

    ig_sql, ig_wants_id = _translate_sqlite_to_pg(
        "INSERT OR IGNORE INTO saved_properties (user_id, property_id) VALUES (?, ?)"
    )
    assert ig_wants_id is False
    assert "ON CONFLICT DO NOTHING" in ig_sql
    assert "INSERT OR IGNORE" not in ig_sql

    row = _CompatRow({"cnt": 7, "city": "London"})
    assert row["cnt"] == 7
    assert row[0] == 7
    assert dict(row)["city"] == "London"


