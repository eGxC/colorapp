# ColorCraft - REST API Specification

Version: 1.0.0
Date: January 2025
Base URL: `https://api.colorcraft.app/v1`

---

## 1. API Overview

### 1.1 Authentication

All authenticated endpoints require a Bearer token in the Authorization header:

```
Authorization: Bearer <jwt_token>
```

### 1.2 Common Headers

| Header | Required | Description |
|--------|----------|-------------|
| `Authorization` | Yes* | JWT Bearer token (*except public endpoints) |
| `Content-Type` | Yes | `application/json` or `multipart/form-data` |
| `X-Request-ID` | No | Client-generated UUID for tracing |
| `X-Device-ID` | Yes | Unique device identifier |
| `X-App-Version` | Yes | App version string (e.g., "1.0.0") |
| `X-Platform` | Yes | `ios`, `android`, or `web` |

### 1.3 Response Format

All responses follow this structure:

```json
{
  "success": true,
  "data": { ... },
  "meta": {
    "request_id": "uuid",
    "timestamp": "2025-01-10T12:00:00Z"
  }
}
```

Error responses:

```json
{
  "success": false,
  "error": {
    "code": "ERROR_CODE",
    "message": "Human readable message",
    "details": { ... }
  },
  "meta": {
    "request_id": "uuid",
    "timestamp": "2025-01-10T12:00:00Z"
  }
}
```

### 1.4 Error Codes

| Code | HTTP Status | Description |
|------|-------------|-------------|
| `AUTH_REQUIRED` | 401 | Missing or invalid token |
| `AUTH_EXPIRED` | 401 | Token expired |
| `FORBIDDEN` | 403 | Insufficient permissions |
| `NOT_FOUND` | 404 | Resource not found |
| `VALIDATION_ERROR` | 422 | Request validation failed |
| `INSUFFICIENT_CREDITS` | 402 | Not enough credits |
| `RATE_LIMITED` | 429 | Too many requests |
| `SERVER_ERROR` | 500 | Internal server error |
| `JOB_FAILED` | 500 | Generation job failed |

---

## 2. Authentication Endpoints

### 2.1 Register

Create a new user account.

```
POST /auth/register
```

**Request:**
```json
{
  "email": "user@example.com",
  "password": "SecurePass123!",
  "display_name": "John Doe",
  "marketing_consent": true
}
```

**Response (201):**
```json
{
  "success": true,
  "data": {
    "user": {
      "id": "uuid",
      "email": "user@example.com",
      "display_name": "John Doe",
      "avatar_url": null,
      "credits": 3,
      "subscription_tier": "free",
      "created_at": "2025-01-10T12:00:00Z"
    },
    "tokens": {
      "access_token": "eyJhbG...",
      "refresh_token": "eyJhbG...",
      "expires_in": 3600
    }
  }
}
```

### 2.2 Login

Authenticate with email and password.

```
POST /auth/login
```

**Request:**
```json
{
  "email": "user@example.com",
  "password": "SecurePass123!"
}
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "user": { ... },
    "tokens": {
      "access_token": "eyJhbG...",
      "refresh_token": "eyJhbG...",
      "expires_in": 3600
    }
  }
}
```

### 2.3 Social Login

Authenticate with OAuth provider.

```
POST /auth/social
```

**Request:**
```json
{
  "provider": "google",
  "id_token": "google_id_token...",
  "access_token": "google_access_token..."
}
```

**Supported Providers:** `google`, `apple`, `facebook`

**Response (200):** Same as login

### 2.4 Refresh Token

Get new access token using refresh token.

```
POST /auth/refresh
```

**Request:**
```json
{
  "refresh_token": "eyJhbG..."
}
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "access_token": "eyJhbG...",
    "expires_in": 3600
  }
}
```

### 2.5 Logout

Invalidate current session.

```
POST /auth/logout
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "message": "Logged out successfully"
  }
}
```

### 2.6 Password Reset Request

```
POST /auth/password/reset-request
```

**Request:**
```json
{
  "email": "user@example.com"
}
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "message": "If the email exists, a reset link has been sent"
  }
}
```

### 2.7 Password Reset Confirm

```
POST /auth/password/reset-confirm
```

**Request:**
```json
{
  "token": "reset_token...",
  "new_password": "NewSecurePass123!"
}
```

---

## 3. User Endpoints

### 3.1 Get Current User

