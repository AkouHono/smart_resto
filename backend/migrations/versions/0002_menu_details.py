"""Menu management: category description/position, product image/position

Revision ID: 0002
Revises: 0001
Create Date: 2026-12-03
"""
from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op

revision: str = "0002"
down_revision: Union[str, None] = "0001"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    with op.batch_alter_table("categories") as batch:
        batch.add_column(sa.Column("description", sa.Text(), nullable=True))
        batch.add_column(
            sa.Column("position", sa.Integer(), nullable=False, server_default="0")
        )
    with op.batch_alter_table("products") as batch:
        batch.add_column(sa.Column("image_url", sa.String(500), nullable=True))
        batch.add_column(
            sa.Column("position", sa.Integer(), nullable=False, server_default="0")
        )


def downgrade() -> None:
    with op.batch_alter_table("products") as batch:
        batch.drop_column("position")
        batch.drop_column("image_url")
    with op.batch_alter_table("categories") as batch:
        batch.drop_column("position")
        batch.drop_column("description")
