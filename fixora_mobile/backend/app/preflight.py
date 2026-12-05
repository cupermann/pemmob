from sqlalchemy import inspect, select
from .database import engine, REQUIRED
from .config import storage, secret, db_url
from pathlib import Path
import secrets

def main():
    target=db_url()
    print(f'Database target: {target.host}:{target.port}/{target.database} (user: {target.username})')
    secret();root=storage();probe=root/('.fixora-probe-'+secrets.token_hex(8))
    try:
        with probe.open('xb') as f:f.write(b'probe')
    finally:
        if probe.exists():probe.unlink()
    i=inspect(engine())
    for table,required in REQUIRED.items():
        if not i.has_table(table):raise RuntimeError('Missing existing table: '+table)
        missing=required-{x['name'] for x in i.get_columns(table)}
        if missing:raise RuntimeError(f'{table}: {missing}')
    print('Preflight: DB schema and storage accessible. No domain data changed.')
if __name__=='__main__':main()
