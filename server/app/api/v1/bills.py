from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.deps import CurrentUser
from app.core.database import get_db
from app.core.enum import User_Role
from app.models import Bill
from app.schemas import BillCreate, BillRead, BillUpdate

router = APIRouter(prefix="/bills", tags=["bills"])

DbSession = Annotated[AsyncSession, Depends(get_db)]
Skip = Annotated[int, Query(ge=0)]
Limit = Annotated[int, Query(ge=1, le=500)]


async def _get_visible_bill(
    bill_id: int, current_user: Any, db: AsyncSession
) -> Any:
    row = await db.get(Bill, bill_id)
    if row is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Bill not found.",
        )
    if current_user.role != User_Role.ADMIN and row.user_id != current_user.user_id:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Bill not found.",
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


@router.get("", response_model=list[BillRead])
async def list_bills(
    db: DbSession,
    current_user: CurrentUser,
    skip: Skip = 0,
    limit: Limit = 100,
) -> list[Any]:
    stmt = select(Bill).order_by(Bill.bill_id)
    if current_user.role != User_Role.ADMIN:
        stmt = stmt.where(Bill.user_id == current_user.user_id)
    result = await db.execute(stmt.offset(skip).limit(limit))
    return list(result.scalars().all())


@router.get("/{bill_id}", response_model=BillRead)
async def get_bill(
    bill_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    return await _get_visible_bill(bill_id, current_user, db)


@router.post("", response_model=BillRead, status_code=status.HTTP_201_CREATED)
async def create_bill(
    payload: BillCreate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    data = payload.model_dump(exclude_unset=True)
    if current_user.role != User_Role.ADMIN or data.get("user_id") is None:
        data["user_id"] = current_user.user_id
    row = Bill(**data)
    db.add(row)
    await _commit(db)
    await db.refresh(row)
    return row


@router.patch("/{bill_id}", response_model=BillRead)
async def update_bill(
    bill_id: int,
    payload: BillUpdate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    row = await _get_visible_bill(bill_id, current_user, db)
    data = payload.model_dump(exclude_unset=True)
    if current_user.role != User_Role.ADMIN:
        data.pop("user_id", None)
    for key, value in data.items():
        setattr(row, key, value)
    await _commit(db)
    await db.refresh(row)
    return row


@router.delete("/{bill_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_bill(
    bill_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Response:
    row = await _get_visible_bill(bill_id, current_user, db)
    await db.delete(row)
    await _commit(db)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
