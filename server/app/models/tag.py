from sqlalchemy import BigInteger, Column, DateTime, ForeignKey, String
from sqlalchemy.orm import relationship

from app.core.base import Base


class Tag(Base):
    __tablename__ = "tags"

    tag_id = Column(BigInteger, primary_key=True, index=True)
    user_id = Column(BigInteger, ForeignKey("users.user_id"), nullable=False)
    tag_name = Column(String(255), nullable=False)
    color = Column(String(30), nullable=True)

    created_at = Column(DateTime(timezone=True), nullable=True)
    updated_at = Column(DateTime(timezone=True), nullable=True)

    user = relationship("User", back_populates="tags")
    transections = relationship(
        "Transection", secondary="transaction_tags", back_populates="tags"
    )
