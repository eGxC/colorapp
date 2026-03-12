# ColorCraft - Data Models & Database Schema

Version: 1.0.0
Date: January 2025
Database: PostgreSQL 15

---

## 1. Entity Relationship Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         ENTITY RELATIONSHIP DIAGRAM                          │
└─────────────────────────────────────────────────────────────────────────────┘

┌─────────────────┐       ┌─────────────────┐       ┌─────────────────┐
│      User       │       │   Subscription  │       │   CreditPack    │
├─────────────────┤       ├─────────────────┤       ├─────────────────┤
│ id (PK)         │──┐    │ id (PK)         │       │ id (PK)         │
│ email           │  │    │ user_id (FK)    │───────│ name            │
│ password_hash   │  │    │ plan_id         │       │ credits         │
│ display_name    │  │    │ status          │       │ price_cents     │
│ avatar_url      │  │    │ current_period_ │       │ ...             │
│ credits         │  │    │ ...             │       └─────────────────┘
│ ...             │  │    └─────────────────┘
└─────────────────┘  │
         │           │
         │           │    ┌─────────────────┐       ┌─────────────────┐
         │           └───▶│    ImageJob     │       │  GeneratedAsset │
         │                ├─────────────────┤       ├─────────────────┤
         │                │ id (PK)         │       │ id (PK)         │
         └───────────────▶│ user_id (FK)    │──────▶│ job_id (FK)     │
                          │ source_type     │       │ user_id (FK)    │
         ┌───────────────▶│ style           │       │ folder_id (FK)  │──┐
         │                │ status          │       │ storage_key     │  │
         │                │ ...             │       │ ...             │  │
         │                └─────────────────┘       └─────────────────┘  │
         │                                                    ▲          │
         │                                                    │          │
┌────────┴────────┐       ┌─────────────────┐       ┌────────┴────────┐ │
│    UsageLog     │       │     Export      │       │     Folder      │◀┘
├─────────────────┤       ├─────────────────┤       ├─────────────────┤
│ id (PK)         │       │ id (PK)         │       │ id (PK)         │
│ user_id (FK)    │       │ user_id (FK)    │       │ user_id (FK)    │
│ action_type     │       │ asset_id (FK)   │       │ name            │
│ credits_delta   │       │ format          │       │ ...             │
│ ...             │       │ status          │       └─────────────────┘
└─────────────────┘       │ ...             │
                          └─────────────────┘

┌─────────────────┐       ┌─────────────────┐       ┌─────────────────┐
│  DeviceSession  │       │   Notification  │       │ PushToken       │
├─────────────────┤       ├─────────────────┤       ├─────────────────┤
│ id (PK)         │       │ id (PK)         │       │ id (PK)         │
│ user_id (FK)    │       │ user_id (FK)    │       │ user_id (FK)    │
│ device_id       │       │ type            │       │ platform        │
│ refresh_token   │       │ title           │       │ token           │
│ ...             │       │ body            │       │ ...             │
└─────────────────┘       │ ...             │       └─────────────────┘
                          └─────────────────┘
```

---

## 2. Core Data Models

### 2.1 User

```sql
CREATE TABLE users (
    -- Primary Key
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    -- Authentication
    email VARCHAR(255) NOT NULL UNIQUE,
    email_verified BOOLEAN DEFAULT FALSE,
    password_hash VARCHAR(255),  -- NULL for social-only accounts

    -- Profile
    display_name VARCHAR(100) NOT NULL,
    avatar_url TEXT,

    -- Credits & Subscription
    credits INTEGER NOT NULL DEFAULT 3,
    subscription_tier VARCHAR(20) DEFAULT 'free',  -- free, basic, pro, business

    -- Storage
    storage_used_bytes BIGINT DEFAULT 0,

    -- Status
    status VARCHAR(20) DEFAULT 'active',  -- active, suspended, deleted

    -- Preferences (JSONB for flexibility)
    preferences JSONB DEFAULT '{
        "notifications_enabled": true,
        "email_marketing": false,
        "default_style": "detailed",
        "theme": "system"
    }'::jsonb,

    -- OAuth Providers
    google_id VARCHAR(255) UNIQUE,
    apple_id VARCHAR(255) UNIQUE,
    facebook_id VARCHAR(255) UNIQUE,

    -- Engagement
    last_active_at TIMESTAMP WITH TIME ZONE,
    login_streak INTEGER DEFAULT 0,
    last_daily_bonus_at DATE,

    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    deleted_at TIMESTAMP WITH TIME ZONE
);

