from alembic import context
from app.database import engine
if context.is_offline_mode():
    raise RuntimeError('Offline migration tidak didukung; perlu memeriksa skema existing.')
with engine().connect() as conn:
    context.configure(connection=conn, version_table='fixora_mobile_alembic_version')
    with context.begin_transaction():context.run_migrations()
