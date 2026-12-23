from datetime import datetime

from pydantic import BaseModel, ConfigDict


class MerchantBase(BaseModel):
    user_id: int
    name: str
    website: str | None = None
    phone: str | None = None
    email: str | None = None
    notes: str | None = None
    is_active: bool = True


class MerchantCreate(MerchantBase):
    user_id: int | None = None


class MerchantUpdate(BaseModel):
    user_id: int | None = None
    name: str | None = None
    website: str | None = None
    phone: str | None = None
    email: str | None = None
    notes: str | None = None
    is_active: bool | None = None


class MerchantRead(MerchantBase):
    model_config = ConfigDict(from_attributes=True)

    merchant_id: int
    created_at: datetime | None = None
    updated_at: datetime | None = None
