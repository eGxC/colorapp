# ColorCraft - Technical Documentation

**Open-Source AI Coloring Book Maker**

A copyright-safe alternative to Colorify that transforms photos and text prompts into printable coloring pages using AI.

---

## Quick Links

| Document | Description |
|----------|-------------|
| [Product Spec](./PRODUCT_SPEC.md) | User personas, features, monetization |
| [UX Flows](./UX_FLOWS.md) | Screen inventory, navigation, state machines |
| [Architecture](./ARCHITECTURE.md) | System design, Flutter & backend structure |
| [API Spec](./API_SPEC.md) | REST API endpoints, WebSocket |
| [Data Models](./DATA_MODELS.md) | Database schema, SQLAlchemy models |
| [AI Pipeline](./AI_PIPELINE.md) | ControlNet, generation process |
| [Security & Legal](./SECURITY_LEGAL.md) | Compliance, security measures |
| [Flutter Modules](./FLUTTER_MODULES.md) | App structure, providers, widgets |
| [Implementation Checklist](./IMPLEMENTATION_CHECKLIST.md) | Development phases, tasks |

---

## Tech Stack Summary

```
┌─────────────────────────────────────────────────────────────────┐
│                         COLORCRAFT STACK                         │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  FRONTEND                                                        │
│  ├── Flutter 3.16+ (iOS, Android, Web)                          │
│  ├── Riverpod (State Management)                                │
│  ├── GoRouter (Navigation)                                      │
│  └── Dio + Retrofit (Networking)                                │
│                                                                  │
│  BACKEND                                                         │
│  ├── FastAPI (Python 3.11)                                      │
│  ├── PostgreSQL 15 (Database)                                   │
│  ├── Redis (Cache, Queue)                                       │
│  ├── Celery (Task Queue)                                        │
│  └── MinIO/S3 (Object Storage)                                  │
│                                                                  │
│  AI/ML                                                           │
│  ├── Stable Diffusion 1.5 / SDXL                               │
│  ├── ControlNet (Lineart, Canny)                               │
│  ├── OpenCV (Preprocessing)                                     │
│  └── PyTorch + Diffusers                                        │
│                                                                  │
│  INFRASTRUCTURE                                                  │
│  ├── Docker / Kubernetes                                        │
│  ├── Nginx / Traefik (Gateway)                                  │
│  ├── CloudFront / Cloudflare (CDN)                             │
│  └── GPU Instances (g4dn/g5)                                   │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## Key Features

1. **Photo to Line Art** - Transform any photo into a coloring page
2. **Text to Coloring Page** - Generate from text descriptions
3. **12 Style Options** - Simple, Detailed, Cartoon, Manga, etc.
4. **Gallery Management** - Organize with folders, favorites
5. **Export Options** - PNG, PDF, SVG (Pro)
6. **Credit System** - Freemium model with purchases
7. **Subscription Tiers** - Basic, Pro, Business

---

## Architecture Overview

```
                     ┌─────────────────────┐
                     │     Flutter App     │
                     │  (iOS / Android)    │
                     └──────────┬──────────┘
                                │
                                │ HTTPS
                                ▼
                     ┌─────────────────────┐
                     │    API Gateway      │
                     │  (Rate Limiting)    │
                     └──────────┬──────────┘
                                │
              ┌─────────────────┼─────────────────┐
              │                 │                 │
              ▼                 ▼                 ▼
       ┌─────────────┐  ┌─────────────┐  ┌─────────────┐
       │  FastAPI    │  │  WebSocket  │  │   Redis     │
       │  (REST)     │  │  (Progress) │  │  (Queue)    │
       └──────┬──────┘  └─────────────┘  └──────┬──────┘
              │                                  │
              ▼                                  ▼
       ┌─────────────┐                   ┌─────────────┐
       │ PostgreSQL  │                   │ GPU Workers │
       │ (Database)  │                   │ (AI/ML)     │
       └─────────────┘                   └──────┬──────┘
                                                │
                                                ▼
                                         ┌─────────────┐
                                         │  S3/MinIO   │
                                         │  (Storage)  │
                                         └─────────────┘
