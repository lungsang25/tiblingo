"""rename lesson parts to sessions

Revision ID: c4e8a1f6d293
Revises: b7d2e9a41c05
Create Date: 2026-12-05 00:00:00

"""
from typing import Sequence, Union

from alembic import op

revision: str = "c4e8a1f6d293"
down_revision: Union[str, Sequence[str], None] = "b7d2e9a41c05"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.alter_column("lessons", "parts", new_column_name="sessions")
    op.alter_column("exercises", "part", new_column_name="session")


def downgrade() -> None:
    op.alter_column("exercises", "session", new_column_name="part")
    op.alter_column("lessons", "sessions", new_column_name="parts")
