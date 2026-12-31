from collections import defaultdict
from datetime import date, datetime, time, timedelta, timezone
from decimal import Decimal
from typing import Annotated, Any, Literal

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.deps import AdminUser
from app.core.database import get_db, utcnow
from app.core.enum import (
    Account_Type,
    Budget_period_type,
    Goal_Status,
    Transection_Status,
    Transection_Type,
    User_Role,
    User_Status,
)
from app.models import (
    Account,
    Admin_Audit_Log,
    Budget,
    Currency,
    Device,
    Bill,
    Savings_Goal,
    Transection,
    User,
)
from app.schemas import (
    AdminAccountPage,
    AdminAccountRecord,
    AdminBudgetPage,
    AdminBudgetRecord,
    AdminGoalPage,
    AdminGoalRecord,
    AdminOwner,
    AdminStatsOverview,
    AdminTransactionPage,
    AdminTransactionRecord,
    AdminUserPage,
    AdminUserSummary,
    AuditLogPage,
    DailyCount,
    DailyTransactionVolume,
    RoleCount,
    StatsTotals,
    StatusCount,
)

router = APIRouter(prefix="/admin", tags=["admin"])

DbSession = Annotated[AsyncSession, Depends(get_db)]
Skip = Annotated[int, Query(ge=0)]
Limit = Annotated[int, Query(ge=1, le=200)]


def _enum_value(value: Any) -> str:
    return value.value if hasattr(value, "value") else str(value)


def _money(value: Decimal) -> str:
    return str(Decimal(value).quantize(Decimal("0.01")))


def _utc_date(value: datetime) -> date:
    if value.tzinfo is None:
        return value.date()
    return value.astimezone(timezone.utc).date()


async def _count(db: AsyncSession, model: Any, *where: Any) -> int:
    stmt = select(func.count()).select_from(model)
    if where:
        stmt = stmt.where(*where)
    return int(await db.scalar(stmt) or 0)


async def _get_user_or_404(user_id: int, db: AsyncSession) -> User:
    user = await db.get(User, user_id)
    if user is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "User not found.")
    return user


@router.get("/stats/overview", response_model=AdminStatsOverview)
async def stats_overview(
    db: DbSession,
    current_admin: AdminUser,
    days: Annotated[int, Query(ge=1, le=365)] = 30,
) -> AdminStatsOverview:
    now = utcnow()
    today = now.date()
    start_day = today - timedelta(days=days - 1)
    start_dt = datetime.combine(start_day, time.min, tzinfo=timezone.utc)
    days_list = [start_day + timedelta(days=i) for i in range(days)]

    totals = StatsTotals(
        users=await _count(db, User),
        active_users=await _count(db, User, User.is_active.is_(True)),
        new_users=await _count(
            db, User, User.created_at.is_not(None), User.created_at >= start_dt
        ),
        verified_users=await _count(db, User, User.is_verified.is_(True)),
        logged_in_users=await _count(
            db, User, User.last_login.is_not(None), User.last_login >= start_dt
        ),
        accounts=await _count(db, Account),
        transactions=await _count(db, Transection, Transection.deleted_at.is_(None)),
        budgets=await _count(db, Budget),
        savings_goals=await _count(db, Savings_Goal),
        currencies=await _count(db, Currency),
    )

    role_rows = (
        await db.execute(select(User.role, func.count()).group_by(User.role))
    ).all()
    roles = sorted(
        (
            RoleCount(role=_enum_value(role), count=int(count))
            for role, count in role_rows
        ),
        key=lambda item: item.role,
    )

    status_rows = (
        await db.execute(select(User.status, func.count()).group_by(User.status))
    ).all()
    statuses = sorted(
        (
            StatusCount(status=_enum_value(row_status), count=int(count))
            for row_status, count in status_rows
        ),
        key=lambda item: item.status,
    )

    signup_counts: dict[date, int] = {day: 0 for day in days_list}
    signup_rows = (
        await db.execute(
            select(User.created_at).where(
                User.created_at.is_not(None), User.created_at >= start_dt
            )
        )
    ).scalars().all()
    for created_at in signup_rows:
        day = _utc_date(created_at)
        if day in signup_counts:
            signup_counts[day] += 1

    tx_counts: dict[date, int] = {day: 0 for day in days_list}
    income: dict[date, dict[str, Decimal]] = {
        day: defaultdict(Decimal) for day in days_list
    }
    expense: dict[date, dict[str, Decimal]] = {
        day: defaultdict(Decimal) for day in days_list
    }
    tx_rows = (
        await db.execute(
            select(
                Transection.transaction_date,
                Transection.transection_type,
                Transection.amount,
                Transection.currency_code,
            ).where(
                Transection.deleted_at.is_(None),
                Transection.transaction_date >= start_dt,
            )
        )
    ).all()
    for tx_date, tx_type, amount, currency_code in tx_rows:
        day = _utc_date(tx_date)
        if day not in tx_counts:
            continue
        tx_counts[day] += 1
        kind = _enum_value(tx_type)
        value = Decimal(str(amount))
        if kind == Transection_Type.INCOME.value:
            income[day][currency_code or "?"] += value
        elif kind == Transection_Type.EXPENSE.value:
            expense[day][currency_code or "?"] += value

    return AdminStatsOverview(
        range_days=days,
        totals=totals,
        roles=roles,
        statuses=statuses,
        signups=[
            DailyCount(date=day, count=signup_counts[day]) for day in days_list
        ],
        transactions=[
            DailyTransactionVolume(
                date=day,
                count=tx_counts[day],
                income={
                    code: _money(amount)
                    for code, amount in sorted(income[day].items())
                },
                expense={
                    code: _money(amount)
                    for code, amount in sorted(expense[day].items())
                },
            )
            for day in days_list
        ],
    )


