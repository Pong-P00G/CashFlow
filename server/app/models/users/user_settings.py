from sqlalchemy import BigInteger, Boolean, Column, DateTime, Enum, ForeignKey
from sqlalchemy.orm import relationship

from app.core.base import Base
from app.core.enum import Currency_Type, Language_Type, Theme_Type


class User_Settings(Base):
    __tablename__ = "user_settings"

    settings_id = Column(BigInteger, primary_key=True, index=True)
    user_id = Column(BigInteger, ForeignKey("users.user_id"), unique=True, index=True)

    theme = Column(
        Enum(
            Theme_Type,
            name="theme_type",
            values_callable=lambda themes: [t.value for t in themes],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        default=Theme_Type.LIGHT,
        server_default=Theme_Type.LIGHT.value,
        nullable=False,
    )

    language = Column(
        Enum(
            Language_Type,
            name="language_type",
            values_callable=lambda languages: [l.value for l in languages],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        default=Language_Type.ENGLISH,
        server_default=Language_Type.ENGLISH.value,
        nullable=False,
    )

    currency = Column(
        Enum(
            Currency_Type,
            name="currency_type",
            values_callable=lambda currencies: [c.value for c in currencies],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        default=Currency_Type.USD,
        server_default=Currency_Type.USD.value,
        nullable=False,
    )

    notifications_enabled = Column(Boolean, default=True, nullable=False)
    created_at = Column(DateTime(timezone=True), nullable=True)
    updated_at = Column(DateTime(timezone=True), nullable=True)

    user = relationship("User", back_populates="settings")
