import io
import uuid
from PIL import Image, UnidentifiedImageError, ImageOps
from fastapi import HTTPException
from .config import storage

LIMIT=5*1024*1024

def save_photo(upload, folder):
    data = upload.file.read(LIMIT+1)
    if not data or len(data)>LIMIT:
        raise HTTPException(422,'Foto wajib, maksimal 5 MB.')
    try:
        with Image.open(io.BytesIO(data)) as im:
            if im.format not in {'JPEG','PNG','WEBP'} or im.width*im.height>25_000_000:
                raise ValueError('format/dimensi')
            im = ImageOps.exif_transpose(im).convert('RGB')
            im.thumbnail((2200,2200))
            buf=io.BytesIO()
            im.save(buf,format='JPEG',quality=85)
        rel=f'{folder}/{uuid.uuid4().hex}.jpg'
        target=storage()/rel
        target.parent.mkdir(parents=True,exist_ok=True)
        with target.open('xb') as f:
            f.write(buf.getvalue())
        return rel
    except (UnidentifiedImageError, ValueError, OSError, Image.DecompressionBombError) as e:
        # Do not return filesystem paths to the client.
        raise HTTPException(422,'Foto tidak valid atau penyimpanan gagal.') from e

def safe_file(rel):
    if not rel:
        raise HTTPException(404,'Foto tidak tersedia.')
    root=storage()
    candidate=(root/rel).resolve()
    if not candidate.is_relative_to(root) or not candidate.is_file() or candidate.suffix.lower() not in {'.jpg','.jpeg','.png','.webp'}:
        raise HTTPException(404,'Foto tidak tersedia.')
    return candidate

def cleanup(rel):
    if rel:
        try: safe_file(rel).unlink()
        except (HTTPException,OSError): pass
