from sqlalchemy import (
    BigInteger,
    CheckConstraint,
    Column,
    DateTime,
    Enum,
    ForeignKey,
    Integer,
    Numeric,
    String,
)
from sqlalchemy.orm import relationship

from app.core.base import Base
from app.core.enum import Recurring_Frequency, Transaction_Type


class Recurring_Transaction(Base):
    __tablename__ = "recurring_transactions"
    __table_args__ = (
        CheckConstraint("amount >= 0", name="check_amount_non_negative"),
        CheckConstraint("interval_count > 0", name="check_interval_positive"),
    )

    recurring_transaction_id = Column(BigInteger, primary_key=True, index=True)
    user_id = Column(BigInteger, ForeignKey("users.user_id"), nullable=False)
    category_id = Column(
        BigInteger, ForeignKey("categories.category_id"), nullable=False
    )
    account_id = Column(BigInteger, ForeignKey("accounts.account_id"), nullable=False)

    transaction_type = Column(
        Enum(
            Transaction_Type,
            name="transaction_type",
            values_callable=lambda transaction_types: [
                t.value for t in transaction_types
            ],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        nullable=False,
    )

    amount = Column(Numeric(14, 2), nullable=False)
    currency_code = Column(String(3), nullable=False)
    description = Column(String(255), nullable=True)

    frequency = Column(
        Enum(
            Recurring_Frequency,
            name="recurring_frequency",
            values_callable=lambda frequencies: [f.value for f in frequencies],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        nullable=False,
    )

    interval_count = Column(Integer, nullable=False, default=1, server_default="1")
    next_run_date = Column(DateTime(timezone=True), nullable=False)
    start_date = Column(DateTime(timezone=True), nullable=False)
    end_date = Column(DateTime(timezone=True), nullable=True)

    created_at = Column(DateTime(timezone=True), nullable=True)
    updated_at = Column(DateTime(timezone=True), nullable=True)

    user = relationship("User", back_populates="recurring_transactions")
    category = relationship("Category", back_populates="recurring_transactions")
    account = relationship("Account", back_populates="recurring_transactions")
