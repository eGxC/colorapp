# ColorCraft - Security & Legal Considerations

Version: 1.0.0
Date: January 2025

---

## 1. Legal Compliance Overview

### 1.1 Copyright & Intellectual Property

#### What We Do NOT Copy

| Aspect | Colorify (Competitor) | ColorCraft (Ours) |
|--------|----------------------|-------------------|
| App Name | "Colorify" | "ColorCraft" (unique) |
| Logo/Branding | Their specific design | Original design |
| UI Layout | Exact pixel layout | Functional similarity only |
| Code | Proprietary | 100% original / open source |
| AI Models | Unknown/proprietary | Open source models |
| Assets | Their templates | Original or CC0 licensed |

#### Functional Similarity vs. Copying

**Legal (Functional Similarity):**
- Same general feature set (photo to line art)
- Similar user flow (select photo → choose style → generate)
- Same business model (freemium with credits)
- Similar screen purposes (gallery, settings, etc.)

**Illegal (Copying):**
- Copying UI pixel-by-pixel
- Using same icons/assets
- Copying code/algorithms
- Using trademarked terms
- Reverse-engineering their proprietary AI

### 1.2 App Store Compliance

#### Apple App Store Guidelines

| Guideline | Our Compliance |
|-----------|----------------|
| 1.1 App Completeness | Fully functional at launch |
| 1.2 User Generated Content | Content moderation in place |
| 2.1 Performance | Native Flutter, optimized |
| 3.0 Business | Clear subscription terms |
| 3.1.1 In-App Purchase | Apple IAP for digital goods |
| 3.1.2 Subscriptions | Auto-renewable, clear terms |
| 4.2 Minimum Functionality | Substantial app, not just web wrapper |
| 5.1 Privacy | Privacy policy, data handling |
| 5.6 Developer Code of Conduct | Following guidelines |

#### Google Play Policies

| Policy | Our Compliance |
|--------|----------------|
| Payments | Google Play Billing for digital goods |
| User Data | Privacy policy, data transparency |
| Ads | No deceptive ads |
| Content | Age-appropriate content |
| Subscriptions | Clear pricing, easy cancellation |

### 1.3 AI-Generated Content Rights

#### Output Ownership

```
USER INPUT          →    AI PROCESSING    →    OUTPUT
──────────────────────────────────────────────────────────
User's photo        →    Our pipeline     →    User owns output
(User owns)              (Transformative)      (Derivative work)

User's text prompt  →    Our pipeline     →    User owns output
(User's creation)        (Generative)          (AI-assisted creation)
```

**Our Position:**
- Users retain rights to their input images
- AI-generated outputs are owned by users
- We have license to display/store for service
- Commercial license tier grants resale rights

#### Model Licensing

| Model | License | Commercial Use |
|-------|---------|----------------|
| Stable Diffusion 1.5 | CreativeML Open RAIL-M | ✓ Yes (with restrictions) |
| SDXL | SDXL License | ✓ Yes (with restrictions) |
| ControlNet | Apache 2.0 | ✓ Yes |
| OpenCV | Apache 2.0 | ✓ Yes |

**License Restrictions:**
- Cannot use for illegal activities
- Cannot use to harm individuals
- Must not misrepresent AI-generated content
- Some models require attribution

---

## 2. Security Architecture

### 2.1 Authentication Security

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         AUTHENTICATION FLOW                                  │
└─────────────────────────────────────────────────────────────────────────────┘

     User                    App                    Backend
       │                      │                        │
       │─── Login Request ───▶│                        │
       │   (email + password) │                        │
       │                      │─── POST /auth/login ──▶│
       │                      │    (HTTPS only)        │
       │                      │                        │── Verify credentials
       │                      │                        │   (bcrypt + pepper)
       │                      │                        │
       │                      │◀── JWT + Refresh ──────│
       │                      │    (HttpOnly cookie)   │
       │                      │                        │
       │◀── Login Success ────│                        │
       │                      │                        │

