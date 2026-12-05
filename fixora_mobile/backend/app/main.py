import hashlib
import os
import secrets
import smtplib
import ssl
import time
from collections import defaultdict, deque
from datetime import timedelta
from email.message import EmailMessage
from threading import Lock
from fastapi import FastAPI, Depends, HTTPException, Request, Form, File, UploadFile, Query
from fastapi.responses import FileResponse
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from sqlalchemy import select, insert, update, delete, and_, func
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session
import jwt
from .database import engine, tables, get_db
from .security import now, utcnow, hash_password, verify_password, new_token, decode_token
from .schemas import Login, Register, Profile, Google, Forgot, Reset
from .media import save_photo, safe_file, cleanup
from .config import secret, storage

production=os.getenv('APP_ENV')=='production'
app=FastAPI(title='Fixora Mobile API',version='1.0',docs_url=None if production else '/docs',
    redoc_url=None if production else '/redoc',openapi_url=None if production else '/openapi.json')
from fastapi import APIRouter
api=APIRouter(prefix='/api/v1')
bearer=HTTPBearer(auto_error=False)
MODEL_TYPE='App\\Models\\User'
ACTIVE={'diajukan','diverifikasi','ditugaskan','diproses'}
PRIORITIES={'rendah','sedang','tinggi','darurat'}
_attempts=defaultdict(deque)
_attempts_lock=Lock()

def rate(request, action, max_count=8):
    # Local MVP limiter (one worker); production also needs proxy-level limits.
    key=(request.client.host if request.client else 'unknown',action)
    t=time.monotonic()
    with _attempts_lock:
        if len(_attempts)>20000:
            for k in list(_attempts):
                if not _attempts[k] or _attempts[k][-1]<t-60: _attempts.pop(k,None)
        if key not in _attempts and len(_attempts)>=20000: raise HTTPException(429,'Coba lagi nanti.')
        q=_attempts[key]
        while q and q[0]<t-60:q.popleft()
        if len(q)>=max_count: raise HTTPException(429,'Terlalu banyak percobaan. Coba lagi nanti.')
        q.append(t)

def t(name):return tables()[name]
def one(db,stmt):return db.execute(stmt).mappings().first()
def many(db,stmt):return [dict(r) for r in db.execute(stmt).mappings()]
def role_for(db,u):
    roles=t('roles'); pivot=t('model_has_roles')
    names=set(db.execute(select(roles.c.name).join(pivot,pivot.c.role_id==roles.c.id).where(
        pivot.c.model_id==u['id'],pivot.c.model_type==MODEL_TYPE,roles.c.guard_name=='web')).scalars())
    role=u['role']
    # Deny inconsistent accounts rather than accidentally grant admin access.
    if role not in {'user','teknisi'} or names!={role}:
        raise HTTPException(403,'Role mobile tidak diizinkan atau belum sinkron dengan website.')
    if role=='teknisi' and not one(db,select(t('teknisis').c.id).where(t('teknisis').c.user_id==u['id'],t('teknisis').c.status=='aktif')):
        raise HTTPException(403,'Akun teknisi belum aktif.')
    return role

def public_user(u):
    return {k:u.get(k) for k in ('id','name','email','role','nim','phone','fakultas','program_studi')} | {'profile_complete':u['role']=='teknisi' or bool(u.get('nim')),'google_linked':bool(u.get('google_id'))}

def issue(db,u):
    role_for(db,u)
    token,jti,expires=new_token(u['id'])
    sess=t('fixora_mobile_sessions')
    db.execute(delete(sess).where(sess.c.expires_at<=utcnow()))
    db.execute(insert(sess).values(jti=jti,user_id=u['id'],expires_at=expires))
    db.commit()
    return {'access_token':token,'token_type':'bearer','user':public_user(u)}

