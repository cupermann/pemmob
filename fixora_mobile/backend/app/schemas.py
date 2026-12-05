from pydantic import BaseModel, EmailStr, Field
class Login(BaseModel):
    email: EmailStr
    password: str = Field(min_length=1,max_length=256)
class Register(BaseModel):
    name: str = Field(min_length=2,max_length=120)
    nim: str = Field(pattern=r'^[0-9]{5,30}$')
    email: EmailStr
    password: str = Field(min_length=8,max_length=128)
    fakultas: str = Field(default='',max_length=100)
    program_studi: str = Field(default='',max_length=100)
class Profile(BaseModel):
    nim: str = Field(pattern=r'^[0-9]{5,30}$')
    fakultas: str = Field(default='',max_length=100)
    program_studi: str = Field(default='',max_length=100)
    phone: str = Field(default='',pattern=r'^([0-9]{5,15})?$')
class Google(BaseModel):
    id_token: str = Field(min_length=10,max_length=10000)
class Forgot(BaseModel):
    email: EmailStr
class Reset(BaseModel):
    email: EmailStr
    code: str = Field(min_length=20,max_length=128)
    password: str = Field(min_length=8,max_length=128)
