from typing import Any

from fastapi import Request
from fastapi.encoders import jsonable_encoder
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import Admin_Audit_Log


def record_audit(
    db: AsyncSession,
    actor: Any,
    action: str,
    entity_type: str,
    entity_id: Any,
    summary: str,
    changes: Any = None,
    request: Request | None = None,
) -> None:
    """Queue an admin audit-log row on the current session.

    The row is committed together with the change being audited (or by the
    request's ``get_db`` teardown if the route already committed).
    """
    ip_address = None
    if request is not None and request.client is not None:
        ip_address = request.client.host

    db.add(
        Admin_Audit_Log(
            actor_user_id=getattr(actor, "user_id", None),
            actor_email=getattr(actor, "email", None),
            action=action,
            entity_type=entity_type,
            entity_id=None if entity_id is None else str(entity_id),
            summary=summary[:500],
            changes=jsonable_encoder(changes) if changes is not None else None,
            ip_address=ip_address,
        )
    )