Token Structure:
┌─────────────────────────────────────────────────────────────────────────────┐
│ Access Token (JWT)                                                           │
├─────────────────────────────────────────────────────────────────────────────┤
│ Header: { "alg": "RS256", "typ": "JWT" }                                    │
│ Payload: {                                                                   │
│   "sub": "user_uuid",                                                       │
│   "email": "user@example.com",                                              │
│   "tier": "pro",                                                            │
│   "iat": 1704891600,                                                        │
│   "exp": 1704895200  // 1 hour                                             │
│ }                                                                           │
│ Signature: RSA-SHA256(header.payload, private_key)                          │
└─────────────────────────────────────────────────────────────────────────────┘
```

#### Password Requirements

```python
PASSWORD_REQUIREMENTS = {
    "min_length": 8,
    "max_length": 128,
    "require_uppercase": True,
    "require_lowercase": True,
    "require_digit": True,
    "require_special": False,  # Optional but encouraged
    "blocked_patterns": [
        "password",
        "123456",
        "qwerty",
        # Common weak passwords
    ],
    "hash_algorithm": "bcrypt",
    "bcrypt_rounds": 12,
    "use_pepper": True,  # Server-side secret
}
```

### 2.2 API Security

#### Rate Limiting

```python
RATE_LIMITS = {
    "auth": {
        "login": "5/minute",          # Brute force protection
        "register": "3/hour",         # Spam protection
        "password_reset": "3/hour",
    },
    "generation": {
        "free": "3/hour",
        "basic": "30/hour",
        "pro": "100/hour",
        "business": "500/hour",
    },
    "api": {
        "default": "100/minute",
        "gallery": "200/minute",
    }
}
```

#### Input Validation

```python
from pydantic import BaseModel, validator, constr
from typing import Optional

class GenerationRequest(BaseModel):
    upload_id: Optional[UUID]
    prompt: Optional[constr(min_length=1, max_length=500)]
    style: str

    @validator('style')
    def validate_style(cls, v):
        allowed = ['simple', 'detailed', 'cartoon', ...]
        if v not in allowed:
            raise ValueError(f'Invalid style: {v}')
        return v

    @validator('prompt')
    def sanitize_prompt(cls, v):
        if v:
            # Remove potential injection characters
            v = v.replace('<', '').replace('>', '')
            v = v.replace('{', '').replace('}', '')
            # Check for blocked content
            if contains_blocked_content(v):
                raise ValueError('Inappropriate content detected')
        return v
```

#### SQL Injection Prevention

```python
# ALWAYS use parameterized queries
# BAD (vulnerable):
# query = f"SELECT * FROM users WHERE email = '{email}'"

# GOOD (safe):
query = "SELECT * FROM users WHERE email = :email"
result = await db.execute(query, {"email": email})

# With SQLAlchemy ORM (inherently safe):
user = await db.query(User).filter(User.email == email).first()
```

### 2.3 Data Protection

#### Encryption Standards

| Data Type | At Rest | In Transit |
|-----------|---------|------------|
| Passwords | bcrypt (hashed, not encrypted) | TLS 1.3 |
| User data | AES-256 (optional) | TLS 1.3 |
| Images | None (public URLs) | TLS 1.3 |
| Payment tokens | Stored by provider | TLS 1.3 |
| API keys | AES-256 | TLS 1.3 |

#### S3 Security

```python
# Bucket policy - no public access by default
S3_BUCKET_POLICY = {
    "Version": "2012-10-17",
    "Statement": [
        {
            "Sid": "DenyPublicAccess",
            "Effect": "Deny",
            "Principal": "*",
            "Action": "s3:GetObject",
            "Resource": "arn:aws:s3:::colorcraft-*/*",
            "Condition": {
                "Bool": {
                    "aws:SecureTransport": "false"
                }
            }
        }
    ]
}

# All access via signed URLs
def generate_signed_url(key: str, expires_in: int = 3600) -> str:
    return s3_client.generate_presigned_url(
        'get_object',
        Params={'Bucket': bucket, 'Key': key},
        ExpiresIn=expires_in
    )
