from pydantic import BaseModel, Field, field_validator
import re

class RegisterIn(BaseModel):
    email: str
    password: str = Field(min_length=10, max_length=128)
    display_name: str = Field(default="کاربر", min_length=1, max_length=100)
    @field_validator("email")
    @classmethod
    def valid_email(cls, v):
        v = v.strip().lower()
        if not re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", v):
            raise ValueError("ایمیل معتبر نیست")
        return v

class LoginIn(BaseModel):
    email: str
    password: str

class UserOut(BaseModel):
    id: int
    email: str
    display_name: str
    model_config = {"from_attributes": True}

class TokenOut(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: UserOut

class ConversationIn(BaseModel):
    title: str = Field(default="گفت‌وگوی جدید", max_length=180)

class ChatIn(BaseModel):
    content: str = Field(min_length=1, max_length=30000)

class TaskIn(BaseModel):
    title: str = Field(min_length=1, max_length=180)
    instruction: str = Field(min_length=1, max_length=10000)