def auth(creds:HTTPAuthorizationCredentials|None=Depends(bearer),db:Session=Depends(get_db)):
    if not creds:raise HTTPException(401,'Login diperlukan.')
    try: claims=decode_token(creds.credentials);uid=int(claims['sub'])
    except (jwt.PyJWTError,ValueError,KeyError):raise HTTPException(401,'Sesi tidak valid atau kedaluwarsa.')
    s=t('fixora_mobile_sessions');u=t('users')
    session=one(db,select(s).where(s.c.jti==claims['jti'],s.c.user_id==uid,s.c.expires_at>utcnow()))
    user=one(db,select(u).where(u.c.id==uid))
    if not session or not user:raise HTTPException(401,'Sesi tidak valid.')
    role_for(db,user)
    return dict(user)|{'_jti':claims['jti']}

def student(u=Depends(auth)):
    if u['role']!='user':raise HTTPException(403,'Khusus mahasiswa.')
    if not u.get('nim'):raise HTTPException(403,'Lengkapi profil mahasiswa terlebih dahulu.')
    return u

def technician(u=Depends(auth)):
    if u['role']!='teknisi':raise HTTPException(403,'Khusus teknisi.')
    return u

def user_by_email(db,email):
    u=t('users');return one(db,select(u).where(func.lower(u.c.email)==email.lower()))

def create_student(db,**fields):
    u=t('users');r=t('roles');p=t('model_has_roles')
    role=one(db,select(r).where(r.c.name=='user',r.c.guard_name=='web'))
    if not role:raise HTTPException(503,'Role user belum tersedia pada website.')
    try:
        result=db.execute(insert(u).values(**fields,role='user',created_at=now(),updated_at=now()))
        uid=result.inserted_primary_key[0]
        db.execute(insert(p).values(role_id=role['id'],model_type=MODEL_TYPE,model_id=uid))
        db.commit()
    except IntegrityError:
        db.rollback();raise HTTPException(409,'Email, NIM, atau akun Google telah digunakan.')
    return one(db,select(u).where(u.c.id==uid))

@app.get('/health')
def health():return {'status':'ok'}

@api.post('/auth/register',status_code=201)
def register(body:Register,request:Request,db:Session=Depends(get_db)):
    rate(request,'register',5)
    if len(body.name.strip())<2:raise HTTPException(422,'Nama tidak valid.')
    return issue(db,create_student(db,name=body.name.strip(),nim=body.nim,email=body.email.lower(),password=hash_password(body.password),fakultas=body.fakultas,program_studi=body.program_studi))

@api.post('/auth/login')
def login(body:Login,request:Request,db:Session=Depends(get_db)):
    rate(request,'login')
    u=user_by_email(db,body.email)
    if not u or not verify_password(body.password,u['password']):raise HTTPException(401,'Email atau password salah.')
    return issue(db,u)

@api.get('/auth/me')
def me(u=Depends(auth)):return public_user(u)

@api.post('/auth/logout')
def logout(u=Depends(auth),db:Session=Depends(get_db)):
    s=t('fixora_mobile_sessions');db.execute(delete(s).where(s.c.jti==u['_jti']));db.commit();return {'ok':True}

@api.put('/auth/profile')
def profile(body:Profile,u=Depends(auth),db:Session=Depends(get_db)):
    if u['role']!='user':raise HTTPException(403,'Khusus mahasiswa.')
    users=t('users')
    try:
        db.execute(update(users).where(users.c.id==u['id']).values(**body.model_dump(),updated_at=now()));db.commit()
    except IntegrityError:db.rollback();raise HTTPException(409,'NIM telah digunakan.')
    return public_user(one(db,select(users).where(users.c.id==u['id'])))

def google_claims(token):
    client=os.getenv('GOOGLE_CLIENT_ID','')
    if not client:raise HTTPException(503,'Google Sign-In belum dikonfigurasi.')
    from google.oauth2 import id_token
    from google.auth.transport.requests import Request as GoogleRequest
    try: info=id_token.verify_oauth2_token(token,GoogleRequest(),client)
    except Exception:raise HTTPException(401,'Token Google tidak valid atau verifikasi gagal.')
    if info.get('email_verified') is not True or not info.get('sub') or not info.get('email'):
        raise HTTPException(401,'Akun Google belum terverifikasi.')
    return info