-- Indexes
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_google_id ON users(google_id) WHERE google_id IS NOT NULL;
CREATE INDEX idx_users_apple_id ON users(apple_id) WHERE apple_id IS NOT NULL;
CREATE INDEX idx_users_subscription_tier ON users(subscription_tier);
CREATE INDEX idx_users_last_active ON users(last_active_at);
```

**Python Model (SQLAlchemy):**

```python
from sqlalchemy import Column, String, Integer, Boolean, BigInteger, JSON
from sqlalchemy.dialects.postgresql import UUID, TIMESTAMP
from sqlalchemy.orm import relationship
import uuid

class User(Base):
    __tablename__ = "users"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)

    # Authentication
    email = Column(String(255), unique=True, nullable=False, index=True)
    email_verified = Column(Boolean, default=False)
    password_hash = Column(String(255), nullable=True)

    # Profile
    display_name = Column(String(100), nullable=False)
    avatar_url = Column(String, nullable=True)

    # Credits & Subscription
    credits = Column(Integer, nullable=False, default=3)
    subscription_tier = Column(String(20), default="free")

    # Storage
    storage_used_bytes = Column(BigInteger, default=0)

    # Status
    status = Column(String(20), default="active")

    # Preferences
    preferences = Column(JSON, default={
        "notifications_enabled": True,
        "email_marketing": False,
        "default_style": "detailed",
        "theme": "system"
    })

    # OAuth
    google_id = Column(String(255), unique=True, nullable=True)
    apple_id = Column(String(255), unique=True, nullable=True)
    facebook_id = Column(String(255), unique=True, nullable=True)

    # Engagement
    last_active_at = Column(TIMESTAMP(timezone=True), nullable=True)
    login_streak = Column(Integer, default=0)
    last_daily_bonus_at = Column(Date, nullable=True)

    # Timestamps
    created_at = Column(TIMESTAMP(timezone=True), server_default=func.now())
    updated_at = Column(TIMESTAMP(timezone=True), onupdate=func.now())
    deleted_at = Column(TIMESTAMP(timezone=True), nullable=True)

    # Relationships
    jobs = relationship("ImageJob", back_populates="user")
    assets = relationship("GeneratedAsset", back_populates="user")
    subscriptions = relationship("Subscription", back_populates="user")
    usage_logs = relationship("UsageLog", back_populates="user")
    folders = relationship("Folder", back_populates="user")
```

---

### 2.2 ImageJob

```sql
CREATE TYPE job_status AS ENUM (
    'pending',
    'queued',
    'processing',
    'completed',
    'failed',
    'cancelled'
);

CREATE TYPE source_type AS ENUM (
    'image_upload',
    'text_prompt',
    'asset_transform'
);

