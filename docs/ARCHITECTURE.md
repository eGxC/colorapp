# ColorCraft - System Architecture

Version: 1.0.0
Date: January 2025

---

## 1. High-Level Architecture

### 1.1 System Overview Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              CLIENT LAYER                                    │
├─────────────────────────────────────────────────────────────────────────────┤
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐             │
│  │   iOS App       │  │  Android App    │  │   Web App       │             │
│  │   (Flutter)     │  │   (Flutter)     │  │   (Flutter Web) │             │
│  └────────┬────────┘  └────────┬────────┘  └────────┬────────┘             │
│           │                    │                    │                       │
│           └────────────────────┼────────────────────┘                       │
│                                │                                            │
└────────────────────────────────┼────────────────────────────────────────────┘
                                 │
                          HTTPS / WebSocket
                                 │
┌────────────────────────────────┼────────────────────────────────────────────┐
│                          API GATEWAY                                         │
│  ┌─────────────────────────────┴─────────────────────────────┐              │
│  │                     Nginx / Traefik                        │              │
│  │  • TLS Termination  • Rate Limiting  • Load Balancing     │              │
│  └─────────────────────────────┬─────────────────────────────┘              │
└────────────────────────────────┼────────────────────────────────────────────┘
                                 │
┌────────────────────────────────┼────────────────────────────────────────────┐
│                         APPLICATION LAYER                                    │
├────────────────────────────────┼────────────────────────────────────────────┤
│           ┌────────────────────┴────────────────────┐                       │
│           │                                          │                       │
│  ┌────────┴────────┐                      ┌─────────┴────────┐              │
│  │   Main API      │                      │   WebSocket      │              │
│  │   (FastAPI)     │                      │   Server         │              │
│  │                 │                      │   (FastAPI)      │              │
│  │  • Auth         │                      │                  │              │
│  │  • Users        │                      │  • Real-time     │              │
│  │  • Gallery      │                      │    progress      │              │
│  │  • Billing      │                      │  • Notifications │              │
│  │  • Jobs         │                      │                  │              │
│  └────────┬────────┘                      └─────────┬────────┘              │
│           │                                          │                       │
└───────────┼──────────────────────────────────────────┼───────────────────────┘
            │                                          │
┌───────────┼──────────────────────────────────────────┼───────────────────────┐
│           │            MESSAGE QUEUE                 │                       │
│  ┌────────┴───────────────────────────────────┬──────┴────┐                 │
│  │                    Redis                    │           │                 │
│  │  • Job Queue (Celery)                      │           │                 │
│  │  • WebSocket Pub/Sub                       │           │                 │
│  │  • Rate Limit Counters                     │           │                 │
│  │  • Session Cache                           │           │                 │
│  └────────┬───────────────────────────────────┴───────────┘                 │
│           │                                                                  │
└───────────┼──────────────────────────────────────────────────────────────────┘
            │
┌───────────┼──────────────────────────────────────────────────────────────────┐
│           │                 AI WORKER LAYER                                   │
├───────────┼──────────────────────────────────────────────────────────────────┤
│           │                                                                   │
│  ┌────────┴────────┐    ┌─────────────────┐    ┌─────────────────┐          │
│  │  Celery Worker  │    │  Celery Worker  │    │  Celery Worker  │          │
│  │  (GPU Node 1)   │    │  (GPU Node 2)   │    │  (GPU Node N)   │          │
│  │                 │    │                 │    │                 │          │
│  │  • ControlNet   │    │  • ControlNet   │    │  • ControlNet   │          │
│  │  • Preprocessing│    │  • Preprocessing│    │  • Preprocessing│          │
│  │  • Postprocess  │    │  • Postprocess  │    │  • Postprocess  │          │
│  └────────┬────────┘    └────────┬────────┘    └────────┬────────┘          │
│           │                      │                      │                    │
└───────────┼──────────────────────┼──────────────────────┼────────────────────┘
            │                      │                      │
