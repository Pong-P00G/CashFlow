from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.deps import AdminUser, CurrentUser
from app.core.database import get_db
from app.core.enum import User_Role
from app.models import User
from app.schemas import UserCreate, UserRead, UserUpdate

router = APIRouter(prefix="/users", tags=["users"])

DbSession = Annotated[AsyncSession, Depends(get_db)]
Skip = Annotated[int, Query(ge=0)]
Limit = Annotated[int, Query(ge=1, le=500)]

# Fields that only an admin may change on a user.
ADMIN_ONLY_FIELDS = {"role", "status", "is_active", "is_verified"}


async def _get_visible_user(
    user_id: int, current_user: Any, db: AsyncSession
) -> Any:
    if current_user.role != User_Role.ADMIN and current_user.user_id != user_id:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found.",
        )
    return await db.get(User, user_id)


async def _commit(db: AsyncSession) -> None:
    try:
        await db.commit()
    except IntegrityError as exc:
        await db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Integrity error: the request conflicts with database constraints.",
        ) from exc


@router.get("", response_model=list[UserRead])
async def list_users(
    db: DbSession,
    current_user: CurrentUser,
    skip: Skip = 0,
    limit: Limit = 100,
) -> list[Any]:
    stmt = select(User).order_by(User.user_id)
    if current_user.role != User_Role.ADMIN:
        stmt = stmt.where(User.user_id == current_user.user_id)
    result = await db.execute(stmt.offset(skip).limit(limit))
    return list(result.scalars().all())


@router.get("/me", response_model=UserRead)
async def get_me(current_user: CurrentUser) -> Any:
    return current_user


@router.get("/{user_id}", response_model=UserRead)
async def get_user(
    user_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    user = await _get_visible_user(user_id, current_user, db)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="User not found."
        )
    return user


@router.post("", response_model=UserRead, status_code=status.HTTP_201_CREATED)
async def create_user(
    payload: UserCreate,
    db: DbSession,
    current_user: AdminUser,
) -> Any:
    user = User(**payload.model_dump(exclude_unset=True))
    db.add(user)
    await _commit(db)
    await db.refresh(user)
    return user


@router.patch("/{user_id}", response_model=UserRead)
async def update_user(
    user_id: int,
    payload: UserUpdate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    user = await _get_visible_user(user_id, current_user, db)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="User not found."
        )
    data = payload.model_dump(exclude_unset=True)
    if current_user.role != User_Role.ADMIN:
        for field in ADMIN_ONLY_FIELDS:
            data.pop(field, None)
    for key, value in data.items():
        setattr(user, key, value)
    await _commit(db)
    await db.refresh(user)
    return user


@router.delete("/{user_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_user(
    user_id: int,
    db: DbSession,
    current_user: AdminUser,
) -> Response:
    user = await db.get(User, user_id)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="User not found."
        )
    await db.delete(user)
    await _commit(db)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
