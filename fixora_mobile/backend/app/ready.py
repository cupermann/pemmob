from .database import tables
from .config import secret

def main():
    secret()
    data=tables()
    missing={'nim','google_id','fakultas','program_studi'}-set(data['users'].c.keys())
    if missing:raise RuntimeError('Mobile migration incomplete: '+str(missing))
    print('Mobile schema ready')
if __name__=='__main__':main()
