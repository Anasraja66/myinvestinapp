"""Authentication and user profile management endpoints."""

from __future__ import annotations

import hashlib
import secrets
import shutil
import uuid
from datetime import datetime, timedelta, timezone
from typing import Any

from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, status

from ..core.config import get_media_dir
from ..core.database import get_conn, now_iso
from ..core.security import (
    create_access_token,
    get_current_user,
    hash_password,
    verify_password,
)
from ..schemas.auth import (
    ChangePasswordRequest,
    DeleteAccountRequest,
    ForgotPasswordRequest,
    LoginRequest,
    RegisterRequest,
    ResetPasswordRequest,
    UserUpdateRequest,
)
from ..services.email_service import (
    ensure_user_alert_pref,
    send_login_alert_email,
    send_reset_code_email,
    send_welcome_email,
)
from ..services.serializers import safe_user_dict

router = APIRouter(prefix="/api", tags=["Auth & Users"])


@router.post("/auth/register", status_code=status.HTTP_201_CREATED)
def register(payload: RegisterRequest, background_tasks: BackgroundTasks) -> dict[str, Any]:
    email = payload.email.strip().lower()
    ts = now_iso()
    user_id = str(uuid.uuid4())
    fb_uid = payload.firebase_uid or f"local_{uuid.uuid4().hex[:12]}"

    with get_conn() as conn:
        if conn.execute("SELECT id FROM users WHERE email = ?", (email,)).fetchone():
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Email is already registered",
            )
        conn.execute(
            """
            INSERT INTO users (
                id, firebase_uid, email, password_hash, name, phone, role,
                created_at, updated_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                user_id,
                fb_uid,
                email,
                hash_password(payload.password),
                payload.name.strip(),
                payload.phone.strip(),
                payload.role,
                ts,
                ts,
            ),
        )
        ensure_user_alert_pref(conn, user_id)
        user_row = conn.execute("SELECT * FROM users WHERE id = ?", (user_id,)).fetchone()

    background_tasks.add_task(send_welcome_email, user_id, email, payload.name.strip())
    token = create_access_token(user_id, email, payload.role)
    return {"access_token": token, "token_type": "bearer", "user": safe_user_dict(user_row)}


@router.post("/auth/login")
def login(payload: LoginRequest, background_tasks: BackgroundTasks) -> dict[str, Any]:
    email = payload.email.strip().lower()
    with get_conn() as conn:
        row = conn.execute(
            "SELECT * FROM users WHERE email = ? AND is_active = 1",
            (email,),
        ).fetchone()
        if row:
            ensure_user_alert_pref(conn, row["id"])
    if not row or not verify_password(payload.password, row["password_hash"]):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password",
        )
    background_tasks.add_task(send_login_alert_email, row["id"], row["email"], row["name"])
    token = create_access_token(row["id"], row["email"], row["role"])
    return {"access_token": token, "token_type": "bearer", "user": safe_user_dict(row)}


@router.get("/auth/me")
def me(current_user: dict[str, Any] = Depends(get_current_user)) -> dict[str, Any]:
    return safe_user_dict(current_user)


@router.put("/users/{user_id}")
def update_user(
    user_id: str,
    payload: UserUpdateRequest,
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    if current_user["id"] != user_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Cannot edit another user's profile",
        )
    updates = {k: v for k, v in payload.model_dump().items() if v is not None}
    if not updates:
        return safe_user_dict(current_user)

    updates["updated_at"] = now_iso()
    columns = ", ".join(f"{k} = ?" for k in updates)
    with get_conn() as conn:
        conn.execute(f"UPDATE users SET {columns} WHERE id = ?", list(updates.values()) + [user_id])
        row = conn.execute("SELECT * FROM users WHERE id = ?", (user_id,)).fetchone()
    return safe_user_dict(row)


def _hash_reset_code(code: str) -> str:
    return hashlib.sha256(code.strip().encode("utf-8")).hexdigest()


def _perform_account_deletion(user: dict[str, Any]) -> None:
    user_id = user["id"]
    with get_conn() as conn:
        if user.get("role") == "admin":
            admin_count = conn.execute(
                "SELECT COUNT(*) AS cnt FROM users WHERE role = 'admin' AND is_active = 1"
            ).fetchone()["cnt"]
            if admin_count <= 1:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail="Cannot delete the only active admin account",
                )

        owned_props = conn.execute(
            "SELECT id FROM properties WHERE owner_id = ?", (user_id,)
        ).fetchall()
        conn.execute("DELETE FROM notifications WHERE user_id = ?", (user_id,))
        conn.execute("UPDATE inquiries SET user_id = NULL WHERE user_id = ?", (user_id,))
        conn.execute("DELETE FROM users WHERE id = ?", (user_id,))

    media_dir = get_media_dir()
    for prop in owned_props:
        shutil.rmtree(media_dir / "properties" / str(prop["id"]), ignore_errors=True)
        shutil.rmtree(media_dir / "evidence" / str(prop["id"]), ignore_errors=True)


@router.post("/auth/change-password")
def change_password(
    payload: ChangePasswordRequest,
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    if not verify_password(payload.current_password, current_user["password_hash"]):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Current password is incorrect",
        )
    with get_conn() as conn:
        conn.execute(
            "UPDATE users SET password_hash = ?, updated_at = ? WHERE id = ?",
            (hash_password(payload.new_password), now_iso(), current_user["id"]),
        )
    return {"success": True, "message": "Password updated successfully"}


@router.post("/auth/forgot-password")
def forgot_password(payload: ForgotPasswordRequest) -> dict[str, Any]:
    email = payload.email.strip().lower()
    code = f"{secrets.randbelow(900000) + 100000}"
    expires_at = (datetime.now(timezone.utc) + timedelta(minutes=15)).isoformat()
    sent_email = False

    with get_conn() as conn:
        user = conn.execute(
            "SELECT id, email FROM users WHERE email = ? AND is_active = 1", (email,)
        ).fetchone()
        if user:
            conn.execute("UPDATE password_resets SET used = 1 WHERE user_id = ?", (user["id"],))
            conn.execute(
                """
                INSERT INTO password_resets (user_id, code_hash, expires_at, used, created_at)
                VALUES (?, ?, ?, 0, ?)
                """,
                (user["id"], _hash_reset_code(code), expires_at, now_iso()),
            )
            sent_email, _ = send_reset_code_email(user["id"], user["email"], code)

    return {
        "success": True,
        "email_sent": sent_email,
        "message": (
            "If an account matches that email, a 6-digit reset code has been emailed."
            if sent_email
            else "Reset request recorded. Contact support@myinvestin.co.uk or use Change Password in Profile while email delivery is configured."
        ),
    }


@router.post("/auth/reset-password")
def reset_password(payload: ResetPasswordRequest) -> dict[str, Any]:
    email = payload.email.strip().lower()
    code_hash = _hash_reset_code(payload.code)
    now = datetime.now(timezone.utc)

    with get_conn() as conn:
        user = conn.execute(
            "SELECT id FROM users WHERE email = ? AND is_active = 1", (email,)
        ).fetchone()
        if not user:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid reset code or email")

        row = conn.execute(
            """
            SELECT * FROM password_resets
            WHERE user_id = ? AND code_hash = ? AND used = 0
            ORDER BY id DESC LIMIT 1
            """,
            (user["id"], code_hash),
        ).fetchone()
        if not row:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid reset code")

        exp = datetime.fromisoformat(row["expires_at"])
        if exp < now:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Reset code has expired")

        conn.execute("UPDATE password_resets SET used = 1 WHERE id = ?", (row["id"],))
        conn.execute(
            "UPDATE users SET password_hash = ?, updated_at = ? WHERE id = ?",
            (hash_password(payload.new_password), now_iso(), user["id"]),
        )
    return {"success": True, "message": "Password reset successfully"}


@router.delete("/auth/me")
def delete_current_account(current_user: dict[str, Any] = Depends(get_current_user)) -> dict[str, Any]:
    _perform_account_deletion(current_user)
    return {"deleted": True}


@router.post("/auth/delete-account")
def delete_account_with_password(
    payload: DeleteAccountRequest,
    current_user: dict[str, Any] = Depends(get_current_user),
) -> dict[str, Any]:
    if not verify_password(payload.password, current_user["password_hash"]):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Incorrect password",
        )
    _perform_account_deletion(current_user)
    return {"deleted": True}
