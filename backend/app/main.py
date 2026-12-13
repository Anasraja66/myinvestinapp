"""MyInvestIn FastAPI application entrypoint and router registry."""

from __future__ import annotations

from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles

from .core.config import get_media_dir
from .core.database import init_db
from .routers import admin, admin_web, ai_finder, auth, engagement, properties


@asynccontextmanager
async def lifespan(_: FastAPI):
    init_db()
    yield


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
