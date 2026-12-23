from sqlalchemy import (
    BigInteger,
    Boolean,
    Column,
    DateTime,
    Enum,
    ForeignKey,
    Numeric,
    String,
    text,
)
from sqlalchemy.orm import relationship

from app.core.base import Base
from app.core.enum import Account_Type


class Account(Base):
    __tablename__ = "accounts"

    account_id = Column(BigInteger, primary_key=True, index=True)
    user_id = Column(BigInteger, ForeignKey("users.user_id"), nullable=False)
    account_name = Column(String(100), nullable=False)
    account_type = Column(
        Enum(
            Account_Type,
            name="account_type",
            values_callable=lambda account_types: [t.value for t in account_types],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        nullable=False,
    )

    currency_code = Column(String(3), nullable=False)
    opening_balance = Column(
        Numeric(precision=14, scale=2),
        server_default="0",
        nullable=False,
        default=0,
    )

    color = Column(String(7), nullable=True)
    icon = Column(String(100), nullable=True)
    is_archived = Column(
        Boolean,
        default=False,
        server_default=text("false"),
        nullable=False,
    )

    created_at = Column(DateTime(timezone=True), nullable=True)
    updated_at = Column(DateTime(timezone=True), nullable=True)

    user = relationship("User", back_populates="accounts")
    transections = relationship(
        "Transection",
        back_populates="account",
        foreign_keys="Transection.account_id",
    )
    recurring_transactions = relationship(
        "Recurring_Transaction", back_populates="account"
    )
    savings_goals = relationship("Savings_Goal", back_populates="linked_account")
