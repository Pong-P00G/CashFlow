from datetime import datetime

from pydantic import BaseModel, ConfigDict

from app.core.enum import Category_Type


class CategoryBase(BaseModel):
    user_id: int
    category_name: str
    category_type: Category_Type
    icon: str | None = None
    color: str | None = None
    is_archived: bool = False


class CategoryCreate(CategoryBase):
    user_id: int | None = None


class CategoryUpdate(BaseModel):
    user_id: int | None = None
    category_name: str | None = None
    category_type: Category_Type | None = None
    icon: str | None = None
    color: str | None = None
    is_archived: bool | None = None


class CategoryRead(CategoryBase):
    model_config = ConfigDict(from_attributes=True)

    category_id: int
    created_at: datetime | None = None
    updated_at: datetime | None = None


class BudgetCategoryBase(BaseModel):
    budget_id: int
    category_id: int


class BudgetCategoryCreate(BudgetCategoryBase):
    pass


class BudgetCategoryUpdate(BaseModel):
    budget_id: int | None = None
    category_id: int | None = None


class BudgetCategoryRead(BudgetCategoryBase):
    model_config = ConfigDict(from_attributes=True)

    budget_category_id: int
    created_at: datetime | None = None
    updated_at: datetime | None = None
