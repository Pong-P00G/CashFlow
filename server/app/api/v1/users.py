from typing import Annotated, Any
from uuid import uuid4

from fastapi import APIRouter, Depends, HTTPException, Query, Request, Response, status
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.deps import AdminUser, CurrentUser
from app.core.audit import record_audit
from app.core.database import get_db
from app.core.enum import User_Role, User_Status
from app.models import User
from app.models.users.users import PENDING_FIREBASE_UID_PREFIX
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


async def _active_admin_count(db: AsyncSession) -> int:
    count = await db.scalar(
        select(func.count())
        .select_from(User)
        .where(User.role == User_Role.ADMIN, User.is_active.is_(True))
    )
    return int(count or 0)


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
    request: Request,
    db: DbSession,
    current_user: AdminUser,
) -> Any:
    data = payload.model_dump(exclude_unset=True)
    if not data.get("email"):
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST,
            "Email is required to pre-provision a user.",
        )
    # Pre-provisioned users get a placeholder UID; the first Firebase sign-in
    # with the same email claims the row (see deps.ensure_user).
    if not data.get("firebase_uid"):
        data["firebase_uid"] = f"{PENDING_FIREBASE_UID_PREFIX}{uuid4().hex}"

    user = User(**data)
    db.add(user)
    await _commit(db)
    await db.refresh(user)
    record_audit(
        db,
        current_user,
        "user.create",
        "user",
        user.user_id,
        f"Created user {user.email or user.username or user.user_id}",
        changes=data,
        request=request,
    )
    await _commit(db)
    return user


@router.patch("/{user_id}", response_model=UserRead)
async def update_user(
    user_id: int,
    payload: UserUpdate,
    request: Request,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    user = await _get_visible_user(user_id, current_user, db)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="User not found."
        )
    data = payload.model_dump(exclude_unset=True)
    is_admin = current_user.role == User_Role.ADMIN
    if not is_admin:
        for field in ADMIN_ONLY_FIELDS:
            data.pop(field, None)
    else:
        # Admin-only flags are non-nullable; ignore explicit nulls instead of
        # letting the database reject the update.
        for field in ADMIN_ONLY_FIELDS:
            if field in data and data[field] is None:
                data.pop(field)

    if is_admin and user.user_id == current_user.user_id:
        if "role" in data and data["role"] != User_Role.ADMIN:
            raise HTTPException(
                status.HTTP_400_BAD_REQUEST,
                "Admins cannot remove their own admin role.",
            )
        if "is_active" in data and data["is_active"] is False:
            raise HTTPException(
                status.HTTP_400_BAD_REQUEST,
                "Admins cannot deactivate their own account.",
            )
        if "status" in data and data["status"] != User_Status.ACTIVE:
            raise HTTPException(
                status.HTTP_400_BAD_REQUEST,
                "Admins cannot change their own account status.",
            )

    if is_admin and user.role == User_Role.ADMIN and user.is_active:
        new_role = data.get("role", user.role)
        new_active = data.get("is_active", user.is_active)
        if (new_role != User_Role.ADMIN or not new_active) and (
            await _active_admin_count(db) <= 1
        ):
            raise HTTPException(
                status.HTTP_409_CONFLICT,
                "At least one active admin is required.",
            )

    before: dict[str, Any] = {}
    after: dict[str, Any] = {}
    for key, value in data.items():
        old = getattr(user, key)
        if old != value:
            before[key] = old
            after[key] = value
            setattr(user, key, value)

    if is_admin and after:
        record_audit(
            db,
            current_user,
            "user.update",
            "user",
            user.user_id,
            f"Updated user {user.email or user.username or user.user_id}: "
            + ", ".join(sorted(after)),
            changes={"before": before, "after": after},
            request=request,
        )
    await _commit(db)
    await db.refresh(user)
    return user


@router.delete("/{user_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_user(
    user_id: int,
    request: Request,
    db: DbSession,
    current_user: AdminUser,
) -> Response:
    user = await db.get(User, user_id)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="User not found."
        )
    if user.user_id == current_user.user_id:
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST,
            "Admins cannot delete their own account.",
        )
    if user.role == User_Role.ADMIN and user.is_active and (
        await _active_admin_count(db) <= 1
    ):
        raise HTTPException(
            status.HTTP_409_CONFLICT,
            "At least one active admin is required.",
        )
    record_audit(
        db,
        current_user,
        "user.delete",
        "user",
        user.user_id,
        f"Deleted user {user.email or user.username or user.user_id}",
        changes={
            "email": user.email,
            "username": user.username,
            "role": user.role,
            "is_active": user.is_active,
        },
        request=request,
    )
    await db.delete(user)
    await _commit(db)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
