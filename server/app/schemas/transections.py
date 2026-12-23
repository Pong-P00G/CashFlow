from datetime import datetime
from decimal import Decimal

from pydantic import BaseModel, ConfigDict

from app.core.enum import (
    Recurring_Frequency,
    Transaction_Type,
    Transection_Payment_Method,
    Transection_Status,
    Transection_Type,
)


class TransectionBase(BaseModel):
    user_id: int
    account_id: int
    category_id: int
    destination_account_id: int | None = None
    transection_type: Transection_Type
    amount: Decimal
    currency_code: str
    original_amount: Decimal | None = None
    original_currency_code: str | None = None
    exchange_rate: Decimal | None = None
    description: str | None = None
    payment_method: Transection_Payment_Method
    merchant_name: str | None = None
    transaction_date: datetime
    status: Transection_Status = Transection_Status.POSTED
    note: str | None = None
    location_name: str | None = None
    latitude: Decimal | None = None
    longitude: Decimal | None = None


class TransectionCreate(TransectionBase):
    user_id: int | None = None


class TransectionUpdate(BaseModel):
    user_id: int | None = None
    account_id: int | None = None
    category_id: int | None = None
    destination_account_id: int | None = None
    transection_type: Transection_Type | None = None
    amount: Decimal | None = None
    currency_code: str | None = None
    original_amount: Decimal | None = None
    original_currency_code: str | None = None
    exchange_rate: Decimal | None = None
    description: str | None = None
    payment_method: Transection_Payment_Method | None = None
    merchant_name: str | None = None
    transaction_date: datetime | None = None
    status: Transection_Status | None = None
    note: str | None = None
    location_name: str | None = None
    latitude: Decimal | None = None
    longitude: Decimal | None = None


class TransectionRead(TransectionBase):
    model_config = ConfigDict(from_attributes=True)

    transection_id: int
    created_at: datetime | None = None
    updated_at: datetime | None = None
    deleted_at: datetime | None = None


class RecurringTransactionBase(BaseModel):
    user_id: int
    category_id: int
    account_id: int
    transaction_type: Transaction_Type
    amount: Decimal
    currency_code: str
    description: str | None = None
    frequency: Recurring_Frequency
    interval_count: int = 1
    next_run_date: datetime
    start_date: datetime
    end_date: datetime | None = None


class RecurringTransactionCreate(RecurringTransactionBase):
    user_id: int | None = None


class RecurringTransactionUpdate(BaseModel):
    user_id: int | None = None
    category_id: int | None = None
    account_id: int | None = None
    transaction_type: Transaction_Type | None = None
    amount: Decimal | None = None
    currency_code: str | None = None
    description: str | None = None
    frequency: Recurring_Frequency | None = None
    interval_count: int | None = None
    next_run_date: datetime | None = None
    start_date: datetime | None = None
    end_date: datetime | None = None


class RecurringTransactionRead(RecurringTransactionBase):
    model_config = ConfigDict(from_attributes=True)

    recurring_transaction_id: int
    created_at: datetime | None = None
    updated_at: datetime | None = None


class TransactionTagBase(BaseModel):
    transaction_id: int
    tag_id: int


class TransactionTagCreate(TransactionTagBase):
    pass


class TransactionTagUpdate(BaseModel):
    transaction_id: int | None = None
    tag_id: int | None = None


class TransactionTagRead(TransactionTagBase):
    model_config = ConfigDict(from_attributes=True)

    transaction_tag_id: int


class TransactionAttachmentBase(BaseModel):
    transaction_id: int
    storage_key: str
    file_name: str
    mime_type: str | None = None
    file_size_bytes: int | None = None


class TransactionAttachmentCreate(TransactionAttachmentBase):
    pass


class TransactionAttachmentUpdate(BaseModel):
    transaction_id: int | None = None
    storage_key: str | None = None
    file_name: str | None = None
    mime_type: str | None = None
    file_size_bytes: int | None = None


class TransactionAttachmentRead(TransactionAttachmentBase):
    model_config = ConfigDict(from_attributes=True)

    attachment_id: int
    created_at: datetime | None = None


class TransactionReceiptBase(BaseModel):
    transaction_id: int
    storage_key: str
    file_name: str
    mime_type: str | None = None
    file_size_bytes: int | None = None


class TransactionReceiptCreate(TransactionReceiptBase):
    pass


class TransactionReceiptUpdate(BaseModel):
    transaction_id: int | None = None
    storage_key: str | None = None
    file_name: str | None = None
    mime_type: str | None = None
    file_size_bytes: int | None = None


class TransactionReceiptRead(TransactionReceiptBase):
    model_config = ConfigDict(from_attributes=True)

    receipt_id: int
    uploaded_at: datetime | None = None
