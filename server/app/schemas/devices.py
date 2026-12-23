from datetime import datetime

from pydantic import BaseModel, ConfigDict

from app.core.enum import Device_Platform


class DeviceBase(BaseModel):
    user_id: int
    device_name: str
    token: str
    platform: Device_Platform
    is_active: bool = True
    last_seen_at: datetime | None = None


class DeviceCreate(DeviceBase):
    user_id: int | None = None


class DeviceUpdate(BaseModel):
    user_id: int | None = None
    device_name: str | None = None
    token: str | None = None
    platform: Device_Platform | None = None
    is_active: bool | None = None
    last_seen_at: datetime | None = None


class DeviceRead(DeviceBase):
    model_config = ConfigDict(from_attributes=True)

    device_id: int
    created_at: datetime | None = None
    updated_at: datetime | None = None
