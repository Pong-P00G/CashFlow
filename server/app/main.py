import re
from contextlib import asynccontextmanager
from pathlib import Path
from urllib.parse import urlparse

from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse, JSONResponse, RedirectResponse
from fastapi.staticfiles import StaticFiles

import app.models  # Register all models in SQLAlchemy metadata.
from app.api.v1 import api_router
from app.core.base import Base
from app.core.config import settings
from app.core.database import engine
from app.core.firebase import init_firebase


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Schema comes from Alembic migrations. create_all is opt-in for local dev.
    if settings.auto_create_schema:
        async with engine.begin() as conn:
            await conn.run_sync(Base.metadata.create_all)
    init_firebase()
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

UNSAFE_METHODS = {"POST", "PUT", "PATCH", "DELETE"}


def _origin_allowed(origin: str) -> bool:
    if origin in settings.cors_origins:
        return True
    if settings.cors_origin_regex:
        return re.fullmatch(settings.cors_origin_regex, origin) is not None
    return False


@app.middleware("http")
async def csrf_protect_cookie_auth(request: Request, call_next):
    """Reject cross-site state changes authenticated only by the session cookie."""
    has_cookie_auth = (
        "session" in request.cookies
        and "authorization" not in request.headers
    )
    if request.method in UNSAFE_METHODS and has_cookie_auth:
        origin = request.headers.get("origin") or request.headers.get("referer")
        if origin:
            parsed = urlparse(origin)
            same_host = parsed.netloc == request.headers.get("host")
            if not same_host and not _origin_allowed(f"{parsed.scheme}://{parsed.netloc}"):
                return JSONResponse(
                    {"detail": "Cross-site request rejected"}, status_code=403
                )
    return await call_next(request)


app.include_router(api_router, prefix=settings.api_v1_prefix)

# Built Vue admin panel (see admin/). Served same-origin at /admin.
ADMIN_DIST_DIR = (
    Path(settings.admin_dist_dir)
    if settings.admin_dist_dir
    else Path(__file__).resolve().parents[2] / "admin" / "dist"
)
ADMIN_ASSETS_DIR = ADMIN_DIST_DIR / "assets"
if ADMIN_ASSETS_DIR.is_dir():
    app.mount(
        "/admin/assets",
        StaticFiles(directory=ADMIN_ASSETS_DIR),
        name="admin-assets",
    )


@app.get("/admin", include_in_schema=False)
async def admin_redirect() -> RedirectResponse:
    return RedirectResponse(url="/admin/", status_code=307)


@app.get("/admin/{path:path}", include_in_schema=False)
async def admin_spa(path: str) -> FileResponse:
    index_file = ADMIN_DIST_DIR / "index.html"
    if not index_file.is_file():
        raise HTTPException(
            status_code=404,
            detail="Admin panel is not built. Run `npm run build` inside admin/.",
        )
    if path:
        candidate = (ADMIN_DIST_DIR / path).resolve()
        try:
            candidate.relative_to(ADMIN_DIST_DIR.resolve())
        except ValueError:
            raise HTTPException(status_code=404, detail="Not found")
        if candidate.is_file():
            return FileResponse(candidate)
    return FileResponse(index_file)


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
