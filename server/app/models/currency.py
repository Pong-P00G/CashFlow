from sqlalchemy import Column, DateTime, Integer, String

from app.core.base import Base


class Currency(Base):
    __tablename__ = "currencies"

    currency_id = Column(Integer, primary_key=True, index=True)
    code = Column(String(3), unique=True, index=True, nullable=False)  # ISO 4217 code
    name = Column(String(100), nullable=False)
    symbol = Column(String(10), nullable=True)
    decimal_places = Column(Integer, nullable=False, default=2)

    created_at = Column(DateTime(timezone=True), nullable=True)
