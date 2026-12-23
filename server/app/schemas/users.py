from datetime import datetime

from pydantic import BaseModel, ConfigDict, EmailStr

from app.core.enum import (
    Currency_Type,
    Language_Type,
    Theme_Type,
    User_Role,
    User_Status,
)


class UserBase(BaseModel):
    firebase_uid: str | None = None
    username: str | None = None
    email: EmailStr | None = None
    role: User_Role = User_Role.USER
    status: User_Status = User_Status.ACTIVE
    phone_number: str | None = None
    is_active: bool = True
    is_verified: bool = False
    last_login: datetime | None = None


class UserCreate(UserBase):
    pass


class UserUpdate(BaseModel):
    firebase_uid: str | None = None
    username: str | None = None
    email: EmailStr | None = None
    role: User_Role | None = None
    status: User_Status | None = None
    phone_number: str | None = None
    is_active: bool | None = None
    is_verified: bool | None = None
    last_login: datetime | None = None


class UserRead(UserBase):
    model_config = ConfigDict(from_attributes=True)

    user_id: int
    created_at: datetime | None = None
    updated_at: datetime | None = None


class UserAvatarBase(BaseModel):
    user_id: int
    url: str


class UserAvatarCreate(UserAvatarBase):
    user_id: int | None = None


class UserAvatarUpdate(BaseModel):
    user_id: int | None = None
    url: str | None = None


class UserAvatarRead(UserAvatarBase):
    model_config = ConfigDict(from_attributes=True)

    avatar_id: int


class UserSettingsBase(BaseModel):
    user_id: int
    theme: Theme_Type = Theme_Type.LIGHT
    language: Language_Type = Language_Type.ENGLISH
    currency: Currency_Type = Currency_Type.USD
    notifications_enabled: bool = True


class UserSettingsCreate(UserSettingsBase):
    user_id: int | None = None


class UserSettingsUpdate(BaseModel):
    user_id: int | None = None
    theme: Theme_Type | None = None
    language: Language_Type | None = None
    currency: Currency_Type | None = None
    notifications_enabled: bool | None = None


class UserSettingsRead(UserSettingsBase):
    model_config = ConfigDict(from_attributes=True)

    settings_id: int
    created_at: datetime | None = None
    updated_at: datetime | None = None
