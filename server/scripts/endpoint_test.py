"""Test every API v1 CRUD endpoint against the local database.

Run from server/:  .venv/Scripts/python.exe -m scripts.endpoint_test
"""

import asyncio
import uuid
from typing import Any

import httpx
from sqlalchemy import delete

from app.core.database import async_session
from app.core.enum import User_Role, User_Status
from app.core.security import create_access_token
from app.main import app
from app.models import (
    Account,
    Bill,
    Bill_Payment,
    Budget,
    Budget_Category,
    Category,
    Currency,
    Device,
    Goal_Contribution,
    Merchant,
    Recurring_Transaction,
    Savings_Goal,
    Tag,
    Transaction_Attachment,
    Transaction_Receipt,
    Transaction_Tag,
    Transection,
    User,
    User_Avatar,
    User_Settings,
)

API = "/api/v1"
results: list[tuple[bool, str, str]] = []
created: dict[Any, list[int]] = {}

# Children first so the cleanup deletes rows in a safe order.
DELETE_ORDER = [
    Transaction_Tag,
    Transaction_Attachment,
    Transaction_Receipt,
    Bill_Payment,
    Goal_Contribution,
    Budget_Category,
    Recurring_Transaction,
    Transection,
    Bill,
    Budget,
    Savings_Goal,
    Merchant,
    Tag,
    Device,
    User_Avatar,
    User_Settings,
    Account,
    Category,
    Currency,
    User,
]


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((bool(condition), name, detail))


