from datetime import datetime
from decimal import Decimal

from pydantic import BaseModel, ConfigDict

from app.core.enum import Budget_period_type


class BudgetBase(BaseModel):
    user_id: int
    category_id: int
    budget_name: str
    budget_type: Budget_period_type
    amount: Decimal
    currency_code: str
    start_date: datetime
    end_date: datetime
    rollover_enabled: bool = False


class BudgetCreate(BudgetBase):
    user_id: int | None = None


class BudgetUpdate(BaseModel):
    user_id: int | None = None
    category_id: int | None = None
    budget_name: str | None = None
    budget_type: Budget_period_type | None = None
    amount: Decimal | None = None
    currency_code: str | None = None
    start_date: datetime | None = None
    end_date: datetime | None = None
    rollover_enabled: bool | None = None


class BudgetRead(BudgetBase):
    model_config = ConfigDict(from_attributes=True)

    budget_id: int
    created_at: datetime | None = None
    updated_at: datetime | None = None
