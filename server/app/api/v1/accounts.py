from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.deps import CurrentUser
from app.core.database import get_db
from app.core.enum import User_Role
from app.models import Account
from app.schemas import AccountCreate, AccountRead, AccountUpdate

router = APIRouter(prefix="/accounts", tags=["accounts"])

DbSession = Annotated[AsyncSession, Depends(get_db)]
Skip = Annotated[int, Query(ge=0)]
Limit = Annotated[int, Query(ge=1, le=500)]


async def _get_visible_account(
    account_id: int, current_user: Any, db: AsyncSession
) -> Any:
    account = await db.get(Account, account_id)
    if account is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Account not found.",
        )
    if current_user.role != User_Role.ADMIN and account.user_id != current_user.user_id:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Account not found.",
        )
    return account


async def _commit(db: AsyncSession) -> None:
    try:
        await db.commit()
    except IntegrityError as exc:
        await db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Integrity error: the request conflicts with database constraints.",
        ) from exc


@router.get("", response_model=list[AccountRead])
async def list_accounts(
    db: DbSession,
    current_user: CurrentUser,
    skip: Skip = 0,
    limit: Limit = 100,
) -> list[Any]:
    stmt = select(Account).order_by(Account.account_id)
    if current_user.role != User_Role.ADMIN:
        stmt = stmt.where(Account.user_id == current_user.user_id)
    result = await db.execute(stmt.offset(skip).limit(limit))
    return list(result.scalars().all())


@router.get("/{account_id}", response_model=AccountRead)
async def get_account(
    account_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    return await _get_visible_account(account_id, current_user, db)


@router.post("", response_model=AccountRead, status_code=status.HTTP_201_CREATED)
async def create_account(
    payload: AccountCreate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    data = payload.model_dump(exclude_unset=True)
    if current_user.role != User_Role.ADMIN or data.get("user_id") is None:
        data["user_id"] = current_user.user_id
    account = Account(**data)
    db.add(account)
    await _commit(db)
    await db.refresh(account)
    return account


@router.patch("/{account_id}", response_model=AccountRead)
async def update_account(
    account_id: int,
    payload: AccountUpdate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    account = await _get_visible_account(account_id, current_user, db)
    data = payload.model_dump(exclude_unset=True)
    if current_user.role != User_Role.ADMIN:
        data.pop("user_id", None)
    for key, value in data.items():
        setattr(account, key, value)
    await _commit(db)
    await db.refresh(account)
    return account


@router.delete("/{account_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_account(
    account_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Response:
    account = await _get_visible_account(account_id, current_user, db)
    await db.delete(account)
    await _commit(db)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
