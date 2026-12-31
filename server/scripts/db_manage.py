"""Database setup and admin tools.

Run from server/:
    .venv/Scripts/python.exe -m scripts.db_manage setup --email admin@example.com
    .venv/Scripts/python.exe -m scripts.db_manage migrate
    .venv/Scripts/python.exe -m scripts.db_manage create-admin --email admin@example.com --username admin --password admin
    .venv/Scripts/python.exe -m scripts.db_manage promote-admin --email user@example.com

Commands:
    create-db      Create the database from DATABASE_URL if it does not exist.
    migrate        Create the database if needed, then run `alembic upgrade head`.
    create-admin   Create an admin user, optionally create/update its Firebase password,
                    or promote the existing user with that email.
    promote-admin  Promote an existing user (found by email, username or --user-id) to admin.
    setup          Run migrate, then create-admin.
"""

from __future__ import annotations

import argparse
import asyncio
import os
import sys
import uuid
from pathlib import Path

SERVER_DIR = Path(__file__).resolve().parents[1]
if str(SERVER_DIR) not in sys.path:
    sys.path.insert(0, str(SERVER_DIR))
os.chdir(SERVER_DIR)

from sqlalchemy import select, text
from sqlalchemy.engine import make_url
from sqlalchemy.ext.asyncio import create_async_engine

from firebase_admin import auth as fb_auth

from app.core.config import settings
from app.core.database import async_session, utcnow
from app.core.enum import User_Role, User_Status
from app.core.firebase import init_firebase
from app.models import User
from app.models.users.users import PENDING_FIREBASE_UID_PREFIX


def _masked_url() -> str:
    return make_url(settings.database_url).render_as_string(hide_password=True)


async def create_database() -> bool:
    """Create the database from DATABASE_URL if it is missing. Return True if created."""
    url = make_url(settings.database_url)
    db_name = url.database
    if not db_name:
        raise SystemExit(f"DATABASE_URL has no database name: {_masked_url()}")

    admin_url = url.set(database="postgres")
    engine = create_async_engine(
        admin_url, isolation_level="AUTOCOMMIT", pool_pre_ping=True
    )
    try:
        async with engine.connect() as conn:
            exists = await conn.scalar(
                text("SELECT 1 FROM pg_database WHERE datname = :name"),
                {"name": db_name},
            )
            if exists:
                print(f"Database '{db_name}' already exists at {_masked_url()}")
                return False
            quoted = '"' + db_name.replace('"', '""') + '"'
            await conn.execute(text(f"CREATE DATABASE {quoted}"))
            print(f"Created database '{db_name}' at {_masked_url()}")
            return True
    finally:
        await engine.dispose()


def run_migrations() -> None:
    from alembic.config import Config

    from alembic import command

    config = Config(str(SERVER_DIR / "alembic.ini"))
    command.upgrade(config, "head")
    print("Migrations applied (head).")


def _promote_fields(user: User) -> None:
    user.role = User_Role.ADMIN
    user.status = User_Status.ACTIVE
    user.is_active = True
    user.is_verified = True
    user.updated_at = utcnow()