def auth(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


def track(model: Any, row_id: int | None) -> None:
    if row_id is not None:
        created.setdefault(model, []).append(row_id)


def untrack(model: Any, row_id: int) -> None:
    ids = created.get(model, [])
    if row_id in ids:
        ids.remove(row_id)


async def api_create(
    client: httpx.AsyncClient,
    name: str,
    path: str,
    token: str,
    payload: dict[str, Any],
    key: str,
    model: Any,
) -> int | None:
    r = await client.post(path, headers=auth(token), json=payload)
    body = r.json() if r.status_code == 201 else {}
    row_id = body.get(key)
    check(
        f"setup {name}: create -> 201",
        r.status_code == 201 and row_id is not None,
        f"got {r.status_code} {r.text[:200]}",
    )
    if row_id is not None:
        track(model, row_id)
    return row_id


async def test_user_scoped(
    client: httpx.AsyncClient,
    ctx: dict[str, Any],
    name: str,
    path: str,
    key: str,
    payload: dict[str, Any],
    update: dict[str, Any],
    expect_field: str,
    expect_value: Any,
    model: Any,
) -> None:
    at, bt, adm = ctx["alice_token"], ctx["bob_token"], ctx["admin_token"]
    p = {**payload, "user_id": ctx["bob_id"]}
    r = await client.post(f"{API}{path}", headers=auth(at), json=p)
    body = r.json() if r.status_code == 201 else {}
    row_id = body.get(key)
    check(
        f"{name}: create -> 201",
        r.status_code == 201 and row_id is not None,
        f"got {r.status_code} {r.text[:200]}",
    )
    if row_id is None:
        return
    track(model, row_id)
    check(
        f"{name}: create sets owner to caller",
        body.get("user_id") == ctx["alice_id"],
        f"got user_id={body.get('user_id')}",
    )

    r = await client.get(f"{API}{path}/{row_id}", headers=auth(at))
    check(f"{name}: owner get -> 200", r.status_code == 200, f"got {r.status_code}")
    r = await client.get(f"{API}{path}/{row_id}", headers=auth(adm))
    check(f"{name}: admin get -> 200", r.status_code == 200, f"got {r.status_code}")
    r = await client.get(f"{API}{path}/{row_id}", headers=auth(bt))
    check(f"{name}: other get -> 404", r.status_code == 404, f"got {r.status_code}")

    for who, token, want_row in (("owner", at, True), ("other", bt, False), ("admin", adm, True)):
        r = await client.get(f"{API}{path}?limit=500", headers=auth(token))
        ids = [row.get(key) for row in r.json()] if r.status_code == 200 else []
        check(
            f"{name}: {who} list {'includes' if want_row else 'excludes'} row",
            r.status_code == 200 and ((row_id in ids) == want_row),
            f"got {r.status_code}",
        )

    r = await client.patch(
        f"{API}{path}/{row_id}",
        headers=auth(at),
        json={**update, "user_id": ctx["bob_id"]},
    )
    body = r.json() if r.status_code == 200 else {}
    check(
        f"{name}: owner patch and user_id frozen",
        r.status_code == 200
        and body.get(expect_field) == expect_value
        and body.get("user_id") == ctx["alice_id"],
        f"got {r.status_code} {expect_field}={body.get(expect_field)} user_id={body.get('user_id')}",
    )

    r = await client.patch(f"{API}{path}/{row_id}", headers=auth(bt), json=update)
    check(f"{name}: other patch -> 404", r.status_code == 404, f"got {r.status_code}")
    r = await client.delete(f"{API}{path}/{row_id}", headers=auth(bt))
    check(f"{name}: other delete -> 404", r.status_code == 404, f"got {r.status_code}")

    r = await client.delete(f"{API}{path}/{row_id}", headers=auth(at))
    check(f"{name}: owner delete -> 204", r.status_code == 204, f"got {r.status_code}")
    if r.status_code == 204:
        untrack(model, row_id)
    r = await client.get(f"{API}{path}/{row_id}", headers=auth(at))
    check(f"{name}: get after delete -> 404", r.status_code == 404, f"got {r.status_code}")


async def test_child(
    client: httpx.AsyncClient,
    ctx: dict[str, Any],
    name: str,
    path: str,
    key: str,
    payload: dict[str, Any],
    update: dict[str, Any],
    expect_field: str,
    expect_value: Any,
    model: Any,
) -> None:
    at, bt, adm = ctx["alice_token"], ctx["bob_token"], ctx["admin_token"]
    r = await client.post(f"{API}{path}", headers=auth(bt), json=payload)
    check(
        f"{name}: create under other user's parent -> 404",
        r.status_code == 404,
        f"got {r.status_code}",
    )

    r = await client.post(f"{API}{path}", headers=auth(at), json=payload)
    body = r.json() if r.status_code == 201 else {}
    row_id = body.get(key)
    check(
        f"{name}: owner create -> 201",
        r.status_code == 201 and row_id is not None,
        f"got {r.status_code} {r.text[:200]}",
    )
    if row_id is None:
        return
    track(model, row_id)

    r = await client.get(f"{API}{path}/{row_id}", headers=auth(at))
    check(f"{name}: owner get -> 200", r.status_code == 200, f"got {r.status_code}")
    r = await client.get(f"{API}{path}/{row_id}", headers=auth(adm))
    check(f"{name}: admin get -> 200", r.status_code == 200, f"got {r.status_code}")
    r = await client.get(f"{API}{path}/{row_id}", headers=auth(bt))
    check(f"{name}: other get -> 404", r.status_code == 404, f"got {r.status_code}")

    for who, token, want_row in (("owner", at, True), ("other", bt, False), ("admin", adm, True)):
        r = await client.get(f"{API}{path}?limit=500", headers=auth(token))
        ids = [row.get(key) for row in r.json()] if r.status_code == 200 else []
        check(
            f"{name}: {who} list {'includes' if want_row else 'excludes'} row",
            r.status_code == 200 and ((row_id in ids) == want_row),
            f"got {r.status_code}",
        )

    r = await client.patch(f"{API}{path}/{row_id}", headers=auth(at), json=update)
    body = r.json() if r.status_code == 200 else {}
    check(
        f"{name}: owner patch",
        r.status_code == 200 and body.get(expect_field) == expect_value,
        f"got {r.status_code} {expect_field}={body.get(expect_field)}",
    )
    r = await client.patch(f"{API}{path}/{row_id}", headers=auth(bt), json=update)
    check(f"{name}: other patch -> 404", r.status_code == 404, f"got {r.status_code}")
    r = await client.delete(f"{API}{path}/{row_id}", headers=auth(bt))
    check(f"{name}: other delete -> 404", r.status_code == 404, f"got {r.status_code}")

    r = await client.delete(f"{API}{path}/{row_id}", headers=auth(at))
    check(f"{name}: owner delete -> 204", r.status_code == 204, f"got {r.status_code}")
    if r.status_code == 204:
        untrack(model, row_id)
    r = await client.get(f"{API}{path}/{row_id}", headers=auth(at))
    check(f"{name}: get after delete -> 404", r.status_code == 404, f"got {r.status_code}")


async def main() -> None:
    tag = uuid.uuid4().hex[:8]
    async with async_session() as session:
        admin = User(
            firebase_uid=f"ep_admin_{tag}",
            username=f"ep_admin_{tag}",
            email=f"ep_admin_{tag}@example.com",
            role=User_Role.ADMIN,
            status=User_Status.ACTIVE,
            is_active=True,
            is_verified=True,
        )
        alice = User(
            firebase_uid=f"ep_alice_{tag}",
            username=f"ep_alice_{tag}",
            email=f"ep_alice_{tag}@example.com",
            role=User_Role.USER,
            status=User_Status.ACTIVE,
            is_active=True,
            is_verified=True,
        )
        bob = User(
            firebase_uid=f"ep_bob_{tag}",
            username=f"ep_bob_{tag}",
            email=f"ep_bob_{tag}@example.com",
            role=User_Role.USER,
            status=User_Status.ACTIVE,
            is_active=True,
            is_verified=True,
        )
        session.add_all([admin, alice, bob])
        await session.commit()
        admin_id, alice_id, bob_id = admin.user_id, alice.user_id, bob.user_id

    ctx = {
        "admin_token": create_access_token(admin_id),
        "alice_token": create_access_token(alice_id),
        "bob_token": create_access_token(bob_id),
        "admin_id": admin_id,
        "alice_id": alice_id,
        "bob_id": bob_id,
    }
    at, bt, adm = ctx["alice_token"], ctx["bob_token"], ctx["admin_token"]

    transport = httpx.ASGITransport(app=app)
    try:
        async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
            r = await client.get(f"{API}/accounts")
            check("no token -> 401", r.status_code == 401, f"got {r.status_code}")
            r = await client.get("/health")
            check("health -> 200", r.status_code == 200, f"got {r.status_code}")

            # --- users ---
            r = await client.post(
                f"{API}/users", headers=auth(at), json={"username": f"ep_x_{tag}"}
            )
            check("users: non-admin create -> 403", r.status_code == 403, f"got {r.status_code}")
            r = await client.get(f"{API}/users?limit=500", headers=auth(at))
            ids = [u["user_id"] for u in r.json()] if r.status_code == 200 else []
            check(
                "users: non-admin list shows only self",
                r.status_code == 200 and ids == [alice_id],
                f"got {r.status_code} ids={ids}",
            )
            r = await client.get(f"{API}/users?limit=500", headers=auth(adm))
            ids = [u["user_id"] for u in r.json()] if r.status_code == 200 else []
            check(
                "users: admin list shows all",
                r.status_code == 200 and {admin_id, alice_id, bob_id}.issubset(set(ids)),
                f"got {r.status_code}",
            )
            r = await client.get(f"{API}/users/{alice_id}", headers=auth(at))
            check("users: get self -> 200", r.status_code == 200, f"got {r.status_code}")
            r = await client.get(f"{API}/users/{bob_id}", headers=auth(at))
            check("users: get other -> 404", r.status_code == 404, f"got {r.status_code}")
            r = await client.patch(
                f"{API}/users/{alice_id}",
                headers=auth(at),
                json={
                    "username": f"ep_alice2_{tag}",
                    "role": "admin",
                    "is_verified": False,
                },
            )
            body = r.json() if r.status_code == 200 else {}
            check(
                "users: self patch cannot escalate",
                r.status_code == 200
                and body.get("role") == "user"
                and body.get("is_verified") is True
                and body.get("username") == f"ep_alice2_{tag}",
                f"got {r.status_code} role={body.get('role')} verified={body.get('is_verified')}",
            )
            r = await client.post(
                f"{API}/users",
                headers=auth(adm),
                json={"username": f"ep_temp_{tag}", "email": f"ep_temp_{tag}@example.com"},
            )
            body = r.json() if r.status_code == 201 else {}
            temp_id = body.get("user_id")
            check("users: admin create -> 201", r.status_code == 201 and temp_id is not None, f"got {r.status_code}")
            if temp_id:
                track(User, temp_id)
                r = await client.patch(
                    f"{API}/users/{temp_id}", headers=auth(adm), json={"is_verified": True}
                )
                body = r.json() if r.status_code == 200 else {}
                check(
                    "users: admin patch",
                    r.status_code == 200 and body.get("is_verified") is True,
                    f"got {r.status_code}",
                )
            r = await client.delete(f"{API}/users/{bob_id}", headers=auth(at))
            check("users: non-admin delete -> 403", r.status_code == 403, f"got {r.status_code}")
            if temp_id:
                r = await client.delete(f"{API}/users/{temp_id}", headers=auth(adm))
                check("users: admin delete -> 204", r.status_code == 204, f"got {r.status_code}")
                if r.status_code == 204:
                    untrack(User, temp_id)
                r = await client.get(f"{API}/users/{temp_id}", headers=auth(adm))
                check("users: get after delete -> 404", r.status_code == 404, f"got {r.status_code}")

            # --- currencies (shared; admin writes only) ---
            code = "Z" + chr(65 + int(tag[0], 16)) + chr(65 + int(tag[1], 16))
            currency_payload = {"code": code, "name": f"Smoke {tag}", "symbol": "S"}
            r = await client.get(f"{API}/currencies?limit=500", headers=auth(at))
            check("currencies: user list -> 200", r.status_code == 200, f"got {r.status_code}")
            r = await client.post(f"{API}/currencies", headers=auth(at), json=currency_payload)
            check("currencies: non-admin create -> 403", r.status_code == 403, f"got {r.status_code}")
            currency_id = await api_create(
                client, "currencies", f"{API}/currencies", adm, currency_payload, "currency_id", Currency
            )
            if currency_id:
                r = await client.get(f"{API}/currencies/{currency_id}", headers=auth(at))
                check("currencies: user get -> 200", r.status_code == 200, f"got {r.status_code}")
                r = await client.patch(
                    f"{API}/currencies/{currency_id}", headers=auth(at), json={"name": "Nope"}
                )
                check("currencies: non-admin patch -> 403", r.status_code == 403, f"got {r.status_code}")
                r = await client.delete(f"{API}/currencies/{currency_id}", headers=auth(at))
                check("currencies: non-admin delete -> 403", r.status_code == 403, f"got {r.status_code}")
                r = await client.patch(
                    f"{API}/currencies/{currency_id}",
                    headers=auth(adm),
                    json={"name": f"Smoke2 {tag}"},
                )
                body = r.json() if r.status_code == 200 else {}
                check(
                    "currencies: admin patch",
                    r.status_code == 200 and body.get("name") == f"Smoke2 {tag}",
                    f"got {r.status_code}",
                )
                r = await client.delete(f"{API}/currencies/{currency_id}", headers=auth(adm))
                check("currencies: admin delete -> 204", r.status_code == 204, f"got {r.status_code}")
                if r.status_code == 204:
                    untrack(Currency, currency_id)
                r = await client.get(f"{API}/currencies/{currency_id}", headers=auth(adm))
                check("currencies: get after delete -> 404", r.status_code == 404, f"got {r.status_code}")

            # --- prerequisite rows owned by alice ---
            cat1 = await api_create(
                client, "category1", f"{API}/categories", at,
                {"category_name": f"cat1_{tag}", "category_type": "expense"},
                "category_id", Category,
            )
            cat2 = await api_create(
                client, "category2", f"{API}/categories", at,
                {"category_name": f"cat2_{tag}", "category_type": "expense"},
                "category_id", Category,
            )
            acc1 = await api_create(
                client, "account1", f"{API}/accounts", at,
                {"account_name": f"acc1_{tag}", "account_type": "cash", "currency_code": "USD"},
                "account_id", Account,
            )
            tag1 = await api_create(
                client, "tag1", f"{API}/tags", at,
                {"tag_name": f"tag1_{tag}", "color": "#112233"},
                "tag_id", Tag,
            )
            tag2 = await api_create(
                client, "tag2", f"{API}/tags", at,
                {"tag_name": f"tag2_{tag}", "color": "#445566"},
                "tag_id", Tag,
            )
            budget1 = None
            tx1 = None
            goal1 = None
            merchant1 = None
            bill1 = None
            if cat1:
                budget1 = await api_create(
                    client, "budget1", f"{API}/budgets", at,
                    {
                        "category_id": cat1,
                        "budget_name": f"budget1_{tag}",
                        "budget_type": "monthly",
                        "amount": "100.00",
                        "currency_code": "USD",
                        "start_date": "2026-01-01T00:00:00Z",
                        "end_date": "2026-12-31T00:00:00Z",
                    },
                    "budget_id", Budget,
                )
            if acc1 and cat1:
                tx1 = await api_create(
                    client, "transection1", f"{API}/transections", at,
                    {
                        "account_id": acc1,
                        "category_id": cat1,
                        "transection_type": "expense",
                        "amount": "12.50",
                        "currency_code": "USD",
                        "payment_method": "cash",
                        "transaction_date": "2026-01-02T10:00:00Z",
                        "description": f"tx1_{tag}",
                    },
                    "transection_id", Transection,
                )
                goal1 = await api_create(
                    client, "goal1", f"{API}/savings-goals", at,
                    {
                        "goal_name": f"goal1_{tag}",
                        "target_amount": "500.00",
                        "currency_code": "USD",
                        "target_date": "2026-12-31T00:00:00Z",
                        "linked_account_id": acc1,
                    },
                    "savings_goal_id", Savings_Goal,
                )
            merchant1 = await api_create(
                client, "merchant1", f"{API}/merchants", at,
                {"name": f"merchant1_{tag}", "website": "https://example.com"},
                "merchant_id", Merchant,
            )
            if acc1 and cat1 and merchant1:
                bill1 = await api_create(
                    client, "bill1", f"{API}/bills", at,
                    {
                        "merchant_id": merchant1,
                        "account_id": acc1,
                        "category_id": cat1,
                        "name": f"bill1_{tag}",
                        "expected_amount": "50.00",
                        "currency_code": "USD",
                        "frequency": "monthly",
                        "next_due_date": "2026-02-01",
                        "end_date": "2026-12-31",
                        "reminder_days_before": 3,
                    },
                    "bill_id", Bill,
                )

            # --- user-scoped resources ---
            await test_user_scoped(
                client, ctx, "categories", "/categories", "category_id",
                {"category_name": f"cat_test_{tag}", "category_type": "expense"},
                {"category_name": f"cat_upd_{tag}"}, "category_name",
                f"cat_upd_{tag}", Category,
            )
            await test_user_scoped(
                client, ctx, "accounts", "/accounts", "account_id",
                {"account_name": f"acc_test_{tag}", "account_type": "cash", "currency_code": "USD"},
                {"account_name": f"acc_upd_{tag}"}, "account_name",
                f"acc_upd_{tag}", Account,
            )
            await test_user_scoped(
                client, ctx, "tags", "/tags", "tag_id",
                {"tag_name": f"tag_test_{tag}"},
                {"tag_name": f"tag_upd_{tag}"}, "tag_name",
                f"tag_upd_{tag}", Tag,
            )
            if cat1:
                await test_user_scoped(
                    client, ctx, "budgets", "/budgets", "budget_id",
                    {
                        "category_id": cat1,
                        "budget_name": f"budget_test_{tag}",
                        "budget_type": "monthly",
                        "amount": "200.00",
                        "currency_code": "USD",
                        "start_date": "2026-01-01T00:00:00Z",
                        "end_date": "2026-12-31T00:00:00Z",
                    },
                    {"budget_name": f"budget_upd_{tag}"}, "budget_name",
                    f"budget_upd_{tag}", Budget,
                )
            if acc1 and cat1:
                await test_user_scoped(
                    client, ctx, "transections", "/transections", "transection_id",
                    {
                        "account_id": acc1,
                        "category_id": cat1,
                        "transection_type": "expense",
                        "amount": "15.00",
                        "currency_code": "USD",
                        "payment_method": "cash",
                        "transaction_date": "2026-01-03T10:00:00Z",
                    },
                    {"description": f"tx_upd_{tag}"}, "description",
                    f"tx_upd_{tag}", Transection,
                )
                await test_user_scoped(
                    client, ctx, "recurring-transactions", "/recurring-transactions",
                    "recurring_transaction_id",
                    {
                        "category_id": cat1,
                        "account_id": acc1,
                        "transaction_type": "expense",
                        "amount": "9.99",
                        "currency_code": "USD",
                        "frequency": "monthly",
                        "next_run_date": "2026-02-01T00:00:00Z",
                        "start_date": "2026-01-01T00:00:00Z",
                    },
                    {"description": f"rec_upd_{tag}"}, "description",
                    f"rec_upd_{tag}", Recurring_Transaction,
                )
                await test_user_scoped(
                    client, ctx, "savings-goals", "/savings-goals", "savings_goal_id",
                    {
                        "goal_name": f"goal_test_{tag}",
                        "target_amount": "300.00",
                        "currency_code": "USD",
                        "target_date": "2026-12-31T00:00:00Z",
                    },
                    {"goal_name": f"goal_upd_{tag}"}, "goal_name",
                    f"goal_upd_{tag}", Savings_Goal,
                )
            if goal1:
                await test_user_scoped(
                    client, ctx, "goal-contributions", "/goal-contributions",
                    "goal_contribution_id",
                    {
                        "goal_id": goal1,
                        "contribution_amount": "25.00",
                        "contribution_date": "2026-01-05T00:00:00Z",
                    },
                    {"note": f"gc_upd_{tag}"}, "note",
                    f"gc_upd_{tag}", Goal_Contribution,
                )
            await test_user_scoped(
                client, ctx, "devices", "/devices", "device_id",
                {"device_name": f"dev_test_{tag}", "token": f"tok_{tag}", "platform": "ios"},
                {"device_name": f"dev_upd_{tag}"}, "device_name",
                f"dev_upd_{tag}", Device,
            )
            await test_user_scoped(
                client, ctx, "merchants", "/merchants", "merchant_id",
                {"name": f"merch_test_{tag}", "website": "https://shop.example.com"},
                {"name": f"merch_upd_{tag}"}, "name",
                f"merch_upd_{tag}", Merchant,
            )
            if acc1 and cat1:
                await test_user_scoped(
                    client, ctx, "bills", "/bills", "bill_id",
                    {
                        "account_id": acc1,
                        "category_id": cat1,
                        "name": f"bill_test_{tag}",
                        "expected_amount": "40.00",
                        "currency_code": "USD",
                        "frequency": "monthly",
                        "next_due_date": "2026-03-01",
                    },
                    {"name": f"bill_upd_{tag}"}, "name",
                    f"bill_upd_{tag}", Bill,
                )
            await test_user_scoped(
                client, ctx, "user-avatars", "/user-avatars", "avatar_id",
                {"url": f"https://example.com/{tag}/avatar.png"},
                {"url": f"https://example.com/{tag}/avatar_upd.png"}, "url",
                f"https://example.com/{tag}/avatar_upd.png", User_Avatar,
            )
            await test_user_scoped(
                client, ctx, "user-settings", "/user-settings", "settings_id",
                {},
                {"theme": "dark"}, "theme",
                "dark", User_Settings,
            )

            # --- child resources (ownership through parent) ---
            if budget1 and cat2:
                await test_child(
                    client, ctx, "budget-categories", "/budget-categories",
                    "budget_category_id",
                    {"budget_id": budget1, "category_id": cat1},
                    {"category_id": cat2}, "category_id", cat2, Budget_Category,
                )
            if tx1 and tag1 and tag2:
                await test_child(
                    client, ctx, "transaction-tags", "/transaction-tags",
                    "transaction_tag_id",
                    {"transaction_id": tx1, "tag_id": tag1},
                    {"tag_id": tag2}, "tag_id", tag2, Transaction_Tag,
                )
                await test_child(
                    client, ctx, "transaction-attachments", "/transaction-attachments",
                    "attachment_id",
                    {
                        "transaction_id": tx1,
                        "storage_key": f"receipts/{tag}_a.pdf",
                        "file_name": "a.pdf",
                        "mime_type": "application/pdf",
                        "file_size_bytes": 1234,
                    },
                    {"file_name": f"a_upd_{tag}.pdf"}, "file_name",
                    f"a_upd_{tag}.pdf", Transaction_Attachment,
                )
                await test_child(
                    client, ctx, "transaction-receipts", "/transaction-receipts",
                    "receipt_id",
                    {
                        "transaction_id": tx1,
                        "storage_key": f"receipts/{tag}_r.jpg",
                        "file_name": "r.jpg",
                        "mime_type": "image/jpeg",
                        "file_size_bytes": 2048,
                    },
                    {"file_name": f"r_upd_{tag}.jpg"}, "file_name",
                    f"r_upd_{tag}.jpg", Transaction_Receipt,
                )
            if bill1:
                await test_child(
                    client, ctx, "bill-payments", "/bill-payments",
                    "bill_payment_id",
                    {
                        "bill_id": bill1,
                        "due_date": "2026-02-01",
                        "amount": "50.00",
                        "currency_code": "USD",
                        "idempotency_key": f"idem_{tag}",
                    },
                    {"notes": f"pay_upd_{tag}"}, "notes",
                    f"pay_upd_{tag}", Bill_Payment,
                )

            # --- remove prerequisite rows in reverse order ---
            for label, path, row_id, model in (
                ("bill1", "/bills", bill1, Bill),
                ("budget1", "/budgets", budget1, Budget),
                ("goal1", "/savings-goals", goal1, Savings_Goal),
                ("merchant1", "/merchants", merchant1, Merchant),
                ("transection1", "/transections", tx1, Transection),
                ("category2", "/categories", cat2, Category),
                ("category1", "/categories", cat1, Category),
                ("tag2", "/tags", tag2, Tag),
                ("tag1", "/tags", tag1, Tag),
                ("account1", "/accounts", acc1, Account),
            ):
                if row_id is None:
                    continue
                r = await client.delete(f"{API}{path}/{row_id}", headers=auth(at))
                check(f"teardown {label}: delete -> 204", r.status_code == 204, f"got {r.status_code}")
                if r.status_code == 204:
                    untrack(model, row_id)
    finally:
        async with async_session() as session:
            for model in DELETE_ORDER:
                ids = created.get(model) or []
                if model is User:
                    ids = [*ids, admin_id, alice_id, bob_id]
                if not ids:
                    continue
                pk = model.__mapper__.primary_key[0]
                await session.execute(delete(model).where(pk.in_(ids)))
            await session.commit()

    failed = [item for item in results if not item[0]]
    for ok, name, detail in results:
        if not ok:
            print(f"FAIL  {name}  ({detail})")
    print(f"\n{len(results) - len(failed)}/{len(results)} checks passed")
    if failed:
        raise SystemExit(1)


if __name__ == "__main__":
    asyncio.run(main())