┌───────────┼──────────────────────┼──────────────────────┼────────────────────┐
│           │                DATA LAYER                   │                    │
├───────────┼──────────────────────┼──────────────────────┼────────────────────┤
│           │                      │                      │                    │
│  ┌────────┴────────┐    ┌───────┴───────┐    ┌────────┴────────┐           │
│  │   PostgreSQL    │    │    MinIO      │    │   CloudFront    │           │
│  │                 │    │  (S3-compat)  │    │   (CDN)         │           │
│  │  • Users        │    │               │    │                 │           │
│  │  • Jobs         │    │  • Uploads    │    │  • Static       │           │
│  │  • Assets       │    │  • Results    │    │  • Generated    │           │
│  │  • Billing      │    │  • Models     │    │    Images       │           │
│  └─────────────────┘    └───────────────┘    └─────────────────┘           │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 1.2 Component Summary

| Component | Technology | Purpose |
|-----------|------------|---------|
| Mobile App | Flutter 3.x | Cross-platform iOS/Android client |
| API Gateway | Nginx/Traefik | TLS, routing, rate limiting |
| Main API | FastAPI (Python 3.11) | Business logic, REST endpoints |
| WebSocket | FastAPI + Socket.IO | Real-time progress updates |
| Message Queue | Redis + Celery | Job queue, caching |
| AI Workers | Python + PyTorch | Image generation |
| Database | PostgreSQL 15 | Persistent data storage |
| Object Storage | MinIO (S3-compatible) | Image/file storage |
| CDN | CloudFront / Cloudflare | Static asset delivery |

---

## 2. Flutter App Architecture

### 2.1 Architecture Pattern: Clean Architecture + Riverpod

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           FLUTTER APP STRUCTURE                              │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                              │
│  lib/                                                                        │
│  ├── main.dart                        # App entry point                      │
│  ├── app.dart                         # App configuration                    │
│  │                                                                           │
│  ├── core/                            # Shared infrastructure                │
│  │   ├── config/                      # Environment, constants              │
│  │   ├── di/                          # Dependency injection                │
│  │   ├── error/                       # Error handling                      │
│  │   ├── network/                     # HTTP client, interceptors           │
│  │   ├── storage/                     # Local storage abstraction           │
│  │   ├── theme/                       # App theming                         │
│  │   └── utils/                       # Helpers, extensions                 │
│  │                                                                           │
│  ├── features/                        # Feature modules                      │
│  │   ├── auth/                                                              │
│  │   │   ├── data/                    # Repositories, data sources          │
│  │   │   ├── domain/                  # Entities, use cases                 │
│  │   │   └── presentation/            # Screens, widgets, providers         │
│  │   │                                                                       │
│  │   ├── creation/                    # Image generation feature            │
│  │   │   ├── data/                                                          │
│  │   │   ├── domain/                                                        │
│  │   │   └── presentation/                                                  │
│  │   │                                                                       │
│  │   ├── gallery/                     # User's image gallery                │
│  │   │   ├── data/                                                          │
│  │   │   ├── domain/                                                        │
│  │   │   └── presentation/                                                  │
│  │   │                                                                       │
│  │   ├── subscription/                # Billing & credits                   │
│  │   │   ├── data/                                                          │
│  │   │   ├── domain/                                                        │
│  │   │   └── presentation/                                                  │
│  │   │                                                                       │
│  │   ├── settings/                    # User preferences                    │
│  │   │   ├── data/                                                          │
│  │   │   ├── domain/                                                        │
│  │   │   └── presentation/                                                  │
│  │   │                                                                       │
│  │   └── onboarding/                  # First-time experience               │
│  │       └── presentation/                                                  │
│  │                                                                           │
│  ├── shared/                          # Shared components                    │
│  │   ├── widgets/                     # Reusable UI components              │
│  │   ├── providers/                   # Global providers                    │
│  │   └── models/                      # Shared data models                  │
│  │                                                                           │
│  └── routing/                         # Navigation                          │
│      ├── router.dart                  # GoRouter configuration              │
│      └── guards/                      # Route guards                        │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 2.2 Layer Responsibilities

