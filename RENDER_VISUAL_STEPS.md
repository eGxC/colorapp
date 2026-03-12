# 🎬 Visual Step-by-Step: Deploy to Render.com

## Step 1️⃣: Generate Secrets (Terminal)

```bash
cd colorme-api
python generate_secrets.py
```

**Output:**
```
============================================================
🔐 ColorMe API - Secure Keys Generator
============================================================

1️⃣  JWT SECRET KEY (cho Render env var):
------------------------------------------------------------
erqCFe-VZcLRi9q-udksAvJM5g6sfHI58ffmZTnjsgA

2️⃣  DATABASE PASSWORD (cho Supabase):
------------------------------------------------------------
EcF9QyLhnM7yHHbMcmuvsw
```

✅ **Copy both values to a text file**

---

## Step 2️⃣: Create Supabase Project (Web Browser)

### Go to: https://supabase.com

<img src="https://supabase.com/images/supabase-og.png" width="200" alt="Supabase">

### Click "New Project"

```
┌─────────────────────────────────────┐
│  Project Name:    colorcraft        │
│  Region:          Singapore         │
│  Database Pass:   EcF9QyLhnM7...    │  ← Copy from Step 1
│                                     │
│  [Create new project]               │
└─────────────────────────────────────┘
```

### ⏳ Wait 2-3 minutes for setup...

---

## Step 3️⃣: Get Supabase Connection String

### Navigate to Settings → Database

```
┌─────────────────────────────────────────┐
│  🏠 Home                                 │
│  📊 SQL Editor                           │
│  ⚙️  Settings  ← Click here              │
└─────────────────────────────────────────┘
```

### Select "Database" in left menu

```
┌─────────────────────────────────────────┐
│  Left Menu:                             │
│  📍 Project Settings                    │
│  🗄️  Database      ← Click here         │
│  🔑 API Keys                            │
│  🔗 Integrations                        │
└─────────────────────────────────────────┘
```

### Scroll to "Connection string"

```
┌─────────────────────────────────────────┐
│  Connection string:                     │
│  ┌─────────────────────────────────────┐
│  │  postgresql+asyncpg://postgres:     │
│  │  EcF9QyLhnM7yHHbMcmuvsw@db.abc...   │
│  │  .supabase.co:5432/postgres         │
│  └─────────────────────────────────────┘
│  📋 Copy                                │
└─────────────────────────────────────────┘
```

✅ **Copy this entire string**

---

## Step 4️⃣: Deploy on Render (Web Browser)

### Go to: https://render.com/dashboard

### Click "New +" → "Web Service"

```
┌──────────────────────────────────────────┐
│  [New +▼]                                │
│    ├─ Web Service                        │
│    ├─ Background Worker                  │
│    ├─ Cron Job                           │
│    └─ PostgreSQL                         │
└──────────────────────────────────────────┘
```

### Click "Connect a repository"

```
┌──────────────────────────────────────────┐
│  [Connect a repository]                  │
│                                          │
│  Select GitHub account → colorapp repo   │
│  Select branch: main                     │
└──────────────────────────────────────────┘
```

### Fill in Service Details

```
┌─────────────────────────────────────────┐
│  Name:              colorme-api          │
│  Environment:       Python 3.11          │
│  Region:            Singapore            │
│  Instance Type:     Standard ($7/mo)     │
│                                         │
│  Build Command:                         │
│  pip install --upgrade pip &&           │
│  pip install -r requirements.txt &&     │
│  python -m alembic upgrade head        │
│                                         │
│  Start Command:                         │
│  uvicorn app.main:app --host 0.0.0.0   │
│  --port $PORT                           │
└─────────────────────────────────────────┘
```

### Click "Advanced"

Scroll down to find **"Environment Variables"**

### Add Environment Variables

```
┌─────────────────────────────────────────────┐
│  Environment Variables:                     │
│                                             │
│  Key: COLORME_DATABASE_URL                  │
│  Value: postgresql+asyncpg://...            │ ← From Step 3
│  [Add]                                      │
│                                             │
│  Key: COLORME_AI_MODE                       │
│  Value: cv_only                             │
│  [Add]                                      │
│                                             │
│  Key: COLORME_DEBUG                         │
│  Value: false                               │
│  [Add]                                      │
│                                             │
│  Key: COLORME_JWT_SECRET_KEY                │
│  Value: erqCFe-VZcLRi9q-...                 │ ← From Step 1
│  [Add]                                      │
│                                             │
│  Key: PYTHON_VERSION                        │
│  Value: 3.11.7                              │
│  [Add]                                      │
└─────────────────────────────────────────────┘
```

