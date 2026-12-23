from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.deps import CurrentUser
from app.core.database import get_db
from app.core.enum import User_Role
from app.models import Bill, Bill_Payment
from app.schemas import (
    BillPaymentCreate,
    BillPaymentRead,
    BillPaymentUpdate,
)

router = APIRouter(prefix="/bill-payments", tags=["bill-payments"])

DbSession = Annotated[AsyncSession, Depends(get_db)]
Skip = Annotated[int, Query(ge=0)]
Limit = Annotated[int, Query(ge=1, le=500)]


async def _check_bill_owner(
    bill_id: int, current_user: Any, db: AsyncSession
) -> None:
    bill = await db.get(Bill, bill_id)
    if bill is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Bill not found.",
        )
    if current_user.role != User_Role.ADMIN and bill.user_id != current_user.user_id:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Bill not found.",
        )


async def _get_visible_bill_payment(
    bill_payment_id: int, current_user: Any, db: AsyncSession
) -> Any:
    row = await db.get(Bill_Payment, bill_payment_id)
    if row is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Bill payment not found.",
        )
    await _check_bill_owner(row.bill_id, current_user, db)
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


@router.get("", response_model=list[BillPaymentRead])
async def list_bill_payments(
    db: DbSession,
    current_user: CurrentUser,
    skip: Skip = 0,
    limit: Limit = 100,
) -> list[Any]:
    stmt = (
        select(Bill_Payment)
        .join(Bill, Bill.bill_id == Bill_Payment.bill_id)
        .order_by(Bill_Payment.bill_payment_id)
    )
    if current_user.role != User_Role.ADMIN:
        stmt = stmt.where(Bill.user_id == current_user.user_id)
    result = await db.execute(stmt.offset(skip).limit(limit))
    return list(result.scalars().all())


@router.get("/{bill_payment_id}", response_model=BillPaymentRead)
async def get_bill_payment(
    bill_payment_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    return await _get_visible_bill_payment(bill_payment_id, current_user, db)


@router.post("", response_model=BillPaymentRead, status_code=status.HTTP_201_CREATED)
async def create_bill_payment(
    payload: BillPaymentCreate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    await _check_bill_owner(payload.bill_id, current_user, db)
    row = Bill_Payment(**payload.model_dump(exclude_unset=True))
    db.add(row)
    await _commit(db)
    await db.refresh(row)
    return row


@router.patch("/{bill_payment_id}", response_model=BillPaymentRead)
async def update_bill_payment(
    bill_payment_id: int,
    payload: BillPaymentUpdate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    row = await _get_visible_bill_payment(bill_payment_id, current_user, db)
    data = payload.model_dump(exclude_unset=True)
    if "bill_id" in data:
        await _check_bill_owner(data["bill_id"], current_user, db)
    for key, value in data.items():
        setattr(row, key, value)
    await _commit(db)
    await db.refresh(row)
    return row


@router.delete("/{bill_payment_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_bill_payment(
    bill_payment_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Response:
    row = await _get_visible_bill_payment(bill_payment_id, current_user, db)
    await db.delete(row)
    await _commit(db)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
