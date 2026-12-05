"""Additive mobile migration; no changes to existing admin relations."""
from alembic import op
import sqlalchemy as sa
revision='fx002'
down_revision='fx001'
branch_labels=None
depends_on=None

def upgrade():
    # MySQL DDL is not atomic; inspect each step for safe resumption.
    def cols():return {c['name'] for c in sa.inspect(op.get_bind()).get_columns('users')}
    for name,size in [('nim',30),('google_id',255),('fakultas',100),('program_studi',100)]:
        if name not in cols():op.add_column('users',sa.Column(name,sa.String(size),nullable=True))
    for name in ['nim','google_id']:
        indexes=sa.inspect(op.get_bind()).get_indexes('users')
        if not any(x.get('unique') and x.get('column_names')==[name] for x in indexes):op.create_index('ux_fixora_mobile_'+name,'users',[name],unique=True)
    if not sa.inspect(op.get_bind()).has_table('fixora_mobile_sessions'):
        op.create_table('fixora_mobile_sessions',sa.Column('jti',sa.String(64),primary_key=True),sa.Column('user_id',sa.BigInteger(),nullable=False,index=True),sa.Column('expires_at',sa.DateTime(),nullable=False,index=True))
    if not sa.inspect(op.get_bind()).has_table('fixora_mobile_resets'):
        op.create_table('fixora_mobile_resets',sa.Column('user_id',sa.BigInteger(),primary_key=True),sa.Column('digest',sa.String(64),nullable=False),sa.Column('expires_at',sa.DateTime(),nullable=False))

def downgrade():raise RuntimeError('Downgrade destruktif diblokir. Gunakan backup yang diverifikasi.')
