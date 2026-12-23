from datetime import datetime

from pydantic import BaseModel, ConfigDict


class TagBase(BaseModel):
    user_id: int
    tag_name: str
    color: str | None = None


class TagCreate(TagBase):
    user_id: int | None = None


class TagUpdate(BaseModel):
    user_id: int | None = None
    tag_name: str | None = None
    color: str | None = None


class TagRead(TagBase):
    model_config = ConfigDict(from_attributes=True)

    tag_id: int
    created_at: datetime | None = None
    updated_at: datetime | None = None
