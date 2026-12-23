from datetime import datetime
from decimal import Decimal

from pydantic import BaseModel, ConfigDict

from app.core.enum import Account_Type


class AccountBase(BaseModel):
    user_id: int
    account_name: str
    account_type: Account_Type
    currency_code: str
    opening_balance: Decimal = Decimal(0)
    color: str | None = None
    icon: str | None = None
    is_archived: bool = False


class AccountCreate(AccountBase):
    user_id: int | None = None


class AccountUpdate(BaseModel):
    user_id: int | None = None
    account_name: str | None = None
    account_type: Account_Type | None = None
    currency_code: str | None = None
    opening_balance: Decimal | None = None
    color: str | None = None
    icon: str | None = None
    is_archived: bool | None = None


class AccountRead(AccountBase):
    model_config = ConfigDict(from_attributes=True)

    account_id: int
    created_at: datetime | None = None
    updated_at: datetime | None = None