@api.post('/auth/google')
def google_login(body:Google,request:Request,db:Session=Depends(get_db)):
    rate(request,'google')
    info=google_claims(body.id_token);users=t('users')
    u=one(db,select(users).where(users.c.google_id==info['sub']))
    if u:
        if u['role']!='user':raise HTTPException(403,'Google khusus mahasiswa.')
        return issue(db,u)
    if user_by_email(db,info['email']):raise HTTPException(409,'Email sudah terdaftar. Login password lalu hubungkan Google dari Profil.')
    return issue(db,create_student(db,name=str(info.get('name') or info['email'])[:120],email=info['email'].lower(),google_id=info['sub'],email_verified_at=now(),password=hash_password(secrets.token_urlsafe(48))))

@api.post('/auth/google/link')
def google_link(body:Google,request:Request,u=Depends(student),db:Session=Depends(get_db)):
    rate(request,'google-link');info=google_claims(body.id_token);users=t('users')
    if info['email'].lower()!=u['email'].lower() or (u.get('google_id') and u['google_id']!=info['sub']):
        raise HTTPException(409,'Gunakan akun Google dengan email yang sama.')
    try:db.execute(update(users).where(users.c.id==u['id']).values(google_id=info['sub'],email_verified_at=now(),updated_at=now()));db.commit()
    except IntegrityError:db.rollback();raise HTTPException(409,'Google sudah terhubung dengan akun lain.')
    return {'ok':True}

@api.post('/auth/forgot')
def forgot(body:Forgot,request:Request,db:Session=Depends(get_db)):
    rate(request,'forgot',3)
    host=os.getenv('SMTP_HOST','');sender=os.getenv('SMTP_FROM','')
    if not host or not sender:raise HTTPException(503,'Layanan email reset belum dikonfigurasi. Hubungi admin.')
    u=user_by_email(db,body.email)
    if u and u['role']=='user':
        try:role_for(db,u)
        except HTTPException:return {'message':'Jika akun terdaftar, kode dikirim.'}
        code=secrets.token_urlsafe(24);resets=t('fixora_mobile_resets')
        db.execute(delete(resets).where(resets.c.user_id==u['id']));db.execute(insert(resets).values(user_id=u['id'],digest=hashlib.sha256(code.encode()).hexdigest(),expires_at=utcnow()+timedelta(minutes=15)))
        msg=EmailMessage();msg['From']=sender;msg['To']=u['email'];msg['Subject']='Kode reset Fixora';msg.set_content('Kode berlaku 15 menit: '+code+'\nAbaikan jika tidak meminta reset.')
        try:
            with smtplib.SMTP(host,int(os.getenv('SMTP_PORT','587')),timeout=15) as smtp:
                smtp.starttls(context=ssl.create_default_context())
                if os.getenv('SMTP_USER'):smtp.login(os.environ['SMTP_USER'],os.getenv('SMTP_PASSWORD',''))
                smtp.send_message(msg)
            db.commit()
        except (OSError,smtplib.SMTPException):db.rollback() # preserve generic response
    return {'message':'Jika akun terdaftar, kode dikirim.'}

@api.post('/auth/reset')
def reset(body:Reset,request:Request,db:Session=Depends(get_db)):
    rate(request,'reset',5);u=user_by_email(db,body.email);r=t('fixora_mobile_resets');users=t('users');s=t('fixora_mobile_sessions')
    if not u or u['role']!='user':raise HTTPException(400,'Kode tidak valid.')
    role_for(db,u)
    match=one(db,select(r).where(r.c.user_id==u['id'],r.c.digest==hashlib.sha256(body.code.encode()).hexdigest(),r.c.expires_at>utcnow()).with_for_update())
    if not match:raise HTTPException(400,'Kode tidak valid atau kedaluwarsa.')
    db.execute(delete(r).where(r.c.user_id==u['id']));db.execute(update(users).where(users.c.id==u['id']).values(password=hash_password(body.password),updated_at=now()));db.execute(delete(s).where(s.c.user_id==u['id']));db.commit();return {'ok':True}

@api.get('/locations/buildings')
def buildings(u=Depends(student),db:Session=Depends(get_db)):
    g=t('gedungs');return many(db,select(g.c.id,g.c.nama_gedung).order_by(g.c.nama_gedung))
