"""Smoke test the API against the local database.

Run from server/:  .venv/Scripts/python.exe -m scripts.smoke_test
"""

import asyncio
import uuid

import httpx
from sqlalchemy import delete

from app.core.database import async_session
from app.core.enum import User_Role, User_Status
from app.core.security import create_access_token
from app.main import app
from app.models import Account, Category, Currency, User

results: list[tuple[bool, str, str]] = []


def check(name: str, condition: bool, detail: str) -> None:
    results.append((condition, name, detail))


def auth(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


async def main() -> None:
    tag = uuid.uuid4().hex[:8]
    async with async_session() as session:
        admin = User(
            firebase_uid=f"smoke_admin_{tag}",
            username=f"smoke_admin_{tag}",
            email=f"smoke_admin_{tag}@example.com",
            role=User_Role.ADMIN,
            status=User_Status.ACTIVE,
            is_active=True,
            is_verified=True,
        )
        alice = User(
            firebase_uid=f"smoke_alice_{tag}",
            username=f"smoke_alice_{tag}",
            email=f"smoke_alice_{tag}@example.com",
            role=User_Role.USER,
            status=User_Status.ACTIVE,
            is_active=True,
            is_verified=True,
        )
        bob = User(
            firebase_uid=f"smoke_bob_{tag}",
            username=f"smoke_bob_{tag}",
            email=f"smoke_bob_{tag}@example.com",
            role=User_Role.USER,
            status=User_Status.ACTIVE,
            is_active=True,
            is_verified=True,
        )
        session.add_all([admin, alice, bob])
        await session.commit()
        admin_id, alice_id, bob_id = admin.user_id, alice.user_id, bob.user_id

    admin_token = create_access_token(admin_id)
    alice_token = create_access_token(alice_id)
    bob_token = create_access_token(bob_id)

    created_account_ids: list[int] = []
    created_category_ids: list[int] = []
    created_currency_ids: list[int] = []
    currency_code = f"X{tag[:1].upper()}"

    transport = httpx.ASGITransport(app=app)
    try:
        async with httpx.AsyncClient(
            transport=transport, base_url="http://test"
        ) as client:
            r = await client.get("/health")
            check("health 200", r.status_code == 200, f"got {r.status_code}")

            r = await client.get("/api/v1/accounts")
            check("no token -> 401", r.status_code == 401, f"got {r.status_code}")

            r = await client.get("/api/v1/accounts", headers=auth("bad.token.here"))
            check("bad token -> 401", r.status_code == 401, f"got {r.status_code}")

            r = await client.get("/api/v1/users", headers=auth(alice_token))
            ids = [u["user_id"] for u in r.json()] if r.status_code == 200 else None
            check(
                "user sees only self in /users",
                r.status_code == 200 and ids == [alice_id],
                f"got {r.status_code} ids={ids}",
            )

            r = await client.get("/api/v1/users", headers=auth(admin_token))
            ids = [u["user_id"] for u in r.json()] if r.status_code == 200 else []
            check(
                "admin sees all users",
                r.status_code == 200
                and {admin_id, alice_id, bob_id}.issubset(set(ids)),
                f"got {r.status_code} count={len(ids)}",
            )

            r = await client.get(
                f"/api/v1/users/{bob_id}", headers=auth(alice_token)
            )
            check("user reads other user -> 404", r.status_code == 404, f"got {r.status_code}")

            r = await client.post(
                "/api/v1/users",
                headers=auth(alice_token),
                json={"username": f"smoke_x_{tag}"},
            )
            check("non-admin create user -> 403", r.status_code == 403, f"got {r.status_code}")

            r = await client.post(
                "/api/v1/accounts",
                headers=auth(alice_token),
                json={
                    "user_id": bob_id,
                    "account_name": "Smoke Cash",
                    "account_type": "cash",
                    "currency_code": "USD",
                },
            )
            body = r.json() if r.status_code == 201 else {}
            alice_account_id = body.get("account_id")
            check(
                "create account sets owner to caller",
                r.status_code == 201 and body.get("user_id") == alice_id,
                f"got {r.status_code} body_user_id={body.get('user_id')}",
            )
            if alice_account_id:
                created_account_ids.append(alice_account_id)

            r = await client.get("/api/v1/accounts", headers=auth(bob_token))
            ids = [a["account_id"] for a in r.json()] if r.status_code == 200 else None
            check(
                "other user does not see account",
                r.status_code == 200 and alice_account_id not in (ids or []),
                f"got {r.status_code} ids={ids}",
            )

            r = await client.get(
                f"/api/v1/accounts/{alice_account_id}", headers=auth(bob_token)
            )
            check("other user reads account -> 404", r.status_code == 404, f"got {r.status_code}")

            r = await client.patch(
                f"/api/v1/accounts/{alice_account_id}",
                headers=auth(alice_token),
                json={"account_name": "Updated Cash", "user_id": bob_id},
            )
            body = r.json() if r.status_code == 200 else {}
            check(
                "owner updates account and cannot move it",
                r.status_code == 200
                and body.get("account_name") == "Updated Cash"
                and body.get("user_id") == alice_id,
                f"got {r.status_code} body={body.get('account_name')},{body.get('user_id')}",
            )

            r = await client.patch(
                f"/api/v1/accounts/{alice_account_id}",
                headers=auth(bob_token),
                json={"account_name": "Hijack"},
            )
            check("other user updates account -> 404", r.status_code == 404, f"got {r.status_code}")

            r = await client.get("/api/v1/accounts?limit=0", headers=auth(alice_token))
            check("limit=0 -> 422", r.status_code == 422, f"got {r.status_code}")

            r = await client.post(
                "/api/v1/currencies",
                headers=auth(alice_token),
                json={"code": currency_code, "name": "Smoke Currency"},
            )
            check("non-admin create currency -> 403", r.status_code == 403, f"got {r.status_code}")

            r = await client.post(
                "/api/v1/currencies",
                headers=auth(admin_token),
                json={"code": currency_code, "name": "Smoke Currency"},
            )
            body = r.json() if r.status_code == 201 else {}
            currency_id = body.get("currency_id")
            check(
                "admin creates currency",
                r.status_code == 201 and currency_id is not None,
                f"got {r.status_code}",
            )
            if currency_id:
                created_currency_ids.append(currency_id)

            r = await client.get("/api/v1/currencies", headers=auth(alice_token))
            check("user lists global currencies", r.status_code == 200, f"got {r.status_code}")

            if currency_id:
                r = await client.delete(
                    f"/api/v1/currencies/{currency_id}", headers=auth(admin_token)
                )
                check("admin deletes currency", r.status_code == 204, f"got {r.status_code}")
                if r.status_code == 204:
                    created_currency_ids.clear()

            r = await client.patch(
                f"/api/v1/users/{alice_id}",
                headers=auth(alice_token),
                json={"role": "admin", "is_verified": False, "username": f"smoke_alice2_{tag}"},
            )
            body = r.json() if r.status_code == 200 else {}
            check(
                "user patch cannot escalate role/status",
                r.status_code == 200
                and body.get("role") == "user"
                and body.get("is_verified") is True
                and body.get("username") == f"smoke_alice2_{tag}",
                f"got {r.status_code} role={body.get('role')} verified={body.get('is_verified')}",
            )

            r = await client.patch(
                f"/api/v1/users/{bob_id}",
                headers=auth(admin_token),
                json={"is_verified": False},
            )
            body = r.json() if r.status_code == 200 else {}
            check(
                "admin patches user",
                r.status_code == 200 and body.get("is_verified") is False,
                f"got {r.status_code}",
            )

            r = await client.post(
                "/api/v1/categories",
                headers=auth(alice_token),
                json={"category_name": "Smoke Food", "category_type": "expense"},
            )
            body = r.json() if r.status_code == 201 else {}
            category_id = body.get("category_id")
            check(
                "create category",
                r.status_code == 201 and body.get("user_id") == alice_id,
                f"got {r.status_code}",
            )
            if category_id:
                created_category_ids.append(category_id)

                r = await client.get(
                    f"/api/v1/categories/{category_id}", headers=auth(alice_token)
                )
                check("get own category", r.status_code == 200, f"got {r.status_code}")

                r = await client.delete(
                    f"/api/v1/categories/{category_id}", headers=auth(alice_token)
                )
                check("delete own category", r.status_code == 204, f"got {r.status_code}")
                if r.status_code == 204:
                    created_category_ids.clear()

            r = await client.delete(
                f"/api/v1/accounts/{alice_account_id}", headers=auth(alice_token)
            )
            check("owner deletes account", r.status_code == 204, f"got {r.status_code}")
            if r.status_code == 204:
                created_account_ids.clear()

            r = await client.get(
                f"/api/v1/accounts/{alice_account_id}", headers=auth(alice_token)
            )
            check("deleted account -> 404", r.status_code == 404, f"got {r.status_code}")

            r = await client.delete(
                f"/api/v1/users/{bob_id}", headers=auth(alice_token)
            )
            check("non-admin delete user -> 403", r.status_code == 403, f"got {r.status_code}")
    finally:
        async with async_session() as session:
            if created_account_ids:
                await session.execute(
                    delete(Account).where(Account.account_id.in_(created_account_ids))
                )
            if created_category_ids:
                await session.execute(
                    delete(Category).where(Category.category_id.in_(created_category_ids))
                )
            if created_currency_ids:
                await session.execute(
                    delete(Currency).where(Currency.currency_id.in_(created_currency_ids))
                )
            await session.execute(
                delete(User).where(User.user_id.in_([admin_id, alice_id, bob_id]))
            )
            await session.commit()

    failed = 0
    for ok, name, detail in results:
        if not ok:
            failed += 1
        print(f"{'PASS' if ok else 'FAIL'}  {name}  ({detail})")
    print(f"\n{len(results) - failed}/{len(results)} checks passed")
    if failed:
        raise SystemExit(1)


if __name__ == "__main__":
    asyncio.run(main())