```

### 2.4 Content Security

#### Content Moderation Pipeline

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                       CONTENT MODERATION FLOW                                │
└─────────────────────────────────────────────────────────────────────────────┘

           ┌─────────────┐
           │ User Input  │
           │ (Image/Text)│
           └──────┬──────┘
                  │
                  ▼
    ┌─────────────────────────┐     ┌───────────────────┐
    │  Automated Screening    │────▶│  Block + Notify   │
    │  (CLIP/Text analysis)   │     │  User             │
    │  Threshold: 0.85        │     └───────────────────┘
    └─────────────┬───────────┘
                  │ PASS
                  ▼
    ┌─────────────────────────┐
    │  Generate Content       │
    └─────────────┬───────────┘
                  │
                  ▼
    ┌─────────────────────────┐     ┌───────────────────┐
    │  Output Screening       │────▶│  Regenerate with  │
    │  (Safety checker)       │     │  different seed   │
    └─────────────┬───────────┘     └───────────────────┘
                  │ PASS
                  ▼
    ┌─────────────────────────┐
    │  Deliver to User        │
    └─────────────────────────┘
```

#### Blocked Content Categories

```python
BLOCKED_CATEGORIES = [
    # Explicit content
    "nudity",
    "sexual_content",
    "adult_content",

    # Violence
    "graphic_violence",
    "gore",
    "weapons_in_violent_context",

    # Hate/Discrimination
    "hate_symbols",
    "discriminatory_content",
    "extremist_content",

    # Illegal
    "child_exploitation",  # Zero tolerance
    "illegal_activities",

    # Copyright (detected patterns)
    "disney_characters",  # Example - trademark protection
    "copyrighted_logos",
]
```

---

## 3. Privacy Compliance

### 3.1 GDPR Compliance

#### Data Subject Rights Implementation

| Right | Implementation |
|-------|----------------|
| Access | GET /users/me/data-export |
| Rectification | PATCH /users/me |
| Erasure | DELETE /users/me |
| Portability | GET /users/me/data-export (JSON) |
| Object to Processing | Settings → Marketing consent |

#### Data Processing Records

```python
DATA_PROCESSING_LOG = {
    "personal_data": {
        "email": {
            "purpose": "Account authentication, communication",
            "legal_basis": "Contract performance",
            "retention": "Until account deletion",
        },
        "display_name": {
            "purpose": "User identification in app",
            "legal_basis": "Contract performance",
            "retention": "Until account deletion",
        },
        "photos_uploaded": {
            "purpose": "Service delivery (line art generation)",
            "legal_basis": "Contract performance",
            "retention": "30 days after generation, or until user deletion",
        },
    },
    "analytics": {
        "usage_patterns": {
            "purpose": "Service improvement",
            "legal_basis": "Legitimate interest",
            "retention": "24 months (anonymized)",
        }
    }
}
```

### 3.2 CCPA Compliance

#### Required Disclosures

```markdown
## California Privacy Rights

If you are a California resident, you have the right to:

1. **Know** what personal information we collect
2. **Delete** your personal information
3. **Opt-out** of sale of personal information (we do not sell)
4. **Non-discrimination** for exercising your rights

To exercise these rights, contact: privacy@colorcraft.app
```

### 3.3 Privacy Policy Requirements

```markdown
# Privacy Policy Outline

1. Information We Collect
   - Account information (email, name)
   - Usage data (features used, generation history)
   - Device information (for support)
   - Payment information (via Apple/Google, not stored by us)

2. How We Use Information
   - Provide the service
   - Improve features
   - Customer support
   - Legal compliance

3. Information Sharing
   - Service providers (AWS, Stripe)
   - Legal requirements
   - Business transfers
   - NO selling of data

4. Data Security
   - Encryption in transit
   - Secure storage
   - Access controls

5. Your Rights
   - Access your data
   - Delete your account
   - Export your data
   - Opt-out of marketing

6. Children's Privacy
   - Not intended for children under 13
   - COPPA compliance

7. Contact Information
   - privacy@colorcraft.app
```

---

## 4. Payment Security

### 4.1 Apple IAP Security

```python
async def verify_apple_receipt(receipt_data: str) -> dict:
    """
    Verify Apple App Store receipt.
    NEVER trust client-side receipt validation.
    """
    # Always verify with Apple's servers
    APPLE_VERIFY_URL = "https://buy.itunes.apple.com/verifyReceipt"
    APPLE_SANDBOX_URL = "https://sandbox.itunes.apple.com/verifyReceipt"

    payload = {
        "receipt-data": receipt_data,
        "password": settings.APPLE_SHARED_SECRET,
        "exclude-old-transactions": True,
    }

    # Try production first
    async with httpx.AsyncClient() as client:
        response = await client.post(APPLE_VERIFY_URL, json=payload)
        result = response.json()

        # Status 21007 means it's a sandbox receipt
        if result.get("status") == 21007:
            response = await client.post(APPLE_SANDBOX_URL, json=payload)
            result = response.json()

    if result.get("status") != 0:
        raise PaymentVerificationError(f"Invalid receipt: {result}")

    return result
```

