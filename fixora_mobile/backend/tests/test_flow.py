"""Isolated integration tests. Never use actual MariaDB or real credentials."""
import io
from datetime import datetime
import pytest
from PIL import Image
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, MetaData, Table, Column, Integer, String, DateTime, Text, insert, select, update
from sqlalchemy.pool import StaticPool
from sqlalchemy.orm import Session
from app import main as m
from app.security import hash_password

@pytest.fixture
def fx(tmp_path,monkeypatch):
    monkeypatch.setenv('JWT_SECRET','test-only-secret-not-production-1234567890')
    monkeypatch.setenv('UPLOAD_DIR',str(tmp_path))
    e=create_engine('sqlite://',connect_args={'check_same_thread':False},poolclass=StaticPool)
    md=MetaData()
    def tbl(name,fields,pk='id'):
        return Table(name,md,*[Column(n,typ,primary_key=n==pk,unique=n in {'email','nim','google_id','kode_permintaan'} and name in {'users','permintaan_maintenances'}) for n,typ in fields])
    def ints(*ns):return [(n,Integer) for n in ns]
    def strings(*ns):return [(n,String(255)) for n in ns]
    def dates(*ns):return [(n,DateTime) for n in ns]
    users=tbl('users',ints('id')+strings('name','email','password','phone','role','nim','google_id','fakultas','program_studi')+dates('created_at','updated_at','email_verified_at'))
    roles=tbl('roles',ints('id')+strings('name','guard_name'))
    pivot=tbl('model_has_roles',ints('id','role_id','model_id')+strings('model_type'))
    g=tbl('gedungs',ints('id')+strings('nama_gedung'))
    room=tbl('ruangans',ints('id','gedung_id')+strings('nama_ruangan','kode_ruangan'))
    cat=tbl('kategori_kerusakans',ints('id')+strings('nama_kategori'))
    tech=tbl('teknisis',ints('id','user_id')+strings('nama_teknisi','status'))
    report=tbl('permintaan_maintenances',ints('id','user_id','ruangan_id','kategori_kerusakan_id')+strings('kode_permintaan','nama_pelapor','email_pelapor','no_telepon_pelapor','judul','deskripsi','foto_kerusakan','prioritas','status','catatan_admin')+dates('tanggal_laporan','tanggal_selesai','created_at','updated_at'))
    assign=tbl('penugasan_teknisis',ints('id','permintaan_maintenance_id','teknisi_id','admin_id')+strings('catatan_penugasan'))
    prog=tbl('progres_perbaikans',ints('id','permintaan_maintenance_id','teknisi_id')+strings('status_progres','deskripsi_progres','foto_progres')+dates('tanggal_progres','created_at','updated_at'))
    tbl('fixora_mobile_sessions',strings('jti')+ints('user_id')+dates('expires_at'),pk='jti')
    tbl('fixora_mobile_resets',ints('user_id')+strings('digest')+dates('expires_at'),pk='user_id')
    md.create_all(e)
    with e.begin() as conn:
        conn.execute(insert(roles),[dict(id=i,name=r,guard_name='web') for i,r in enumerate(['user','teknisi','admin'],1)])
        for i,r in [(10,'teknisi'),(11,'admin'),(12,'teknisi')]:
            conn.execute(insert(users).values(id=i,name=r,email=f'{r}{i}@example.com',password=hash_password('password123'),role=r))
            conn.execute(insert(pivot).values(role_id=3 if r=='admin' else 2,model_id=i,model_type=m.MODEL_TYPE))
        conn.execute(insert(tech),[dict(id=10,user_id=10,nama_teknisi='Teknisi A',status='aktif'),dict(id=12,user_id=12,nama_teknisi='Teknisi B',status='aktif')])
        conn.execute(insert(g),[dict(id=1,nama_gedung='Gedung A'),dict(id=2,nama_gedung='Gedung B')]);conn.execute(insert(room).values(id=1,gedung_id=1,nama_ruangan='Kelas A',kode_ruangan='A-101'));conn.execute(insert(cat).values(id=1,nama_kategori='AC'))
    monkeypatch.setattr(m,'tables',lambda:md.tables)
    def get_db():
        with Session(e) as db:yield db
    m.app.dependency_overrides[m.get_db]=get_db;m._attempts.clear()
    with TestClient(m.app) as client:yield client,e,md.tables,tmp_path
    m.app.dependency_overrides.clear();e.dispose()

