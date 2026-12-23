from datetime import date, datetime
from decimal import Decimal

from pydantic import BaseModel, ConfigDict

from app.core.enum import Bill_Frequency, Bill_Payment_Status, Bill_Status


class BillBase(BaseModel):
    user_id: int
    merchant_id: int | None = None
    account_id: int
    category_id: int | None = None
    name: str
    description: str | None = None
    expected_amount: Decimal
    currency_code: str
    frequency: Bill_Frequency = Bill_Frequency.MONTHLY
    next_due_date: date
    end_date: date | None = None
    auto_pay: bool = False
    reminder_days_before: int = 3
    status: Bill_Status = Bill_Status.ACTIVE
    notes: str | None = None


class BillCreate(BillBase):
    user_id: int | None = None


class BillUpdate(BaseModel):
    user_id: int | None = None
    merchant_id: int | None = None
    account_id: int | None = None
    category_id: int | None = None
    name: str | None = None
    description: str | None = None
    expected_amount: Decimal | None = None
    currency_code: str | None = None
    frequency: Bill_Frequency | None = None
    next_due_date: date | None = None
    end_date: date | None = None
    auto_pay: bool | None = None
    reminder_days_before: int | None = None
    status: Bill_Status | None = None
    notes: str | None = None


class BillRead(BillBase):
    model_config = ConfigDict(from_attributes=True)

    bill_id: int
    created_at: datetime | None = None
    updated_at: datetime | None = None


class BillPaymentBase(BaseModel):
    bill_id: int
    due_date: date
    paid_at: datetime | None = None
    amount: Decimal
    currency_code: str
    status: Bill_Payment_Status = Bill_Payment_Status.PENDING
    transaction_id: int | None = None
    idempotency_key: str
    confirmation_code: str | None = None
    notes: str | None = None


class BillPaymentCreate(BillPaymentBase):
    pass


class BillPaymentUpdate(BaseModel):
    bill_id: int | None = None
    due_date: date | None = None
    paid_at: datetime | None = None
    amount: Decimal | None = None
    currency_code: str | None = None
    status: Bill_Payment_Status | None = None
    transaction_id: int | None = None
    idempotency_key: str | None = None
    confirmation_code: str | None = None
    notes: str | None = None


class BillPaymentRead(BillPaymentBase):
    model_config = ConfigDict(from_attributes=True)

    bill_payment_id: int
    created_at: datetime | None = None
    updated_at: datetime | None = None
