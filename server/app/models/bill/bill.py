from sqlalchemy import (
    BigInteger,
    Boolean,
    CheckConstraint,
    Column,
    Date,
    DateTime,
    Enum,
    ForeignKey,
    Numeric,
    String,
    Text,
    text,
)
from sqlalchemy.orm import relationship

from app.core.base import Base
from app.core.enum import Bill_Frequency, Bill_Status


class Bill(Base):
    __tablename__ = "bills"
    __table_args__ = (
        CheckConstraint(
            "expected_amount > 0",
            name="check_bill_expected_amount_positive",
        ),
        CheckConstraint(
            "reminder_days_before >= 0",
            name="check_bill_reminder_days_nonnegative",
        ),
        CheckConstraint(
            "end_date IS NULL OR end_date >= next_due_date",
            name="check_bill_end_date",
        ),
    )

    bill_id = Column(BigInteger, primary_key=True, index=True)
    user_id = Column(
        BigInteger,
        ForeignKey("users.user_id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    merchant_id = Column(
        BigInteger,
        ForeignKey("merchants.merchant_id", ondelete="SET NULL"),
        nullable=True,
        index=True,
    )
    account_id = Column(
        BigInteger,
        ForeignKey("accounts.account_id", ondelete="RESTRICT"),
        nullable=False,
    )
    category_id = Column(
        BigInteger,
        ForeignKey("categories.category_id", ondelete="SET NULL"),
        nullable=True,
    )

    name = Column(String(150), nullable=False)
    description = Column(Text, nullable=True)
    expected_amount = Column(Numeric(14, 2), nullable=False)
    currency_code = Column(String(3), nullable=False)

    frequency = Column(
        Enum(
            Bill_Frequency,
            name="bill_frequency",
            values_callable=lambda values: [value.value for value in values],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        default=Bill_Frequency.MONTHLY,
        nullable=False,
    )

    next_due_date = Column(Date, nullable=False, index=True)
    end_date = Column(Date, nullable=True)

    auto_pay = Column(
        Boolean,
        default=False,
        server_default=text("false"),
        nullable=False,
    )
    reminder_days_before = Column(
        BigInteger,
        default=3,
        server_default=text("3"),
        nullable=False,
    )

    status = Column(
        Enum(
            Bill_Status,
            name="bill_status",
            values_callable=lambda values: [value.value for value in values],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        default=Bill_Status.ACTIVE,
        server_default=text("'active'"),
        nullable=False,
    )

    notes = Column(Text, nullable=True)

    created_at = Column(
        DateTime(timezone=True),
        server_default=text("CURRENT_TIMESTAMP"),
        nullable=False,
    )
    updated_at = Column(
        DateTime(timezone=True),
        server_default=text("CURRENT_TIMESTAMP"),
        onupdate=text("CURRENT_TIMESTAMP"),
        nullable=False,
    )

    user = relationship("User", back_populates="bills")
    merchant = relationship("Merchant", back_populates="bills")
    account = relationship("Account")
    category = relationship("Category")
    payments = relationship(
        "Bill_Payment",
        back_populates="bill",
        cascade="all, delete-orphan",
    )
