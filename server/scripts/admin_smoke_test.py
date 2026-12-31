"""Smoke test the auth and admin endpoints against the local database.

Run from server/:  .venv/Scripts/python.exe -m scripts.admin_smoke_test
"""

import asyncio
import uuid
from datetime import timedelta

import httpx
from sqlalchemy import delete

from app.core.database import async_session, utcnow
from app.core.enum import Account_Type, User_Role, User_Status
from app.core.security import create_access_token, new_refresh_token
from app.main import app
from app.models import (
    Account,
    Admin_Audit_Log,
    Currency,
    Refresh_Token,
    User,
)

results: list[tuple[bool, str, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((condition, name, detail))


def auth(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


async def main() -> None:
    tag = uuid.uuid4().hex[:8]
    async with async_session() as session:
        admin = User(
            firebase_uid=f"adm_admin_{tag}",
            username=f"adm_admin_{tag}",
            email=f"adm_admin_{tag}@example.com",
            role=User_Role.ADMIN,
            status=User_Status.ACTIVE,
            is_active=True,
            is_verified=True,
        )
        alice = User(
            firebase_uid=f"adm_alice_{tag}",
            username=f"adm_alice_{tag}",
            email=f"adm_alice_{tag}@example.com",
            role=User_Role.USER,
            status=User_Status.ACTIVE,
            is_active=True,
            is_verified=True,
        )
        charlie = User(
            firebase_uid=f"adm_charlie_{tag}",
            username=f"adm_charlie_{tag}",
            email=f"adm_charlie_{tag}@example.com",
            role=User_Role.USER,
            status=User_Status.ACTIVE,
            is_active=True,
            is_verified=True,
        )
        session.add_all([admin, alice, charlie])
        await session.commit()
        admin_id, alice_id, charlie_id = (
            admin.user_id,
            alice.user_id,
            charlie.user_id,
        )

        now = utcnow()
        raw_refresh, refresh_hash = new_refresh_token()
        session_row = Refresh_Token(
            user_id=alice_id,
            token_hash=refresh_hash,
            user_agent="smoke-test",
            ip_address="127.0.0.1",
            created_at=now,
            last_used_at=now,
            expires_at=now + timedelta(days=30),
        )
        session.add(session_row)
        session.add(
            Account(
                user_id=alice_id,
                account_name="Smoke Wallet",
                account_type=Account_Type.CASH,
                currency_code="USD",
                opening_balance=0,
            )
        )
        await session.commit()
        refresh_token_id = session_row.refresh_token_id

    admin_token = create_access_token(admin_id)
    alice_token = create_access_token(alice_id)
    charlie_token = create_access_token(charlie_id)
    tokens = [admin_token, alice_token, charlie_token]
    created_user_ids = [admin_id, alice_id, charlie_id]
    created_currency_id: int | None = None
    currency_code = f"Z{tag[:2].upper()}"

    transport = httpx.ASGITransport(app=app)
    try:
        async with httpx.AsyncClient(
            transport=transport, base_url="http://test"
        ) as client:
            # --- /auth/me ---
            r = await client.get("/api/v1/auth/me", headers=auth(alice_token))
            check(
                "auth/me returns caller",
                r.status_code == 200 and r.json().get("user_id") == alice_id,
                f"got {r.status_code}",
            )
            r = await client.get("/api/v1/auth/me")
            check("auth/me without token -> 401", r.status_code == 401, f"got {r.status_code}")

            # --- refresh token rotation ---
            r = await client.post(
                "/api/v1/auth/refresh", json={"refresh_token": raw_refresh}
            )
            ok = r.status_code == 200
            body = r.json() if ok else {}
            check(
                "auth/refresh rotates token",
                ok
                and body.get("refresh_token") not in (None, raw_refresh)
                and body.get("token_type") == "bearer"
                and body.get("expires_in") == 15 * 60
                and body.get("refresh_expires_in") == 30 * 86400
                and body.get("user", {}).get("user_id") == alice_id,
                f"got {r.status_code}",
            )
            new_access = body.get("access_token", "")
            new_refresh = body.get("refresh_token", "")

            r = await client.get("/api/v1/auth/me", headers=auth(new_access))
            check(
                "refreshed access token works",
                r.status_code == 200 and r.json().get("user_id") == alice_id,
                f"got {r.status_code}",
            )

            r = await client.post(
                "/api/v1/auth/refresh", json={"refresh_token": raw_refresh}
            )
            check("old refresh token -> 401", r.status_code == 401, f"got {r.status_code}")

            # camelCase alias
            r = await client.post(
                "/api/v1/auth/refreshTokens", json={"refresh_token": new_refresh}
            )
            ok = r.status_code == 200
            body2 = r.json() if ok else {}
            check(
                "auth/refreshTokens alias rotates token",
                ok and body2.get("refresh_token") not in (None, new_refresh),
                f"got {r.status_code}",
            )
            rotated_refresh = body2.get("refresh_token", "")

            # --- sessions list / revoke ---
            r = await client.get("/api/v1/auth/sessions", headers=auth(new_access))
            ids = (
                [s["refresh_token_id"] for s in r.json()]
                if r.status_code == 200
                else []
            )
            check(
                "auth/sessions lists own active session",
                r.status_code == 200 and ids == [refresh_token_id],
                f"got {r.status_code} ids={ids}",
            )
            r = await client.get("/api/v1/auth/sessions", headers=auth(admin_token))
            ids = (
                [s["refresh_token_id"] for s in r.json()]
                if r.status_code == 200
                else None
            )
            check(
                "auth/sessions excludes other users",
                r.status_code == 200 and refresh_token_id not in (ids or []),
                f"got {r.status_code}",
            )
            r = await client.delete(
                f"/api/v1/auth/sessions/{refresh_token_id}",
                headers=auth(charlie_token),
            )
            check(
                "other user cannot revoke session -> 404",
                r.status_code == 404,
                f"got {r.status_code}",
            )
            r = await client.delete(
                f"/api/v1/auth/sessions/{refresh_token_id}",
                headers=auth(new_access),
            )
            check("owner revokes session -> 204", r.status_code == 204, f"got {r.status_code}")
            r = await client.post(
                "/api/v1/auth/refresh", json={"refresh_token": rotated_refresh}
            )
            check("revoked refresh token -> 401", r.status_code == 401, f"got {r.status_code}")

            # --- logout revokes a refresh token and clears cookie ---
            raw_logout, logout_hash = new_refresh_token()
            async with async_session() as session:
                row = Refresh_Token(
                    user_id=alice_id,
                    token_hash=logout_hash,
                    created_at=utcnow(),
                    expires_at=utcnow() + timedelta(days=30),
                )
                session.add(row)
                await session.commit()
                logout_row_id = row.refresh_token_id
            r = await client.post(
                "/api/v1/auth/logout", json={"refresh_token": raw_logout}
            )
            check(
                "logout -> 204 and clears cookie",
                r.status_code == 204 and "session=" in r.headers.get("set-cookie", ""),
                f"got {r.status_code} cookies={r.headers.get('set-cookie', '')[:40]}",
            )
            async with async_session() as session:
                row = await session.get(Refresh_Token, logout_row_id)
                check(
                    "logout revoked refresh token",
                    row is not None and row.revoked_at is not None,
                    "row missing or not revoked",
                )

            # --- Firebase-only endpoints reject bad tokens ---
            r = await client.post(
                "/api/v1/auth/firebase", json={"id_token": "not-a-real-token"}
            )
            check("auth/firebase bad token -> 401", r.status_code == 401, f"got {r.status_code}")
            r = await client.post(
                "/api/v1/auth/session", json={"id_token": "not-a-real-token"}
            )
            check("auth/session bad token -> 401", r.status_code == 401, f"got {r.status_code}")

            # --- admin stats / listing / drill-down ---
            r = await client.get("/api/v1/admin/stats/overview", headers=auth(alice_token))
            check("non-admin stats -> 403", r.status_code == 403, f"got {r.status_code}")
            r = await client.get(
                "/api/v1/admin/stats/overview?days=7", headers=auth(admin_token)
            )
            ok = r.status_code == 200
            stats = r.json() if ok else {}
            check(
                "admin stats overview",
                ok
                and stats.get("range_days") == 7
                and len(stats.get("signups", [])) == 7
                and len(stats.get("transactions", [])) == 7
                and stats.get("totals", {}).get("users", 0) >= 3
                and any(role["role"] == "admin" and role["count"] >= 1 for role in stats.get("roles", [])),
                f"got {r.status_code} {str(stats)[:120]}",
            )

            r = await client.get("/api/v1/admin/users", headers=auth(alice_token))
            check("non-admin user search -> 403", r.status_code == 403, f"got {r.status_code}")
            r = await client.get(
                f"/api/v1/admin/users?search=adm_alice_{tag}", headers=auth(admin_token)
            )
            ok = r.status_code == 200
            page = r.json() if ok else {}
            check(
                "admin user search",
                ok
                and page.get("total") == 1
                and page["items"][0]["user_id"] == alice_id,
                f"got {r.status_code} total={page.get('total')}",
            )

            r = await client.get(
                f"/api/v1/admin/users/{alice_id}/summary", headers=auth(admin_token)
            )
            ok = r.status_code == 200
            summary = r.json() if ok else {}
            check(
                "admin user summary",
                ok
                and summary.get("user", {}).get("user_id") == alice_id
                and summary.get("accounts", 0) >= 1,
                f"got {r.status_code} {str(summary)[:100]}",
            )

            r = await client.get(
                f"/api/v1/admin/users/{alice_id}/accounts", headers=auth(admin_token)
            )
            ok = r.status_code == 200
            accts = r.json() if ok else {}
            check(
                "admin user accounts",
                ok and accts.get("total", 0) >= 1 and len(accts.get("items", [])) >= 1,
                f"got {r.status_code}",
            )
            for resource in ("transactions", "budgets", "goals"):
                r = await client.get(
                    f"/api/v1/admin/users/{alice_id}/{resource}",
                    headers=auth(admin_token),
                )
                check(
                    f"admin user {resource}",
                    r.status_code == 200 and "items" in r.json() and "total" in r.json(),
                    f"got {r.status_code}",
                )
            for resource in ("accounts", "transactions", "budgets", "goals"):
                r = await client.get(
                    f"/api/v1/admin/{resource}", headers=auth(alice_token)
                )
                check(
                    f"non-admin global {resource} -> 403",
                    r.status_code == 403,
                    f"got {r.status_code}",
                )
                r = await client.get(
                    f"/api/v1/admin/{resource}?limit=1", headers=auth(admin_token)
                )
                check(
                    f"admin global {resource} page",
                    r.status_code == 200
                    and "items" in r.json()
                    and "total" in r.json(),
                    f"got {r.status_code}",
                )
            r = await client.get(
                f"/api/v1/admin/accounts?search=Smoke%20Wallet&user_id={alice_id}"
                "&account_type=cash&currency_code=USD&is_archived=false"
                "&sort=account_name&order=asc&limit=1",
                headers=auth(admin_token),
            )
            account_page = r.json() if r.status_code == 200 else {}
            account_items = account_page.get("items", [])
            check(
                "global accounts filters, sort and owner details",
                r.status_code == 200
                and account_page.get("total") == 1
                and len(account_items) == 1
                and account_items[0].get("owner", {}).get("email")
                == f"adm_alice_{tag}@example.com",
                f"got {r.status_code} {str(account_page)[:120]}",
            )
            r = await client.get(
                "/api/v1/admin/users/99999999/summary", headers=auth(admin_token)
            )
            check("admin summary missing user -> 404", r.status_code == 404, f"got {r.status_code}")

            # --- user mutations: guards + audit ---
            r = await client.post(
                "/api/v1/users",
                headers=auth(admin_token),
                json={
                    "email": f"adm_new_{tag}@example.com",
                    "username": f"adm_new_{tag}",
                    "firebase_uid": f"adm_new_{tag}",
                },
            )
            ok = r.status_code == 201
            created = r.json() if ok else {}
            new_user_id = created.get("user_id")
            if new_user_id is not None:
                created_user_ids.append(new_user_id)
            check("admin creates user", ok and new_user_id is not None, f"got {r.status_code}")

            r = await client.patch(
                f"/api/v1/users/{new_user_id}",
                headers=auth(admin_token),
                json={"role": "admin", "is_verified": True},
            )
            check(
                "admin updates user role",
                r.status_code == 200 and r.json().get("role") == "admin",
                f"got {r.status_code}",
            )

            r = await client.patch(
                f"/api/v1/users/{admin_id}",
                headers=auth(admin_token),
                json={"role": "user"},
            )
            check("admin cannot demote self -> 400", r.status_code == 400, f"got {r.status_code}")
            r = await client.patch(
                f"/api/v1/users/{admin_id}",
                headers=auth(admin_token),
                json={"is_active": False},
            )
            check("admin cannot deactivate self -> 400", r.status_code == 400, f"got {r.status_code}")
            r = await client.delete(
                f"/api/v1/users/{admin_id}", headers=auth(admin_token)
            )
            check("admin cannot delete self -> 400", r.status_code == 400, f"got {r.status_code}")

            r = await client.delete(
                f"/api/v1/users/{new_user_id}", headers=auth(admin_token)
            )
            check("admin deletes user -> 204", r.status_code == 204, f"got {r.status_code}")

            r = await client.get(
                f"/api/v1/admin/audit-logs?entity_type=user&entity_id={new_user_id}",
                headers=auth(admin_token),
            )
            ok = r.status_code == 200
            audit = r.json() if ok else {}
            actions = sorted(item["action"] for item in audit.get("items", []))
            check(
                "user mutations are audited",
                ok
                and actions == ["user.create", "user.delete", "user.update"]
                and all(
                    item["actor_user_id"] == admin_id
                    for item in audit.get("items", [])
                ),
                f"got {r.status_code} actions={actions}",
            )
            r = await client.get(
                "/api/v1/admin/audit-logs", headers=auth(alice_token)
            )
            check("non-admin audit logs -> 403", r.status_code == 403, f"got {r.status_code}")

            # --- currency CRUD + audit ---
            r = await client.post(
                "/api/v1/currencies",
                headers=auth(admin_token),
                json={"code": currency_code, "name": "Smoke Currency", "symbol": "S"},
            )
            ok = r.status_code == 201
            currency = r.json() if ok else {}
            created_currency_id = currency.get("currency_id")
            check("admin creates currency", ok, f"got {r.status_code}")
            r = await client.patch(
                f"/api/v1/currencies/{created_currency_id}",
                headers=auth(admin_token),
                json={"name": "Smoke Currency Updated"},
            )
            check(
                "admin updates currency",
                r.status_code == 200 and r.json().get("name") == "Smoke Currency Updated",
                f"got {r.status_code}",
            )
            r = await client.delete(
                f"/api/v1/currencies/{created_currency_id}",
                headers=auth(admin_token),
            )
            check("admin deletes currency -> 204", r.status_code == 204, f"got {r.status_code}")
            r = await client.get(
                f"/api/v1/admin/audit-logs?entity_type=currency&entity_id={created_currency_id}",
                headers=auth(admin_token),
            )
            actions = (
                sorted(item["action"] for item in r.json().get("items", []))
                if r.status_code == 200
                else []
            )
            check(
                "currency mutations are audited",
                actions == ["currency.create", "currency.delete", "currency.update"],
                f"got {r.status_code} actions={actions}",
            )

            # --- /admin redirect ---
            r = await client.get("/admin", follow_redirects=False)
            check("GET /admin redirects to /admin/", r.status_code == 307, f"got {r.status_code}")
    finally:
        async with async_session() as session:
            await session.execute(
                delete(Admin_Audit_Log).where(
                    Admin_Audit_Log.actor_email.like(f"adm_%_{tag}%")
                )
            )
            await session.execute(
                delete(Admin_Audit_Log).where(
                    Admin_Audit_Log.entity_id.in_(
                        [str(uid) for uid in created_user_ids]
                        + ([str(created_currency_id)] if created_currency_id else [])
                    )
                )
            )
            await session.execute(
                delete(Refresh_Token).where(Refresh_Token.user_id.in_([alice_id]))
            )
            await session.execute(
                delete(Account).where(Account.user_id.in_([alice_id]))
            )
            if created_currency_id is not None:
                await session.execute(
                    delete(Currency).where(Currency.currency_id == created_currency_id)
                )
            await session.execute(delete(User).where(User.user_id.in_(created_user_ids)))
            await session.commit()
        # tokens list kept for debugging
        _ = tokens

    failed = [item for item in results if not item[0]]
    for ok, name, detail in results:
        mark = "PASS" if ok else "FAIL"
        print(f"[{mark}] {name}" + (f" ({detail})" if detail and not ok else ""))
    print(f"\n{len(results) - len(failed)}/{len(results)} checks passed")
    if failed:
        raise SystemExit(1)


if __name__ == "__main__":
    asyncio.run(main())
