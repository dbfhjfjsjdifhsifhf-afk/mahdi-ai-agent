from pathlib import Path
import uuid
from fastapi import FastAPI, Depends, HTTPException, UploadFile, File
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy.orm import Session
from sqlalchemy import select
from .config import settings
from .database import Base, engine, get_db
from .models import User, Conversation, Message, AgentTask
from .schemas import RegisterIn, LoginIn, TokenOut, UserOut, ConversationIn, ChatIn, TaskIn
from .security import hash_password, verify_password, create_token, current_user
from .ai import generate_reply

Base.metadata.create_all(bind=engine)
app = FastAPI(title=settings.app_name, version="0.1.0", description="Mahdi AI Agent API")
app.add_middleware(CORSMiddleware, allow_origins=settings.origins, allow_credentials=True,
                   allow_methods=["GET","POST","DELETE"], allow_headers=["Authorization","Content-Type"])

@app.get("/health")
def health():
    return {"status":"ok", "service":"mahdi-ai-agent-api", "ai_configured":bool(settings.ai_api_key)}

@app.post("/api/auth/register", response_model=TokenOut)
def register(data: RegisterIn, db: Session = Depends(get_db)):
    if len(data.password) < 10:
        raise HTTPException(422, "رمز عبور باید حداقل ۱۰ نویسه باشد")
    if db.scalar(select(User).where(User.email == data.email)):
        raise HTTPException(409, "این ایمیل قبلاً ثبت شده است")
    user = User(email=data.email, password_hash=hash_password(data.password), display_name=data.display_name)
    db.add(user); db.commit(); db.refresh(user)
    return {"access_token":create_token(user.id), "user":user}

@app.post("/api/auth/login", response_model=TokenOut)
def login(data: LoginIn, db: Session = Depends(get_db)):
    user = db.scalar(select(User).where(User.email == data.email.strip().lower()))
    if not user or not verify_password(data.password, user.password_hash):
        raise HTTPException(401, "ایمیل یا رمز عبور اشتباه است")
    if not user.is_active:
        raise HTTPException(403, "حساب غیرفعال است")
    return {"access_token":create_token(user.id), "user":user}

@app.get("/api/auth/me", response_model=UserOut)
def me(user: User = Depends(current_user)):
    return user

@app.get("/api/conversations")
def list_conversations(db: Session = Depends(get_db), user: User = Depends(current_user)):
    rows = db.scalars(select(Conversation).where(Conversation.user_id==user.id).order_by(Conversation.id.desc())).all()
    return [{"id":x.id,"title":x.title,"created_at":x.created_at} for x in rows]

@app.post("/api/conversations")
def create_conversation(data: ConversationIn, db: Session=Depends(get_db), user: User=Depends(current_user)):
    c = Conversation(user_id=user.id, title=data.title.strip() or "گفت‌وگوی جدید")
    db.add(c); db.commit(); db.refresh(c)
    return {"id":c.id,"title":c.title}

@app.get("/api/conversations/{conversation_id}/messages")
def get_messages(conversation_id: int, db: Session=Depends(get_db), user: User=Depends(current_user)):
    c = db.scalar(select(Conversation).where(Conversation.id==conversation_id, Conversation.user_id==user.id))
    if not c: raise HTTPException(404,"گفتگو پیدا نشد")
    return [{"id":m.id,"role":m.role,"content":m.content,"created_at":m.created_at} for m in c.messages]

@app.post("/api/conversations/{conversation_id}/messages")
async def send_message(conversation_id: int, data: ChatIn, db: Session=Depends(get_db), user: User=Depends(current_user)):
    c = db.scalar(select(Conversation).where(Conversation.id==conversation_id, Conversation.user_id==user.id))
    if not c: raise HTTPException(404,"گفتگو پیدا نشد")
    user_message = Message(conversation_id=c.id, role="user", content=data.content)
    db.add(user_message); db.commit(); db.refresh(user_message)
    history = [{"role":m.role,"content":m.content} for m in c.messages]
    reply = await generate_reply(history)
    db.add(Message(conversation_id=c.id, role="assistant", content=reply))
    if c.title == "گفت‌وگوی جدید":
        c.title = data.content[:55]
    db.commit()
    return {"user_message":{"id":user_message.id,"content":data.content},"assistant_message":{"role":"assistant","content":reply}}

@app.post("/api/files")
async def upload_file(file: UploadFile=File(...), user: User=Depends(current_user)):
    max_bytes = settings.max_upload_mb * 1024 * 1024
    upload_dir = Path(settings.upload_dir) / str(user.id)
    upload_dir.mkdir(parents=True, exist_ok=True)
    suffix = Path(file.filename or "").suffix[:16]
    target = upload_dir / f"{uuid.uuid4().hex}{suffix}"
    size = 0
    try:
        with target.open("wb") as out:
            while chunk := await file.read(1024 * 1024):
                size += len(chunk)
                if size > max_bytes:
                    out.close(); target.unlink(missing_ok=True)
                    raise HTTPException(413, f"حداکثر حجم هر فایل {settings.max_upload_mb} مگابایت است")
                out.write(chunk)
    finally:
        await file.close()
    return {"filename":file.filename,"size":size,"status":"stored_local","message":"فایل در فضای محلی مختص این حساب ذخیره شد؛ برای تولید باید Object Storage و اسکن بدافزار اضافه شود."}

@app.post("/api/tasks")
def create_task(data: TaskIn, db: Session=Depends(get_db), user: User=Depends(current_user)):
    task = AgentTask(user_id=user.id, title=data.title, instruction=data.instruction, status="queued")
    db.add(task); db.commit(); db.refresh(task)
    return {"id":task.id,"title":task.title,"status":task.status,
            "note":"این نسخه مأموریت را ثبت می‌کند؛ worker اجرای چندمرحله‌ای هنوز باید اضافه شود."}

@app.get("/api/tasks")
def list_tasks(db: Session=Depends(get_db), user: User=Depends(current_user)):
    rows=db.scalars(select(AgentTask).where(AgentTask.user_id==user.id).order_by(AgentTask.id.desc())).all()
    return [{"id":t.id,"title":t.title,"status":t.status,"created_at":t.created_at} for t in rows]
