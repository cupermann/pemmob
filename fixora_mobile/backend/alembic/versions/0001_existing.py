"""Baseline Laravel existing: no CREATE/DROP domain tables."""
from alembic import op
from sqlalchemy import inspect
from app.database import REQUIRED
revision='fx001'
down_revision=None
branch_labels=None
depends_on=None

def upgrade():
    i=inspect(op.get_bind())
    for table, required in REQUIRED.items():
        if not i.has_table(table):raise RuntimeError(f'Tabel existing tidak ada: {table}')
        missing=required-{c['name'] for c in i.get_columns(table)}
        if missing:raise RuntimeError(f'{table}: kolom kurang {missing}')

def downgrade():raise RuntimeError('Baseline existing tidak boleh dihapus.')
