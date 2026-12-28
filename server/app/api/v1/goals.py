from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import delete, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.deps import CurrentUser
from app.core.database import get_db
from app.core.enum import User_Role
from app.models import Goal_Contribution, Savings_Goal
from app.schemas import SavingsGoalCreate, SavingsGoalRead, SavingsGoalUpdate

router = APIRouter(prefix="/savings-goals", tags=["savings-goals"])

DbSession = Annotated[AsyncSession, Depends(get_db)]
Skip = Annotated[int, Query(ge=0)]
Limit = Annotated[int, Query(ge=1, le=500)]


async def _get_visible_goal(
    savings_goal_id: int, current_user: Any, db: AsyncSession
) -> Any:
    goal = await db.get(Savings_Goal, savings_goal_id)
    if goal is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Savings goal not found.",
        )
    if current_user.role != User_Role.ADMIN and goal.user_id != current_user.user_id:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Savings goal not found.",
        )
    return goal


async def _commit(db: AsyncSession) -> None:
    try:
        await db.commit()
    except IntegrityError as exc:
        await db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Integrity error: the request conflicts with database constraints.",
        ) from exc


@router.get("", response_model=list[SavingsGoalRead])
async def list_goals(
    db: DbSession,
    current_user: CurrentUser,
    skip: Skip = 0,
    limit: Limit = 100,
) -> list[Any]:
    stmt = select(Savings_Goal).order_by(Savings_Goal.savings_goal_id)
    if current_user.role != User_Role.ADMIN:
        stmt = stmt.where(Savings_Goal.user_id == current_user.user_id)
    result = await db.execute(stmt.offset(skip).limit(limit))
    return list(result.scalars().all())


@router.get("/{savings_goal_id}", response_model=SavingsGoalRead)
async def get_goal(
    savings_goal_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    return await _get_visible_goal(savings_goal_id, current_user, db)


@router.post("", response_model=SavingsGoalRead, status_code=status.HTTP_201_CREATED)
async def create_goal(
    payload: SavingsGoalCreate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    data = payload.model_dump(exclude_unset=True)
    if current_user.role != User_Role.ADMIN or data.get("user_id") is None:
        data["user_id"] = current_user.user_id
    goal = Savings_Goal(**data)
    db.add(goal)
    await _commit(db)
    await db.refresh(goal)
    return goal


@router.patch("/{savings_goal_id}", response_model=SavingsGoalRead)
async def update_goal(
    savings_goal_id: int,
    payload: SavingsGoalUpdate,
    db: DbSession,
    current_user: CurrentUser,
) -> Any:
    goal = await _get_visible_goal(savings_goal_id, current_user, db)
    data = payload.model_dump(exclude_unset=True)
    if current_user.role != User_Role.ADMIN:
        data.pop("user_id", None)
    for key, value in data.items():
        setattr(goal, key, value)
    await _commit(db)
    await db.refresh(goal)
    return goal


@router.delete("/{savings_goal_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_goal(
    savings_goal_id: int,
    db: DbSession,
    current_user: CurrentUser,
) -> Response:
    goal = await _get_visible_goal(savings_goal_id, current_user, db)
    await db.execute(
        delete(Goal_Contribution).where(
            Goal_Contribution.goal_id == savings_goal_id
        )
    )
    await db.delete(goal)
    await _commit(db)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
