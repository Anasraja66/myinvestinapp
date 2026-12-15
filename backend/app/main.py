"""MyInvestIn FastAPI application entrypoint and router registry."""

from __future__ import annotations

from contextlib import asynccontextmanager
import asyncio
import os

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles

from .core.config import get_media_dir
from .core.database import init_db
from .routers import admin, admin_web, ai_finder, auth, engagement, properties
from .services.email_service import run_daily_digests


async def _daily_digest_loop() -> None:
    """Background loop checking hourly to send daily property alert digests."""
    while True:
        try:
            await asyncio.sleep(3600)
            await asyncio.to_thread(run_daily_digests, False)
        except asyncio.CancelledError:
            break
        except Exception:
            pass


@asynccontextmanager
async def lifespan(_: FastAPI):
    init_db()
    task = None
    if os.getenv("MYINVESTIN_ENABLE_SCHEDULER", "1") == "1":
        task = asyncio.create_task(_daily_digest_loop())
    try:
        yield
    finally:
        if task is not None:
            task.cancel()
            try:
                await task
            except asyncio.CancelledError:
                pass


app = FastAPI(
    title="MyInvestIn Mobile & Web API",
    version="1.0.0",
    description="UK & Dubai property sourcing, AI valuation, and mobile app backend.",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

media_dir = get_media_dir()
media_dir.mkdir(parents=True, exist_ok=True)
app.mount("/media", StaticFiles(directory=str(media_dir)), name="media")

app.include_router(auth.router)
app.include_router(properties.router)
app.include_router(ai_finder.router)
app.include_router(engagement.router)
app.include_router(admin.router)
app.include_router(admin_web.router)


@app.get("/api/health", tags=["Health"])
def health() -> dict[str, str]:
    return {"status": "ok", "service": "myinvestin-api"}