SORT_COLUMNS = {
    "created_at": User.created_at,
    "last_login": User.last_login,
    "email": User.email,
    "username": User.username,
    "user_id": User.user_id,
}


async def _admin_page_items(
    db: AsyncSession, rows: list[Any], model: Any
) -> list[Any]:
    """Attach a compact owner identity to each globally listed resource."""
    if not rows:
        return []
    owner_ids = {int(row.user_id) for row in rows}
    owners = (
        await db.execute(select(User).where(User.user_id.in_(owner_ids)))
    ).scalars().all()
    owners_by_id = {owner.user_id: owner for owner in owners}
    return [
        model.model_validate(
            {
                **model.__bases__[0].model_validate(row).model_dump(),
                "owner": (
                    {
                        "user_id": owners_by_id[row.user_id].user_id,
                        "email": owners_by_id[row.user_id].email,
                        "username": owners_by_id[row.user_id].username,
                    }
                    if row.user_id in owners_by_id
                    else None
                ),
            }
        )
        for row in rows
    ]


@router.get("/accounts", response_model=AdminAccountPage)
async def list_accounts(
    db: DbSession,
    current_admin: AdminUser,
    search: str | None = None,
    user_id: int | None = None,
    account_type: Account_Type | None = None,
    currency_code: str | None = None,
    is_archived: bool | None = None,
    skip: Skip = 0,
    limit: Limit = 50,
    sort: Literal["created_at", "account_name", "opening_balance", "user_id"] = "created_at",
    order: Literal["asc", "desc"] = "desc",
) -> AdminAccountPage:
    filters: list[Any] = []
    if search and search.strip():
        pattern = f"%{search.strip()}%"
        filters.append(
            or_(Account.account_name.ilike(pattern), User.email.ilike(pattern), User.username.ilike(pattern))
        )
    if user_id is not None:
        filters.append(Account.user_id == user_id)
    if account_type is not None:
        filters.append(Account.account_type == account_type)
    if currency_code:
        filters.append(Account.currency_code == currency_code.upper())
    if is_archived is not None:
        filters.append(Account.is_archived.is_(is_archived))
    stmt = select(Account).join(User, User.user_id == Account.user_id).where(*filters)
    total = int(await db.scalar(select(func.count()).select_from(stmt.subquery())) or 0)
    column = {"created_at": Account.created_at, "account_name": Account.account_name,
              "opening_balance": Account.opening_balance, "user_id": Account.user_id}[sort]
    direction = column.asc() if order == "asc" else column.desc()
    rows = (await db.execute(stmt.order_by(direction, Account.account_id.desc()).offset(skip).limit(limit))).scalars().all()
    items = await _admin_page_items(db, list(rows), AdminAccountRecord)
    return AdminAccountPage(items=items, total=total)


