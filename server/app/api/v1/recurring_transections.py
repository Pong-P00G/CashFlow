from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.deps import CurrentUser
from app.core.database import get_db
from app.core.enum import User_Role
from app.models import Recurring_Transaction
from app.schemas import (
    RecurringTransactionCreate,
    RecurringTransactionRead,
    RecurringTransactionUpdate,
)

router = APIRouter(prefix="/recurring-transactions", tags=["recurring-transactions"])

DbSession = Annotated[AsyncSession, Depends(get_db)]
Skip = Annotated[int, Query(ge=0)]
Limit = Annotated[int, Query(ge=1, le=500)]


async def _get_visible_recurring(
    recurring_transaction_id: int, current_user: Any, db: AsyncSession
) -> Any:
    row = await db.get(Recurring_Transaction, recurring_transaction_id)
    if row is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Recurring transaction not found.",
        )
    if current_user.role != User_Role.ADMIN and row.user_id != current_user.user_id:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Recurring transaction not found.",
        )
    return row


async def _commit(db: AsyncSession) -> None:
    try:
        await db.commit()
    except IntegrityError as exc:
        await db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Integrity error: the request conflicts with database constraints.",
        ) from exc


@router.get("", response_model=list[RecurringTransactionRead])
async def list_recurring_transactions(
    db: DbSession,
    current_user: CurrentUser,
    skip: Skip = 0,
    limit: Limit = 100,
) -> list[Any]:
    stmt = select(Recurring_Transaction).order_by(
        Recurring_Transaction.recurring_transaction_id
    )
    if current_user.role != User_Role.ADMIN:
        stmt = stmt.where(Recurring_Transaction.user_id == current_user.user_id)
    result = await db.execute(stmt.offset(skip).limit(limit))
    return list(result.scalars().all())


@router.get("/{recurring_transaction_id}", response_model=RecurringTransactionRead)
async def get_recurring_transaction(
    recurring_transaction_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    return await _get_visible_recurring(recurring_transaction_id, current_user, db)


@router.post(
    "", response_model=RecurringTransactionRead, status_code=status.HTTP_201_CREATED
)
async def create_recurring_transaction(
    payload: RecurringTransactionCreate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    data = payload.model_dump(exclude_unset=True)
    if current_user.role != User_Role.ADMIN or data.get("user_id") is None:
        data["user_id"] = current_user.user_id
    row = Recurring_Transaction(**data)
    db.add(row)
    await _commit(db)
    await db.refresh(row)
    return row


@router.patch("/{recurring_transaction_id}", response_model=RecurringTransactionRead)
async def update_recurring_transaction(
    recurring_transaction_id: int,
    payload: RecurringTransactionUpdate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    row = await _get_visible_recurring(recurring_transaction_id, current_user, db)
    data = payload.model_dump(exclude_unset=True)
    if current_user.role != User_Role.ADMIN:
        data.pop("user_id", None)
    for key, value in data.items():
        setattr(row, key, value)
    await _commit(db)
    await db.refresh(row)
    return row


@router.delete(
    "/{recurring_transaction_id}", status_code=status.HTTP_204_NO_CONTENT
)
async def delete_recurring_transaction(
    recurring_transaction_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Response:
    row = await _get_visible_recurring(recurring_transaction_id, current_user, db)
    await db.delete(row)
    await _commit(db)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
