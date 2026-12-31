from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException, Query, Request, Response, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.deps import AdminUser, CurrentUser
from app.core.audit import record_audit
from app.core.database import get_db
from app.models import Currency
from app.schemas import CurrencyCreate, CurrencyRead, CurrencyUpdate

router = APIRouter(prefix="/currencies", tags=["currencies"])

DbSession = Annotated[AsyncSession, Depends(get_db)]
Skip = Annotated[int, Query(ge=0)]
Limit = Annotated[int, Query(ge=1, le=500)]


async def _get_currency(currency_id: int, db: AsyncSession) -> Any:
    currency = await db.get(Currency, currency_id)
    if currency is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Currency not found.",
        )
    return currency


async def _commit(db: AsyncSession) -> None:
    try:
        await db.commit()
    except IntegrityError as exc:
        await db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Integrity error: the request conflicts with database constraints.",
        ) from exc


@router.get("", response_model=list[CurrencyRead])
async def list_currencies(
    db: DbSession,
    current_user: CurrentUser,
    skip: Skip = 0,
    limit: Limit = 100,
) -> list[Any]:
    stmt = select(Currency).order_by(Currency.currency_id)
    result = await db.execute(stmt.offset(skip).limit(limit))
    return list(result.scalars().all())


@router.get("/{currency_id}", response_model=CurrencyRead)
async def get_currency(
    currency_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    return await _get_currency(currency_id, db)


@router.post("", response_model=CurrencyRead, status_code=status.HTTP_201_CREATED)
async def create_currency(
    payload: CurrencyCreate,
    request: Request,
    db: DbSession,
    current_user: AdminUser,
) -> Any:
    currency = Currency(**payload.model_dump(exclude_unset=True))
    db.add(currency)
    await _commit(db)
    await db.refresh(currency)
    record_audit(
        db,
        current_user,
        "currency.create",
        "currency",
        currency.currency_id,
        f"Created currency {currency.code} ({currency.name})",
        changes=payload.model_dump(exclude_unset=True),
        request=request,
    )
    await _commit(db)
    return currency


@router.patch("/{currency_id}", response_model=CurrencyRead)
async def update_currency(
    currency_id: int,
    payload: CurrencyUpdate,
    request: Request,
    db: DbSession,
    current_user: AdminUser,
) -> Any:
    currency = await _get_currency(currency_id, db)
    data = payload.model_dump(exclude_unset=True)
    before: dict[str, Any] = {}
    after: dict[str, Any] = {}
    for key, value in data.items():
        old = getattr(currency, key)
        if old != value:
            before[key] = old
            after[key] = value
            setattr(currency, key, value)
    if after:
        record_audit(
            db,
            current_user,
            "currency.update",
            "currency",
            currency.currency_id,
            f"Updated currency {currency.code}: " + ", ".join(sorted(after)),
            changes={"before": before, "after": after},
            request=request,
        )
    await _commit(db)
    await db.refresh(currency)
    return currency


@router.delete("/{currency_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_currency(
    currency_id: int,
    request: Request,
    db: DbSession,
    current_user: AdminUser,
) -> Response:
    currency = await _get_currency(currency_id, db)
    record_audit(
        db,
        current_user,
        "currency.delete",
        "currency",
        currency.currency_id,
        f"Deleted currency {currency.code} ({currency.name})",
        changes={
            "code": currency.code,
            "name": currency.name,
            "symbol": currency.symbol,
            "decimal_places": currency.decimal_places,
        },
        request=request,
    )
    await db.delete(currency)
    await _commit(db)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