@router.get("/transactions", response_model=AdminTransactionPage)
async def list_transactions(
    db: DbSession,
    current_admin: AdminUser,
    search: str | None = None,
    user_id: int | None = None,
    transection_type: Transection_Type | None = None,
    transaction_status: Annotated[Transection_Status | None, Query(alias="status")] = None,
    currency_code: str | None = None,
    skip: Skip = 0,
    limit: Limit = 50,
    sort: Literal["transaction_date", "amount", "created_at", "user_id"] = "transaction_date",
    order: Literal["asc", "desc"] = "desc",
) -> AdminTransactionPage:
    filters: list[Any] = [Transection.deleted_at.is_(None)]
    if search and search.strip():
        pattern = f"%{search.strip()}%"
        filters.append(or_(Transection.description.ilike(pattern), Transection.merchant_name.ilike(pattern), User.email.ilike(pattern), User.username.ilike(pattern)))
    if user_id is not None:
        filters.append(Transection.user_id == user_id)
    if transection_type is not None:
        filters.append(Transection.transection_type == transection_type)
    if transaction_status is not None:
        filters.append(Transection.status == transaction_status)
    if currency_code:
        filters.append(Transection.currency_code == currency_code.upper())
    stmt = select(Transection).join(User, User.user_id == Transection.user_id).where(*filters)
    total = int(await db.scalar(select(func.count()).select_from(stmt.subquery())) or 0)
    column = {"transaction_date": Transection.transaction_date, "amount": Transection.amount,
              "created_at": Transection.created_at, "user_id": Transection.user_id}[sort]
    direction = column.asc() if order == "asc" else column.desc()
    rows = (await db.execute(stmt.order_by(direction, Transection.transection_id.desc()).offset(skip).limit(limit))).scalars().all()
    items = await _admin_page_items(db, list(rows), AdminTransactionRecord)
    return AdminTransactionPage(items=items, total=total)


@router.get("/budgets", response_model=AdminBudgetPage)
async def list_budgets(
    db: DbSession,
    current_admin: AdminUser,
    search: str | None = None,
    user_id: int | None = None,
    budget_type: Budget_period_type | None = None,
    currency_code: str | None = None,
    skip: Skip = 0,
    limit: Limit = 50,
    sort: Literal["start_date", "amount", "budget_name", "user_id"] = "start_date",
    order: Literal["asc", "desc"] = "desc",
) -> AdminBudgetPage:
    filters: list[Any] = []
    if search and search.strip():
        pattern = f"%{search.strip()}%"
        filters.append(or_(Budget.budget_name.ilike(pattern), User.email.ilike(pattern), User.username.ilike(pattern)))
    if user_id is not None:
        filters.append(Budget.user_id == user_id)
    if budget_type is not None:
        filters.append(Budget.budget_type == budget_type)
    if currency_code:
        filters.append(Budget.currency_code == currency_code.upper())
    stmt = select(Budget).join(User, User.user_id == Budget.user_id).where(*filters)
    total = int(await db.scalar(select(func.count()).select_from(stmt.subquery())) or 0)
    column = {"start_date": Budget.start_date, "amount": Budget.amount,
              "budget_name": Budget.budget_name, "user_id": Budget.user_id}[sort]
    direction = column.asc() if order == "asc" else column.desc()
    rows = (await db.execute(stmt.order_by(direction, Budget.budget_id.desc()).offset(skip).limit(limit))).scalars().all()
    items = await _admin_page_items(db, list(rows), AdminBudgetRecord)
    return AdminBudgetPage(items=items, total=total)


