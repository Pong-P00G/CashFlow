from sqlalchemy import BigInteger, Boolean, Column, DateTime, Enum, String
from sqlalchemy.orm import relationship

from app.core.base import Base
from app.core.enum import User_Role, User_Status

# Pre-provisioned accounts get a placeholder UID until they are activated and linked to a Firebase account.
# When the email is adopted, the row swaps in the real uid.
PENDING_FIREBASE_UID_PREFIX = "pending_firebase_uid_"


class User(Base):
    __tablename__ = "users"

    user_id = Column(BigInteger, primary_key=True, index=True)
    firebase_uid = Column(String, unique=True, index=True)
    username = Column(String, unique=True, index=True)
    email = Column(String, unique=True, index=True)
    role = Column(
        Enum(
            User_Role,
            name="user_role",
            values_callable=lambda roles: [r.value for r in roles],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        default=User_Role.USER,
        server_default=User_Role.USER.value,
        nullable=False,
    )
    status = Column(
        Enum(
            User_Status,
            name="user_status",
            values_callable=lambda statuses: [s.value for s in statuses],
            native_enum=False,
            create_constraint=True,
            validate_strings=True,
        ),
        default=User_Status.ACTIVE,
        server_default=User_Status.ACTIVE.value,
        nullable=False,
    )
    phone_number = Column(String, unique=True, index=True, nullable=True)

    is_active = Column(Boolean, default=True, nullable=False)
    is_verified = Column(Boolean, default=False, nullable=False)
    last_login = Column(DateTime(timezone=True), nullable=True)
    created_at = Column(DateTime(timezone=True), nullable=True)
    updated_at = Column(DateTime(timezone=True), nullable=True)

    avatar = relationship("User_Avatar", uselist=False, back_populates="user")
    settings = relationship("User_Settings", uselist=False, back_populates="user")
    devices = relationship("Device", back_populates="user")
    accounts = relationship("Account", back_populates="user")
    categories = relationship("Category", back_populates="user")
    budgets = relationship("Budget", back_populates="user")
    tags = relationship("Tag", back_populates="user")
    transections = relationship("Transection", back_populates="user")
    recurring_transactions = relationship("Recurring_Transaction", back_populates="user")
    savings_goals = relationship("Savings_Goal", back_populates="user")
    goal_contributions = relationship("Goal_Contribution", back_populates="user")
    merchants = relationship("Merchant", back_populates="user")
    bills = relationship("Bill", back_populates="user")
    refresh_tokens = relationship(
        "Refresh_Token", back_populates="user", cascade="all, delete-orphan"
    )
