from sqlalchemy import (
    BigInteger,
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
from app.core.enum import Bill_Payment_Status


class Bill_Payment(Base):
    __tablename__ = "bill_payments"
    __table_args__ = (
        CheckConstraint(
            "amount > 0",
            name="check_bill_payment_amount_positive",
        ),
    )

    bill_payment_id = Column(BigInteger, primary_key=True, index=True)
    bill_id = Column(
        BigInteger,
        ForeignKey("bills.bill_id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )

    # The scheduled due date identifies which bill cycle this payment is for.
    due_date = Column(Date, nullable=False, index=True)
    paid_at = Column(DateTime(timezone=True), nullable=True)
    amount = Column(Numeric(14, 2), nullable=False)
    currency_code = Column(String(3), nullable=False)

    status = Column(
        Enum(
            Bill_Payment_Status,
            name="bill_payment_status",
            values_callable=lambda values: [value.value for value in values],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        default=Bill_Payment_Status.PENDING,
        server_default=text("'pending'"),
        nullable=False,
    )

    # Set this when success creates the corresponding expense transaction.
    transaction_id = Column(
        BigInteger,
        ForeignKey("transections.transection_id", ondelete="SET NULL"),
        nullable=True,
        unique=True,
    )

    # A client-generated key prevents duplicate requests from creating
    # duplicate payments when a request is retried.
    idempotency_key = Column(String(150), nullable=False, unique=True)
    confirmation_code = Column(String(255), nullable=True)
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

    bill = relationship("Bill", back_populates="payments")
    transaction = relationship("Transection")