CREATE TABLE image_jobs (
    -- Primary Key
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    -- References
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    -- Source
    source_type source_type NOT NULL,
    source_upload_id UUID,  -- For image_upload
    source_asset_id UUID,   -- For asset_transform
    source_prompt TEXT,     -- For text_prompt (max 500 chars)
    source_url TEXT,        -- S3 URL of source

    -- Generation Config
    style VARCHAR(50) NOT NULL,
    options JSONB DEFAULT '{}'::jsonb,
    -- Example options:
    -- {
    --   "output_resolution": 2048,
    --   "add_margins": true,
    --   "palette_size": 12  // for CBN
    -- }

    -- Status & Progress
    status job_status DEFAULT 'pending',
    progress DECIMAL(5,4) DEFAULT 0,  -- 0.0000 to 1.0000
    current_step VARCHAR(100),
    error_code VARCHAR(50),
    error_message TEXT,

    -- Billing
    credits_charged INTEGER NOT NULL DEFAULT 0,
    credits_refunded INTEGER DEFAULT 0,

    -- Queue Management
    priority INTEGER DEFAULT 1,  -- Higher = more priority
    queue_position INTEGER,
    worker_id VARCHAR(100),

    -- Result
    result_asset_id UUID,  -- Set on completion

    -- Timing
    queued_at TIMESTAMP WITH TIME ZONE,
    started_at TIMESTAMP WITH TIME ZONE,
    completed_at TIMESTAMP WITH TIME ZONE,

    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes
CREATE INDEX idx_jobs_user_id ON image_jobs(user_id);
CREATE INDEX idx_jobs_status ON image_jobs(status);
CREATE INDEX idx_jobs_user_status ON image_jobs(user_id, status);
CREATE INDEX idx_jobs_queued ON image_jobs(status, priority DESC, created_at)
    WHERE status IN ('pending', 'queued');
CREATE INDEX idx_jobs_created ON image_jobs(created_at DESC);
```

**Python Model:**

```python
from sqlalchemy import Column, String, Integer, Numeric, ForeignKey, Enum, Text
from sqlalchemy.dialects.postgresql import UUID, TIMESTAMP, JSONB
import enum

class JobStatus(enum.Enum):
    PENDING = "pending"
    QUEUED = "queued"
    PROCESSING = "processing"
    COMPLETED = "completed"
    FAILED = "failed"
    CANCELLED = "cancelled"

class SourceType(enum.Enum):
    IMAGE_UPLOAD = "image_upload"
    TEXT_PROMPT = "text_prompt"
    ASSET_TRANSFORM = "asset_transform"

class ImageJob(Base):
    __tablename__ = "image_jobs"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)

    # References
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)

    # Source
    source_type = Column(Enum(SourceType), nullable=False)
    source_upload_id = Column(UUID(as_uuid=True), nullable=True)
    source_asset_id = Column(UUID(as_uuid=True), nullable=True)
    source_prompt = Column(Text, nullable=True)
    source_url = Column(String, nullable=True)

    # Generation Config
    style = Column(String(50), nullable=False)
    options = Column(JSONB, default={})

    # Status & Progress
    status = Column(Enum(JobStatus), default=JobStatus.PENDING)
    progress = Column(Numeric(5, 4), default=0)
    current_step = Column(String(100), nullable=True)
    error_code = Column(String(50), nullable=True)
    error_message = Column(Text, nullable=True)

    # Billing
    credits_charged = Column(Integer, nullable=False, default=0)
    credits_refunded = Column(Integer, default=0)

    # Queue Management
    priority = Column(Integer, default=1)
    queue_position = Column(Integer, nullable=True)
    worker_id = Column(String(100), nullable=True)

    # Result
    result_asset_id = Column(UUID(as_uuid=True), nullable=True)

    # Timing
    queued_at = Column(TIMESTAMP(timezone=True), nullable=True)
    started_at = Column(TIMESTAMP(timezone=True), nullable=True)
    completed_at = Column(TIMESTAMP(timezone=True), nullable=True)

    # Timestamps
    created_at = Column(TIMESTAMP(timezone=True), server_default=func.now())
    updated_at = Column(TIMESTAMP(timezone=True), onupdate=func.now())

    # Relationships
    user = relationship("User", back_populates="jobs")
    result_asset = relationship("GeneratedAsset", foreign_keys=[result_asset_id])
```

---

### 2.3 GeneratedAsset

```sql
CREATE TABLE generated_assets (
    -- Primary Key
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    -- References
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    job_id UUID NOT NULL REFERENCES image_jobs(id) ON DELETE SET NULL,
    folder_id UUID REFERENCES folders(id) ON DELETE SET NULL,

    -- Metadata
    name VARCHAR(200),
    source_type source_type NOT NULL,
    source_prompt TEXT,  -- Copied for reference
    style VARCHAR(50) NOT NULL,

    -- Storage
    storage_bucket VARCHAR(100) NOT NULL,
    storage_key VARCHAR(500) NOT NULL,  -- S3 key
    preview_key VARCHAR(500),           -- Thumbnail key

    -- Image Properties
    width INTEGER NOT NULL,
    height INTEGER NOT NULL,
    format VARCHAR(20) NOT NULL,  -- png, jpeg
    size_bytes BIGINT NOT NULL,

    -- User Organization
    is_favorite BOOLEAN DEFAULT FALSE,
    display_order INTEGER DEFAULT 0,

    -- Generation Metadata
    generation_metadata JSONB DEFAULT '{}'::jsonb,
    -- Example:
    -- {
    --   "model_version": "1.0.0",
    --   "generation_time_ms": 18500,
    --   "seed": 12345
    -- }

    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    deleted_at TIMESTAMP WITH TIME ZONE
);