```

---

## Development Timeline

| Phase | Duration | Focus |
|-------|----------|-------|
| 1. Foundation | 2 weeks | Project setup, auth, database |
| 2. Core Generation | 2 weeks | AI pipeline, job queue, basic UI |
| 3. Gallery & Storage | 2 weeks | S3 integration, gallery features |
| 4. Billing | 2 weeks | IAP, subscriptions, credits |
| 5. Polish | 2 weeks | Text generation, export, settings |
| 6. Launch | 2 weeks | Testing, optimization, app store |

**Total: 12 weeks to MVP**

---

## Getting Started

### Prerequisites

- Flutter 3.16+
- Python 3.11+
- Docker & Docker Compose
- NVIDIA GPU (for AI worker, optional locally)

### Quick Start

```bash
# Clone repository
git clone https://github.com/your-org/colorcraft.git
cd colorcraft

# Start backend services
cd backend
docker-compose up -d

# Run Flutter app
cd ../mobile
flutter pub get
flutter run
```

### Environment Setup

1. Copy `.env.example` to `.env.development`
2. Configure database URL
3. Set up S3/MinIO credentials
4. Configure Apple/Google IAP keys

---

## API Quick Reference

### Authentication
```
POST /v1/auth/login        - Login with email/password
POST /v1/auth/register     - Create new account
POST /v1/auth/refresh      - Refresh access token
```

### Generation
```
POST /v1/generation/from-image   - Create job from photo
POST /v1/generation/from-text    - Create job from prompt
GET  /v1/generation/jobs/{id}    - Get job status
```

### Gallery
```
GET    /v1/gallery/assets        - List user's images
GET    /v1/gallery/assets/{id}   - Get single image
DELETE /v1/gallery/assets/{id}   - Delete image
```

### Billing
```
GET  /v1/billing/credits         - Get credit balance
POST /v1/billing/verify/apple    - Verify Apple purchase
POST /v1/billing/verify/google   - Verify Google purchase
```

---

## AI Pipeline Summary

```
INPUT               PROCESS                    OUTPUT
────────            ───────                    ──────
Photo    ────────▶  Preprocess                Coloring
Upload              Edge Detection            Page
                    ControlNet                (PNG)
                    Post-process

Text     ────────▶  Prompt Enhancement        Coloring
Prompt              SDXL Generation           Page
                    Lineart Conversion        (PNG)
                    Post-process
```

### Supported Styles

| Style | Credits | Description |
|-------|---------|-------------|
| Simple | 1 | Bold lines, minimal detail |
| Detailed | 2 | Fine lines, intricate patterns |
| Cartoon | 2 | Comic book style |
| Realistic | 2 | Pencil sketch feel |
| Pixel | 2 | Retro gaming aesthetic |
| Minimalist | 1 | Clean, modern lines |
| Manga | 3 | Anime style |
| Zentangle | 3 | Intricate patterns |

---

## Monetization Summary

### Tiers

| Tier | Price | Credits/Month |
|------|-------|---------------|
| Free | $0 | 3 (one-time) |
| Basic | $4.99/mo | 30 |
| Pro | $9.99/mo | 100 |
| Business | $29.99/mo | 500 |

### Credit Packs

| Pack | Price | Credits |
|------|-------|---------|
| Small | $1.99 | 50 |
| Medium | $4.99 | 150 |
| Large | $14.99 | 500 |

---

## Legal & Compliance

- ✅ GDPR compliant (data export, deletion)
- ✅ CCPA compliant (California privacy)
- ✅ App Store guidelines compliant
- ✅ Google Play policies compliant
- ✅ AI model licenses (Apache 2.0, CreativeML)
- ✅ No copyrighted assets
- ✅ Original implementation (functional similarity only)

---

## Contributing

1. Fork the repository
2. Create feature branch
3. Write tests
4. Submit pull request

See [CONTRIBUTING.md](../CONTRIBUTING.md) for details.

---

## License

MIT License - See [LICENSE](../LICENSE) for details.

---

## Contact

- Technical Issues: [GitHub Issues](https://github.com/your-org/colorcraft/issues)
- Security: security@colorcraft.app
- Business: hello@colorcraft.app