### 4.2 Google Play Security

```python
from google.oauth2 import service_account
from googleapiclient.discovery import build

async def verify_google_purchase(
    package_name: str,
    product_id: str,
    purchase_token: str,
) -> dict:
    """
    Verify Google Play purchase.
    """
    credentials = service_account.Credentials.from_service_account_file(
        settings.GOOGLE_SERVICE_ACCOUNT_KEY,
        scopes=['https://www.googleapis.com/auth/androidpublisher']
    )

    service = build('androidpublisher', 'v3', credentials=credentials)

    # For subscriptions
    result = service.purchases().subscriptions().get(
        packageName=package_name,
        subscriptionId=product_id,
        token=purchase_token
    ).execute()

    if result.get('paymentState') != 1:  # 1 = received
        raise PaymentVerificationError("Payment not received")

    return result
```

---

## 5. Infrastructure Security

### 5.1 Network Security

```yaml
# Security group configuration (AWS)

api_security_group:
  ingress:
    - port: 443
      source: "0.0.0.0/0"  # HTTPS from anywhere
    - port: 80
      source: "0.0.0.0/0"  # Redirect to HTTPS
  egress:
    - port: all
      destination: internal_vpc

database_security_group:
  ingress:
    - port: 5432
      source: api_security_group  # Only from API servers
  egress:
    - port: none

redis_security_group:
  ingress:
    - port: 6379
      source: api_security_group
      source: worker_security_group
  egress:
    - port: none

gpu_worker_security_group:
  ingress:
    - port: none  # No inbound
  egress:
    - port: 6379
      destination: redis_security_group
    - port: 443
      destination: s3_endpoint  # For uploads
```

### 5.2 Secrets Management

```python
# Use environment variables / secrets manager
# NEVER hardcode secrets

import os
from functools import lru_cache

class Settings:
    # Database
    DATABASE_URL: str = os.getenv("DATABASE_URL")

    # Auth
    JWT_SECRET_KEY: str = os.getenv("JWT_SECRET_KEY")
    JWT_ALGORITHM: str = "RS256"

    # Payment
    APPLE_SHARED_SECRET: str = os.getenv("APPLE_SHARED_SECRET")
    GOOGLE_SERVICE_ACCOUNT_KEY: str = os.getenv("GOOGLE_SERVICE_ACCOUNT_KEY")

    # Storage
    AWS_ACCESS_KEY_ID: str = os.getenv("AWS_ACCESS_KEY_ID")
    AWS_SECRET_ACCESS_KEY: str = os.getenv("AWS_SECRET_ACCESS_KEY")

    def __init__(self):
        # Validate all required secrets are present
        required = [
            "DATABASE_URL",
            "JWT_SECRET_KEY",
            "APPLE_SHARED_SECRET",
        ]
        missing = [s for s in required if not getattr(self, s)]
        if missing:
            raise ValueError(f"Missing required secrets: {missing}")

@lru_cache()
def get_settings() -> Settings:
    return Settings()
```

### 5.3 Logging Security

```python
import logging
from typing import Any

class SecureLogger:
    """Logger that redacts sensitive information."""

    REDACT_PATTERNS = [
        r"password['\"]?\s*[:=]\s*['\"]?[^'\"]+['\"]?",
        r"token['\"]?\s*[:=]\s*['\"]?[^'\"]+['\"]?",
        r"secret['\"]?\s*[:=]\s*['\"]?[^'\"]+['\"]?",
        r"api[_-]?key['\"]?\s*[:=]\s*['\"]?[^'\"]+['\"]?",
        r"\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}\b",  # Email
    ]

    def __init__(self, name: str):
        self.logger = logging.getLogger(name)

    def _redact(self, message: str) -> str:
        import re
        for pattern in self.REDACT_PATTERNS:
            message = re.sub(pattern, "[REDACTED]", message, flags=re.I)
        return message

    def info(self, message: str, **kwargs):
        self.logger.info(self._redact(message), **kwargs)

    def error(self, message: str, **kwargs):
        self.logger.error(self._redact(message), **kwargs)
```

