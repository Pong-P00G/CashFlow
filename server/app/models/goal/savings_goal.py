from sqlalchemy import (
    BigInteger,
    CheckConstraint,
    Column,
    DateTime,
    Enum,
    ForeignKey,
    Numeric,
    String,
)
from sqlalchemy.orm import relationship

from app.core.base import Base
from app.core.enum import Goal_Status


class Savings_Goal(Base):
    __tablename__ = "savings_goals"
    __table_args__ = (
        CheckConstraint("target_amount > 0", name="check_target_amount_positive"),
    )

    savings_goal_id = Column(BigInteger, primary_key=True, index=True)
    user_id = Column(BigInteger, ForeignKey("users.user_id"), nullable=False)
    goal_name = Column(String(100), nullable=False)
    target_amount = Column(Numeric(14, 2), nullable=False)
    current_amount = Column(Numeric(14, 2), nullable=False, default=0.00)
    currency_code = Column(String(3), nullable=False)
    target_date = Column(DateTime(timezone=True), nullable=False)
    linked_account_id = Column(
        BigInteger, ForeignKey("accounts.account_id"), nullable=True
    )

    status = Column(
        Enum(
            Goal_Status,
            name="goal_status",
            values_callable=lambda statuses: [s.value for s in statuses],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        default=Goal_Status.ACTIVE,
        server_default=Goal_Status.ACTIVE.value,
        nullable=False,
    )

    created_at = Column(DateTime(timezone=True), nullable=True)
    updated_at = Column(DateTime(timezone=True), nullable=True)

    user = relationship("User", back_populates="savings_goals")
    linked_account = relationship("Account", back_populates="savings_goals")
    goal_contributions = relationship(
        "Goal_Contribution",
        back_populates="goal",
        cascade="all, delete-orphan",
    )