```
GET /users/me
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "email": "user@example.com",
    "display_name": "John Doe",
    "avatar_url": "https://...",
    "credits": 15,
    "subscription_tier": "basic",
    "subscription_expires_at": "2025-02-10T12:00:00Z",
    "daily_credits_remaining": 25,
    "storage_used_bytes": 52428800,
    "storage_limit_bytes": 1073741824,
    "created_at": "2025-01-10T12:00:00Z",
    "preferences": {
      "notifications_enabled": true,
      "email_marketing": true,
      "default_style": "detailed"
    }
  }
}
```

### 3.2 Update Profile

```
PATCH /users/me
```

**Request:**
```json
{
  "display_name": "Jane Doe",
  "preferences": {
    "default_style": "cartoon"
  }
}
```

### 3.3 Update Avatar

```
POST /users/me/avatar
Content-Type: multipart/form-data
```

**Request:**
- `avatar`: Image file (max 5MB, JPEG/PNG)

### 3.4 Delete Account

```
DELETE /users/me
```

**Request:**
```json
{
  "password": "current_password",
  "reason": "optional_reason"
}
```

---

## 4. Image Upload Endpoints

### 4.1 Get Upload URL (Presigned)

Get a presigned URL for direct upload to S3.

```
POST /uploads/presign
```

**Request:**
```json
{
  "filename": "photo.jpg",
  "content_type": "image/jpeg",
  "size_bytes": 2048576
}
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "upload_id": "uuid",
    "upload_url": "https://s3.../presigned...",
    "fields": {
      "key": "uploads/{user_id}/{upload_id}/source.jpg",
      "policy": "...",
      "x-amz-signature": "..."
    },
    "expires_at": "2025-01-10T12:05:00Z"
  }
}
```

### 4.2 Confirm Upload

Confirm that upload to presigned URL completed.

```
POST /uploads/{upload_id}/confirm
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "upload_id": "uuid",
    "status": "confirmed",
    "source_url": "https://cdn.colorcraft.app/...",
    "metadata": {
      "width": 1920,
      "height": 1080,
      "format": "jpeg",
      "size_bytes": 2048576
    }
  }
}
```

### 4.3 Direct Upload (Small Files)

Alternative: Upload directly through API (files < 5MB).

```
POST /uploads
Content-Type: multipart/form-data
```

**Request:**
- `file`: Image file (max 5MB)

**Response (201):**
```json
{
  "success": true,
  "data": {
    "upload_id": "uuid",
    "source_url": "https://cdn.colorcraft.app/...",
    "metadata": { ... }
  }
}
```

---

## 5. Generation Endpoints

### 5.1 Create Generation Job (From Image)

```
POST /generation/from-image
```

**Request:**
```json
{
  "upload_id": "uuid",
  "style": "detailed",
  "options": {
    "output_resolution": 2048,
    "add_margins": true,
    "invert_colors": false
  }
}
```

**Styles:** `simple`, `detailed`, `cartoon`, `realistic`, `pixel`, `minimalist`, `manga`, `zentangle`, `watercolor`, `blueprint`, `kids`, `stained_glass`

**Response (202):**
```json
{
  "success": true,
  "data": {
    "job_id": "uuid",
    "status": "queued",
    "credits_charged": 2,
    "credits_remaining": 13,
    "estimated_wait_seconds": 30,
    "queue_position": 5
  }
}
```

### 5.2 Create Generation Job (From Text)

```
POST /generation/from-text
```

**Request:**
```json
{
  "prompt": "A friendly dragon reading a book in a cozy library",
  "style": "cartoon",
  "options": {
    "output_resolution": 2048,
    "complexity": "medium"
  }
}
```

**Complexity:** `simple`, `medium`, `detailed`

**Response (202):**
```json
{
  "success": true,
  "data": {
    "job_id": "uuid",
    "status": "queued",
    "credits_charged": 3,
    "credits_remaining": 10,
    "estimated_wait_seconds": 45
  }
}
```

### 5.3 Create Color-by-Number Job

```
POST /generation/color-by-number
```

**Request:**
```json
{
  "source_type": "upload",
  "upload_id": "uuid",
  "palette_size": 12,
  "options": {
    "output_resolution": 2048,
    "include_palette_sheet": true
  }
}
```

Or from existing generated asset:

```json
{
  "source_type": "asset",
  "asset_id": "uuid",
  "palette_size": 12
}
```

**Response (202):** Same as above

### 5.4 Get Job Status

```
GET /generation/jobs/{job_id}
```

**Response (200) - Queued:**
```json
{
  "success": true,
  "data": {
    "job_id": "uuid",
    "status": "queued",
    "queue_position": 3,
    "estimated_wait_seconds": 20
  }
}
```

