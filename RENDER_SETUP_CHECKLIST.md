# ✅ Render.com Deployment Checklist

## 🔴 TRƯỚC DEPLOY: Chuẩn Bị (5 phút)

### Backend Repository
- [ ] Đã commit tất cả changes: `git add . && git commit -m "msg" && git push origin main`
- [ ] File `requirements.txt` có đầy đủ dependencies
- [ ] File `render.yaml` tồn tại
- [ ] File `Procfile` tồn tại
- [ ] File `.env.example` tồn tại

### Flutter Repository
- [ ] Đã commit tất cả changes

---

## 🟡 BƯỚC 1: Setup Supabase Database (10 phút)

### Tạo Project
- [ ] Truy cập https://supabase.com
- [ ] Click "New Project"
- [ ] Điền: Project Name = `colorcraft`, Region = Singapore, Password = **[TẠO MẬT KHẨU]**
- [ ] Click "Create new project" (chờ 2-3 phút)

### Lấy Connection String
- [ ] Vào Settings > Database
- [ ] Copy URI tab: `postgresql+asyncpg://postgres:[PASSWORD]@db.xxx.supabase.co:5432/postgres`
- [ ] **Thay [PASSWORD] bằng mật khẩu bạn đã tạo**
- [ ] Lưu chuỗi này vào file `SUPABASE_CONNECTION_STRING.txt` (an toàn)

### Kết Quả
```
postgresql+asyncpg://postgres:YOUR_ACTUAL_PASSWORD@db.xxxxxxx.supabase.co:5432/postgres
```

---

## 🟡 BƯỚC 2: Setup Render Account (5 phút)

### Đăng Ký
- [ ] Truy cập https://render.com
- [ ] Click "Get Started Free"
- [ ] Đăng nhập bằng GitHub

### Connect Repository
- [ ] Vào Render Dashboard: https://render.com/dashboard
- [ ] Click "New +" > "Web Service"
- [ ] Click "Connect a repository"
- [ ] Chọn GitHub account
- [ ] Tìm `colorapp` repo > click "Connect"
- [ ] Chọn branch `main`

---

## 🟡 BƯỚC 3: Configure Render Service (10 phút)

### Service Settings

| Field | Value |
|-------|-------|
| **Name** | `colorme-api` |
| **Environment** | Python 3.11 |
| **Region** | Singapore |
| **Instance Type** | Standard ($7/month) |

### Build Command
```bash
pip install --upgrade pip && pip install -r requirements.txt && python -m alembic upgrade head
```

### Start Command
```bash
uvicorn app.main:app --host 0.0.0.0 --port $PORT
```

### Environment Variables (Click "Advanced")

```
COLORME_DATABASE_URL = [PASTE SUPABASE STRING HERE]
COLORME_AI_MODE = cv_only
COLORME_DEBUG = false
COLORME_JWT_SECRET_KEY = [GENERATE BELOW]
PYTHON_VERSION = 3.11.7
```

### Generate JWT Secret Key

Chạy lệnh này ở terminal local:
```bash
python -c "import secrets; print(secrets.token_urlsafe(32))"
```

Copy kết quả vào `COLORME_JWT_SECRET_KEY`

---

## 🟢 BƯỚC 4: Deploy (10 phút chờ)

- [ ] Kiểm tra lại tất cả environment variables
- [ ] Click **"Create Web Service"**
- [ ] Chờ deployment hoàn tất (5-10 phút)
- [ ] **LƯỚI: Note URL của API:**
  ```
  https://colorme-api-xxx.onrender.com
  ```

---

## 🔵 BƯỚC 5: Verify Deployment (5 phút)

### Check Logs
- [ ] Vào Render Dashboard > service `colorme-api`
- [ ] Click tab "Logs"
- [ ] Verify không có ERROR

### Test Health Endpoint
```bash
curl https://colorme-api-xxx.onrender.com/api/v1/health
```

Kết quả:
```json
{"status":"healthy","version":"1.0.0","device":"cpu","models_loaded":false}
```

### Test Registration
```bash
curl -X POST https://colorme-api-xxx.onrender.com/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{"email":"test@render.com","password":"TestPassword123","display_name":"Test"}'
```

Kết quả phải có `"success":true`

---

## 📱 BƯỚC 6: Update Flutter App (5 phút)

### Update API URL

**File:** `colorme/lib/core/constants/app_constants.dart`

```dart
// Thay dòng này:
static const String defaultApiUrl = 'http://localhost:8000';

// Thành:
static const String defaultApiUrl = 'https://colorme-api-xxx.onrender.com';
```

**Thay `xxx` bằng subdomain từ Render!**

### Rebuild Flutter
```bash
cd colorme
flutter pub get
flutter run  # hoặc deploy lên App Store
```

---

## 🎯 Summary - Tất Cả Kết Quả

| Item | Nơi Lấy | Lưu Ở Đâu |
|------|---------|----------|
| **Backend URL** | Render Dashboard | `RENDER_API_URL` |
| **Database URL** | Supabase Settings | `SUPABASE_CONNECTION_STRING.txt` |
| **JWT Secret** | Terminal output | Render env vars |
| **Flutter API URL** | Backend URL | `app_constants.dart` |

---

## ⚠️ Troubleshooting

### ❌ Build Failed
```
→ Kiểm tra: requirements.txt đã được commit?
→ Lệnh: git add requirements.txt && git push
→ Render: Click "Manual Deploy"
```

### ❌ 500 Error
```
→ Kiểm tra: Environment variables tất cả set?
→ Kiểm tra: Database URL đúng?
→ Xem: Render Logs tab
```

### ❌ Can't Connect from Flutter
```
→ Kiểm tra: API URL trong app_constants.dart đúng?
→ Kiểm tra: URL không có /api/v1 (được thêm tự động)
→ Test: curl https://...onrender.com/api/v1/health
```

---

## 🎉 Done!

Khi hoàn thành:
✅ Backend API chạy trên Render
✅ Database trên Supabase
✅ Flutter app kết nối đến production API
✅ Ready to scale! 🚀

---

## 📞 Contact
Nếu có vấn đề, xem chi tiết ở: `RENDER_DEPLOYMENT_GUIDE.md`
