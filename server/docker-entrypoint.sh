#!/usr/bin/env sh
set -e

# Apply database migrations before starting the API.
python -m alembic upgrade head

# Start the API.
exec uvicorn app.main:app --host 0.0.0.0 --port "${PORT:-8000}"