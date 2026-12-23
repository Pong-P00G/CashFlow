from sqlalchemy import BigInteger, Boolean, Column, DateTime, Enum, ForeignKey, String
from sqlalchemy.orm import relationship

from app.core.base import Base
from app.core.enum import Category_Type


class Category(Base):
    __tablename__ = "categories"

    category_id = Column(BigInteger, primary_key=True, index=True)
    user_id = Column(BigInteger, ForeignKey("users.user_id"), nullable=False)
    category_name = Column(String(100), nullable=False)
    category_type = Column(
        Enum(
            Category_Type,
            name="category_type",
            values_callable=lambda category_types: [t.value for t in category_types],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        nullable=False,
    )

    icon = Column(String(100), nullable=True)
    color = Column(String(30), nullable=True)

    is_archived = Column(Boolean, default=False, nullable=False)

    created_at = Column(DateTime(timezone=True), nullable=True)
    updated_at = Column(DateTime(timezone=True), nullable=True)

    user = relationship("User", back_populates="categories")
    budgets = relationship("Budget", back_populates="category")
    budget_categories = relationship("Budget_Category", back_populates="category")
    transections = relationship("Transection", back_populates="category")
    recurring_transactions = relationship(
        "Recurring_Transaction", back_populates="category"
    )
