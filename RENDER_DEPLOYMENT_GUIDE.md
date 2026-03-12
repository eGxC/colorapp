# Hướng Dẫn Deploy ColorMe API lên Render.com

## 📋 Danh Sách Kiểm Tra Trước Deploy

### ✅ Bước 1: Chuẩn Bị Repository

```bash
# 1. Kiểm tra trạng thái Git
cd colorme-api
git status

# 2. Commit tất cả changes
git add .
git commit -m "Prepare for Render.com deployment - SQLite compatibility and requirements"
git push origin main
```

**Các file cần có trong repo:**
- ✅ `render.yaml` - Config tự động cho Render
- ✅ `Procfile` - Lệnh khởi chạy
- ✅ `requirements.txt` - Thư viện Python
- ✅ `app/main.py` - Flask/FastAPI app
- ✅ `.env.example` - Mẫu biến môi trường
- ✅ `.gitignore` - Loại trừ file nhạy cảm

---

## 🗄️ Bước 2: Setup Supabase Database

Supabase cung cấp PostgreSQL free với 500MB storage.

### 2.1 Tạo Supabase Project

1. Truy cập [supabase.com](https://supabase.com)
2. Click **"New Project"**
3. Điền thông tin:
   - **Project Name:** `colorcraft` hoặc tên khác
   - **Database Password:** Tạo mật khẩu mạnh
   - **Region:** Singapore (hoặc gần nhất)
4. Click **"Create new project"** (chờ 2-3 phút)

### 2.2 Lấy Connection String

Sau khi project được tạo:

1. Vào **Settings** (icon bánh răng) > **Database**
2. Tìm **"Connection string"**
3. Chọn **"URI"** tab
4. Copy chuỗi `postgresql+asyncpg://...`
5. **Thay `[YOUR-PASSWORD]` bằng mật khẩu database** bạn đã tạo

Kết quả sẽ như:
```
postgresql+asyncpg://postgres:YOUR_PASSWORD@db.xxxxxxx.supabase.co:5432/postgres
```

**Lưu chuỗi này an toàn - bạn sẽ dùng nó ở Render!**

---

## 🚀 Bước 3: Deploy lên Render.com

### 3.1 Đăng Ký Render Account

1. Truy cập [render.com](https://render.com)
2. Click **"Get Started Free"**
3. Đăng nhập bằng GitHub

### 3.2 Connect GitHub Repository

1. Vào Render Dashboard: [render.com/dashboard](https://render.com/dashboard)
2. Click **"New +"** > **"Web Service"**
3. Click **"Connect a repository"**
4. Chọn GitHub account của bạn
5. Tìm `colorapp` repo và click **"Connect"**
6. Chọn branch `main`

### 3.3 Cấu Hình Deploy

Render sẽ tự động detect `render.yaml`. Nếu không:

**Name:**
```
colorme-api
```

**Environment:**
```
Python 3.11
```

**Build Command:**
```bash
pip install --upgrade pip && pip install -r requirements.txt && python -m alembic upgrade head
```

**Start Command:**
```bash
uvicorn app.main:app --host 0.0.0.0 --port $PORT
```

**Instance Type:**
```
Standard ($7/month) - có đủ sức cho dev/small production
```

**Region:**
```
Singapore (nếu server gần users ở Asia)
```

### 3.4 Thêm Environment Variables

Click **"Advanced"** sau đó scroll đến **"Environment Variables"**

Thêm các biến sau:

| Key | Value | Mô Tả |
|-----|-------|-------|
| `COLORME_DATABASE_URL` | `postgresql+asyncpg://postgres:YOUR_PASSWORD@db.xxx.supabase.co:5432/postgres` | Connection string từ Supabase |
| `COLORME_AI_MODE` | `cv_only` | Chỉ dùng OpenCV, không cần GPU |
| `COLORME_DEBUG` | `false` | Tắt debug mode |
| `COLORME_JWT_SECRET_KEY` | `(xem bên dưới)` | JWT secret key |

**Tạo JWT Secret Key:**
```bash
python -c "import secrets; print(secrets.token_urlsafe(32))"
```

Chạy lệnh này ở terminal, copy output vào `COLORME_JWT_SECRET_KEY`

### 3.5 Click "Create Web Service"

Render sẽ bắt đầu build. Chờ 5-10 phút.

---

## ✅ Bước 4: Kiểm Tra Deployment

### 4.1 Xem Logs

1. Vào Render Dashboard > chọn service `colorme-api`
2. Click tab **"Logs"** để xem build progress
3. Nếu có lỗi, sẽ hiển thị ở đây

### 4.2 Test API

Sau khi deploy xong, sẽ có URL như:
```
https://colorme-api-xxx.onrender.com
```

**Test health endpoint:**
```bash
curl https://colorme-api-xxx.onrender.com/api/v1/health
```

Kết quả mong muốn:
```json
{
  "status": "healthy",
  "version": "1.0.0",
  "device": "cpu",
  "models_loaded": false
}
```

### 4.3 Test Registration

```bash
curl -X POST https://colorme-api-xxx.onrender.com/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@render.com",
    "password": "TestPassword123",
    "display_name": "Test User"
  }'
```

---

## 📱 Bước 5: Update Flutter App

Cập nhật API URL trong Flutter app:

**File:** `colorme/lib/core/constants/app_constants.dart`

```dart
// OLD
static const String defaultApiUrl = 'http://localhost:8000';

// NEW
static const String defaultApiUrl = 'https://colorme-api-xxx.onrender.com';
```

**Thay `xxx` bằng subdomain thực tế từ Render!**

Sau đó rebuild Flutter app:
```bash
flutter pub get
flutter run
```

---

## 🔧 Troubleshooting

### ❌ Build Failed: "ModuleNotFoundError: No module named 'sqlalchemy'"

**Giải pháp:** `requirements.txt` chưa được commit
```bash
cd colorme-api
git add requirements.txt
git commit -m "Add database dependencies"
git push origin main
```
Sau đó click **"Deploy"** > **"Manual Deploy"** trên Render

### ❌ 500 Error: "COLORME_DATABASE_URL not set"

**Giải pháp:** Kiểm tra environment variables trên Render:
1. Vào service settings
2. Scroll đến "Environment Variables"
3. Verify `COLORME_DATABASE_URL` đã được set

### ❌ Database Connection Timeout

**Giải pháp:**
1. Kiểm tra Supabase status: [status.supabase.com](https://status.supabase.com)
2. Verify connection string có đúng password không
3. Check Supabase firewall cho IP Render

### ❌ API Returns 404

**Giải pháp:** API routes chưa được load
```bash
# SSH vào Render shell
python -c "from app.main import app; print(app.routes)"
```

---

## 💡 Tips & Optimization

### Auto-Deploy on Push

Render sẽ tự động deploy khi bạn push to `main` branch:
```bash
git add .
git commit -m "Fix bug"
git push origin main  # Render sẽ tự deploy!
```

### Monitor Cost

- **Render:** $0 - $7/month (tùy tier)
- **Supabase:** $0 - $25/month (tùy usage)
- **Recommended:** Render Standard ($7) + Supabase Free

### Enable Logs Streaming

Vào service settings > "Logs" > Enable "Stream logs"

### Setup Uptime Monitoring

```bash
# Test health endpoint mỗi 5 phút
curl -f https://colorme-api-xxx.onrender.com/api/v1/health || notify_admin
```

---

## 📚 Useful Commands

```bash
# Xem logs trực tiếp từ terminal
curl https://colorme-api-xxx.onrender.com/logs

# Test với data
curl -X POST https://colorme-api-xxx.onrender.com/api/v1/convert \
  -F "file=@/tmp/test.png" \
  -F "style=simple"

# Check environment
curl https://colorme-api-xxx.onrender.com/api/v1/health
```

---

## 🎯 Next Steps

1. ✅ Setup Supabase
2. ✅ Deploy lên Render
3. ✅ Test API endpoints
4. ✅ Update Flutter app URL
5. ✅ Test Flutter with production API
6. 📊 Monitor logs trên Render
7. 🔐 Setup custom domain (optional)
8. 📧 Setup error notifications

---

## 🆘 Cần Giúp?

- Render Docs: https://render.com/docs
- Supabase Docs: https://supabase.com/docs
- FastAPI Docs: https://fastapi.tiangolo.com

**Chúc deploy thành công! 🚀**
