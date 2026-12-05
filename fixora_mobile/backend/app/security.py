from datetime import datetime, timedelta, timezone
import secrets
import jwt
from argon2 import PasswordHasher
from argon2.exceptions import VerificationError, InvalidHashError
from .config import secret

ph = PasswordHasher()
def now():
    # Existing Laravel timestamps are local; use Jakarta wall clock for shared records.
    return datetime.now(timezone(timedelta(hours=7))).replace(tzinfo=None)

def utcnow():
    return datetime.now(timezone.utc).replace(tzinfo=None)

def hash_password(password):
    return ph.hash(password)

def verify_password(password, hashed):
    try:
        if hashed.startswith(('$2y$','$2a$','$2b$')):
            import bcrypt
            raw = password.encode('utf-8')
            if len(raw) > 72:
                return False
            return bcrypt.checkpw(raw, hashed.replace('$2y$', '$2b$', 1).encode())
        if hashed.startswith('$argon2'):
            return ph.verify(hashed, password)
    except (ValueError, VerificationError, InvalidHashError):
        return False
    return False

def new_token(user_id):
    issued = datetime.now(timezone.utc)
    expires = issued + timedelta(hours=8)
    jti = secrets.token_hex(32)
    token = jwt.encode({'sub':str(user_id),'jti':jti,'iat':issued,'exp':expires,
        'iss':'fixora-mobile','aud':'fixora-api'},secret(),algorithm='HS256')
    return token,jti,expires.replace(tzinfo=None)

def decode_token(token):
    return jwt.decode(token,secret(),algorithms=['HS256'],issuer='fixora-mobile',audience='fixora-api',
        options={'require':['sub','jti','iat','exp','iss','aud']})
