from sqlalchemy import BigInteger, Column, DateTime, Enum, ForeignKey, Numeric, String
from sqlalchemy.orm import relationship

from app.core.base import Base
from app.core.enum import (
    Transection_Payment_Method,
    Transection_Status,
    Transection_Type,
)


class Transection(Base):
    __tablename__ = "transections"

    transection_id = Column(BigInteger, primary_key=True, index=True)
    user_id = Column(BigInteger, ForeignKey("users.user_id"), nullable=False)
    account_id = Column(BigInteger, ForeignKey("accounts.account_id"), nullable=False)
    category_id = Column(
        BigInteger, ForeignKey("categories.category_id"), nullable=False
    )
    destination_account_id = Column(
        BigInteger, ForeignKey("accounts.account_id"), nullable=True
    )
    merchant_id = Column(
        BigInteger,
        ForeignKey("merchants.merchant_id", ondelete="SET NULL"),
        nullable=True,
        index=True,
    )

    transection_type = Column(
        Enum(
            Transection_Type,
            name="transection_type",
            values_callable=lambda transection_types: [
                t.value for t in transection_types
            ],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        nullable=False,
    )

    amount = Column(Numeric(14, 2), nullable=False)
    currency_code = Column(String(3), nullable=False)
    original_amount = Column(Numeric(14, 2), nullable=True)
    original_currency_code = Column(String(3), nullable=True)
    exchange_rate = Column(Numeric(18, 8), nullable=True)
    description = Column(String(255), nullable=True)

    payment_method = Column(
        Enum(
            Transection_Payment_Method,
            name="payment_method",
            values_callable=lambda payment_methods: [p.value for p in payment_methods],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        nullable=False,
    )

    merchant_name = Column(String(255), nullable=True)
    transaction_date = Column(DateTime(timezone=True), nullable=False)

    status = Column(
        Enum(
            Transection_Status,
            name="transection_status",
            values_callable=lambda transection_statuses: [
                s.value for s in transection_statuses
            ],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        default=Transection_Status.POSTED,
        server_default=Transection_Status.POSTED.value,
        nullable=False,
    )

    note = Column(String(255), nullable=True)
    location_name = Column(String(255), nullable=True)
    latitude = Column(Numeric(10, 7), nullable=True)
    longitude = Column(Numeric(10, 7), nullable=True)

    created_at = Column(DateTime(timezone=True), nullable=True)
    updated_at = Column(DateTime(timezone=True), nullable=True)
    deleted_at = Column(DateTime(timezone=True), nullable=True)

    user = relationship("User", back_populates="transections")
    account = relationship(
        "Account", back_populates="transections", foreign_keys=[account_id]
    )
    destination_account = relationship("Account", foreign_keys=[destination_account_id])
    category = relationship("Category", back_populates="transections")
    merchant = relationship("Merchant", back_populates="transections")
    receipts = relationship(
        "Transaction_Receipt",
        back_populates="transaction",
        cascade="all, delete-orphan",
    )
    attachments = relationship(
        "Transaction_Attachment",
        back_populates="transaction",
        cascade="all, delete-orphan",
    )
    tags = relationship(
        "Tag", secondary="transaction_tags", back_populates="transections"
    )
    goal_contributions = relationship("Goal_Contribution", back_populates="transaction")