-- Indexes
CREATE INDEX idx_assets_user_id ON generated_assets(user_id);
CREATE INDEX idx_assets_folder ON generated_assets(folder_id);
CREATE INDEX idx_assets_user_folder ON generated_assets(user_id, folder_id);
CREATE INDEX idx_assets_user_favorite ON generated_assets(user_id, is_favorite) WHERE is_favorite = TRUE;
CREATE INDEX idx_assets_created ON generated_assets(user_id, created_at DESC);
CREATE INDEX idx_assets_storage ON generated_assets(storage_bucket, storage_key);
```

**Python Model:**

```python
class GeneratedAsset(Base):
    __tablename__ = "generated_assets"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)

    # References
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    job_id = Column(UUID(as_uuid=True), ForeignKey("image_jobs.id", ondelete="SET NULL"), nullable=True)
    folder_id = Column(UUID(as_uuid=True), ForeignKey("folders.id", ondelete="SET NULL"), nullable=True)

    # Metadata
    name = Column(String(200), nullable=True)
    source_type = Column(Enum(SourceType), nullable=False)
    source_prompt = Column(Text, nullable=True)
    style = Column(String(50), nullable=False)

    # Storage
    storage_bucket = Column(String(100), nullable=False)
    storage_key = Column(String(500), nullable=False)
    preview_key = Column(String(500), nullable=True)

    # Image Properties
    width = Column(Integer, nullable=False)
    height = Column(Integer, nullable=False)
    format = Column(String(20), nullable=False)
    size_bytes = Column(BigInteger, nullable=False)

    # User Organization
    is_favorite = Column(Boolean, default=False)
    display_order = Column(Integer, default=0)

    # Generation Metadata
    generation_metadata = Column(JSONB, default={})

    # Timestamps
    created_at = Column(TIMESTAMP(timezone=True), server_default=func.now())
    updated_at = Column(TIMESTAMP(timezone=True), onupdate=func.now())
    deleted_at = Column(TIMESTAMP(timezone=True), nullable=True)

    # Relationships
    user = relationship("User", back_populates="assets")
    job = relationship("ImageJob")
    folder = relationship("Folder", back_populates="assets")
```

---

### 2.4 Subscription

```sql
CREATE TYPE subscription_status AS ENUM (
    'active',
    'past_due',
    'cancelled',
    'expired',
    'trial'
);

CREATE TYPE payment_provider AS ENUM (
    'apple',
    'google',
    'stripe'
);

