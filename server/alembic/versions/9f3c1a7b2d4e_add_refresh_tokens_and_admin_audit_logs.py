"""add refresh tokens and admin audit logs

Revision ID: 9f3c1a7b2d4e
Revises: ea36ee56a9f7
Create Date: 2026-12-31 10:00:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = '9f3c1a7b2d4e'
down_revision: Union[str, Sequence[str], None] = 'ea36ee56a9f7'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Upgrade schema."""
    op.create_table(
        'refresh_tokens',
        sa.Column('refresh_token_id', sa.BigInteger(), nullable=False),
        sa.Column('user_id', sa.BigInteger(), nullable=False),
        sa.Column('token_hash', sa.String(length=64), nullable=False),
        sa.Column('user_agent', sa.String(length=500), nullable=True),
        sa.Column('ip_address', sa.String(length=64), nullable=True),
        sa.Column(
            'created_at',
            sa.DateTime(timezone=True),
            server_default=sa.text('CURRENT_TIMESTAMP'),
            nullable=False,
        ),
        sa.Column('last_used_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('expires_at', sa.DateTime(timezone=True), nullable=False),
        sa.Column('revoked_at', sa.DateTime(timezone=True), nullable=True),
        sa.ForeignKeyConstraint(
            ['user_id'], ['users.user_id'], ondelete='CASCADE'
        ),
        sa.PrimaryKeyConstraint('refresh_token_id'),
    )
    op.create_index(
        op.f('ix_refresh_tokens_refresh_token_id'),
        'refresh_tokens',
        ['refresh_token_id'],
        unique=False,
    )
    op.create_index(
        op.f('ix_refresh_tokens_user_id'),
        'refresh_tokens',
        ['user_id'],
        unique=False,
    )
    op.create_index(
        op.f('ix_refresh_tokens_token_hash'),
        'refresh_tokens',
        ['token_hash'],
        unique=True,
    )

    op.create_table(
        'admin_audit_logs',
        sa.Column('log_id', sa.BigInteger(), nullable=False),
        sa.Column('actor_user_id', sa.BigInteger(), nullable=True),
        sa.Column('actor_email', sa.String(length=255), nullable=True),
        sa.Column('action', sa.String(length=64), nullable=False),
        sa.Column('entity_type', sa.String(length=64), nullable=False),
        sa.Column('entity_id', sa.String(length=64), nullable=True),
        sa.Column('summary', sa.String(length=500), nullable=False),
        sa.Column('changes', sa.JSON(), nullable=True),
        sa.Column('ip_address', sa.String(length=64), nullable=True),
        sa.Column(
            'created_at',
            sa.DateTime(timezone=True),
            server_default=sa.text('CURRENT_TIMESTAMP'),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(
            ['actor_user_id'], ['users.user_id'], ondelete='SET NULL'
        ),
        sa.PrimaryKeyConstraint('log_id'),
    )
    op.create_index(
        op.f('ix_admin_audit_logs_log_id'),
        'admin_audit_logs',
        ['log_id'],
        unique=False,
    )
    op.create_index(
        op.f('ix_admin_audit_logs_actor_user_id'),
        'admin_audit_logs',
        ['actor_user_id'],
        unique=False,
    )
    op.create_index(
        op.f('ix_admin_audit_logs_action'),
        'admin_audit_logs',
        ['action'],
        unique=False,
    )
    op.create_index(
        op.f('ix_admin_audit_logs_entity_type'),
        'admin_audit_logs',
        ['entity_type'],
        unique=False,
    )
    op.create_index(
        op.f('ix_admin_audit_logs_entity_id'),
        'admin_audit_logs',
        ['entity_id'],
        unique=False,
    )
    op.create_index(
        op.f('ix_admin_audit_logs_created_at'),
        'admin_audit_logs',
        ['created_at'],
        unique=False,
    )


def downgrade() -> None:
    """Downgrade schema."""
    op.drop_index(
        op.f('ix_admin_audit_logs_created_at'), table_name='admin_audit_logs'
    )
    op.drop_index(
        op.f('ix_admin_audit_logs_entity_id'), table_name='admin_audit_logs'
    )
    op.drop_index(
        op.f('ix_admin_audit_logs_entity_type'), table_name='admin_audit_logs'
    )
    op.drop_index(
        op.f('ix_admin_audit_logs_action'), table_name='admin_audit_logs'
    )
    op.drop_index(
        op.f('ix_admin_audit_logs_actor_user_id'), table_name='admin_audit_logs'
    )
    op.drop_index(
        op.f('ix_admin_audit_logs_log_id'), table_name='admin_audit_logs'
    )
    op.drop_table('admin_audit_logs')

    op.drop_index(
        op.f('ix_refresh_tokens_token_hash'), table_name='refresh_tokens'
    )
    op.drop_index(
        op.f('ix_refresh_tokens_user_id'), table_name='refresh_tokens'
    )
    op.drop_index(
        op.f('ix_refresh_tokens_refresh_token_id'), table_name='refresh_tokens'
    )
    op.drop_table('refresh_tokens')