```
┌─────────────────────────────────────────────────────────────────┐
│                     PRESENTATION LAYER                           │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐             │
│  │   Screens   │  │   Widgets   │  │  Providers  │             │
│  │   (Pages)   │  │ (Components)│  │ (Riverpod)  │             │
│  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘             │
│         │                │                │                     │
│         └────────────────┼────────────────┘                     │
│                          │                                      │
│  Responsibilities:                                              │
│  • UI rendering                                                 │
│  • User input handling                                          │
│  • State management (via Riverpod)                              │
│  • Navigation                                                   │
└──────────────────────────┼──────────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│                       DOMAIN LAYER                               │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐             │
│  │  Entities   │  │  Use Cases  │  │ Repository  │             │
│  │   (Models)  │  │  (Interactors)│ │ Interfaces │             │
│  └─────────────┘  └──────┬──────┘  └─────────────┘             │
│                          │                                      │
│  Responsibilities:                                              │
│  • Business logic                                               │
│  • Entity definitions                                           │
│  • Repository contracts                                         │
│  • Pure Dart (no Flutter dependencies)                          │
└──────────────────────────┼──────────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│                        DATA LAYER                                │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐             │
│  │ Repository  │  │   Remote    │  │    Local    │             │
│  │   Impl      │  │ DataSource  │  │  DataSource │             │
│  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘             │
│         │                │                │                     │
│  Responsibilities:                                              │
│  • API communication                                            │
│  • Local database (SQLite/Hive)                                │
│  • Data transformation (DTO ↔ Entity)                          │
│  • Caching strategies                                          │
└─────────────────────────────────────────────────────────────────┘
```

### 2.3 State Management with Riverpod

```dart
// Provider structure for image generation feature

// 1. State Definition
@freezed
class GenerationState with _$GenerationState {
  const factory GenerationState.initial() = _Initial;
  const factory GenerationState.selectingSource() = _SelectingSource;
  const factory GenerationState.photoSelected(File photo) = _PhotoSelected;
  const factory GenerationState.selectingStyle(File photo) = _SelectingStyle;
  const factory GenerationState.generating({
    required File photo,
    required String style,
    required double progress,
    required String currentStep,
  }) = _Generating;
  const factory GenerationState.completed(GeneratedImage result) = _Completed;
  const factory GenerationState.error(String message) = _Error;
}

// 2. State Notifier Provider
@riverpod
class GenerationController extends _$GenerationController {
  @override
  GenerationState build() => const GenerationState.initial();

  Future<void> selectPhoto(File photo) async { ... }
  Future<void> generate(String style) async { ... }
  void reset() => state = const GenerationState.initial();
}

// 3. Dependency Providers
@riverpod
GenerationRepository generationRepository(GenerationRepositoryRef ref) {
  return GenerationRepositoryImpl(
    remoteDataSource: ref.watch(generationRemoteDataSourceProvider),
    localDataSource: ref.watch(generationLocalDataSourceProvider),
  );
}
```

### 2.4 Module Dependency Graph

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         MODULE DEPENDENCIES                                  │
└─────────────────────────────────────────────────────────────────────────────┘

                                ┌──────────┐
                                │   core   │
                                └────┬─────┘
                                     │
              ┌──────────────────────┼──────────────────────┐
              │                      │                      │
              ▼                      ▼                      ▼
        ┌──────────┐          ┌──────────┐          ┌──────────┐
        │   auth   │          │  shared  │          │ routing  │
        └────┬─────┘          └────┬─────┘          └────┬─────┘
             │                     │                     │
             ├─────────────────────┼─────────────────────┤
             │                     │                     │
             ▼                     ▼                     ▼
        ┌──────────┐          ┌──────────┐          ┌──────────┐
        │ creation │          │ gallery  │          │subscription│
        └────┬─────┘          └────┬─────┘          └────┬─────┘
             │                     │                     │
             └─────────────────────┼─────────────────────┘
                                   │
                                   ▼
                            ┌──────────┐
                            │ settings │
                            └──────────┘

Legend:
  ─────▶  depends on
