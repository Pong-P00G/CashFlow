from sqlalchemy import (
    BigInteger,
    CheckConstraint,
    Column,
    DateTime,
    ForeignKey,
    String,
    text,
)
from sqlalchemy.orm import relationship

from app.core.base import Base


class Transaction_Receipt(Base):
    __tablename__ = "transaction_receipts"

    receipt_id = Column(BigInteger, primary_key=True, index=True)
    transaction_id = Column(
        BigInteger,
        ForeignKey("transections.transection_id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )

    storage_key = Column(String(1000), nullable=False)
    file_name = Column(String(255), nullable=False)
    mime_type = Column(String(100), nullable=True)
    file_size_bytes = Column(BigInteger, nullable=True)

    uploaded_at = Column(
        DateTime(timezone=True),
        server_default=text("CURRENT_TIMESTAMP"),
        nullable=False,
    )

    transaction = relationship(
        "Transection",
        back_populates="receipts",
    )

    __table_args__ = (
        CheckConstraint(
            "file_size_bytes IS NULL OR file_size_bytes >= 0",
            name="check_receipt_file_size",
        ),
    )