@router.get("/goals", response_model=AdminGoalPage)
async def list_goals(
    db: DbSession,
    current_admin: AdminUser,
    search: str | None = None,
    user_id: int | None = None,
    goal_status: Annotated[Goal_Status | None, Query(alias="status")] = None,
    currency_code: str | None = None,
    skip: Skip = 0,
    limit: Limit = 50,
    sort: Literal["target_date", "target_amount", "current_amount", "goal_name", "user_id"] = "target_date",
    order: Literal["asc", "desc"] = "asc",
) -> AdminGoalPage:
    filters: list[Any] = []
    if search and search.strip():
        pattern = f"%{search.strip()}%"
        filters.append(or_(Savings_Goal.goal_name.ilike(pattern), User.email.ilike(pattern), User.username.ilike(pattern)))
    if user_id is not None:
        filters.append(Savings_Goal.user_id == user_id)
    if goal_status is not None:
        filters.append(Savings_Goal.status == goal_status)
    if currency_code:
        filters.append(Savings_Goal.currency_code == currency_code.upper())
    stmt = select(Savings_Goal).join(User, User.user_id == Savings_Goal.user_id).where(*filters)
    total = int(await db.scalar(select(func.count()).select_from(stmt.subquery())) or 0)
    column = {"target_date": Savings_Goal.target_date, "target_amount": Savings_Goal.target_amount,
              "current_amount": Savings_Goal.current_amount, "goal_name": Savings_Goal.goal_name,
              "user_id": Savings_Goal.user_id}[sort]
    direction = column.asc() if order == "asc" else column.desc()
    rows = (await db.execute(stmt.order_by(direction, Savings_Goal.savings_goal_id.desc()).offset(skip).limit(limit))).scalars().all()
    items = await _admin_page_items(db, list(rows), AdminGoalRecord)
    return AdminGoalPage(items=items, total=total)


@router.get("/users", response_model=AdminUserPage)
async def list_users(
    db: DbSession,
    current_admin: AdminUser,
    search: str | None = None,
    role: User_Role | None = None,
    user_status: Annotated[User_Status | None, Query(alias="status")] = None,
    is_active: bool | None = None,
    is_verified: bool | None = None,
    skip: Skip = 0,
    limit: Limit = 50,
    sort: Literal["created_at", "last_login", "email", "username", "user_id"] = (
        "created_at"
    ),
    order: Literal["asc", "desc"] = "desc",
) -> AdminUserPage:
    filters: list[Any] = []
    if search and search.strip():
        pattern = f"%{search.strip()}%"
        filters.append(
            or_(
                User.email.ilike(pattern),
                User.username.ilike(pattern),
                User.phone_number.ilike(pattern),
                User.firebase_uid.ilike(pattern),
            )
        )
    if role is not None:
        filters.append(User.role == role)
    if user_status is not None:
        filters.append(User.status == user_status)
    if is_active is not None:
        filters.append(User.is_active.is_(is_active))
    if is_verified is not None:
        filters.append(User.is_verified.is_(is_verified))

    total = await _count(db, User, *filters)
    column = SORT_COLUMNS[sort]
    direction = column.asc() if order == "asc" else column.desc()
    stmt = (
        select(User)
        .where(*filters)
        .order_by(direction, User.user_id.desc())
        .offset(skip)
        .limit(limit)
    )
    rows = (await db.execute(stmt)).scalars().all()
    return AdminUserPage(items=rows, total=total)


@router.get("/users/{user_id}/summary", response_model=AdminUserSummary)
async def user_summary(
    user_id: int, db: DbSession, current_admin: AdminUser
) -> AdminUserSummary:
    user = await _get_user_or_404(user_id, db)
    last_transaction_at = await db.scalar(
        select(func.max(Transection.transaction_date)).where(
            Transection.user_id == user_id, Transection.deleted_at.is_(None)
        )
    )
    return AdminUserSummary(
        user=user,  # type: ignore[arg-type]
        accounts=await _count(db, Account, Account.user_id == user_id),
        transactions=await _count(
            db,
            Transection,
            Transection.user_id == user_id,
            Transection.deleted_at.is_(None),
        ),
        budgets=await _count(db, Budget, Budget.user_id == user_id),
        savings_goals=await _count(db, Savings_Goal, Savings_Goal.user_id == user_id),
        devices=await _count(db, Device, Device.user_id == user_id),
        bills=await _count(db, Bill, Bill.user_id == user_id),
        last_transaction_at=last_transaction_at,
    )


@router.get("/users/{user_id}/accounts", response_model=AdminAccountPage)
async def user_accounts(
    user_id: int,
    db: DbSession,
    current_admin: AdminUser,
    skip: Skip = 0,
    limit: Limit = 50,
) -> AdminAccountPage:
    await _get_user_or_404(user_id, db)
    total = await _count(db, Account, Account.user_id == user_id)
    rows = (
        await db.execute(
            select(Account)
            .where(Account.user_id == user_id)
            .order_by(Account.account_id.desc())
            .offset(skip)
            .limit(limit)
        )
    ).scalars().all()
    return AdminAccountPage(items=rows, total=total)


