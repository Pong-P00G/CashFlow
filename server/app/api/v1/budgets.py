from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.deps import AdminUser, CurrentUser
from app.core.database import get_db
from app.core.enum import User_Role
from app.models import Budget
from app.schemas import BudgetCreate, BudgetRead, BudgetUpdate

router = APIRouter(prefix="/budgets", tags=["budgets"])

DbSession = Annotated[AsyncSession, Depends(get_db)]
Skip = Annotated[int, Query(ge=0)]
Limit = Annotated[int, Query(ge=1, le=500)]


async def _get_visible_budget(
    budget_id: int, current_user: Any, db: AsyncSession
) -> Any:
    budget = await db.get(Budget, budget_id)
    if budget is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Budget not found.",
        )
    if current_user.role != User_Role.ADMIN and budget.user_id != current_user.user_id:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Budget not found.",
        )
    return budget


async def _commit(db: AsyncSession) -> None:
    try:
        await db.commit()
    except IntegrityError as exc:
        await db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Integrity error: the request conflicts with database constraints.",
        ) from exc


@router.get("", response_model=list[BudgetRead])
async def list_budgets(
    db: DbSession,
    current_user: CurrentUser,
    skip: Skip = 0,
    limit: Limit = 100,
) -> list[Any]:
    stmt = select(Budget).order_by(Budget.budget_id)
    if current_user.role != User_Role.ADMIN:
        stmt = stmt.where(Budget.user_id == current_user.user_id)
    result = await db.execute(stmt.offset(skip).limit(limit))
    return list(result.scalars().all())


@router.get("/{budget_id}", response_model=BudgetRead)
async def get_budget(
    budget_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    return await _get_visible_budget(budget_id, current_user, db)


@router.post("", response_model=BudgetRead, status_code=status.HTTP_201_CREATED)
async def create_budget(
    payload: BudgetCreate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    data = payload.model_dump(exclude_unset=True)
    if current_user.role != User_Role.ADMIN or data.get("user_id") is None:
        data["user_id"] = current_user.user_id
    budget = Budget(**data)
    db.add(budget)
    await _commit(db)
    await db.refresh(budget)
    return budget


@router.patch("/{budget_id}", response_model=BudgetRead)
async def update_budget(
    budget_id: int,
    payload: BudgetUpdate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    budget = await _get_visible_budget(budget_id, current_user, db)
    data = payload.model_dump(exclude_unset=True)
    if current_user.role != User_Role.ADMIN:
        data.pop("user_id", None)
    for key, value in data.items():
        setattr(budget, key, value)
    await _commit(db)
    await db.refresh(budget)
    return budget


@router.delete("/{budget_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_budget(
    budget_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Response:
    budget = await _get_visible_budget(budget_id, current_user, db)
    await db.delete(budget)
    await _commit(db)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
