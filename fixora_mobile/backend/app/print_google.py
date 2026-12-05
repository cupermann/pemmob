"""Public OAuth client ID only; never print DB/JWT/SMTP secrets."""
import sys
from dotenv import dotenv_values
print(dotenv_values(sys.argv[1]).get('GOOGLE_CLIENT_ID') or '')
