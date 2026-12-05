"""Interactive configuration. Never prints secrets or connects to DB."""
import getpass
import json
import secrets
from pathlib import Path
from dotenv import dotenv_values

path=Path(__file__).resolve().parents[1]/'.env'
old=dotenv_values(path) if path.exists() else {}
def ask(key, label, default='', hidden=False):
    prev=old.get(key,default) or ''
    if hidden:
        val=getpass.getpass(label+(' (Enter=keep existing)' if prev else '')+': ')
    else:
        val=input(f'{label} [{prev}]: ').strip()
    return val or prev

if path.exists() and input('Update existing .env? [y/N]: ').lower()!='y':raise SystemExit('Configuration unchanged.')
values={
 'DB_HOST':ask('DB_HOST','MariaDB host','127.0.0.1'),
 'DB_PORT':ask('DB_PORT','MariaDB port','13306'),
 'DB_NAME':ask('DB_NAME','Existing database','maintenance'),
 'DB_USER':ask('DB_USER','MariaDB dedicated account','fixora_mobile'),
 'DB_PASSWORD':ask('DB_PASSWORD','MariaDB password',hidden=True),
 'UPLOAD_DIR':ask('UPLOAD_DIR','Windows-accessible Laravel src/storage/app/public folder'),
 'JWT_SECRET':old.get('JWT_SECRET') or secrets.token_urlsafe(48),
 'GOOGLE_CLIENT_ID':ask('GOOGLE_CLIENT_ID','Google Web OAuth Client ID (optional)'),
 'SMTP_HOST':ask('SMTP_HOST','SMTP host (optional)'),
 'SMTP_PORT':ask('SMTP_PORT','SMTP STARTTLS port','587'),
 'SMTP_USER':ask('SMTP_USER','SMTP username (optional)'),
 'SMTP_PASSWORD':ask('SMTP_PASSWORD','SMTP password (optional)',hidden=True),
 'SMTP_FROM':ask('SMTP_FROM','Official sender email (optional)'),
 'APP_ENV':'development',
}
if not values['UPLOAD_DIR'] or not Path(values['UPLOAD_DIR']).is_dir():raise SystemExit('Storage folder not found. .env not changed.')
if not values['DB_PORT'].isdigit() or not values['SMTP_PORT'].isdigit():raise SystemExit('Port must be numeric. .env not changed.')
# python-dotenv accepts double-quoted escaped backslashes. Avoid interpolation of literal dollars.
for k,v in values.items():
    if '${' in v or '\n' in v:raise SystemExit(f'{k} contains unsupported interpolation/newline.')
path.write_text(''.join(f'{k}={json.dumps(v,ensure_ascii=False)}\n' for k,v in values.items()),encoding='utf-8')
print('Saved backend/.env (private; do not commit). Run Check before Migrate.')