**Response (200) - Processing:**
```json
{
  "success": true,
  "data": {
    "job_id": "uuid",
    "status": "processing",
    "progress": 0.45,
    "current_step": "Generating line art...",
    "steps": [
      {"name": "Preprocessing", "status": "completed"},
      {"name": "Edge detection", "status": "completed"},
      {"name": "Line art generation", "status": "in_progress"},
      {"name": "Post-processing", "status": "pending"}
    ]
  }
}
```

**Response (200) - Completed:**
```json
{
  "success": true,
  "data": {
    "job_id": "uuid",
    "status": "completed",
    "result": {
      "asset_id": "uuid",
      "preview_url": "https://cdn.colorcraft.app/.../thumb_512.png",
      "full_url": "https://cdn.colorcraft.app/.../full.png",
      "width": 2048,
      "height": 2048,
      "style": "detailed",
      "created_at": "2025-01-10T12:01:30Z"
    }
  }
}
```

**Response (200) - Failed:**
```json
{
  "success": true,
  "data": {
    "job_id": "uuid",
    "status": "failed",
    "error": {
      "code": "GENERATION_FAILED",
      "message": "Unable to process image. Please try a different photo.",
      "credits_refunded": 2
    }
  }
}
```

### 5.5 Cancel Job

Cancel a queued or in-progress job.

```
POST /generation/jobs/{job_id}/cancel
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "job_id": "uuid",
    "status": "cancelled",
    "credits_refunded": 2,
    "credits_remaining": 15
  }
}
```

### 5.6 List Jobs

Get user's job history.

```
GET /generation/jobs?status=completed&limit=20&cursor=xxx
```

**Query Parameters:**
- `status`: `queued`, `processing`, `completed`, `failed`, `cancelled` (optional)
- `limit`: 1-100 (default: 20)
- `cursor`: Pagination cursor

**Response (200):**
```json
{
  "success": true,
  "data": {
    "jobs": [
      {
        "job_id": "uuid",
        "status": "completed",
        "source_type": "image",
        "style": "detailed",
        "result": { ... },
        "created_at": "2025-01-10T12:00:00Z"
      }
    ],
    "pagination": {
      "has_more": true,
      "next_cursor": "eyJpZCI6..."
    }
  }
}
```

---

## 6. Gallery Endpoints

### 6.1 List Assets

```
GET /gallery/assets?folder_id=xxx&limit=50&cursor=xxx&sort=-created_at
```

**Query Parameters:**
- `folder_id`: Filter by folder (optional, null = root)
- `limit`: 1-100 (default: 50)
- `cursor`: Pagination cursor
- `sort`: `created_at`, `-created_at`, `name`, `-name`
- `favorite`: `true` to filter favorites only

**Response (200):**
```json
{
  "success": true,
  "data": {
    "assets": [
      {
        "id": "uuid",
        "name": "Dragon Book",
        "preview_url": "https://...",
        "full_url": "https://...",
        "source_type": "text",
        "style": "cartoon",
        "width": 2048,
        "height": 2048,
        "is_favorite": true,
        "folder_id": null,
        "created_at": "2025-01-10T12:00:00Z"
      }
    ],
    "pagination": {
      "total": 150,
      "has_more": true,
      "next_cursor": "..."
    }
  }
}
```

### 6.2 Get Asset

```
GET /gallery/assets/{asset_id}
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "name": "Dragon Book",
    "preview_url": "https://...",
    "full_url": "https://...",
    "download_url": "https://...",
    "source_type": "text",
    "source_prompt": "A friendly dragon reading a book...",
    "style": "cartoon",
    "width": 2048,
    "height": 2048,
    "size_bytes": 524288,
    "is_favorite": true,
    "folder_id": null,
    "job_id": "uuid",
    "created_at": "2025-01-10T12:00:00Z",
    "metadata": {
      "generation_time_seconds": 18.5,
      "model_version": "1.0.0"
    }
  }
}
```

### 6.3 Update Asset

```
PATCH /gallery/assets/{asset_id}
```

**Request:**
```json
{
  "name": "My Dragon Drawing",
  "is_favorite": true,
  "folder_id": "uuid"
}
```

### 6.4 Delete Asset

```
DELETE /gallery/assets/{asset_id}
```

### 6.5 Batch Delete Assets

```
POST /gallery/assets/batch-delete
```

**Request:**
```json
{
  "asset_ids": ["uuid1", "uuid2", "uuid3"]
}
```

### 6.6 List Folders

```
GET /gallery/folders
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "folders": [
      {
        "id": "uuid",
        "name": "Favorites",
        "asset_count": 25,
        "preview_urls": ["https://...", "https://..."],
        "created_at": "2025-01-10T12:00:00Z"
      }
    ]
  }
}
```

