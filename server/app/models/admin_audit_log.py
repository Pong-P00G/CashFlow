from sqlalchemy import JSON, BigInteger, Column, DateTime, ForeignKey, String
from sqlalchemy.sql import func

from app.core.base import Base


class Admin_Audit_Log(Base):
    """Record of an action performed by an admin through the API."""

    __tablename__ = "admin_audit_logs"

    log_id = Column(BigInteger, primary_key=True, index=True)
    # Kept when the acting admin is deleted; actor_email is a snapshot.
    actor_user_id = Column(
        BigInteger,
        ForeignKey("users.user_id", ondelete="SET NULL"),
        nullable=True,
        index=True,
    )
    actor_email = Column(String(255), nullable=True)
    # e.g. user.create, user.update, user.delete, currency.create
    action = Column(String(64), nullable=False, index=True)
    entity_type = Column(String(64), nullable=False, index=True)
    entity_id = Column(String(64), nullable=True, index=True)
    summary = Column(String(500), nullable=False)
    changes = Column(JSON, nullable=True)
    ip_address = Column(String(64), nullable=True)
    created_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
        index=True,
    )
