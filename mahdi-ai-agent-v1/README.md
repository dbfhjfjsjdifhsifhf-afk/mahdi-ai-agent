# Mahdi AI Agent — Full-stack foundation

این مخزن، پایه‌ی چندسکویی Mahdi AI Agent است: وب با Next.js، اپ موبایل با Flutter و API با FastAPI.

## وضعیت این نسخه
این نسخه یک **پایه اجرایی واقعی (MVP foundation)** است، نه محصول نهایی آماده انتشار عمومی. امکانات پیاده‌سازی‌شده:
- ثبت‌نام و ورود با JWT و هش امن رمز عبور
- جداسازی رکوردها بر اساس کاربر
- گفتگوها و تاریخچه پیام‌ها
- اتصال اختیاری به API سازگار با OpenAI از طریق متغیرهای محیطی
- آپلود فایل با محدودیت حجم و ذخیره محلی در حالت توسعه
- ثبت مأموریت‌ها و وضعیت اولیه آن‌ها
- وب‌اپ Next.js با داشبورد و چت فارسی، حالت روشن/تیره و طراحی واکنش‌گرا
- اپ Flutter با صفحه ورود و چت پایه

مواردی که هنوز باید پیش از انتشار عمومی تکمیل شوند:
- صف کار واقعی و workerهای مقیاس‌پذیر (Redis/Celery یا مشابه)
- اجرای کد در sandbox جداگانه (Docker/Kubernetes با محدودیت CPU/RAM/شبکه)
- ذخیره‌سازی ابری S3-compatible و اسکن فایل‌ها
- ایمیل/تأیید شماره، بازیابی حساب، MFA و مدیریت نشست‌ها
- تست امنیتی، تست بار و مانیتورینگ
- اپ موبایل: تکمیل مدیریت فایل، اعلان‌ها، deep links و تست انتشار

**هرگز** فایل `.env`، کلید API یا رمز واقعی را در GitHub قرار ندهید. مخزن Public است.

## نیازمندی‌ها
- Python 3.11+
- Node.js 20+
- Flutter stable (برای اپ موبایل)

## 1) اجرای بک‌اند (PowerShell)
از پوشه اصلی مخزن:
```powershell
cd backend
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
```
فایل `.env` را باز کنید و `JWT_SECRET` را با یک مقدار تصادفی طولانی جایگزین کنید. برای فعال‌کردن مدل هوش مصنوعی، `AI_API_KEY` و در صورت نیاز `AI_BASE_URL` و `AI_MODEL` را تنظیم کنید.
```powershell
uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```
مستندات API: http://127.0.0.1:8000/docs

بدون کلید AI، ثبت‌نام، ورود و مدیریت گفتگو کار می‌کند، اما پاسخ هوشمند واقعی در دسترس نیست.

## 2) اجرای وب
در پنجره PowerShell جداگانه:
```powershell
cd web
npm install
Copy-Item .env.local.example .env.local
npm run dev
```
وب: http://localhost:3000
در `.env.local` مقدار `NEXT_PUBLIC_API_URL=http://127.0.0.1:8000` باشد.

## 3) اجرای موبایل
```powershell
cd mobile
flutter pub get
flutter run
```
برای شبیه‌ساز Android، آدرس API را در `lib/config.dart` به `http://10.0.2.2:8000` تغییر دهید. برای گوشی واقعی، IP محلی کامپیوتر را بگذارید و هر دو دستگاه روی یک شبکه باشند. برای انتشار واقعی باید HTTPS استفاده شود.

## 4) انتشار روی GitHub
از پوشه اصلی:
```powershell
git init
git add .
git commit -m "Build Mahdi AI Agent foundation"
git branch -M main
git remote add origin https://github.com/dbfhjfjsjdifhsifhf-afk/mahdi-ai-agent.git
git push -u origin main
```
اگر remote از قبل وجود دارد:
```powershell
git remote set-url origin https://github.com/dbfhjfjsjdifhsifhf-afk/mahdi-ai-agent.git
```

## معماری
- `backend/app`: API، مدل داده، احراز هویت، سرویس هوش مصنوعی
- `web`: وب‌اپ Next.js
- `mobile`: اپ Flutter
- `infra`: نمونه تنظیمات استقرار و راهنمای امنیت

## نکات ظرفیت و هزینه
هدف محصول تا ۲۰۰ حساب کاربری است، اما تعداد کاربران هم‌زمان هنوز معلوم نیست. ظرفیت نهایی را نمی‌توان فقط از روی تعداد حساب تخمین زد؛ باید تست بار با الگوی استفاده واقعی انجام شود. هزینه مدل‌های هوش مصنوعی، سرور و فضای فایل جدا از کد است و رایگان/نامحدود بودن قابل تضمین نیست.
