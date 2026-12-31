from datetime import timedelta
from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException, Request, Response, status
from firebase_admin import auth as fb_auth, exceptions as fb_exceptions
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.deps import CurrentUser, ensure_user
from app.core.config import settings
from app.core.database import get_db, utcnow
from app.core.enum import User_Role
from app.core.security import (
    create_access_token,
    hash_refresh_token,
    new_refresh_token,
)
from app.models import Refresh_Token, User
from app.schemas import (
    FirebaseLoginRequest,
    LogoutRequest,
    RefreshRequest,
    RefreshSessionRead,
    SessionCookieResponse,
    TokenPair,
    UserRead,
)

router = APIRouter(prefix="/auth", tags=["auth"])

DbSession = Annotated[AsyncSession, Depends(get_db)]

SESSION_COOKIE_NAME = "session"


def _verify_firebase_id_token(id_token: str) -> dict[str, Any]:
    try:
        return fb_auth.verify_id_token(
            id_token,
            check_revoked=True,
            clock_skew_seconds=settings.token_clock_skew_seconds,
        )
    except fb_auth.ExpiredIdTokenError:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "ID token expired")
    except fb_auth.RevokedIdTokenError:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "ID token revoked")
    except fb_auth.InvalidIdTokenError:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Invalid ID token")
    except fb_auth.UserDisabledError:
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Account disabled")
    except fb_auth.UserNotFoundError:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Token revoked")
    except ValueError:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Invalid ID token")


def _client_meta(request: Request) -> tuple[str | None, str | None]:
    user_agent = request.headers.get("user-agent")
    if user_agent:
        user_agent = user_agent[:500]
    ip_address = request.client.host if request.client else None
    return user_agent, ip_address


def _issue_refresh_token(
    db: AsyncSession, user_id: int, request: Request
) -> tuple[Refresh_Token, str]:
    """Create a tracked session and return ``(row, raw_refresh_token)``."""
    raw_token, token_hash = new_refresh_token()
    user_agent, ip_address = _client_meta(request)
    now = utcnow()
    row = Refresh_Token(
        user_id=user_id,
        token_hash=token_hash,
        user_agent=user_agent,
        ip_address=ip_address,
        created_at=now,
        last_used_at=now,
        expires_at=now + timedelta(days=settings.refresh_token_days),
    )
    db.add(row)
    return row, raw_token


def _token_pair(user: User, raw_refresh_token: str) -> TokenPair:
    return TokenPair(
        access_token=create_access_token(user.user_id),
        expires_in=settings.access_token_minutes * 60,
        refresh_token=raw_refresh_token,
        refresh_expires_in=settings.refresh_token_days * 24 * 60 * 60,
        user=UserRead.model_validate(user),
    )


@router.post("/firebase", response_model=TokenPair, summary="Login With Firebase")
async def login_with_firebase(
    payload: FirebaseLoginRequest,
    request: Request,
    db: DbSession,
) -> TokenPair:
    """Verify a Firebase ID token and issue an API access + refresh token pair."""
    claims = _verify_firebase_id_token(payload.id_token)
    user = await ensure_user(claims, db)
    _, raw_refresh_token = _issue_refresh_token(db, user.user_id, request)
    await db.commit()
    return _token_pair(user, raw_refresh_token)


@router.post("/session", response_model=SessionCookieResponse, summary="Create Session")
async def create_session(
    payload: FirebaseLoginRequest,
    request: Request,
    response: Response,
    db: DbSession,
) -> SessionCookieResponse:
    """Exchange a Firebase ID token for a 7-day HttpOnly ``session`` cookie."""
    expires_in = settings.session_cookie_days * 24 * 60 * 60
    claims = _verify_firebase_id_token(payload.id_token)
    user = await ensure_user(claims, db)
    try:
        session_cookie = fb_auth.create_session_cookie(
            payload.id_token, expires_in=timedelta(seconds=expires_in)
        )
    except (ValueError, fb_exceptions.FirebaseError):
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Invalid ID token")

    response.set_cookie(
        key=SESSION_COOKIE_NAME,
        value=session_cookie,
        max_age=expires_in,
        httponly=True,
        secure=settings.cookie_secure,
        samesite="lax",
        path="/",
    )
    return SessionCookieResponse(
        user=UserRead.model_validate(user), expires_in=expires_in
    )