CREATE TABLE subscriptions (
    -- Primary Key
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    -- References
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,

    -- Plan Details
    plan_id VARCHAR(50) NOT NULL,  -- basic_monthly, pro_yearly, etc.
    tier VARCHAR(20) NOT NULL,     -- basic, pro, business
    interval VARCHAR(20) NOT NULL,  -- month, year

    -- Status
    status subscription_status DEFAULT 'active',

    -- Billing Period
    current_period_start TIMESTAMP WITH TIME ZONE NOT NULL,
    current_period_end TIMESTAMP WITH TIME ZONE NOT NULL,

    -- Auto-renewal
    auto_renew BOOLEAN DEFAULT TRUE,
    cancel_at_period_end BOOLEAN DEFAULT FALSE,
    cancelled_at TIMESTAMP WITH TIME ZONE,
    cancellation_reason TEXT,

    -- Payment Provider
    provider payment_provider NOT NULL,
    provider_subscription_id VARCHAR(255),  -- External subscription ID
    provider_customer_id VARCHAR(255),

    -- Trial
    trial_start TIMESTAMP WITH TIME ZONE,
    trial_end TIMESTAMP WITH TIME ZONE,

    -- Monthly Credits
    credits_allocated INTEGER NOT NULL,
    credits_used_this_period INTEGER DEFAULT 0,

    -- Pricing (for records)
    price_cents INTEGER NOT NULL,
    currency VARCHAR(3) DEFAULT 'USD',

    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes
CREATE INDEX idx_subs_user_id ON subscriptions(user_id);
CREATE INDEX idx_subs_status ON subscriptions(status);
CREATE INDEX idx_subs_provider ON subscriptions(provider, provider_subscription_id);
CREATE INDEX idx_subs_period_end ON subscriptions(current_period_end);

-- Only one active subscription per user
CREATE UNIQUE INDEX idx_subs_user_active ON subscriptions(user_id)
    WHERE status IN ('active', 'trial', 'past_due');
```

**Python Model:**

```python
class SubscriptionStatus(enum.Enum):
    ACTIVE = "active"
    PAST_DUE = "past_due"
    CANCELLED = "cancelled"
    EXPIRED = "expired"
    TRIAL = "trial"

class PaymentProvider(enum.Enum):
    APPLE = "apple"
    GOOGLE = "google"
    STRIPE = "stripe"

class Subscription(Base):
    __tablename__ = "subscriptions"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)

    # References
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)

    # Plan Details
    plan_id = Column(String(50), nullable=False)
    tier = Column(String(20), nullable=False)
    interval = Column(String(20), nullable=False)

    # Status
    status = Column(Enum(SubscriptionStatus), default=SubscriptionStatus.ACTIVE)

    # Billing Period
    current_period_start = Column(TIMESTAMP(timezone=True), nullable=False)
    current_period_end = Column(TIMESTAMP(timezone=True), nullable=False)

    # Auto-renewal
    auto_renew = Column(Boolean, default=True)
    cancel_at_period_end = Column(Boolean, default=False)
    cancelled_at = Column(TIMESTAMP(timezone=True), nullable=True)
    cancellation_reason = Column(Text, nullable=True)

    # Payment Provider
    provider = Column(Enum(PaymentProvider), nullable=False)
    provider_subscription_id = Column(String(255), nullable=True)
    provider_customer_id = Column(String(255), nullable=True)

    # Trial
    trial_start = Column(TIMESTAMP(timezone=True), nullable=True)
    trial_end = Column(TIMESTAMP(timezone=True), nullable=True)

    # Monthly Credits
    credits_allocated = Column(Integer, nullable=False)
    credits_used_this_period = Column(Integer, default=0)

    # Pricing
    price_cents = Column(Integer, nullable=False)
    currency = Column(String(3), default="USD")

    # Timestamps
    created_at = Column(TIMESTAMP(timezone=True), server_default=func.now())
    updated_at = Column(TIMESTAMP(timezone=True), onupdate=func.now())

    # Relationships
    user = relationship("User", back_populates="subscriptions")
```

---

### 2.5 UsageLog

```sql
CREATE TYPE usage_action AS ENUM (
    'generation',
    'export',
    'daily_bonus',
    'streak_bonus',
    'referral_bonus',
    'purchase',
    'subscription_credit',
    'refund',
    'admin_adjustment'
);

