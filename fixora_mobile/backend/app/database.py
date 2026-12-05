from functools import lru_cache
from sqlalchemy import create_engine, MetaData, Table
from sqlalchemy.orm import Session
from .config import db_url

DOMAIN = ['users','gedungs','ruangans','kategori_kerusakans','teknisis',
          'permintaan_maintenances','penugasan_teknisis','progres_perbaikans','roles','model_has_roles']
MOBILE = ['fixora_mobile_sessions','fixora_mobile_resets']
REQUIRED = {
 'users': {'id','name','email','password','phone','role','created_at','updated_at','email_verified_at'},
 'gedungs': {'id','nama_gedung'}, 'ruangans': {'id','gedung_id','nama_ruangan','kode_ruangan'},
 'kategori_kerusakans': {'id','nama_kategori'}, 'teknisis': {'id','user_id','status','nama_teknisi'},
 'permintaan_maintenances': {'id','kode_permintaan','user_id','nama_pelapor','email_pelapor','no_telepon_pelapor','ruangan_id','kategori_kerusakan_id','judul','deskripsi','foto_kerusakan','prioritas','status','catatan_admin','tanggal_laporan','tanggal_selesai','created_at','updated_at'},
 'penugasan_teknisis': {'id','permintaan_maintenance_id','teknisi_id','admin_id','catatan_penugasan'},
 'progres_perbaikans': {'id','permintaan_maintenance_id','teknisi_id','status_progres','deskripsi_progres','foto_progres','tanggal_progres','created_at','updated_at'},
 'roles': {'id','name','guard_name'}, 'model_has_roles': {'role_id','model_id','model_type'},
}
@lru_cache
def engine():
    return create_engine(db_url(), pool_pre_ping=True, pool_recycle=1200)

@lru_cache
def tables():
    metadata = MetaData()
    # Reflect existing Laravel schema; never create_all on existing data.
    return {name: Table(name, metadata, autoload_with=engine()) for name in DOMAIN+MOBILE}

def get_db():
    with Session(engine()) as db:
        yield db
