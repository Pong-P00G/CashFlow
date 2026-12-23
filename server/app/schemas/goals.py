from datetime import datetime
from decimal import Decimal

from pydantic import BaseModel, ConfigDict

from app.core.enum import Goal_Status


class SavingsGoalBase(BaseModel):
    user_id: int
    goal_name: str
    target_amount: Decimal
    current_amount: Decimal = Decimal(0)
    currency_code: str
    target_date: datetime
    linked_account_id: int | None = None
    status: Goal_Status = Goal_Status.ACTIVE


class SavingsGoalCreate(SavingsGoalBase):
    user_id: int | None = None


class SavingsGoalUpdate(BaseModel):
    user_id: int | None = None
    goal_name: str | None = None
    target_amount: Decimal | None = None
    current_amount: Decimal | None = None
    currency_code: str | None = None
    target_date: datetime | None = None
    linked_account_id: int | None = None
    status: Goal_Status | None = None


class SavingsGoalRead(SavingsGoalBase):
    model_config = ConfigDict(from_attributes=True)

    savings_goal_id: int
    created_at: datetime | None = None
    updated_at: datetime | None = None


class GoalContributionBase(BaseModel):
    goal_id: int
    user_id: int
    transaction_id: int | None = None
    contribution_amount: Decimal
    contribution_date: datetime
    note: str | None = None
    is_successful: bool = True


class GoalContributionCreate(GoalContributionBase):
    user_id: int | None = None


class GoalContributionUpdate(BaseModel):
    goal_id: int | None = None
    user_id: int | None = None
    transaction_id: int | None = None
    contribution_amount: Decimal | None = None
    contribution_date: datetime | None = None
    note: str | None = None
    is_successful: bool | None = None


class GoalContributionRead(GoalContributionBase):
    model_config = ConfigDict(from_attributes=True)

    goal_contribution_id: int
    created_at: datetime | None = None
    updated_at: datetime | None = None
