from sqlalchemy import (
    BigInteger,
    Boolean,
    CheckConstraint,
    Column,
    DateTime,
    ForeignKey,
    Numeric,
    String,
)
from sqlalchemy.orm import relationship

from app.core.base import Base


class Goal_Contribution(Base):
    __tablename__ = "goal_contributions"
    __table_args__ = (
        CheckConstraint(
            "contribution_amount > 0", name="check_contribution_amount_positive"
        ),
    )

    goal_contribution_id = Column(BigInteger, primary_key=True, index=True)
    goal_id = Column(
        BigInteger, ForeignKey("savings_goals.savings_goal_id"), nullable=False
    )
    user_id = Column(BigInteger, ForeignKey("users.user_id"), nullable=False)
    transaction_id = Column(
        BigInteger, ForeignKey("transections.transection_id"), nullable=True
    )
    contribution_amount = Column(Numeric(14, 2), nullable=False)
    contribution_date = Column(DateTime(timezone=True), nullable=False)
    note = Column(String(255), nullable=True)
    is_successful = Column(Boolean, default=True, nullable=False)

    created_at = Column(DateTime(timezone=True), nullable=True)
    updated_at = Column(DateTime(timezone=True), nullable=True)

    goal = relationship("Savings_Goal", back_populates="goal_contributions")
    user = relationship("User", back_populates="goal_contributions")
    transaction = relationship("Transection", back_populates="goal_contributions")
