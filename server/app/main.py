from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

import app.models  # Register all models in SQLAlchemy metadata.
from app.api.v1 import api_router
from app.core.base import Base
from app.core.config import settings
from app.core.database import engine
from app.core.firebase import init_firebase


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Verify Firebase ID tokens sent by the clients. Without this the Firebase
    # Admin SDK has no default app and every token check fails with 401.
    init_firebase()
    # Schema comes from Alembic migrations. create_all is opt-in for local dev.
    if settings.auto_create_schema:
        async with engine.begin() as conn:
            await conn.run_sync(Base.metadata.create_all)
    yield
    await engine.dispose()


app = FastAPI(
    title=settings.app_name,
    version=settings.app_version,
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_origin_regex=settings.cors_origin_regex,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(api_router, prefix=settings.api_v1_prefix)


@app.get("/health", tags=["health"])
async def health() -> dict[str, str]:
    return {"status": "ok"}


# OpenCode auto-discovers a local vLLM server by probing /health and
# /v1/models on 127.0.0.1:8000. CashFlow's dev API also listens on port 8000,
# so answer that probe with an empty OpenAI-style model list instead of a 404.
# This is not part of the CashFlow API and is intentionally hidden from /docs.
@app.get("/v1/models", include_in_schema=False)
async def vllm_discovery_probe() -> dict[str, object]:
    return {"object": "list", "data": []}
