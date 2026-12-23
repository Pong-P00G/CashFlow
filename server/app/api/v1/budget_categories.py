from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.deps import CurrentUser
from app.core.database import get_db
from app.core.enum import User_Role
from app.models import Budget, Budget_Category
from app.schemas import (
    BudgetCategoryCreate,
    BudgetCategoryRead,
    BudgetCategoryUpdate,
)

router = APIRouter(prefix="/budget-categories", tags=["budget-categories"])

DbSession = Annotated[AsyncSession, Depends(get_db)]
Skip = Annotated[int, Query(ge=0)]
Limit = Annotated[int, Query(ge=1, le=500)]


async def _check_budget_owner(
    budget_id: int, current_user: Any, db: AsyncSession
) -> None:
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


async def _get_visible_budget_category(
    budget_category_id: int, current_user: Any, db: AsyncSession
) -> Any:
    row = await db.get(Budget_Category, budget_category_id)
    if row is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Budget category not found.",
        )
    await _check_budget_owner(row.budget_id, current_user, db)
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


@router.get("", response_model=list[BudgetCategoryRead])
async def list_budget_categories(
    db: DbSession,
    current_user: CurrentUser,
    skip: Skip = 0,
    limit: Limit = 500,
) -> list[Any]:
    stmt = (
        select(Budget_Category)
        .join(Budget, Budget.budget_id == Budget_Category.budget_id)
        .order_by(Budget_Category.budget_category_id)
    )
    if current_user.role != User_Role.ADMIN:
        stmt = stmt.where(Budget.user_id == current_user.user_id)
    result = await db.execute(stmt.offset(skip).limit(limit))
    return list(result.scalars().all())


@router.get("/{budget_category_id}", response_model=BudgetCategoryRead)
async def get_budget_category(
    budget_category_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    return await _get_visible_budget_category(budget_category_id, current_user, db)


@router.post("", response_model=BudgetCategoryRead, status_code=status.HTTP_201_CREATED)
async def create_budget_category(
    payload: BudgetCategoryCreate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    await _check_budget_owner(payload.budget_id, current_user, db)
    row = Budget_Category(**payload.model_dump(exclude_unset=True))
    db.add(row)
    await _commit(db)
    await db.refresh(row)
    return row


@router.patch("/{budget_category_id}", response_model=BudgetCategoryRead)
async def update_budget_category(
    budget_category_id: int,
    payload: BudgetCategoryUpdate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    row = await _get_visible_budget_category(budget_category_id, current_user, db)
    data = payload.model_dump(exclude_unset=True)
    if "budget_id" in data:
        await _check_budget_owner(data["budget_id"], current_user, db)
    for key, value in data.items():
        setattr(row, key, value)
    await _commit(db)
    await db.refresh(row)
    return row


@router.delete("/{budget_category_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_budget_category(
    budget_category_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Response:
    row = await _get_visible_budget_category(budget_category_id, current_user, db)
    await db.delete(row)
    await _commit(db)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
