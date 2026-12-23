from sqlalchemy import BigInteger, Boolean, Column, DateTime, Enum, ForeignKey, String
from sqlalchemy.orm import relationship

from app.core.base import Base
from app.core.enum import Device_Platform


class Device(Base):
    __tablename__ = "devices"

    device_id = Column(BigInteger, primary_key=True, index=True)
    user_id = Column(BigInteger, ForeignKey("users.user_id"), nullable=False)
    device_name = Column(String(100), nullable=False)
    token = Column(String(255), nullable=False)
    platform = Column(
        Enum(
            Device_Platform,
            name="device_platform",
            values_callable=lambda platforms: [p.value for p in platforms],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        nullable=False,
    )
    is_active = Column(Boolean, default=True, nullable=False)
    last_seen_at = Column(DateTime(timezone=True), nullable=True)
    created_at = Column(DateTime(timezone=True), nullable=True)
    updated_at = Column(DateTime(timezone=True), nullable=True)

    user = relationship("User", back_populates="devices")
