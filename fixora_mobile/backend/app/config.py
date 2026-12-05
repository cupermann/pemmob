import os
from pathlib import Path
from dotenv import load_dotenv
from sqlalchemy.engine import URL

load_dotenv(Path(__file__).resolve().parents[1] / '.env')

def db_url():
    return URL.create('mysql+pymysql', username=os.getenv('DB_USER','fixora_mobile'),
        password=os.getenv('DB_PASSWORD',''), host=os.getenv('DB_HOST','127.0.0.1'),
        port=int(os.getenv('DB_PORT','13306')), database=os.getenv('DB_NAME','maintenance'),
        query={'charset':'utf8mb4'})

def secret():
    s = os.getenv('JWT_SECRET','')
    if len(s) < 32:
        raise RuntimeError('JWT_SECRET minimal 32 karakter. Jalankan Configure dahulu.')
    return s

def storage():
    raw = os.getenv('UPLOAD_DIR','').strip()
    if not raw:
        raise RuntimeError('UPLOAD_DIR belum dikonfigurasi.')
    p = Path(raw).resolve()
    if not p.is_dir():
        raise RuntimeError('UPLOAD_DIR tidak ditemukan. Gunakan storage/app/public milik Laravel.')
    return p