```

---

## 3. Backend Architecture (FastAPI)

### 3.1 Service Structure

```
backend/
├── app/
│   ├── __init__.py
│   ├── main.py                    # FastAPI app entry
│   ├── config.py                  # Configuration settings
│   │
│   ├── api/                       # API layer
│   │   ├── __init__.py
│   │   ├── deps.py                # Dependency injection
│   │   ├── v1/
│   │   │   ├── __init__.py
│   │   │   ├── router.py          # API router aggregator
│   │   │   ├── auth.py            # Auth endpoints
│   │   │   ├── users.py           # User endpoints
│   │   │   ├── generation.py      # Generation endpoints
│   │   │   ├── gallery.py         # Gallery endpoints
│   │   │   ├── billing.py         # Billing endpoints
│   │   │   └── webhooks.py        # Payment webhooks
│   │   └── websocket/
│   │       ├── __init__.py
│   │       └── progress.py        # Real-time progress
│   │
│   ├── core/                      # Core utilities
│   │   ├── __init__.py
│   │   ├── security.py            # JWT, password hashing
│   │   ├── exceptions.py          # Custom exceptions
│   │   └── middleware.py          # Custom middleware
│   │
│   ├── db/                        # Database layer
│   │   ├── __init__.py
│   │   ├── session.py             # DB session management
│   │   ├── base.py                # Base model class
│   │   └── migrations/            # Alembic migrations
│   │
│   ├── models/                    # SQLAlchemy models
│   │   ├── __init__.py
│   │   ├── user.py
│   │   ├── image_job.py
│   │   ├── generated_asset.py
│   │   ├── subscription.py
│   │   └── usage_log.py
│   │
│   ├── schemas/                   # Pydantic schemas
│   │   ├── __init__.py
│   │   ├── user.py
│   │   ├── generation.py
│   │   ├── gallery.py
│   │   └── billing.py
│   │
│   ├── services/                  # Business logic
│   │   ├── __init__.py
│   │   ├── auth_service.py
│   │   ├── user_service.py
│   │   ├── generation_service.py
│   │   ├── gallery_service.py
│   │   ├── billing_service.py
│   │   └── storage_service.py
│   │
│   └── tasks/                     # Celery tasks
│       ├── __init__.py
│       ├── celery_app.py
│       ├── generation_tasks.py
│       └── notification_tasks.py
│
├── tests/
├── alembic.ini
├── requirements.txt
├── Dockerfile
└── docker-compose.yml
```

### 3.2 API Layer Design

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           API REQUEST FLOW                                   │
└─────────────────────────────────────────────────────────────────────────────┘

 Client Request
       │
       ▼
┌─────────────────┐
│   API Gateway   │ ◀─── Rate Limiting, TLS
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│   Middleware    │ ◀─── Logging, CORS, Request ID
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│   Auth Guard    │ ◀─── JWT Validation
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│    Endpoint     │ ◀─── Request Validation (Pydantic)
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│    Service      │ ◀─── Business Logic
└────────┬────────┘
         │
         ├───────────────────┐
         ▼                   ▼
┌─────────────────┐  ┌─────────────────┐
│    Database     │  │   Task Queue    │
│   (PostgreSQL)  │  │    (Celery)     │
└─────────────────┘  └─────────────────┘
```

### 3.3 Service Layer Pattern

```python
# Example: Generation Service

class GenerationService:
    def __init__(
        self,
        db: AsyncSession,
        storage: StorageService,
        celery: Celery,
        redis: Redis,
    ):
        self.db = db
        self.storage = storage
        self.celery = celery
        self.redis = redis

    async def create_job(
        self,
        user_id: UUID,
        source_type: SourceType,
        style: str,
        file: Optional[UploadFile] = None,
        prompt: Optional[str] = None,
    ) -> ImageJob:
        # 1. Check user credits
        user = await self._get_user_with_credits(user_id)
        if user.credits < STYLE_COSTS[style]:
            raise InsufficientCreditsError()

        # 2. Upload source file if provided
        source_url = None
        if file:
            source_url = await self.storage.upload(
                file, bucket="uploads", prefix=str(user_id)
            )

        # 3. Create job record
        job = ImageJob(
            user_id=user_id,
            source_type=source_type,
            source_url=source_url,
            prompt=prompt,
            style=style,
            status=JobStatus.PENDING,
            credits_charged=STYLE_COSTS[style],
        )
        self.db.add(job)
        await self.db.commit()

        # 4. Deduct credits
        await self._deduct_credits(user_id, STYLE_COSTS[style])

        # 5. Queue generation task
        self.celery.send_task(
            "generate_image",
            args=[str(job.id)],
            queue="gpu_queue",
        )

        return job

    async def get_job_status(self, job_id: UUID) -> JobStatusResponse:
        job = await self._get_job(job_id)
        progress = await self.redis.get(f"job:{job_id}:progress")
        return JobStatusResponse(
            id=job.id,
            status=job.status,
            progress=float(progress or 0),
            result_url=job.result_url,
        )
```