CREATE TABLE usage_logs (
    -- Primary Key
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    -- References
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    job_id UUID REFERENCES image_jobs(id) ON DELETE SET NULL,
    subscription_id UUID REFERENCES subscriptions(id) ON DELETE SET NULL,

    -- Action
    action_type usage_action NOT NULL,
    description TEXT,

    -- Credit Change
    credits_delta INTEGER NOT NULL,  -- Positive for earn, negative for spend
    credits_before INTEGER NOT NULL,
    credits_after INTEGER NOT NULL,

    -- Metadata
    metadata JSONB DEFAULT '{}'::jsonb,
    -- Example:
    -- {
    --   "style": "detailed",
    --   "purchase_id": "...",
    --   "streak_days": 7
    -- }

    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes
CREATE INDEX idx_usage_user_id ON usage_logs(user_id);
CREATE INDEX idx_usage_user_date ON usage_logs(user_id, created_at DESC);
CREATE INDEX idx_usage_action ON usage_logs(action_type);
CREATE INDEX idx_usage_date_range ON usage_logs(created_at);

-- Partitioning by month for large tables
-- CREATE TABLE usage_logs_2025_01 PARTITION OF usage_logs
--     FOR VALUES FROM ('2025-01-01') TO ('2025-02-01');
```

**Python Model:**

```python
class UsageAction(enum.Enum):
    GENERATION = "generation"
    EXPORT = "export"
    DAILY_BONUS = "daily_bonus"
    STREAK_BONUS = "streak_bonus"
    REFERRAL_BONUS = "referral_bonus"
    PURCHASE = "purchase"
    SUBSCRIPTION_CREDIT = "subscription_credit"
    REFUND = "refund"
    ADMIN_ADJUSTMENT = "admin_adjustment"

class UsageLog(Base):
    __tablename__ = "usage_logs"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)

    # References
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    job_id = Column(UUID(as_uuid=True), ForeignKey("image_jobs.id", ondelete="SET NULL"), nullable=True)
    subscription_id = Column(UUID(as_uuid=True), ForeignKey("subscriptions.id", ondelete="SET NULL"), nullable=True)

    # Action
    action_type = Column(Enum(UsageAction), nullable=False)
    description = Column(Text, nullable=True)

    # Credit Change
    credits_delta = Column(Integer, nullable=False)
    credits_before = Column(Integer, nullable=False)
    credits_after = Column(Integer, nullable=False)

    # Metadata
    metadata = Column(JSONB, default={})

    # Timestamps
    created_at = Column(TIMESTAMP(timezone=True), server_default=func.now())

    # Relationships
    user = relationship("User", back_populates="usage_logs")
```

---

## 3. Supporting Models

### 3.1 Folder

```sql
CREATE TABLE folders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name VARCHAR(100) NOT NULL,
    display_order INTEGER DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_folders_user ON folders(user_id);
CREATE UNIQUE INDEX idx_folders_user_name ON folders(user_id, name);
```

### 3.2 DeviceSession

```sql
CREATE TABLE device_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    device_id VARCHAR(255) NOT NULL,
    device_name VARCHAR(200),
    platform VARCHAR(20) NOT NULL,  -- ios, android, web
    app_version VARCHAR(20),
    refresh_token_hash VARCHAR(255) NOT NULL,
    last_active_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    revoked_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_sessions_user ON device_sessions(user_id);
CREATE INDEX idx_sessions_device ON device_sessions(device_id);
CREATE UNIQUE INDEX idx_sessions_user_device ON device_sessions(user_id, device_id)
    WHERE revoked_at IS NULL;
