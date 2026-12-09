"""Authentication and user profile management endpoints."""

from __future__ import annotations

import uuid
from typing import Any

from fastapi import APIRouter, Depends, HTTPException, status

from ..core.database import get_conn, now_iso
from ..core.security import (
    create_access_token,
    get_current_user,
    hash_password,
    verify_password,
)
from ..schemas.auth import LoginRequest, RegisterRequest, UserUpdateRequest
from ..services.serializers import safe_user_dict

router = APIRouter(prefix="/api", tags=["Auth & Users"])


@router.post("/auth/register", status_code=status.HTTP_201_CREATED)
def register(payload: RegisterRequest) -> dict[str, Any]:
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
        user_row = conn.execute("SELECT * FROM users WHERE id = ?", (user_id,)).fetchone()

    token = create_access_token(user_id, email, payload.role)
    return {"access_token": token, "token_type": "bearer", "user": safe_user_dict(user_row)}


@router.post("/auth/login")
def login(payload: LoginRequest) -> dict[str, Any]:
    email = payload.email.strip().lower()
    with get_conn() as conn:
        row = conn.execute(
            "SELECT * FROM users WHERE email = ? AND is_active = 1",
            (email,),
        ).fetchone()
    if not row or not verify_password(payload.password, row["password_hash"]):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password",
        )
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
