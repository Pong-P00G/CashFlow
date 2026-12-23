from datetime import datetime

from pydantic import BaseModel, ConfigDict


class CurrencyBase(BaseModel):
    code: str
    name: str
    symbol: str | None = None
    decimal_places: int = 2


class CurrencyCreate(CurrencyBase):
    pass


class CurrencyUpdate(BaseModel):
    code: str | None = None
    name: str | None = None
    symbol: str | None = None
    decimal_places: int | None = None


class CurrencyRead(CurrencyBase):
    model_config = ConfigDict(from_attributes=True)

    currency_id: int
    created_at: datetime | None = None
