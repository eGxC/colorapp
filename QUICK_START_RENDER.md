# 🚀 Render.com Deploy - Quick Start (30 phút)

## ⚠️ Important: Stub Features

Before deploying to real users, note that these features are stubs:
- **Billing verification** (Apple/Google IAP) - Returns mock responses
- **Image export** (PNG/PDF) - Returns placeholder URLs
- **Text-to-image** - Not implemented yet (requires background worker)
- **S3 storage** - Uses base64 data URIs (temporary)

**Full implementation required before production payments.**

See `README_DEPLOYMENT.md` for complete feature status.

---

## 📌 Overview

```
Flutter App (iOS/Android)
         ↓ (API calls)
    Render.com (Backend API)
         ↓ (SQL queries)
    Supabase (PostgreSQL Database)
```

---

## ⏱️ Timeline

- **5 min** - Generate JWT secret
- **10 min** - Setup Supabase
- **10 min** - Setup Render
- **5 min** - Test & verify

**Total: ~30 phút** ⏱️

---

## 🔑 Step 1: Generate Secret Keys (2 min)

```bash
cd colorme-api
python generate_secrets.py
```

**Output:**
```
JWT SECRET KEY: erqCFe-VZcLRi9q-udksAvJM5g6sfHI58ffmZTnjsgA
DATABASE PASSWORD: EcF9QyLhnM7yHHbMcmuvsw
```

**Lưu 2 key này!** ⭐

---

## 🗄️ Step 2: Setup Supabase (10 min)

### 2.1 Go to https://supabase.com

### 2.2 Click "New Project"

```
Project Name: colorcraft
Region: Singapore (Asia Pacific)
Database Password: [PASTE: EcF9QyLhnM7yHHbMcmuvsw]
```

### 2.3 Click "Create new project"

**⏳ Chờ 2-3 phút...**

### 2.4 After Created - Get Connection String

1. Go to **Settings** (icon ⚙️)
2. Click **Database** in left menu
3. Scroll to **Connection string**
4. Select **URI** tab
5. Copy the string:

```
postgresql+asyncpg://postgres:[YOUR_PASSWORD]@db.xxx.supabase.co:5432/postgres
```

**Replace `[YOUR_PASSWORD]` with:** `EcF9QyLhnM7yHHbMcmuvsw`

**Final result:** (copy this!)
```
postgresql+asyncpg://postgres:EcF9QyLhnM7yHHbMcmuvsw@db.xxx.supabase.co:5432/postgres
```

---

## 🚀 Step 3: Deploy on Render.com (10 min)

### 3.1 Go to https://render.com/dashboard

### 3.2 Click "New +" → "Web Service"

### 3.3 Click "Connect a repository"

- Select **GitHub**
- Find **colorapp** repo
- Click **Connect**
- Select branch **main**

### 3.4 Fill in Service Details

```
Name: colorme-api
Environment: Python 3.11
Region: Singapore
Plan: Standard ($7/month)
```

### 3.5 Build & Start Commands

**Build Command:**
```bash
pip install --upgrade pip && pip install -r requirements.txt && python -m alembic upgrade head
```

**Start Command:**
```bash
uvicorn app.main:app --host 0.0.0.0 --port $PORT
```

### 3.6 Add Environment Variables

Click **Advanced** → scroll to **Environment Variables**

Add these:

| Key | Value |
|-----|-------|
| `COLORME_DATABASE_URL` | `postgresql+asyncpg://postgres:EcF9QyLhnM7yHHbMcmuvsw@db.xxx.supabase.co:5432/postgres` |
| `COLORME_AI_MODE` | `cv_only` |
| `COLORME_DEBUG` | `false` |
| `COLORME_JWT_SECRET_KEY` | `erqCFe-VZcLRi9q-udksAvJM5g6sfHI58ffmZTnjsgA` |
| `PYTHON_VERSION` | `3.11.7` |

### 3.7 Click "Create Web Service"

**⏳ Chờ 5-10 phút...** (xem Logs tab)

---

## ✅ Step 4: Verify Deployment

### 4.1 Check Service is Running

Vào Render Dashboard → click `colorme-api`

**Logs should show:**
```
INFO:     Application startup complete.
```

### 4.2 Get Your API URL

Ở top của page, bạn sẽ thấy:
```
https://colorme-api-xxx.onrender.com
```

**Copy URL này!** ⭐⭐⭐

### 4.3 Test Health Endpoint

```bash
curl https://colorme-api-xxx.onrender.com/api/v1/health
```

**Expected:**
```json
{"status":"healthy","version":"1.0.0","device":"cpu","models_loaded":false}
```

### 4.4 Test Registration

```bash
curl -X POST https://colorme-api-xxx.onrender.com/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{"email":"test@render.com","password":"TestPassword123","display_name":"Test"}'
```

**Expected:** `"success":true`

---

## 📱 Step 5: Update Flutter App (5 min)

### 5.1 Update API URL

File: **`colorme/lib/core/constants/app_constants.dart`**

```dart
// OLD:
static const String defaultApiUrl = 'http://localhost:8000';

// NEW (replace xxx with your subdomain):
static const String defaultApiUrl = 'https://colorme-api-xxx.onrender.com';
```

### 5.2 Rebuild & Test

```bash
cd colorme
flutter pub get
flutter run  # or deploy to App Store
```

---

## 🎯 Final Checklist

- [ ] Supabase project created ✅
- [ ] Database connection string copied ✅
- [ ] Render service deployed ✅
- [ ] Environment variables set ✅
- [ ] Health endpoint responds ✅
- [ ] Registration test passed ✅
- [ ] Flutter app updated with new URL ✅

---

## 🆘 If Something Goes Wrong

### ❌ Build Failed
```bash
→ Check: colorme-api/requirements.txt exists?
→ Fix: git add requirements.txt && git push origin main
→ Re-deploy: Render Dashboard → Manual Deploy
```

### ❌ 500 Error
```bash
→ Check: Render Dashboard → Logs tab
→ Check: Environment variables all set?
→ Check: Database URL is correct?
```

### ❌ Can't connect from Flutter
```bash
→ Check: API URL in app_constants.dart correct?
→ Test: curl https://colorme-api-xxx.onrender.com/api/v1/health
→ Note: URL must be HTTPS (not HTTP)
```

---

## 📊 Cost Estimate

| Service | Free Tier | Recommended | Cost |
|---------|-----------|-------------|------|
| Render | Limited | Standard | $7/month |
| Supabase | 500MB | Free | Free |
| **Total** | | | **$7/month** |

---

## 🎉 You're Done!

Backend is now live! 🚀

**Next steps:**
1. Deploy Flutter to App Store
2. Update billing to production
3. Monitor logs on Render
4. Setup custom domain (optional)

---

## 📚 Useful Links

- [Render Docs](https://render.com/docs)
- [Supabase Docs](https://supabase.com/docs)
- [FastAPI Docs](https://fastapi.tiangolo.com)
- [Flutter Docs](https://flutter.dev/docs)

**Happy deploying! 🎊**
