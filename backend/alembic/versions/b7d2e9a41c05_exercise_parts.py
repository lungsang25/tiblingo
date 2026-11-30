"""exercise parts: each play of a lesson circle can have its own exercises

Revision ID: b7d2e9a41c05
Revises: a3c1f0d2b7e4
Create Date: 2026-11-26 00:45:00

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = "b7d2e9a41c05"
down_revision: Union[str, Sequence[str], None] = "a3c1f0d2b7e4"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # existing exercises are all part 1, which every unwritten part replays
    op.add_column("exercises", sa.Column("part", sa.Integer(), server_default="1", nullable=False))


def downgrade() -> None:
    op.drop_column("exercises", "part")
