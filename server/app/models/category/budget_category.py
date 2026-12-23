from sqlalchemy import BigInteger, Column, DateTime, ForeignKey
from sqlalchemy.orm import relationship

from app.core.base import Base


class Budget_Category(Base):
    __tablename__ = "budget_categories"

    budget_category_id = Column(BigInteger, primary_key=True, index=True)
    budget_id = Column(BigInteger, ForeignKey("budgets.budget_id"), nullable=False)
    category_id = Column(BigInteger, ForeignKey("categories.category_id"), nullable=False)

    created_at = Column(DateTime(timezone=True), nullable=True)
    updated_at = Column(DateTime(timezone=True), nullable=True)

    budget = relationship("Budget", back_populates="budget_categories")
    category = relationship("Category", back_populates="budget_categories")