@api.get('/locations/rooms')
def rooms(gedung_id:int,u=Depends(student),db:Session=Depends(get_db)):
    r=t('ruangans');return many(db,select(r.c.id,r.c.nama_ruangan,r.c.kode_ruangan).where(r.c.gedung_id==gedung_id).order_by(r.c.nama_ruangan))
@api.get('/categories')
def categories(u=Depends(student),db:Session=Depends(get_db)):
    k=t('kategori_kerusakans');return many(db,select(k.c.id,k.c.nama_kategori).order_by(k.c.nama_kategori))

def report_query():
    r=t('permintaan_maintenances');room=t('ruangans');g=t('gedungs');k=t('kategori_kerusakans')
    return select(r,g.c.nama_gedung,room.c.nama_ruangan,room.c.kode_ruangan,k.c.nama_kategori).join(room,r.c.ruangan_id==room.c.id).join(g,room.c.gedung_id==g.c.id).join(k,r.c.kategori_kerusakan_id==k.c.id)

def serialize_report(row):
    out=dict(row);out['foto_url']=f"/student/reports/{row['id']}/photo" if row.get('foto_kerusakan') else None
    return out

def owned(db,uid,rid):
    r=t('permintaan_maintenances');row=one(db,report_query().where(r.c.id==rid,r.c.user_id==uid))
    if not row:raise HTTPException(404,'Laporan tidak ditemukan.')
    return row

def progress_rows(db,rid,prefix):
    p=t('progres_perbaikans');tech=t('teknisis')
    rows=many(db,select(p,tech.c.nama_teknisi).join(tech,p.c.teknisi_id==tech.c.id).where(p.c.permintaan_maintenance_id==rid).order_by(p.c.tanggal_progres,p.c.id))
    for item in rows:item['foto_url']=f"{prefix}/progress/{item['id']}/photo" if item.get('foto_progres') else None
    return rows

def assignment_info(db,rid):
    a=t('penugasan_teknisis');tech=t('teknisis')
    row=one(db,select(a.c.catatan_penugasan,tech.c.nama_teknisi).join(tech,a.c.teknisi_id==tech.c.id).where(a.c.permintaan_maintenance_id==rid).order_by(a.c.id.desc()).limit(1))
    return dict(row) if row else {}

@api.get('/student/reports')
def reports(u=Depends(student),db:Session=Depends(get_db),offset:int=Query(0,ge=0),limit:int=Query(50,ge=1,le=100),status:str|None=None,q:str|None=Query(None,max_length=100)):
    r=t('permintaan_maintenances');stmt=report_query().where(r.c.user_id==u['id'])
    if status:stmt=stmt.where(r.c.status==status)
    if q:stmt=stmt.where(r.c.kode_permintaan.contains(q,autoescape=True)|r.c.judul.contains(q,autoescape=True))
    return [serialize_report(row) for row in many(db,stmt.order_by(r.c.id.desc()).offset(offset).limit(limit))]

@api.get('/student/dashboard')
def dashboard(u=Depends(student),db:Session=Depends(get_db)):
    r=t('permintaan_maintenances');p=t('progres_perbaikans')
    latest=many(db,report_query().where(r.c.user_id==u['id']).order_by(r.c.id.desc()).limit(3))
    active=db.scalar(select(func.count()).select_from(r).where(r.c.user_id==u['id'],r.c.status.in_(ACTIVE)))
    docs=many(db,select(p.c.id,p.c.permintaan_maintenance_id,p.c.deskripsi_progres,p.c.tanggal_progres,r.c.judul).join(r,r.c.id==p.c.permintaan_maintenance_id).where(r.c.user_id==u['id'],p.c.foto_progres.is_not(None),p.c.foto_progres!='').order_by(p.c.id.desc()).limit(8))
    for item in docs:item['foto_url']=f"/student/reports/{item['permintaan_maintenance_id']}/progress/{item['id']}/photo"
    return {'reports':[serialize_report(x) for x in latest],'active':active,'documentation':docs}