async def create_admin(args: argparse.Namespace) -> None:
    firebase_uid = args.firebase_uid
    if args.password:
        init_firebase()
        existing_firebase_user = None
        try:
            existing_firebase_user = fb_auth.get_user_by_email(args.email)
        except fb_auth.UserNotFoundError:
            pass

        if existing_firebase_user:
            firebase_user = fb_auth.update_user(
                existing_firebase_user.uid,
                password=args.password,
                email_verified=True,
            )
        else:
            firebase_user = fb_auth.create_user(
                email=args.email,
                password=args.password,
                email_verified=True,
            )
        firebase_uid = firebase_user.uid

    async with async_session() as session:
        user = await session.scalar(select(User).where(User.email == args.email))

        if user is not None:
            _promote_fields(user)
            if args.username and not user.username:
                user.username = args.username
            if firebase_uid:
                user.firebase_uid = firebase_uid
            await session.commit()
            print(f"Existing user '{user.email}' (user_id={user.user_id}) promoted to admin.")
            return

        username = args.username or args.email.split("@")[0]
        clash = await session.scalar(select(User).where(User.username == username))
        if clash is not None:
            raise SystemExit(
                f"Username '{username}' is already used by user_id={clash.user_id}. "
                "Pass a different --username."
            )

        now = utcnow()
        firebase_uid = firebase_uid or f"{PENDING_FIREBASE_UID_PREFIX}{uuid.uuid4().hex}"
        user = User(
            firebase_uid=firebase_uid,
            username=username,
            email=args.email,
            role=User_Role.ADMIN,
            status=User_Status.ACTIVE,
            phone_number=args.phone,
            is_active=True,
            is_verified=True,
            created_at=now,
            updated_at=now,
        )
        session.add(user)
        await session.commit()
        await session.refresh(user)
        print(
            f"Created admin user '{user.email}' (user_id={user.user_id}, "
            f"username={user.username}, role={user.role.value})."
        )


async def promote_admin(args: argparse.Namespace) -> None:
    if args.email:
        lookup = f"email={args.email}"
    elif args.username:
        lookup = f"username={args.username}"
    else:
        lookup = f"user_id={args.user_id}"

    async with async_session() as session:
        stmt = select(User)
        if args.user_id is not None:
            stmt = stmt.where(User.user_id == args.user_id)
        elif args.email:
            stmt = stmt.where(User.email == args.email)
        elif args.username:
            stmt = stmt.where(User.username == args.username)
        else:
            raise SystemExit("Give --email, --username or --user-id.")

        user = await session.scalar(stmt)
        if user is None:
            raise SystemExit(f"No user found with {lookup}.")

        _promote_fields(user)
        await session.commit()
        print(
            f"User {lookup} (user_id={user.user_id}) is now admin "
            f"(role={user.role.value}, status={user.status.value})."
        )


def _build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="CashFlow database and admin tools.")
    sub = parser.add_subparsers(dest="command", required=True)

    sub.add_parser("create-db", help="Create the database if it does not exist.")
    sub.add_parser(
        "migrate", help="Create the database if needed and run alembic upgrade head."
    )

    def add_admin_args(p: argparse.ArgumentParser) -> None:
        p.add_argument("--email", required=True, help="Admin email address.")
        p.add_argument("--username", help="Admin username (default: part before @).")
        p.add_argument(
            "--firebase-uid",
            help="Firebase UID to link. Default: a pending placeholder that the "
            "first matching Firebase sign-in claims.",
        )
        p.add_argument(
            "--password",
            help="Create or update the Firebase account password (requires Firebase credentials).",
        )
        p.add_argument("--phone", help="Optional phone number.")

    add_admin_args(
        sub.add_parser(
            "create-admin",
            help="Create an admin user, or promote the user with that email.",
        )
    )

    promote = sub.add_parser("promote-admin", help="Promote an existing user to admin.")
    promote.add_argument("--email", help="Find the user by email.")
    promote.add_argument("--username", help="Find the user by username.")
    promote.add_argument("--user-id", type=int, help="Find the user by user_id.")

    setup = sub.add_parser("setup", help="Migrate the database, then create an admin.")
    add_admin_args(setup)
    return parser


def main() -> None:
    args = _build_parser().parse_args()

    if args.command == "create-db":
        asyncio.run(create_database())
    elif args.command == "migrate":
        asyncio.run(create_database())
        run_migrations()
    elif args.command == "create-admin":
        asyncio.run(create_admin(args))
    elif args.command == "promote-admin":
        asyncio.run(promote_admin(args))
    elif args.command == "setup":
        asyncio.run(create_database())
        run_migrations()
        asyncio.run(create_admin(args))


if __name__ == "__main__":
    main()
