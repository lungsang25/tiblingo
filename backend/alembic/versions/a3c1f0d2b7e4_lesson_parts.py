"""lesson parts: a node is played several times before it's done

Revision ID: a3c1f0d2b7e4
Revises: 317d6db7427f
Create Date: 2026-11-22 17:00:00

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = "a3c1f0d2b7e4"
down_revision: Union[str, Sequence[str], None] = "317d6db7427f"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column("lessons", sa.Column("parts", sa.Integer(), server_default="1", nullable=False))
    # lesson circles take 4 plays (matches NODE_PARTS in app/seed/content.py)
    op.execute("UPDATE lessons SET parts = 4 WHERE kind = 'lesson'")


def downgrade() -> None:
    op.drop_column("lessons", "parts")