async def _refresh_tokens(
    payload: RefreshRequest, request: Request, db: AsyncSession
) -> TokenPair:
    now = utcnow()
    token_hash = hash_refresh_token(payload.refresh_token)
    row = await db.scalar(
        select(Refresh_Token).where(Refresh_Token.token_hash == token_hash)
    )
    if (
        row is None
        or row.revoked_at is not None
        or row.expires_at <= now
    ):
        raise HTTPException(
            status.HTTP_401_UNAUTHORIZED, "Invalid or expired refresh token"
        )

    user = await db.get(User, row.user_id)
    if user is None:
        raise HTTPException(
            status.HTTP_401_UNAUTHORIZED, "Invalid or expired refresh token"
        )
    if not user.is_active:
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Account disabled")

    # Rotate the refresh token; the session keeps its refresh_token_id.
    raw_token, token_hash = new_refresh_token()
    row.token_hash = token_hash
    row.last_used_at = now
    row.expires_at = now + timedelta(days=settings.refresh_token_days)
    user_agent, ip_address = _client_meta(request)
    if user_agent:
        row.user_agent = user_agent
    if ip_address:
        row.ip_address = ip_address
    await db.commit()
    return _token_pair(user, raw_token)


@router.post("/refresh", response_model=TokenPair, summary="Refresh Tokens")
async def refresh_tokens(
    payload: RefreshRequest, request: Request, db: DbSession
) -> TokenPair:
    """Rotate a refresh token and return a fresh access + refresh token pair."""
    return await _refresh_tokens(payload, request, db)


@router.post("/refreshTokens", response_model=TokenPair, summary="Refresh Tokens (alias)")
async def refresh_tokens_alias(
    payload: RefreshRequest, request: Request, db: DbSession
) -> TokenPair:
    """Camel-case alias of ``POST /auth/refresh``."""
    return await _refresh_tokens(payload, request, db)


@router.get("/sessions", response_model=list[RefreshSessionRead], summary="List Sessions")
async def list_sessions(
    current_user: CurrentUser, db: DbSession
) -> list[RefreshSessionRead]:
    now = utcnow()
    result = await db.execute(
        select(Refresh_Token)
        .where(
            Refresh_Token.user_id == current_user.user_id,
            Refresh_Token.revoked_at.is_(None),
            Refresh_Token.expires_at > now,
        )
        .order_by(Refresh_Token.created_at.desc(), Refresh_Token.refresh_token_id.desc())
    )
    return [
        RefreshSessionRead.model_validate(row) for row in result.scalars().all()
    ]


@router.delete(
    "/sessions/{refresh_token_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Revoke Session",
)
async def revoke_session(
    refresh_token_id: int, current_user: CurrentUser, db: DbSession
) -> Response:
    row = await db.get(Refresh_Token, refresh_token_id)
    if row is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Session not found.")
    if (
        row.user_id != current_user.user_id
        and current_user.role != User_Role.ADMIN
    ):
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Session not found.")
    if row.revoked_at is None:
        row.revoked_at = utcnow()
        await db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT, summary="Logout")
async def logout(
    request: Request,
    db: DbSession,
    payload: LogoutRequest | None = None,
) -> Response:
    """Revoke the supplied refresh token (if any) and clear the session cookie."""
    if payload is not None and payload.refresh_token:
        row = await db.scalar(
            select(Refresh_Token).where(
                Refresh_Token.token_hash == hash_refresh_token(payload.refresh_token)
            )
        )
        if row is not None and row.revoked_at is None:
            row.revoked_at = utcnow()
            await db.commit()

    response = Response(status_code=status.HTTP_204_NO_CONTENT)
    response.delete_cookie(
        SESSION_COOKIE_NAME,
        path="/",
        httponly=True,
        secure=settings.cookie_secure,
        samesite="lax",
    )
    return response


@router.get("/me", response_model=UserRead, summary="Me")
async def me(current_user: CurrentUser) -> Any:
    return current_user
