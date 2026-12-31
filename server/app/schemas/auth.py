from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field

from .users import UserRead


class FirebaseLoginRequest(BaseModel):
    id_token: str = Field(min_length=1)


class RefreshRequest(BaseModel):
    refresh_token: str = Field(min_length=1)


class LogoutRequest(BaseModel):
    refresh_token: str | None = None


class TokenPair(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int
    refresh_token: str
    refresh_expires_in: int
    user: UserRead


class SessionCookieResponse(BaseModel):
    user: UserRead
    expires_in: int


class RefreshSessionRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    refresh_token_id: int
    user_agent: str | None = None
    ip_address: str | None = None
    created_at: datetime | None = None
    last_used_at: datetime | None = None
    expires_at: datetime