def reg(client,n=1):
    response=client.post('/api/v1/auth/register',json=dict(name=f'Mahasiswa {n}',nim=f'202408000{n}',email=f'mhs{n}@example.com',password='password123'))
    assert response.status_code==201,response.text
    return {'Authorization':'Bearer '+response.json()['access_token']},response.json()['user']['id']
def login(client,email):
    response=client.post('/api/v1/auth/login',json=dict(email=email,password='password123'))
    assert response.status_code==200,response.text
    return {'Authorization':'Bearer '+response.json()['access_token']}
def photo():
    out=io.BytesIO();Image.new('RGB',(20,20),'blue').save(out,'JPEG');return {'foto':('test.jpg',out.getvalue(),'image/jpeg')}
def report(client,h,building=1):
    return client.post('/api/v1/student/reports',headers=h,data=dict(gedung_id=building,ruangan_id=1,kategori_kerusakan_id=1,judul='AC rusak',deskripsi='AC tidak dingin',prioritas='sedang',phone='0812345678'),files=photo())

def test_auth_registration_admin_denied_and_logout(fx):
    client,e,t,_=fx;h,uid=reg(client);assert client.get('/api/v1/auth/me',headers=h).json()['name']=='Mahasiswa 1'
    assert client.post('/api/v1/auth/login',json={'email':'admin11@example.com','password':'password123'}).status_code==403
    assert client.post('/api/v1/auth/logout',headers=h).status_code==200
    assert client.get('/api/v1/auth/me',headers=h).status_code==401

def test_report_owner_location_and_photo(fx):
    client,e,t,root=fx;h,uid=reg(client);other,_=reg(client,2)
    assert report(client,h,2).status_code==422
    result=report(client,h);assert result.status_code==201,result.text;rid=result.json()['id']
    with e.connect() as conn:
        row=conn.execute(select(t['permintaan_maintenances'])).mappings().one();assert row['user_id']==uid and row['status']=='diajukan';assert (root/row['foto_kerusakan']).is_file()
    assert client.get(f'/api/v1/student/reports/{rid}',headers=other).status_code==404
    assert client.get(f'/api/v1/student/reports/{rid}/photo',headers=other).status_code==404
    assert client.get(f'/api/v1/student/reports/{rid}/photo',headers=h).status_code==200
    assert client.get('/api/v1/student/dashboard',headers=h).json()['documentation']==[]

def test_technician_workflow_and_shared_database(fx):
    client,e,t,root=fx;h,uid=reg(client);result=report(client,h);assert result.status_code==201,result.text;rid=result.json()['id']
    # Emulate admin's existing Eloquent writes, NOT actual Filament test.
    with e.begin() as conn:
        conn.execute(update(t['permintaan_maintenances']).where(t['permintaan_maintenances'].c.id==rid).values(status='ditugaskan'))
        conn.execute(insert(t['penugasan_teknisis']).values(id=1,permintaan_maintenance_id=rid,teknisi_id=10,admin_id=11,catatan_penugasan='Periksa AC'))
    tech=login(client,'teknisi10@example.com');other=login(client,'teknisi12@example.com')
    assert len(client.get('/api/v1/technician/assignments',headers=tech).json())==1
    assert client.get('/api/v1/technician/assignments/1',headers=other).status_code==404
    path='/api/v1/technician/assignments/1'
    assert client.post(path+'/complete',headers=tech,data={'catatan':'Selesai'},files=photo()).status_code==409
    assert client.post(path+'/progress',headers=tech,data={'catatan':'Mulai perbaikan'},files=photo()).json()['status']=='diproses'
    assert client.post(path+'/complete',headers=tech,data={'catatan':'AC kembali normal'},files=photo()).json()['status']=='selesai'
    assert client.post(path+'/progress',headers=tech,data={'catatan':'Percobaan ulang'},files=photo()).status_code==409
    with e.begin() as conn:
        conn.execute(update(t['permintaan_maintenances']).where(t['permintaan_maintenances'].c.id==rid).values(catatan_admin='Diperiksa admin'))
    detail=client.get(f'/api/v1/student/reports/{rid}',headers=h).json();assert detail['status']=='selesai' and detail['catatan_admin']=='Diperiksa admin' and len(detail['progress'])==2
    docs=client.get('/api/v1/student/dashboard',headers=h).json()['documentation'];assert len(docs)==2
    assert client.get('/api/v1'+docs[0]['foto_url'],headers=h).status_code==200