### 6.7 Create Folder

```
POST /gallery/folders
```

**Request:**
```json
{
  "name": "My Collection"
}
```

### 6.8 Update Folder

```
PATCH /gallery/folders/{folder_id}
```

**Request:**
```json
{
  "name": "Renamed Collection"
}
```

### 6.9 Delete Folder

```
DELETE /gallery/folders/{folder_id}?move_assets_to=xxx
```

**Query Parameters:**
- `move_assets_to`: Folder ID to move assets to (optional, null = root)

---

## 7. Export Endpoints

### 7.1 Create Export

```
POST /exports
```

**Request:**
```json
{
  "asset_id": "uuid",
  "format": "pdf",
  "options": {
    "paper_size": "a4",
    "include_margins": true,
    "margin_mm": 10,
    "include_border": false,
    "include_palette": true
  }
}
```

**Formats:** `png`, `jpeg`, `svg`, `pdf`

**Paper Sizes (PDF only):** `a4`, `letter`, `a3`, `custom`

**Response (202):**
```json
{
  "success": true,
  "data": {
    "export_id": "uuid",
    "status": "processing"
  }
}
```

### 7.2 Get Export Status

```
GET /exports/{export_id}
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "export_id": "uuid",
    "status": "completed",
    "format": "pdf",
    "download_url": "https://...",
    "expires_at": "2025-01-10T13:00:00Z",
    "file_size_bytes": 1048576
  }
}
```

### 7.3 Batch Export

```
POST /exports/batch
```

**Request:**
```json
{
  "asset_ids": ["uuid1", "uuid2"],
  "format": "png",
  "options": { ... }
}
```

**Response (202):**
```json
{
  "success": true,
  "data": {
    "batch_id": "uuid",
    "status": "processing",
    "total_assets": 2
  }
}
```

---

## 8. Billing Endpoints

### 8.1 Get Credit Balance

```
GET /billing/credits
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "credits": 15,
    "subscription_credits": 30,
    "subscription_credits_reset_at": "2025-02-01T00:00:00Z",
    "purchased_credits": 50,
    "daily_bonus_available": true,
    "daily_bonus_amount": 1
  }
}
```

### 8.2 Claim Daily Bonus

```
POST /billing/credits/daily-bonus
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "credits_awarded": 1,
    "total_credits": 16,
    "streak_days": 5,
    "next_milestone": {
      "days": 7,
      "bonus_credits": 5
    }
  }
}
```

### 8.3 Get Subscription Plans

```
GET /billing/plans
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "plans": [
      {
        "id": "basic_monthly",
        "name": "Basic",
        "description": "Perfect for casual creators",
        "interval": "month",
        "price": {
          "amount": 499,
          "currency": "usd",
          "display": "$4.99"
        },
        "features": {
          "monthly_credits": 30,
          "styles_available": 6,
          "max_resolution": 2048,
          "watermark_free": true,
          "svg_export": false,
          "priority_queue": false
        },
        "apple_product_id": "com.colorcraft.basic.monthly",
        "google_product_id": "basic_monthly"
      },
      {
        "id": "pro_monthly",
        "name": "Pro",
        "description": "For serious artists",
        "interval": "month",
        "price": {
          "amount": 999,
          "currency": "usd",
          "display": "$9.99"
        },
        "features": { ... },
        "is_popular": true
      }
    ]
  }
}
```

### 8.4 Get Credit Packs

```
GET /billing/credit-packs
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "packs": [
      {
        "id": "credits_50",
        "credits": 50,
        "price": {
          "amount": 199,
          "currency": "usd",
          "display": "$1.99"
        },
        "price_per_credit": "$0.04",
        "apple_product_id": "com.colorcraft.credits.50",
        "google_product_id": "credits_50"
      }
    ]
  }
}
```

### 8.5 Verify Apple Purchase

```
POST /billing/verify/apple
```

**Request:**
```json
{
  "receipt_data": "base64_encoded_receipt...",
  "product_id": "com.colorcraft.basic.monthly",
  "transaction_id": "1000000123456789"
}
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "verified": true,
    "subscription": {
      "tier": "basic",
      "expires_at": "2025-02-10T12:00:00Z",
      "auto_renew": true
    },
    "credits_awarded": 30
  }
}
```

### 8.6 Verify Google Purchase

```
POST /billing/verify/google
```

**Request:**
```json
{
  "purchase_token": "google_purchase_token...",
  "product_id": "basic_monthly",
  "package_name": "com.colorcraft.app"
}
```

### 8.7 Get Subscription Status