### Click "Create Web Service"

```
┌──────────────────────────────────────────┐
│  [Create Web Service]                    │
│                                          │
│  Status: Building...                     │
│  (This takes 5-10 minutes)               │
└──────────────────────────────────────────┘
```

✅ **Deployment started!**

---

## Step 5️⃣: Wait for Build Complete

### View Logs

```
┌─────────────────────────────────────────┐
│  colorme-api Dashboard                  │
│                                         │
│  Tabs:  Info | Env | Logs ← Click here  │
│                                         │
│  Logs:                                  │
│  ├─ Building...                         │
│  ├─ Installing dependencies...          │
│  ├─ Running migrations...               │
│  ├─ Starting server...                  │
│  └─ ✅ Application startup complete.    │
└─────────────────────────────────────────┘
```

### Get Your API URL

```
┌─────────────────────────────────────────┐
│  colorme-api                            │
│                                         │
│  URL: https://colorme-api-abc123.      │
│       onrender.com                      │
│                                         │
│  Status: ✅ Operational                 │
└─────────────────────────────────────────┘
```

✅ **Copy your API URL**

---

## Step 6️⃣: Test the API (Terminal)

```bash
# Replace abc123 with your actual subdomain
API_URL="https://colorme-api-abc123.onrender.com"

# Test health
curl $API_URL/api/v1/health

# Expected response:
# {"status":"healthy","version":"1.0.0","device":"cpu","models_loaded":false}
```

✅ **If you see the response, it's working!**

---

## Step 7️⃣: Update Flutter App

### Open file: `colorme/lib/core/constants/app_constants.dart`

### Find this line:

```dart
static const String defaultApiUrl = 'http://localhost:8000';
```

### Change to:

```dart
static const String defaultApiUrl = 'https://colorme-api-abc123.onrender.com';
```

(Replace `abc123` with your actual subdomain from Step 6)

### Save and rebuild:

```bash
cd colorme
flutter pub get
flutter run
```

✅ **Flutter app now connects to production API!**

---

## Step 8️⃣: Final Test (Mobile)

### On your Flutter app:

1. **Register** new account
   ```
   Email: test@render.com
   Password: TestPassword123
   Name: Test User
   ```

2. **Login** with the account

3. **Check Credits**
   - Should show 3 credits

4. **Generate Image**
   - Upload image
   - Credits should deduct to 2

✅ **Everything working? Success! 🎉**

---

## 🎯 Summary Diagram

```
┌─────────────┐
│  Step 1     │ Generate JWT secret
│  Terminal   │ python generate_secrets.py
└──────┬──────┘
       │
       ▼
┌─────────────────┐
│  Step 2-3       │ Create Supabase
│  supabase.com   │ Get connection string
└──────┬──────────┘
       │
       ▼
┌─────────────────┐
│  Step 4-5       │ Deploy Render
│  render.com     │ Set env variables
└──────┬──────────┘
       │
       ▼
┌─────────────────┐
│  Step 6         │ Test API
│  Terminal       │ curl health endpoint
└──────┬──────────┘
       │
       ▼
┌─────────────────┐
│  Step 7         │ Update Flutter
│  Code Editor    │ Change API URL
└──────┬──────────┘
       │
       ▼
┌─────────────────┐
│  Step 8         │ Test on Mobile
│  Mobile Device  │ Register & test
└─────────────────┘
```

---

## ✅ When You're Done

- [ ] Secrets generated
- [ ] Supabase project created
- [ ] Render deployment complete
- [ ] API responds to health check
- [ ] Flutter app updated
- [ ] Mobile test successful

**Congratulations! 🚀 You're live!**

---

## 🆘 If Something Goes Wrong

### ❌ Build Failed on Render

```
→ Check: Render Logs tab
→ Common: requirements.txt missing or wrong
→ Fix: git add requirements.txt && git push
→ Then: Render → Manual Deploy
```

### ❌ Can't connect from Flutter

```
→ Check: API URL in app_constants.dart
→ Should be: https://... (not http://)
→ Test: curl https://your-api.onrender.com/api/v1/health
```

### ❌ 500 Error from API

```
→ Check: Render Logs tab
→ Check: Environment variables all set?
→ Check: Database URL is correct?
```

---

**Need more help? Read: `QUICK_START_RENDER.md`** 📖
