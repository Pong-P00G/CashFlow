# CashFlow

CashFlow is a personal finance app for tracking accounts, transactions, budgets, tags and savings goals. The repository has a FastAPI backend in `server/` and client apps for Windows, macOS, Linux, iOS and Android in `cashflow/`.

## Repository layout

```
.
├── server/          FastAPI backend (Python 3.13, SQLAlchemy, Alembic, PostgreSQL)
│   ├── app/         API, models, schemas and core helpers
│   ├── alembic/     Database migrations
│   ├── scripts/     Setup and smoke-test scripts
│   └── secret/      Firebase service-account key (not for version control)
└── cashflow/        Client apps (android, ios, linux, macos, windows, web)
```

## Client app

The Flutter client in `cashflow/` is a personal finance app with these features:

- **Home dashboard**: balance hero, accounts, monthly income/expense summary, upcoming bills and recent transactions.
- **Accounts**: track balances across multiple accounts.
- **Transactions**: create, edit and categorize transactions with tags and attachments.
- **Budgets**: set monthly budgets per category and track spending against them.
- **Tags**: free-form tags for slicing transaction reports.
- **Savings goals**: set target amounts and log contributions toward each goal.
- **Recurring transactions / bills**: track repeating income and expenses with due reminders.
- **Net worth**: assets minus liabilities from all accounts, with an account breakdown and share bars. Reach it from the bottom navigation shell.
- **Payment history**: review every bill payment with status, amount, confirmation code and a link to the matching transaction. Reach it from Upcoming & Recurring.
- **Merchants**: manage stores and services and see total spending per merchant. Reach it from Settings.
- **Devices**: review signed-in devices, toggle active state and remove old devices. Reach it from Settings.
- **Settings**: user profile, currency, appearance and app preferences.

Run the client from `cashflow/`:

```bash
flutter pub get
flutter run
```

See `cashflow/README.md` for general Flutter setup instructions.

## Backend setup

Run all commands from `server/`.

1. Install dependencies with `uv sync` (or use the existing `.venv`).
2. Create `server/.env` with the values you need:

   | Variable | Purpose |
   | --- | --- |
   | `DATABASE_URL` | PostgreSQL URL in async form, for example `postgresql+asyncpg://postgres:password@localhost:5432/cashflow_db` |
   | `SECRET_KEY` | Secret that signs the API's own access tokens. Change it for every real deployment. |
   | `ACCESS_TOKEN_MINUTES` | Access token lifetime in minutes. Default is `15`. |
   | `FIREBASE_CREDENTIALS_JSON` | Firebase service-account JSON on one line. |
   | `FIREBASE_CREDENTIALS` | Path to the Firebase service-account JSON file. Use it instead of `FIREBASE_CREDENTIALS_JSON`. |
   | `CORS_ORIGINS` | Comma-separated allowed origins. Default is `http://localhost:3000,http://127.0.0.1:3000`. |
   | `CORS_ORIGIN_REGEX` | Regex for allowed origins. Default allows `localhost` / `127.0.0.1` / `[::1]` on any port for local web dev; set to an empty value to disable. |
   | `DEBUG` | `true` turns on SQL logging. |
   | `AUTO_CREATE_SCHEMA` | `true` lets the app call `create_all` at startup. Use Alembic instead in deployments. |

3. Create the database, run migrations and create an admin user:

   ```bash
   .venv/Scripts/python.exe -m scripts.db_manage setup --email admin@example.com --username admin
   ```

   On Linux and macOS, use `.venv/bin/python` instead of `.venv/Scripts/python.exe`.

4. Start the API:

   ```bash
   .venv/Scripts/python.exe -m uvicorn app.main:app --reload
   ```

   The API is served under `/api/v1`. The health check is `GET /health`. Interactive docs are at `/docs`.

## Database and admin tools

`server/scripts/db_manage.py` manages the database and admin accounts.

```bash
# Make the database if it is missing, run migrations, then create an admin
python -m scripts.db_manage setup --email admin@example.com --username admin

# Only create the database if it does not exist
python -m scripts.db_manage create-db

# Create the database if missing, then run `alembic upgrade head`
python -m scripts.db_manage migrate

# Create an admin, or promote the user with this email if it exists
python -m scripts.db_manage create-admin --email admin@example.com --username admin

# Promote an existing user to admin
python -m scripts.db_manage promote-admin --email user@example.com
#   or --username <name> / --user-id <id>
```

`create-admin` accepts `--firebase-uid` and `--phone` too. If you do not pass `--firebase-uid`, the script adds a `pending_firebase_uid_...` placeholder. The first Firebase sign-in with that email then claims the admin row. `promote-admin` sets `role=admin`, `status=active`, `is_active=true` and `is_verified=true`.

## Authentication

The API accepts two token types in `Authorization: Bearer <token>`:

- **API access tokens**: created by `app.core.security.create_access_token(user_id)`. The mobile client uses these.
- **Firebase ID tokens**: checked with Firebase Admin. The first verified sign-in creates the local user row, or claims a pre-provisioned row by email.

Web clients can also send a Firebase `session` cookie. Admin-only routes return `403` for normal users. Normal users can read and change only their own accounts, categories, budgets, tags, transactions, goals and devices. Currencies are global and only admins can write them.

## API overview

All routes are under `/api/v1`.

- `/users`: list, read, create, update and delete users. Creating, deleting and changing admin-only fields need an admin.
- `/currencies`: global list. Only admins can create, update or delete.
- `/accounts`, `/categories`, `/budgets`, `/tags`, `/transections`, `/recurring-transactions`, `/savings-goals`, `/goal-contributions`, `/devices`, `/user-avatars`, `/user-settings`: per-user data, scoped to the caller.
- `/budget-categories`, `/transaction-tags`, `/transaction-attachments`: scoped through their parent transaction or budget.

List routes accept `skip` and `limit` (default `100`, maximum `500`).

## Migrations

Alembic reads `DATABASE_URL` from the app settings. From `server/`:

```bash
python -m alembic upgrade head      # apply migrations
python -m alembic current           # show current revision
python -m alembic revision --autogenerate -m "describe change"
```

## Smoke test

With the database migrated and `server/.env` set, run:

```bash
.venv/Scripts/python.exe -m scripts.smoke_test
```

The script creates temporary users, checks the API behavior and removes its test rows at the end.