---

## 4. AI Worker Architecture

### 4.1 Worker Structure

```
ai_worker/
├── worker/
│   ├── __init__.py
│   ├── celery_app.py              # Celery configuration
│   ├── tasks/
│   │   ├── __init__.py
│   │   ├── generate.py            # Main generation task
│   │   ├── preprocess.py          # Image preprocessing
│   │   └── postprocess.py         # Result postprocessing
│   │
│   ├── pipelines/
│   │   ├── __init__.py
│   │   ├── base.py                # Base pipeline class
│   │   ├── lineart.py             # Photo to line art
│   │   ├── text_to_art.py         # Text prompt generation
│   │   └── color_by_number.py     # CBN generation
│   │
│   ├── models/
│   │   ├── __init__.py
│   │   ├── model_loader.py        # Model management
│   │   └── configs/               # Model configurations
│   │
│   └── utils/
│       ├── __init__.py
│       ├── image_utils.py
│       └── gpu_utils.py
│
├── models/                        # Model weights (gitignored)
│   ├── controlnet/
│   ├── stable_diffusion/
│   └── preprocessors/
│
├── Dockerfile.gpu
└── requirements-gpu.txt
```

### 4.2 Generation Pipeline Flow

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         AI GENERATION PIPELINE                               │
└─────────────────────────────────────────────────────────────────────────────┘

INPUT                    PREPROCESSING              GENERATION              OUTPUT
┌─────────┐             ┌─────────┐              ┌─────────┐           ┌─────────┐
│  Photo  │────────────▶│ Resize  │─────────────▶│ControlNet│─────────▶│  PNG    │
│  Upload │             │ Denoise │              │ Lineart  │          │ Result  │
└─────────┘             │ Enhance │              └─────────┘           └─────────┘
                        └─────────┘                   │
                             │                       │
                             ▼                       ▼
                        ┌─────────┐              ┌─────────┐
                        │  Canny  │              │  Style  │
                        │  Edge   │              │ Transfer│
                        │Detection│              └─────────┘
                        └─────────┘                   │
                                                     │
                                                     ▼
                                                ┌─────────┐
                                                │ Cleanup │
                                                │ Sharpen │
                                                │ Optimize│
                                                └─────────┘


STEP BREAKDOWN:

┌─────────────────────────────────────────────────────────────────────────────┐
│ Step 1: PREPROCESSING (CPU)                                                  │
│ ─────────────────────────                                                   │
│ • Resize to max 1024x1024 (maintain aspect ratio)                           │
│ • Apply slight denoising (cv2.fastNlMeansDenoising)                        │
│ • Normalize histogram                                                        │
│ • Time: ~0.5s                                                               │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ Step 2: EDGE DETECTION (CPU)                                                 │
│ ─────────────────────────────                                               │
│ • Canny edge detection (threshold auto-calibrated)                          │
│ • Contour enhancement                                                        │
│ • Line smoothing                                                            │
│ • Time: ~1s                                                                 │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ Step 3: AI GENERATION (GPU)                                                  │
│ ─────────────────────────────                                               │
│ • Load ControlNet lineart model                                             │
│ • Apply style-specific parameters                                           │
│ • Generate line art (20-30 steps)                                           │
│ • Time: ~10-20s (depending on GPU)                                          │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ Step 4: POSTPROCESSING (CPU)                                                 │
│ ─────────────────────────────                                               │
│ • Convert to pure B&W (threshold)                                           │
│ • Line cleanup (remove artifacts)                                           │
│ • Sharpen edges                                                             │
│ • Resize to output resolution                                               │
│ • Time: ~1s                                                                 │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ Step 5: OUTPUT GENERATION (CPU)                                              │
│ ─────────────────────────────                                               │
│ • Save as PNG (lossless)                                                    │
│ • Generate thumbnail                                                         │
│ • Upload to S3                                                              │
│ • Update job status                                                         │
│ • Time: ~2s                                                                 │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 4.3 Style Parameters

