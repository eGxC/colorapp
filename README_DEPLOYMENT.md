# 🚀 ColorMe - Deployment Guide

## Tính Năng Hiện Có

### ✅ Backend (FastAPI)
- **Auth:** Login, Register, JWT Tokens, Refresh
- **Credits:** 3 free credits/user, charge on generation
- **Image Generation:** 8 styles (lineart, cartoon, etc.)
- **Gallery:** Save, organize, manage assets
- **Billing:** Credit packs, daily bonus system

### ✅ Mobile (Flutter)
- **iOS/Android Support**
- **Auth Screens:** Login, Register with validation
- **API Integration:** Auto token refresh, error handling
- **Secure Storage:** JWT tokens stored securely
- **Navigation:** GoRouter with clean architecture

### ✅ Database
- **Local Dev:** SQLite (quick start)
- **Production:** PostgreSQL on Supabase

---

## 📋 Deployment Guides

### For Render.com Production Deploy (30 min)
👉 **Read:** [`QUICK_START_RENDER.md`](QUICK_START_RENDER.md)
- Generate secrets
- Setup Supabase
- Deploy to Render
- Update Flutter

### For Detailed Deployment Info
👉 **Read:** [`RENDER_DEPLOYMENT_GUIDE.md`](RENDER_DEPLOYMENT_GUIDE.md)
- Troubleshooting
- Cost optimization
- Monitoring

### For Step-by-Step Checklist
👉 **Read:** [`RENDER_SETUP_CHECKLIST.md`](RENDER_SETUP_CHECKLIST.md)
- Checkbox every step
- Don't miss anything

---

## 🏃 5-Minute Summary

```bash
# 1. Generate secrets
cd colorme-api
python generate_secrets.py

# 2. Setup Supabase
→ https://supabase.com → New Project

# 3. Deploy to Render
→ https://render.com → New Web Service

# 4. Update Flutter
→ colorme/lib/core/constants/app_constants.dart

# 5. Test
curl https://colorme-api-xxx.onrender.com/api/v1/health
```

---

## 📊 Architecture

```
┌─────────────────────┐
│  Flutter App (iOS)  │ ← Download from App Store
│  or (Android)       │
└──────────┬──────────┘
           │ API calls
           │ (HTTPS)
           ▼
┌─────────────────────────────────────┐
│  Render.com - Backend API           │ ← $7/month
│  • FastAPI (Python 3.11)            │
│  • Auto scaling                     │
│  • Always running                   │
└──────────┬──────────────────────────┘
           │ SQL queries
           │
           ▼
┌─────────────────────────────────────┐
│  Supabase - PostgreSQL Database     │ ← Free tier
│  • 500MB storage                    │
│  • Hosted on AWS                    │
│  • Auto backups                     │
└─────────────────────────────────────┘
```

---

## ✨ Features Ready

### 🎨 Image Generation
- Convert image to lineart
- Create color-by-numbers
- Text-to-image (placeholder, needs Replicate/Modal)
- 8 style options

### 💰 Credit System
- 3 free credits per user
- 1 credit per generation
- Purchase packs
- Daily bonus (1 credit)

### 👤 User Management
- Email/password authentication
- OAuth ready (Apple/Google)
- Profile customization
- Device sessions

### 📱 Mobile First
- Works on iOS & Android
- Offline support ready
- Responsive design
- Secure credential storage

---

## 🔒 Security

### ✅ Implemented
- JWT authentication with refresh tokens
- Password hashing (bcrypt)
- HTTPS enforced on production
- Secure token storage on device
- SQL injection prevention (SQLAlchemy)

### ⚠️ Production Checklist
- [ ] Change `COLORME_JWT_SECRET_KEY` to secure random
- [ ] Enable HTTPS redirect on Render
- [ ] Setup CORS for Flutter domain
- [ ] Configure database backups on Supabase
- [ ] Enable audit logging
- [ ] Setup error monitoring (Sentry)

---

## 🛠️ Development

### Start Backend (Local)
```bash
cd colorme-api
python -m venv venv
source venv/bin/activate  # or `venv\Scripts\activate` on Windows
pip install -r requirements.txt
python -m uvicorn app.main:app --reload
# http://localhost:8000/docs
```

### Start Flutter
```bash
cd colorme
flutter pub get
flutter run -d "iPhone 16e"  # or your device
```

### Database (Local SQLite)
```bash
# Auto-migrates on startup
# File: colorcraft.db
```

---

## 📈 Next Features

### Phase 2
- [ ] Text-to-image with Replicate API
- [ ] Image export (PNG, PDF)
- [ ] Coloring game mechanics
- [ ] Social sharing
- [ ] Subscription plans

### Phase 3
- [ ] Multiplayer coloring
- [ ] Cloud sync across devices
- [ ] Offline mode
- [ ] Push notifications
- [ ] Analytics dashboard

---

## 📞 Troubleshooting

### Backend Issues
```
❌ ModuleNotFoundError: pip install -r requirements.txt
❌ Database error: Check .env or DATABASE_URL
❌ 500 error: Check Render logs
```

### Flutter Issues
```
❌ Can't connect: Check API URL in app_constants.dart
❌ Auth failed: Verify JWT_SECRET_KEY matches
❌ Build error: flutter clean && flutter pub get
```

### Render Issues
```
❌ Build failed: Check requirements.txt in repo
❌ 502 error: Service crashed - check logs
❌ Database error: Verify Supabase connection string
```

---

## 📚 Useful Commands

```bash
# Generate new JWT secret
python -c "import secrets; print(secrets.token_urlsafe(32))"

# Test API locally
curl http://localhost:8000/api/v1/health
curl -X POST http://localhost:8000/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{"email":"user@test.com","password":"Pass123","display_name":"User"}'

# Clean Flutter
flutter clean
flutter pub get

# View Flutter logs
flutter logs

# Check Render logs
curl https://colorme-api-xxx.onrender.com/logs
```

---

## 🎯 Current Status

| Component | Status | Link |
|-----------|--------|------|
| Backend | ✅ Running | localhost:8000 |
| Flutter | ✅ Compiled | iPhone 16e simulator |
| Database (Dev) | ✅ SQLite | colorcraft.db |
| Database (Prod) | 🔲 Pending | Supabase |
| Render Deploy | 🔲 Pending | render.com |
| App Store | 🔲 Not started | - |

---

## 🚀 Quick Deploy Links

1. **Supabase:** https://supabase.com/dashboard
2. **Render:** https://render.com/dashboard
3. **GitHub:** https://github.com/yourusername/colorapp

---

## 📖 Documentation

- [QUICK_START_RENDER.md](QUICK_START_RENDER.md) - 30 min guide ⭐
- [RENDER_DEPLOYMENT_GUIDE.md](RENDER_DEPLOYMENT_GUIDE.md) - Detailed
- [RENDER_SETUP_CHECKLIST.md](RENDER_SETUP_CHECKLIST.md) - Checklist
- [backend/RENDER_DEPLOY.md](colorme-api/RENDER_DEPLOY.md) - Backend specific

---

## 💡 Tips

1. **Keep `generate_secrets.py` output safe** - Don't commit
2. **Use `cv_only` mode first** - No GPU needed
3. **Test `localhost` first** - Then deploy to production
4. **Monitor Render logs** - Errors show there
5. **Backup database** - Use Supabase snapshots

---

**Ready to deploy? Start with [`QUICK_START_RENDER.md`](QUICK_START_RENDER.md)** 🚀

Last Updated: January 16, 2026