@api.post('/student/reports',status_code=201)
def create_report(gedung_id:int=Form(...),ruangan_id:int=Form(...),kategori_kerusakan_id:int=Form(...),judul:str=Form(...,min_length=3,max_length=200),deskripsi:str=Form(...,min_length=5,max_length=5000),prioritas:str=Form('sedang'),phone:str=Form(...,pattern=r'^[0-9]{5,15}$'),foto:UploadFile=File(...),u=Depends(student),db:Session=Depends(get_db)):
    room=t('ruangans');k=t('kategori_kerusakans');r=t('permintaan_maintenances')
    if prioritas not in PRIORITIES or not one(db,select(room.c.id).where(room.c.id==ruangan_id,room.c.gedung_id==gedung_id)) or not one(db,select(k.c.id).where(k.c.id==kategori_kerusakan_id)) or len(judul.strip())<3 or len(deskripsi.strip())<5:
        raise HTTPException(422,'Lokasi, kategori, prioritas atau isi laporan tidak valid.')
    rel=save_photo(foto,'foto-kerusakan');ts=now()
    try:
        # Same prefix and time format as Laravel, random suffix with more entropy.
        code=f"PM-{ts:%Y%m%d%H%M%S}-{secrets.randbelow(900000)+100000}"
        result=db.execute(insert(r).values(kode_permintaan=code,user_id=u['id'],nama_pelapor=u['name'],email_pelapor=u['email'],no_telepon_pelapor=phone,ruangan_id=ruangan_id,kategori_kerusakan_id=kategori_kerusakan_id,judul=judul.strip(),deskripsi=deskripsi.strip(),prioritas=prioritas,status='diajukan',foto_kerusakan=rel,tanggal_laporan=ts,created_at=ts,updated_at=ts))
        rid=result.inserted_primary_key[0];db.commit()
    except Exception:db.rollback();cleanup(rel);raise
    return {'id':rid,'kode_permintaan':code,'status':'diajukan'}

@api.get('/student/reports/{rid}')
def report_detail(rid:int,u=Depends(student),db:Session=Depends(get_db)):
    row=serialize_report(owned(db,u['id'],rid));return row|assignment_info(db,rid)|{'progress':progress_rows(db,rid,f'/student/reports/{rid}')}
@api.get('/student/reports/{rid}/photo')
def report_photo(rid:int,u=Depends(student),db:Session=Depends(get_db)):
    return FileResponse(safe_file(owned(db,u['id'],rid)['foto_kerusakan']),headers={'Cache-Control':'private, no-store'})
@api.get('/student/reports/{rid}/progress/{pid}/photo')
def report_progress_photo(rid:int,pid:int,u=Depends(student),db:Session=Depends(get_db)):
    owned(db,u['id'],rid);return progress_photo(db,rid,pid)

def progress_photo(db,rid,pid):
    p=t('progres_perbaikans');row=one(db,select(p.c.foto_progres).where(p.c.id==pid,p.c.permintaan_maintenance_id==rid))
    if not row:raise HTTPException(404,'Foto tidak ditemukan.')
    return FileResponse(safe_file(row['foto_progres']),headers={'Cache-Control':'private, no-store'})

def task_query():
    a=t('penugasan_teknisis');tech=t('teknisis');r=t('permintaan_maintenances')
    # Latest assignment only, in case legacy DB contains more than one.
    latest=select(a.c.permintaan_maintenance_id,func.max(a.c.id).label('aid')).group_by(a.c.permintaan_maintenance_id).subquery()
    return report_query().add_columns(a.c.id.label('assignment_id'),a.c.catatan_penugasan,a.c.teknisi_id,tech.c.nama_teknisi,tech.c.user_id.label('tech_user_id')).join(a,a.c.permintaan_maintenance_id==r.c.id).join(latest,a.c.id==latest.c.aid).join(tech,a.c.teknisi_id==tech.c.id)

def task_owned(db,uid,aid):
    a=t('penugasan_teknisis');tech=t('teknisis')
    row=one(db,task_query().where(a.c.id==aid,tech.c.user_id==uid,tech.c.status=='aktif'))
    if not row:raise HTTPException(404,'Tugas tidak ditemukan.')
    return row

def serialize_task(row):
    out=dict(row);out['foto_url']=f"/technician/assignments/{row['assignment_id']}/photo" if row.get('foto_kerusakan') else None;return out