```
GET /billing/subscription
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "active": true,
    "tier": "pro",
    "started_at": "2025-01-10T12:00:00Z",
    "current_period_end": "2025-02-10T12:00:00Z",
    "auto_renew": true,
    "cancel_at_period_end": false,
    "payment_method": "apple",
    "features": {
      "monthly_credits": 100,
      "styles_available": 12,
      "max_resolution": 4096,
      "watermark_free": true,
      "svg_export": true,
      "priority_queue": true
    }
  }
}
```

### 8.8 Cancel Subscription

```
POST /billing/subscription/cancel
```

**Request:**
```json
{
  "reason": "too_expensive",
  "feedback": "Optional user feedback"
}
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "cancel_at_period_end": true,
    "access_until": "2025-02-10T12:00:00Z",
    "message": "Your subscription will end on February 10, 2025"
  }
}
```

### 8.9 Get Usage History

```
GET /billing/usage?from=2025-01-01&to=2025-01-31&limit=100
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "usage": [
      {
        "id": "uuid",
        "action": "generation",
        "credits": -2,
        "balance_after": 13,
        "description": "Generated detailed style",
        "job_id": "uuid",
        "created_at": "2025-01-10T12:00:00Z"
      },
      {
        "id": "uuid",
        "action": "daily_bonus",
        "credits": 1,
        "balance_after": 15,
        "description": "Daily login bonus",
        "created_at": "2025-01-10T08:00:00Z"
      }
    ],
    "summary": {
      "total_credits_used": 45,
      "total_credits_earned": 31,
      "generations_count": 20
    }
  }
}
```

---

## 9. Webhook Endpoints

### 9.1 Apple Server-to-Server Notifications

```
POST /webhooks/apple
```

**Headers:**
- Signature verification per Apple's requirements

**Payload:** Apple's JWS notification format

### 9.2 Google Real-Time Developer Notifications

```
POST /webhooks/google
```

**Headers:**
- Signature verification per Google's requirements

**Payload:** Google's RTDN format

---

## 10. WebSocket API

### 10.1 Connection

```
wss://api.colorcraft.app/v1/ws?token=<jwt_token>
```

### 10.2 Job Progress Updates

**Subscribe:**
```json
{
  "type": "subscribe",
  "channel": "job:{job_id}"
}
```

**Progress Event:**
```json
{
  "type": "job_progress",
  "data": {
    "job_id": "uuid",
    "progress": 0.65,
    "current_step": "Generating line art...",
    "estimated_remaining_seconds": 12
  }
}
```

**Completion Event:**
```json
{
  "type": "job_completed",
  "data": {
    "job_id": "uuid",
    "result": {
      "asset_id": "uuid",
      "preview_url": "https://..."
    }
  }
}
```

**Failure Event:**
```json
{
  "type": "job_failed",
  "data": {
    "job_id": "uuid",
    "error": {
      "code": "GENERATION_FAILED",
      "message": "..."
    },
    "credits_refunded": 2
  }
}
```

### 10.3 Credit Updates

**Subscribe:**
```json
{
  "type": "subscribe",
  "channel": "credits"
}
```

**Credit Change Event:**
```json
{
  "type": "credits_changed",
  "data": {
    "credits": 13,
    "change": -2,
    "reason": "generation"
  }
}
```

---

## 11. Admin Endpoints (Internal)

### 11.1 System Health

```
GET /admin/health
```

**Response (200):**
```json
{
  "status": "healthy",
  "version": "1.0.0",
  "services": {
    "database": "healthy",
    "redis": "healthy",
    "storage": "healthy",
    "gpu_workers": {
      "healthy": 3,
      "total": 3
    }
  },
  "queue": {
    "pending_jobs": 12,
    "processing_jobs": 3,
    "avg_wait_seconds": 25
  }
}
```

### 11.2 Metrics

```
GET /admin/metrics
```

Returns Prometheus-formatted metrics.

---

## 12. Rate Limits

| Endpoint Category | Free Tier | Basic | Pro | Business |
|-------------------|-----------|-------|-----|----------|
| Auth endpoints | 10/min | 10/min | 10/min | 10/min |
| Generation | 3/hour | 30/hour | 100/hour | 500/hour |
| Gallery read | 100/min | 200/min | 500/min | 1000/min |
| Gallery write | 20/min | 50/min | 100/min | 200/min |
| Export | 10/hour | 50/hour | 200/hour | 500/hour |

Rate limit headers included in responses:
```
X-RateLimit-Limit: 100
X-RateLimit-Remaining: 95
X-RateLimit-Reset: 1704891600
```