```python
STYLE_CONFIGS = {
    "simple": {
        "controlnet_conditioning_scale": 0.8,
        "guidance_scale": 7.5,
        "num_inference_steps": 20,
        "prompt": "simple line art, bold lines, minimal detail, coloring book",
        "negative_prompt": "shading, gradient, complex, detailed",
    },
    "detailed": {
        "controlnet_conditioning_scale": 1.0,
        "guidance_scale": 9.0,
        "num_inference_steps": 30,
        "prompt": "detailed line art, fine lines, intricate patterns, adult coloring book",
        "negative_prompt": "simple, basic, childish",
    },
    "cartoon": {
        "controlnet_conditioning_scale": 0.7,
        "guidance_scale": 8.0,
        "num_inference_steps": 25,
        "prompt": "cartoon style, clean outlines, animated look, comic book",
        "negative_prompt": "realistic, photographic, complex shading",
    },
    "pixel": {
        "controlnet_conditioning_scale": 0.6,
        "guidance_scale": 7.0,
        "num_inference_steps": 20,
        "prompt": "pixel art style, blocky, retro gaming aesthetic",
        "negative_prompt": "smooth, detailed, realistic",
        "postprocess": "pixelate",
    },
    "manga": {
        "controlnet_conditioning_scale": 0.9,
        "guidance_scale": 8.5,
        "num_inference_steps": 25,
        "prompt": "manga style, anime line art, japanese comic",
        "negative_prompt": "western style, realistic, colored",
    },
}
```

---

## 5. Queue System Design

### 5.1 Redis + Celery Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           QUEUE ARCHITECTURE                                 │
└─────────────────────────────────────────────────────────────────────────────┘

                              REDIS SERVER
┌─────────────────────────────────────────────────────────────────────────────┐
│                                                                              │
│  ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐          │
│  │   Job Queue      │  │  Progress Pub/Sub │  │   Rate Limits   │          │
│  │   (celery)       │  │                   │  │   (counters)    │          │
│  │                  │  │  job:{id}:progress│  │   rate:{user}   │          │
│  │  gpu_queue       │  │  job:{id}:status  │  │   daily:{user}  │          │
│  │  default_queue   │  │                   │  │                 │          │
│  └────────┬─────────┘  └────────┬─────────┘  └─────────────────┘          │
│           │                     │                                           │
└───────────┼─────────────────────┼───────────────────────────────────────────┘
            │                     │
            │                     │
   ┌────────┴─────────┐   ┌───────┴────────┐
   │                  │   │                │
   ▼                  ▼   ▼                │
┌───────┐  ┌───────┐  ┌───────────┐        │
│Worker │  │Worker │  │  FastAPI  │◀───────┘
│ GPU 1 │  │ GPU 2 │  │ WebSocket │
└───────┘  └───────┘  └───────────┘
```

### 5.2 Queue Configuration

```python
# celery_config.py

from celery import Celery

celery_app = Celery(
    "colorcraft",
    broker="redis://redis:6379/0",
    backend="redis://redis:6379/1",
)

celery_app.conf.update(
    task_serializer="json",
    accept_content=["json"],
    result_serializer="json",
    timezone="UTC",
    enable_utc=True,
    task_track_started=True,
    task_time_limit=300,  # 5 minute timeout
    worker_prefetch_multiplier=1,  # One task at a time for GPU
    task_acks_late=True,
    task_reject_on_worker_lost=True,
    task_routes={
        "generate_image": {"queue": "gpu_queue"},
        "generate_from_text": {"queue": "gpu_queue"},
        "send_notification": {"queue": "default"},
        "cleanup_temp_files": {"queue": "default"},
    },
    task_default_queue="default",
)
```

### 5.3 Priority Queue Implementation

```python
# Job priority based on subscription tier