---

## 6. Terms of Service Key Points

### 6.1 User Responsibilities

```markdown
## User Responsibilities

By using ColorCraft, you agree to:

1. **Ownership of Inputs**: You own or have rights to all images you upload
2. **Appropriate Use**: You will not upload illegal, harmful, or copyrighted content
3. **No Misrepresentation**: You will not claim AI-generated content as human-created when disclosure is required
4. **Account Security**: You are responsible for your account credentials
5. **Compliance**: You will comply with all applicable laws
```

### 6.2 Service Limitations

```markdown
## Service Limitations

1. **AI Accuracy**: Generated content may not always meet expectations
2. **Availability**: Service may experience downtime for maintenance
3. **Content Moderation**: We may remove content that violates our policies
4. **Feature Changes**: Features may change or be removed
5. **Credit Expiration**: Subscription credits reset monthly (do not roll over)
```

### 6.3 Intellectual Property

```markdown
## Intellectual Property

1. **Your Content**: You retain all rights to content you upload
2. **Generated Output**: You own outputs generated from your inputs
3. **Our Service**: ColorCraft name, logo, and code are our property
4. **License to Us**: You grant us license to process and store your content for service delivery
5. **Commercial Use**: Requires Business tier subscription
```

---

## 7. Compliance Checklist

### Pre-Launch

- [ ] Privacy policy published and accessible
- [ ] Terms of service published and accessible
- [ ] GDPR data processing records documented
- [ ] Apple IAP implementation reviewed
- [ ] Google Play Billing implementation reviewed
- [ ] Content moderation system tested
- [ ] Security penetration testing completed
- [ ] Data encryption verified
- [ ] Backup and recovery tested
- [ ] Incident response plan documented

### Ongoing

- [ ] Monthly security audits
- [ ] Quarterly penetration testing
- [ ] Privacy policy updates as needed
- [ ] User data requests handled within 30 days
- [ ] Security patches applied within 24-72 hours
- [ ] Access logs reviewed monthly
- [ ] Compliance training for team members

---

## 8. Incident Response Plan

### 8.1 Severity Levels

| Level | Description | Response Time | Example |
|-------|-------------|---------------|---------|
| P1 | Critical security breach | < 1 hour | Data breach, system compromise |
| P2 | Service outage | < 4 hours | API down, payment failure |
| P3 | Feature degradation | < 24 hours | Slow generation, minor bugs |
| P4 | Minor issue | < 72 hours | UI glitches, non-critical bugs |

### 8.2 Response Procedure

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                      INCIDENT RESPONSE FLOW                                  │
└─────────────────────────────────────────────────────────────────────────────┘

    DETECT                ASSESS              CONTAIN              RESOLVE
    ──────                ──────              ───────              ───────
┌────────────┐      ┌────────────┐      ┌────────────┐      ┌────────────┐
│ Monitoring │─────▶│ Determine  │─────▶│ Isolate    │─────▶│ Fix root   │
│ Alert      │      │ Severity   │      │ Affected   │      │ cause      │
│            │      │ Level      │      │ Systems    │      │            │
└────────────┘      └────────────┘      └────────────┘      └────────────┘
                          │                    │                    │
                          ▼                    ▼                    ▼
                    ┌────────────┐      ┌────────────┐      ┌────────────┐
                    │ Notify     │      │ Communicate│      │ Post-      │
                    │ Response   │      │ to Users   │      │ Mortem     │
                    │ Team       │      │ (if needed)│      │ Review     │
                    └────────────┘      └────────────┘      └────────────┘
```

### 8.3 Communication Templates

#### Data Breach Notification (if required)

```markdown
Subject: Important Security Notice from ColorCraft

Dear [User],

We are writing to inform you of a security incident that may have affected your account.

**What happened:**
[Brief description]

**What information was involved:**
[List of affected data]

**What we are doing:**
[Steps taken]

**What you can do:**
- Change your password
- Monitor your accounts
- [Additional recommendations]

**For more information:**
Contact our security team at security@colorcraft.app

We sincerely apologize for any inconvenience.

The ColorCraft Team
```