```

### 3.3 PushToken

```sql
CREATE TABLE push_tokens (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    device_id VARCHAR(255) NOT NULL,
    platform VARCHAR(20) NOT NULL,  -- ios, android
    token TEXT NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_push_user ON push_tokens(user_id);
CREATE UNIQUE INDEX idx_push_token ON push_tokens(token);
```

### 3.4 Export

```sql
CREATE TABLE exports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    asset_id UUID NOT NULL REFERENCES generated_assets(id) ON DELETE CASCADE,
    format VARCHAR(20) NOT NULL,  -- png, jpeg, svg, pdf
    status VARCHAR(20) DEFAULT 'pending',  -- pending, processing, completed, failed
    options JSONB DEFAULT '{}'::jsonb,
    storage_key VARCHAR(500),
    size_bytes BIGINT,
    download_count INTEGER DEFAULT 0,
    expires_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_exports_user ON exports(user_id);
CREATE INDEX idx_exports_asset ON exports(asset_id);
```

---

## 4. Database Constraints

### 4.1 Check Constraints

```sql
-- User credits cannot go negative
ALTER TABLE users ADD CONSTRAINT chk_users_credits_positive
    CHECK (credits >= 0);

-- Storage used cannot be negative
ALTER TABLE users ADD CONSTRAINT chk_users_storage_positive
    CHECK (storage_used_bytes >= 0);

-- Job progress must be between 0 and 1
ALTER TABLE image_jobs ADD CONSTRAINT chk_jobs_progress_range
    CHECK (progress >= 0 AND progress <= 1);

-- Asset dimensions must be positive
ALTER TABLE generated_assets ADD CONSTRAINT chk_assets_dimensions_positive
    CHECK (width > 0 AND height > 0 AND size_bytes > 0);

-- Usage log credits_after must match calculation
ALTER TABLE usage_logs ADD CONSTRAINT chk_usage_credits_math
    CHECK (credits_after = credits_before + credits_delta);
```

### 4.2 Triggers

```sql
-- Update user's updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_jobs_updated_at BEFORE UPDATE ON image_jobs
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Update user storage when asset created/deleted
CREATE OR REPLACE FUNCTION update_user_storage()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE users SET storage_used_bytes = storage_used_bytes + NEW.size_bytes
        WHERE id = NEW.user_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE users SET storage_used_bytes = storage_used_bytes - OLD.size_bytes
        WHERE id = OLD.user_id;
    END IF;
    RETURN NULL;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_storage_on_asset_change
    AFTER INSERT OR DELETE ON generated_assets
    FOR EACH ROW EXECUTE FUNCTION update_user_storage();
```

---

## 5. Migration Strategy

### 5.1 Alembic Migration Example

```python
# migrations/versions/001_initial_schema.py

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

def upgrade():
    # Create enum types
    op.execute("CREATE TYPE job_status AS ENUM ('pending', 'queued', 'processing', 'completed', 'failed', 'cancelled')")
    op.execute("CREATE TYPE source_type AS ENUM ('image_upload', 'text_prompt', 'asset_transform')")
    op.execute("CREATE TYPE subscription_status AS ENUM ('active', 'past_due', 'cancelled', 'expired', 'trial')")
    op.execute("CREATE TYPE payment_provider AS ENUM ('apple', 'google', 'stripe')")
    op.execute("CREATE TYPE usage_action AS ENUM ('generation', 'export', 'daily_bonus', 'streak_bonus', 'referral_bonus', 'purchase', 'subscription_credit', 'refund', 'admin_adjustment')")

    # Create users table
    op.create_table(
        'users',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column('email', sa.String(255), unique=True, nullable=False),
        # ... rest of columns
    )

    # Create other tables...

def downgrade():
    op.drop_table('usage_logs')
    op.drop_table('exports')
    op.drop_table('subscriptions')
    op.drop_table('generated_assets')
    op.drop_table('image_jobs')
    op.drop_table('folders')
    op.drop_table('device_sessions')
    op.drop_table('push_tokens')
    op.drop_table('users')

    op.execute("DROP TYPE usage_action")
    op.execute("DROP TYPE payment_provider")
    op.execute("DROP TYPE subscription_status")
    op.execute("DROP TYPE source_type")
    op.execute("DROP TYPE job_status")
```

---

## 6. Performance Considerations

### 6.1 Partitioning Strategy

```sql
-- Partition usage_logs by month
CREATE TABLE usage_logs (
    -- ... columns ...
) PARTITION BY RANGE (created_at);

-- Create partitions
CREATE TABLE usage_logs_2025_01 PARTITION OF usage_logs
    FOR VALUES FROM ('2025-01-01') TO ('2025-02-01');

CREATE TABLE usage_logs_2025_02 PARTITION OF usage_logs
    FOR VALUES FROM ('2025-02-01') TO ('2025-03-01');

-- Auto-create future partitions with pg_partman
```

### 6.2 Read Replicas

For gallery reads and analytics:
- Primary: All writes
- Read replica 1: Gallery queries
- Read replica 2: Analytics/reporting

### 6.3 Connection Pooling

```python
# Using asyncpg with connection pool
DATABASE_URL = "postgresql+asyncpg://user:pass@host:5432/colorcraft"

engine = create_async_engine(
    DATABASE_URL,
    pool_size=20,
    max_overflow=10,
    pool_timeout=30,
    pool_recycle=1800,
)
```