PRIORITY_MAP = {
    "business": 10,  # Highest priority
    "pro": 5,
    "basic": 3,
    "free": 1,
}

async def queue_generation_job(job_id: UUID, user_tier: str):
    priority = PRIORITY_MAP.get(user_tier, 1)

    celery_app.send_task(
        "generate_image",
        args=[str(job_id)],
        queue="gpu_queue",
        priority=priority,
    )
```

---

## 6. Object Storage Design

### 6.1 Bucket Structure

```
MinIO / S3 Bucket Structure:
────────────────────────────

colorcraft-uploads/
├── {user_id}/
│   ├── {job_id}/
│   │   └── source.{ext}          # Original uploaded image

colorcraft-results/
├── {user_id}/
│   ├── {asset_id}/
│   │   ├── full.png              # Full resolution result
│   │   ├── thumb_256.png         # Thumbnail
│   │   └── thumb_512.png         # Medium thumbnail

colorcraft-exports/
├── {user_id}/
│   ├── {export_id}/
│   │   ├── output.png
│   │   ├── output.svg
│   │   └── output.pdf

colorcraft-models/                 # AI model weights (internal)
├── controlnet/
├── stable_diffusion/
└── preprocessors/
```

### 6.2 URL Signing Strategy

```python
# Signed URL generation for secure access

class StorageService:
    def __init__(self, client: S3Client):
        self.client = client

    async def get_signed_url(
        self,
        bucket: str,
        key: str,
        expires_in: int = 3600,  # 1 hour default
    ) -> str:
        return self.client.generate_presigned_url(
            "get_object",
            Params={"Bucket": bucket, "Key": key},
            ExpiresIn=expires_in,
        )

    async def get_upload_url(
        self,
        bucket: str,
        key: str,
        content_type: str,
        expires_in: int = 300,  # 5 minutes for upload
    ) -> str:
        return self.client.generate_presigned_url(
            "put_object",
            Params={
                "Bucket": bucket,
                "Key": key,
                "ContentType": content_type,
            },
            ExpiresIn=expires_in,
        )
```

---

## 7. Cost Control Strategies

### 7.1 Resource Limits

| Resource | Free Tier | Basic | Pro | Business |
|----------|-----------|-------|-----|----------|
| Max concurrent jobs | 1 | 2 | 5 | 10 |
| Max file size | 5MB | 10MB | 20MB | 50MB |
| Max resolution | 1024px | 2048px | 4096px | 4096px |
| Job timeout | 60s | 120s | 180s | 300s |
| Storage quota | 100MB | 1GB | 5GB | 20GB |

### 7.2 GPU Cost Optimization

```python
# Strategies implemented:

1. Model Caching
   - Keep models loaded in GPU memory between jobs
   - Use LRU cache for less-used models

2. Batch Processing (Pro/Business)
   - Queue multiple jobs, process in batches
   - Share model loading overhead

3. Auto-scaling Rules
   - Scale GPU workers 0 → N based on queue depth
   - Scale down after 15 minutes idle

4. Spot Instances
   - Use spot/preemptible instances for non-priority queue
   - Checkpoint long jobs for resumption

5. Resolution Optimization
   - Generate at native resolution, upscale with ESRGAN
   - Faster generation, similar quality
```

### 7.3 Monitoring & Alerts

```yaml
# Cost alerts configuration

alerts:
  - name: "GPU Cost Spike"
    metric: "gpu_hours_daily"
    threshold: 100
    action: "notify_admin"

  - name: "Storage Growth"
    metric: "s3_storage_gb"
    threshold: 500
    action: "trigger_cleanup"

  - name: "Queue Depth Critical"
    metric: "celery_queue_depth"
    threshold: 100
    action: "scale_up_workers"
