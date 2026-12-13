"""Application configuration and filesystem paths."""

from __future__ import annotations

import os
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent.parent
DEFAULT_DB_PATH = BASE_DIR / "myinvestin.db"
DEFAULT_MEDIA_DIR = BASE_DIR / "media"

JWT_SECRET = os.getenv("MYINVESTIN_JWT_SECRET", "myinvestin-dev-secret-change-in-production")
JWT_ALGORITHM = "HS256"
TOKEN_TTL_DAYS = 14


def get_db_path() -> Path:
    """Return configured SQLite database path."""
    env_path = os.getenv("MYINVESTIN_DB_PATH")
    return Path(env_path) if env_path else DEFAULT_DB_PATH


def get_media_dir() -> Path:
    """Return configured persistent directory for uploaded photos and KYC evidence."""
    env_path = os.getenv("MYINVESTIN_MEDIA_DIR")
    return Path(env_path) if env_path else DEFAULT_MEDIA_DIR


MEDIA_DIR = get_media_dir()