@api.get('/technician/assignments')
def tasks(u=Depends(technician),db:Session=Depends(get_db),offset:int=Query(0,ge=0),limit:int=Query(50,ge=1,le=100)):
    a=t('penugasan_teknisis');tech=t('teknisis');return [serialize_task(row) for row in many(db,task_query().where(tech.c.user_id==u['id'],tech.c.status=='aktif').order_by(a.c.id.desc()).offset(offset).limit(limit))]
@api.get('/technician/dashboard')
def tech_dashboard(u=Depends(technician),db:Session=Depends(get_db)):
    a=t('penugasan_teknisis');tech=t('teknisis');rows=many(db,task_query().where(tech.c.user_id==u['id'],tech.c.status=='aktif').order_by(a.c.id.desc()).limit(10));return {'tasks':[serialize_task(row) for row in rows]}
@api.get('/technician/assignments/{aid}')
def task_detail(aid:int,u=Depends(technician),db:Session=Depends(get_db)):
    row=serialize_task(task_owned(db,u['id'],aid));return row|{'progress':progress_rows(db,row['id'],f'/technician/assignments/{aid}')}
@api.get('/technician/assignments/{aid}/photo')
def task_photo(aid:int,u=Depends(technician),db:Session=Depends(get_db)):
    return FileResponse(safe_file(task_owned(db,u['id'],aid)['foto_kerusakan']),headers={'Cache-Control':'private, no-store'})
@api.get('/technician/assignments/{aid}/progress/{pid}/photo')
def task_progress_photo(aid:int,pid:int,u=Depends(technician),db:Session=Depends(get_db)):
    return progress_photo(db,task_owned(db,u['id'],aid)['id'],pid)

def record_progress(db,u,aid,catatan,foto,complete):
    row=task_owned(db,u['id'],aid);r=t('permintaan_maintenances');a=t('penugasan_teknisis');tech=t('teknisis');p=t('progres_perbaikans')
    # Lock report and re-check assignment/status in transaction.
    locked=one(db,select(r).where(r.c.id==row['id']).with_for_update())
    latest=one(db,select(a).where(a.c.permintaan_maintenance_id==row['id']).order_by(a.c.id.desc()).limit(1).with_for_update())
    owner=one(db,select(tech).where(tech.c.id==latest['teknisi_id'],tech.c.user_id==u['id'],tech.c.status=='aktif').with_for_update()) if latest else None
    if not owner or latest['id']!=aid:raise HTTPException(404,'Tugas tidak ditemukan.')
    allowed={'diproses'} if complete else {'ditugaskan','diproses'}
    if not locked or locked['status'] not in allowed:raise HTTPException(409,'Status tidak memungkinkan perubahan ini.')
    if len(catatan.strip())<3:raise HTTPException(422,'Catatan wajib diisi.')
    rel=save_photo(foto,'foto-progres');ts=now()
    try:
        prog='selesai' if complete else ('mulai_dikerjakan' if locked['status']=='ditugaskan' else 'sedang_dikerjakan')
        status='selesai' if complete else 'diproses'
        db.execute(insert(p).values(permintaan_maintenance_id=row['id'],teknisi_id=owner['id'],status_progres=prog,deskripsi_progres=catatan.strip(),foto_progres=rel,tanggal_progres=ts,created_at=ts,updated_at=ts))
        values={'status':status,'updated_at':ts}
        if complete:values['tanggal_selesai']=ts
        db.execute(update(r).where(r.c.id==row['id']).values(**values));db.commit()
    except Exception:db.rollback();cleanup(rel);raise
    return {'status':status}
@api.post('/technician/assignments/{aid}/progress')
def progress(aid:int,catatan:str=Form(...,min_length=3,max_length=5000),foto:UploadFile=File(...),u=Depends(technician),db:Session=Depends(get_db)):
    return record_progress(db,u,aid,catatan,foto,False)
@api.post('/technician/assignments/{aid}/complete')
def complete(aid:int,catatan:str=Form(...,min_length=3,max_length=5000),foto:UploadFile=File(...),u=Depends(technician),db:Session=Depends(get_db)):
    return record_progress(db,u,aid,catatan,foto,True)

app.include_router(api)
