from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.deps import CurrentUser
from app.core.database import get_db
from app.core.enum import User_Role
from app.models import Transaction_Attachment, Transection
from app.schemas import (
    TransactionAttachmentCreate,
    TransactionAttachmentRead,
    TransactionAttachmentUpdate,
)

router = APIRouter(prefix="/transaction-attachments", tags=["transaction-attachments"])

DbSession = Annotated[AsyncSession, Depends(get_db)]
Skip = Annotated[int, Query(ge=0)]
Limit = Annotated[int, Query(ge=1, le=500)]


async def _check_transaction_owner(
    transaction_id: int, current_user: Any, db: AsyncSession
) -> None:
    transection = await db.get(Transection, transaction_id)
    if transection is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Transection not found.",
        )
    if (
        current_user.role != User_Role.ADMIN
        and transection.user_id != current_user.user_id
    ):
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Transection not found.",
        )


async def _get_visible_attachment(
    attachment_id: int, current_user: Any, db: AsyncSession
) -> Any:
    row = await db.get(Transaction_Attachment, attachment_id)
    if row is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Transaction attachment not found.",
        )
    await _check_transaction_owner(row.transaction_id, current_user, db)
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


@router.get("", response_model=list[TransactionAttachmentRead])
async def list_transaction_attachments(
    db: DbSession,
    current_user: CurrentUser,
    skip: Skip = 0,
    limit: Limit = 500,
) -> list[Any]:
    stmt = (
        select(Transaction_Attachment)
        .join(
            Transection,
            Transection.transection_id == Transaction_Attachment.transaction_id,
        )
        .order_by(Transaction_Attachment.attachment_id)
    )
    if current_user.role != User_Role.ADMIN:
        stmt = stmt.where(Transection.user_id == current_user.user_id)
    result = await db.execute(stmt.offset(skip).limit(limit))
    return list(result.scalars().all())


@router.get("/{attachment_id}", response_model=TransactionAttachmentRead)
async def get_transaction_attachment(
    attachment_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    return await _get_visible_attachment(attachment_id, current_user, db)


@router.post(
    "", response_model=TransactionAttachmentRead, status_code=status.HTTP_201_CREATED
)
async def create_transaction_attachment(
    payload: TransactionAttachmentCreate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    await _check_transaction_owner(payload.transaction_id, current_user, db)
    row = Transaction_Attachment(**payload.model_dump(exclude_unset=True))
    db.add(row)
    await _commit(db)
    await db.refresh(row)
    return row


@router.patch("/{attachment_id}", response_model=TransactionAttachmentRead)
async def update_transaction_attachment(
    attachment_id: int,
    payload: TransactionAttachmentUpdate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    row = await _get_visible_attachment(attachment_id, current_user, db)
    data = payload.model_dump(exclude_unset=True)
    if "transaction_id" in data:
        await _check_transaction_owner(data["transaction_id"], current_user, db)
    for key, value in data.items():
        setattr(row, key, value)
    await _commit(db)
    await db.refresh(row)
    return row


@router.delete("/{attachment_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_transaction_attachment(
    attachment_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Response:
    row = await _get_visible_attachment(attachment_id, current_user, db)
    await db.delete(row)
    await _commit(db)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
