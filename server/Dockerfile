# syntax=docker/dockerfile:1

# ---------- Stage 1: build the Vue 3 admin SPA ----------
FROM node:24-alpine AS admin-build

WORKDIR /admin

# Install dependencies from the lockfile first for better layer caching.
COPY admin/package.json admin/package-lock.json ./
RUN npm ci --no-audit --no-fund

COPY admin/ ./

# Firebase web config is baked into the SPA at build time. Pass these as
# --build-arg or via docker-compose build.args (usually from a root .env file).
ARG VITE_FIREBASE_API_KEY=
ARG VITE_FIREBASE_AUTH_DOMAIN=
ARG VITE_FIREBASE_PROJECT_ID=
ARG VITE_FIREBASE_APP_ID=
ARG VITE_FIREBASE_MESSAGING_SENDER_ID=
ARG VITE_API_BASE_URL=/api/v1
ENV VITE_FIREBASE_API_KEY=$VITE_FIREBASE_API_KEY \
    VITE_FIREBASE_AUTH_DOMAIN=$VITE_FIREBASE_AUTH_DOMAIN \
    VITE_FIREBASE_PROJECT_ID=$VITE_FIREBASE_PROJECT_ID \
    VITE_FIREBASE_APP_ID=$VITE_FIREBASE_APP_ID \
    VITE_FIREBASE_MESSAGING_SENDER_ID=$VITE_FIREBASE_MESSAGING_SENDER_ID \
    VITE_API_BASE_URL=$VITE_API_BASE_URL

RUN npm run build

# ---------- Stage 2: FastAPI backend + built admin panel ----------
FROM ghcr.io/astral-sh/uv:python3.13-bookworm-slim

WORKDIR /app

# Install only runtime deps needed by asyncpg/psycopg build (already wheels, but keep lean)
ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    PYTHONUNBUFFERED=1

# Copy dependency manifests first for better layer caching
COPY server/pyproject.toml server/uv.lock ./

# Install dependencies (no dev group)
RUN uv sync --frozen --no-dev --no-install-project

# Copy the application source
COPY server/app ./app
COPY server/alembic ./alembic
COPY server/alembic.ini ./
COPY server/scripts ./scripts
COPY server/docker-entrypoint.sh ./docker-entrypoint.sh

# Built admin SPA (index.html + assets/) served by FastAPI at /admin.
COPY --from=admin-build /admin/dist ./admin
ENV ADMIN_DIST_DIR=/app/admin

# Make sure the venv is on PATH
ENV PATH="/app/.venv/bin:$PATH"

RUN chmod +x /app/docker-entrypoint.sh

EXPOSE 8000

CMD ["/app/docker-entrypoint.sh"]
