from datetime import date, datetime

from pydantic import BaseModel, ConfigDict

from .accounts import AccountRead
from .budgets import BudgetRead
from .goals import SavingsGoalRead
from .transections import TransectionRead
from .users import UserRead


class AdminUserPage(BaseModel):
    items: list[UserRead]
    total: int


class AdminOwner(BaseModel):
    user_id: int
    email: str | None = None
    username: str | None = None


class AdminAccountRecord(AccountRead):
    owner: AdminOwner | None = None


class AdminTransactionRecord(TransectionRead):
    owner: AdminOwner | None = None


class AdminBudgetRecord(BudgetRead):
    owner: AdminOwner | None = None


class AdminGoalRecord(SavingsGoalRead):
    owner: AdminOwner | None = None


class AdminAccountPage(BaseModel):
    items: list[AdminAccountRecord]
    total: int


class AdminTransactionPage(BaseModel):
    items: list[AdminTransactionRecord]
    total: int


class AdminBudgetPage(BaseModel):
    items: list[AdminBudgetRecord]
    total: int


class AdminGoalPage(BaseModel):
    items: list[AdminGoalRecord]
    total: int


class AdminUserSummary(BaseModel):
    user: UserRead
    accounts: int
    transactions: int
    budgets: int
    savings_goals: int
    devices: int
    bills: int
    last_transaction_at: datetime | None = None


class StatsTotals(BaseModel):
    users: int
    active_users: int
    new_users: int
    verified_users: int
    logged_in_users: int
    accounts: int
    transactions: int
    budgets: int
    savings_goals: int
    currencies: int


class RoleCount(BaseModel):
    role: str
    count: int


class StatusCount(BaseModel):
    status: str
    count: int


class DailyCount(BaseModel):
    date: date
    count: int


class DailyTransactionVolume(BaseModel):
    date: date
    count: int
    # Amounts grouped by ISO currency code so different currencies are never summed.
    income: dict[str, str]
    expense: dict[str, str]


class AdminStatsOverview(BaseModel):
    range_days: int
    totals: StatsTotals
    roles: list[RoleCount]
    statuses: list[StatusCount]
    signups: list[DailyCount]
    transactions: list[DailyTransactionVolume]


class AuditLogRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    log_id: int
    actor_user_id: int | None = None
    actor_email: str | None = None
    action: str
    entity_type: str
    entity_id: str | None = None
    summary: str
    changes: dict | None = None
    ip_address: str | None = None
    created_at: datetime


class AuditLogPage(BaseModel):
    items: list[AuditLogRead]
    total: int