```

---

## 8. Deployment Architecture

### 8.1 Infrastructure Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         PRODUCTION DEPLOYMENT                                │
└─────────────────────────────────────────────────────────────────────────────┘

                           ┌─────────────────┐
                           │   CloudFlare    │
                           │   (DNS + CDN)   │
                           └────────┬────────┘
                                    │
                           ┌────────┴────────┐
                           │  Load Balancer  │
                           │  (AWS ALB)      │
                           └────────┬────────┘
                                    │
              ┌─────────────────────┼─────────────────────┐
              │                     │                     │
              ▼                     ▼                     ▼
      ┌───────────────┐    ┌───────────────┐    ┌───────────────┐
      │  API Server   │    │  API Server   │    │  API Server   │
      │  (ECS/K8s)    │    │  (ECS/K8s)    │    │  (ECS/K8s)    │
      └───────┬───────┘    └───────┬───────┘    └───────┬───────┘
              │                    │                    │
              └────────────────────┼────────────────────┘
                                   │
              ┌────────────────────┼────────────────────┐
              │                    │                    │
              ▼                    ▼                    ▼
      ┌───────────────┐    ┌───────────────┐    ┌───────────────┐
      │   Redis       │    │  PostgreSQL   │    │    MinIO      │
      │ (ElastiCache) │    │   (RDS)       │    │    (S3)       │
      └───────────────┘    └───────────────┘    └───────────────┘


                         GPU WORKER CLUSTER
      ┌─────────────────────────────────────────────────────────┐
      │                                                          │
      │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐     │
      │  │  GPU Worker │  │  GPU Worker │  │  GPU Worker │     │
      │  │  (g4dn.xl)  │  │  (g4dn.xl)  │  │  (g4dn.xl)  │     │
      │  └─────────────┘  └─────────────┘  └─────────────┘     │
      │                                                          │
      │         Managed by Auto-Scaling Group                   │
      │         Min: 0, Max: 10, Scale on queue depth           │
      └─────────────────────────────────────────────────────────┘
```

### 8.2 Docker Compose (Development)

```yaml
version: '3.8'

services:
  api:
    build:
      context: ./backend
      dockerfile: Dockerfile
    ports:
      - "8000:8000"
    environment:
      - DATABASE_URL=postgresql://postgres:postgres@db:5432/colorcraft
      - REDIS_URL=redis://redis:6379/0
      - S3_ENDPOINT=http://minio:9000
    depends_on:
      - db
      - redis
      - minio

  worker:
    build:
      context: ./ai_worker
      dockerfile: Dockerfile.gpu
    deploy:
      resources:
        reservations:
          devices:
            - driver: nvidia
              count: 1
              capabilities: [gpu]
    environment:
      - REDIS_URL=redis://redis:6379/0
      - S3_ENDPOINT=http://minio:9000
    depends_on:
      - redis
      - minio

  db:
    image: postgres:15
    environment:
      - POSTGRES_DB=colorcraft
      - POSTGRES_USER=postgres
      - POSTGRES_PASSWORD=postgres
    volumes:
      - postgres_data:/var/lib/postgresql/data

  redis:
    image: redis:7-alpine
    volumes:
      - redis_data:/data

  minio:
    image: minio/minio
    command: server /data --console-address ":9001"
    ports:
      - "9000:9000"
      - "9001:9001"
    volumes:
      - minio_data:/data

volumes:
  postgres_data:
  redis_data:
  minio_data:
```

---

## 9. Scaling Strategy

### 9.1 Horizontal Scaling Points

| Component | Scaling Trigger | Scale Action |
|-----------|-----------------|--------------|
| API Servers | CPU > 70% | Add instance |
| GPU Workers | Queue > 50 jobs | Add worker |
| PostgreSQL | Connections > 80% | Read replica |
| Redis | Memory > 70% | Add shard |

### 9.2 Vertical Scaling Points

| Component | Current | Scale Up To |
|-----------|---------|-------------|
| API Server | t3.medium | t3.xlarge |
| GPU Worker | g4dn.xlarge | g5.2xlarge |
| PostgreSQL | db.t3.medium | db.r5.xlarge |

### 9.3 Auto-Scaling Configuration

```yaml
# Kubernetes HPA example

apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: api-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: colorcraft-api
  minReplicas: 2
  maxReplicas: 10
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 70

---

apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: worker-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: colorcraft-worker
  minReplicas: 0
  maxReplicas: 10
  metrics:
    - type: External
      external:
        metric:
          name: celery_queue_length
          selector:
            matchLabels:
              queue: gpu_queue
        target:
          type: Value
          value: 10
```