@router.get("/users/{user_id}/transactions", response_model=AdminTransactionPage)
async def user_transactions(
    user_id: int,
    db: DbSession,
    current_admin: AdminUser,
    transection_type: Transection_Type | None = None,
    skip: Skip = 0,
    limit: Limit = 50,
) -> AdminTransactionPage:
    await _get_user_or_404(user_id, db)
    filters: list[Any] = [
        Transection.user_id == user_id,
        Transection.deleted_at.is_(None),
    ]
    if transection_type is not None:
        filters.append(Transection.transection_type == transection_type)
    total = await _count(db, Transection, *filters)
    rows = (
        await db.execute(
            select(Transection)
            .where(*filters)
            .order_by(Transection.transaction_date.desc(), Transection.transection_id.desc())
            .offset(skip)
            .limit(limit)
        )
    ).scalars().all()
    return AdminTransactionPage(items=rows, total=total)


@router.get("/users/{user_id}/budgets", response_model=AdminBudgetPage)
async def user_budgets(
    user_id: int,
    db: DbSession,
    current_admin: AdminUser,
    skip: Skip = 0,
    limit: Limit = 50,
) -> AdminBudgetPage:
    await _get_user_or_404(user_id, db)
    total = await _count(db, Budget, Budget.user_id == user_id)
    rows = (
        await db.execute(
            select(Budget)
            .where(Budget.user_id == user_id)
            .order_by(Budget.budget_id.desc())
            .offset(skip)
            .limit(limit)
        )
    ).scalars().all()
    return AdminBudgetPage(items=rows, total=total)


@router.get("/users/{user_id}/goals", response_model=AdminGoalPage)
async def user_goals(
    user_id: int,
    db: DbSession,
    current_admin: AdminUser,
    skip: Skip = 0,
    limit: Limit = 50,
) -> AdminGoalPage:
    await _get_user_or_404(user_id, db)
    total = await _count(db, Savings_Goal, Savings_Goal.user_id == user_id)
    rows = (
        await db.execute(
            select(Savings_Goal)
            .where(Savings_Goal.user_id == user_id)
            .order_by(Savings_Goal.savings_goal_id.desc())
            .offset(skip)
            .limit(limit)
        )
    ).scalars().all()
    return AdminGoalPage(items=rows, total=total)


@router.get("/audit-logs", response_model=AuditLogPage)
async def list_audit_logs(
    db: DbSession,
    current_admin: AdminUser,
    actor_id: int | None = None,
    action: str | None = None,
    entity_type: str | None = None,
    entity_id: str | None = None,
    search: str | None = None,
    from_date: Annotated[datetime | None, Query(alias="from")] = None,
    to_date: Annotated[datetime | None, Query(alias="to")] = None,
    skip: Skip = 0,
    limit: Limit = 50,
) -> AuditLogPage:
    filters: list[Any] = []
    if actor_id is not None:
        filters.append(Admin_Audit_Log.actor_user_id == actor_id)
    if action:
        filters.append(Admin_Audit_Log.action == action)
    if entity_type:
        filters.append(Admin_Audit_Log.entity_type == entity_type)
    if entity_id:
        filters.append(Admin_Audit_Log.entity_id == entity_id)
    if search and search.strip():
        pattern = f"%{search.strip()}%"
        filters.append(
            or_(
                Admin_Audit_Log.summary.ilike(pattern),
                Admin_Audit_Log.actor_email.ilike(pattern),
            )
        )
    if from_date is not None:
        filters.append(Admin_Audit_Log.created_at >= from_date)
    if to_date is not None:
        filters.append(Admin_Audit_Log.created_at <= to_date)

    total = await _count(db, Admin_Audit_Log, *filters)
    rows = (
        await db.execute(
            select(Admin_Audit_Log)
            .where(*filters)
            .order_by(
                Admin_Audit_Log.created_at.desc(),
                Admin_Audit_Log.log_id.desc(),
            )
            .offset(skip)
            .limit(limit)
        )
    ).scalars().all()
    return AuditLogPage(items=rows, total=total)  # type: ignore[arg-type]
