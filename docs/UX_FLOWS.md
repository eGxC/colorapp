# ColorCraft - UX Flow Specification

Version: 1.0.0
Date: January 2025

---

## 1. Screen Inventory

### 1.1 Complete Screen List

| ID | Screen Name | Description | Auth Required |
|----|-------------|-------------|---------------|
| S01 | Splash | App launch animation | No |
| S02 | Onboarding 1 | Feature introduction (Photo to Art) | No |
| S03 | Onboarding 2 | Feature introduction (Text to Art) | No |
| S04 | Onboarding 3 | Feature introduction (Print & Share) | No |
| S05 | Auth Gate | Sign in / Sign up options | No |
| S06 | Sign In | Email/password or social login | No |
| S07 | Sign Up | Registration form | No |
| S08 | Home | Main dashboard | Yes |
| S09 | Photo Picker | Camera/gallery selection | Yes |
| S10 | Style Selector | Choose conversion style | Yes |
| S11 | Generation Loading | Progress indicator | Yes |
| S12 | Result Preview | View generated image | Yes |
| S13 | Text Prompt | Enter text description | Yes |
| S14 | Gallery | User's created images | Yes |
| S15 | Image Detail | Full view of single image | Yes |
| S16 | Export Options | Format/size selection | Yes |
| S17 | Share Sheet | Social sharing options | Yes |
| S18 | Subscription | Plan selection | Yes |
| S19 | Credits Store | Buy credit packs | Yes |
| S20 | Settings | App preferences | Yes |
| S21 | Profile | User account details | Yes |
| S22 | Edit Image | Basic adjustments | Yes |
| S23 | Color-by-Number | CBN generation | Yes |
| S24 | Templates | Pre-made templates | Yes |
| S25 | Folder Manager | Organize galleries | Yes |

---

## 2. Navigation Architecture

### 2.1 Navigation Structure

```
┌──────────────────────────────────────────────────────────────────┐
│                        ROOT NAVIGATOR                             │
├──────────────────────────────────────────────────────────────────┤
│  Splash → [Onboarding Flow] → [Auth Flow] → [Main App]           │
└──────────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────────┐
│                      MAIN APP (Bottom Tab)                        │
├────────────┬────────────┬────────────┬────────────┬──────────────┤
│   Create   │  Gallery   │  Templates │   Store    │   Profile    │
│   (Tab 1)  │  (Tab 2)   │  (Tab 3)   │  (Tab 4)   │   (Tab 5)    │
└─────┬──────┴─────┬──────┴─────┬──────┴─────┬──────┴──────┬───────┘
      │            │            │            │             │
      ▼            ▼            ▼            ▼             ▼
   [Create     [Gallery     [Template   [Store        [Profile
    Stack]      Stack]       Stack]      Stack]        Stack]
```

### 2.2 Stack Definitions

#### Create Stack
```
Home (Create Tab)
  ├── Photo Picker (modal)
  │     └── Style Selector (push)
  │           └── Generation Loading (replace)
  │                 └── Result Preview (replace)
  │                       ├── Export Options (modal)
  │                       ├── Share Sheet (modal)
  │                       └── Edit Image (push)
  ├── Text Prompt (push)
  │     └── Style Selector (push)
  │           └── ... (same as above)
  └── Color-by-Number (push)
        └── ... (same flow)
```

#### Gallery Stack
```
Gallery List
  └── Image Detail (push)
        ├── Export Options (modal)
        ├── Share Sheet (modal)
        ├── Edit Image (push)
        └── Delete Confirmation (dialog)
```

#### Store Stack
```
Store Home
  ├── Subscription Plans (push)
  │     └── Payment Sheet (modal)
  └── Credit Packs (push)
        └── Payment Sheet (modal)
```

---

## 3. Detailed UX Flows

### 3.1 Flow 1: Create Coloring Page from Photo

#### State Machine

```
┌─────────────────────────────────────────────────────────────────┐
│                    PHOTO CREATION STATE MACHINE                  │
└─────────────────────────────────────────────────────────────────┘

States:
  [IDLE] → [SOURCE_SELECTING] → [PHOTO_CAPTURED] → [STYLE_SELECTING]
        → [GENERATING] → [PREVIEW] → [EXPORTING] → [COMPLETE]

Transitions:
┌────────────────────┬─────────────────────┬─────────────────────┐
│ Current State      │ Event               │ Next State          │
├────────────────────┼─────────────────────┼─────────────────────┤
│ IDLE               │ tap_create_photo    │ SOURCE_SELECTING    │
│ SOURCE_SELECTING   │ select_camera       │ CAMERA_ACTIVE       │
│ SOURCE_SELECTING   │ select_gallery      │ GALLERY_PICKER      │
│ SOURCE_SELECTING   │ cancel              │ IDLE                │
│ CAMERA_ACTIVE      │ capture_photo       │ PHOTO_CAPTURED      │
│ CAMERA_ACTIVE      │ cancel              │ SOURCE_SELECTING    │
│ GALLERY_PICKER     │ select_image        │ PHOTO_CAPTURED      │
│ GALLERY_PICKER     │ cancel              │ SOURCE_SELECTING    │
│ PHOTO_CAPTURED     │ confirm             │ STYLE_SELECTING     │
│ PHOTO_CAPTURED     │ retake              │ SOURCE_SELECTING    │
│ STYLE_SELECTING    │ select_style        │ GENERATING          │
│ STYLE_SELECTING    │ back                │ PHOTO_CAPTURED      │
│ GENERATING         │ success             │ PREVIEW             │
│ GENERATING         │ failure             │ ERROR               │
│ GENERATING         │ cancel              │ STYLE_SELECTING     │
│ ERROR              │ retry               │ GENERATING          │
│ ERROR              │ dismiss             │ STYLE_SELECTING     │
│ PREVIEW            │ save                │ SAVING              │
│ PREVIEW            │ share               │ SHARING             │
│ PREVIEW            │ export              │ EXPORTING           │
│ PREVIEW            │ regenerate          │ GENERATING          │
│ PREVIEW            │ discard             │ IDLE                │
│ SAVING             │ success             │ COMPLETE            │
│ EXPORTING          │ success             │ COMPLETE            │
│ SHARING            │ success             │ COMPLETE            │
│ COMPLETE           │ done                │ IDLE                │
│ COMPLETE           │ create_another      │ IDLE                │
└────────────────────┴─────────────────────┴─────────────────────┘
```

#### Screen Flow Detail

**Screen: Photo Picker (S09)**
```
┌─────────────────────────────────────┐
│ ← Back                     Credits: 5│
├─────────────────────────────────────┤
│                                     │
│    ┌───────────────────────────┐    │
│    │                           │    │
│    │       [Camera Icon]       │    │
│    │       Take Photo          │    │
│    │                           │    │
│    └───────────────────────────┘    │
│                                     │
│    ┌───────────────────────────┐    │
│    │                           │    │
│    │       [Gallery Icon]      │    │
│    │     Choose from Library   │    │
│    │                           │    │
│    └───────────────────────────┘    │
│                                     │
│    ─────────── or ───────────       │
│                                     │
│    Recent Photos:                   │
│    ┌─────┬─────┬─────┬─────┐       │
│    │ img │ img │ img │ img │       │
│    └─────┴─────┴─────┴─────┘       │
│    ┌─────┬─────┬─────┬─────┐       │
│    │ img │ img │ img │ img │       │
│    └─────┴─────┴─────┴─────┘       │
│                                     │
└─────────────────────────────────────┘
```

**Screen: Style Selector (S10)**
```
┌─────────────────────────────────────┐
│ ← Back            Style    Credits:5│
├─────────────────────────────────────┤
│                                     │
│   ┌─────────────────────────────┐   │
│   │                             │   │
│   │     [Selected Photo]        │   │
│   │     with live preview       │   │
│   │                             │   │
│   └─────────────────────────────┘   │
│                                     │
│   Choose a style:                   │
│                                     │
│   ┌────────┐ ┌────────┐ ┌────────┐ │
│   │Simple  │ │Detailed│ │Cartoon │ │
│   │  ●1    │ │  ●2    │ │  ●2    │ │
│   └────────┘ └────────┘ └────────┘ │
│   ┌────────┐ ┌────────┐ ┌────────┐ │
│   │Realistic│ │Pixel  │ │Minimal │ │
│   │  ●2    │ │  ●2    │ │  ●1    │ │
│   └────────┘ └────────┘ └────────┘ │
│   ┌────────┐ ┌────────┐ ┌────────┐ │
│   │ Manga  │ │Zentangle│ │[PRO]  │ │
│   │ 🔒PRO │ │ 🔒PRO  │ │ +6    │ │
│   └────────┘ └────────┘ └────────┘ │
│                                     │
│   ┌─────────────────────────────┐   │
│   │     Generate (2 credits)     │   │
│   └─────────────────────────────┘   │
│                                     │
└─────────────────────────────────────┘
```

**Screen: Generation Loading (S11)**
```
┌─────────────────────────────────────┐
│                          Cancel     │
├─────────────────────────────────────┤
│                                     │
│                                     │
│                                     │
│           [Animation]               │
│         ◐ Creating your             │
│           coloring page...          │
│                                     │
│         ━━━━━━━━━━━━━━━━━━━        │
│              45%                    │
│                                     │
│         Step 2 of 4:                │
│         "Detecting edges..."        │
│                                     │
│                                     │
│                                     │
│   💡 Tip: Detailed style works best │
│      with portraits!                │
│                                     │
└─────────────────────────────────────┘
```

**Screen: Result Preview (S12)**
```
┌─────────────────────────────────────┐
│ ✓ Done                    Share  ↗  │
├─────────────────────────────────────┤
│                                     │
│   ┌─────────────────────────────┐   │
│   │                             │   │
│   │                             │   │
│   │    [Generated Line Art]     │   │
│   │                             │   │
│   │         Pinch to zoom       │   │
│   │                             │   │
│   │                             │   │
│   └─────────────────────────────┘   │
│                                     │
│   Style: Detailed                   │
│   Created: Just now                 │
│                                     │
│   ┌──────────────────────────────┐  │
│   │  🔄 Regenerate (2 credits)   │  │
│   └──────────────────────────────┘  │
│                                     │
│   ┌────────┐ ┌────────┐ ┌────────┐ │
│   │  💾    │ │  📤    │ │  🖨    │ │
│   │  Save  │ │ Export │ │ Print  │ │
│   └────────┘ └────────┘ └────────┘ │
│                                     │
└─────────────────────────────────────┘
```

---

### 3.2 Flow 2: Create from Text Prompt

#### State Machine

```
States:
  [IDLE] → [PROMPTING] → [STYLE_SELECTING] → [GENERATING]
        → [PREVIEW] → [COMPLETE]

Additional States:
  [PROMPT_SUGGESTIONS] - Show AI suggestions
  [PROMPT_HISTORY] - Show recent prompts
```

#### Screen Flow Detail

**Screen: Text Prompt (S13)**
```
┌─────────────────────────────────────┐
│ ← Back         AI Create   Credits:5│
├─────────────────────────────────────┤
│                                     │
│   Describe what you want to create: │
│                                     │
│   ┌─────────────────────────────┐   │
│   │ A friendly dragon reading   │   │
│   │ a book in a cozy library    │   │
│   │                             │   │
│   │                             │   │
│   └─────────────────────────────┘   │
│                                145/200│
│                                     │
│   ✨ Suggestions:                   │
│   ┌─────────────────────────────┐   │
│   │ "Underwater castle with     │   │
│   │  mermaids and fish"         │   │
│   └─────────────────────────────┘   │
│   ┌─────────────────────────────┐   │
│   │ "Forest scene with magical  │   │
│   │  mushrooms and fairies"     │   │
│   └─────────────────────────────┘   │
│                                     │
│   📝 Recent prompts ▼               │
│                                     │
│   ┌─────────────────────────────┐   │
│   │       Continue →             │   │
│   └─────────────────────────────┘   │
│                                     │
└─────────────────────────────────────┘
```

#### Prompt Guidelines (Displayed in Help)

```
Good prompts:
✓ "A cat playing with yarn in a sunny room"
✓ "Mountain landscape with pine trees"
✓ "Princess in a castle garden"

Avoid:
✗ Single words like "cat"
✗ Copyrighted characters
✗ Very complex scenes
```

---

### 3.3 Flow 3: Gallery Management

#### State Machine

```
States:
  [BROWSING] → [SELECTING] → [MULTI_SELECT] → [BATCH_ACTION]
             ↘ [VIEWING] → [EDITING] → [EXPORTING]
```

#### Screen Flow Detail

**Screen: Gallery (S14)**
```
┌─────────────────────────────────────┐
│ Gallery            ⋮ More   Select  │
├─────────────────────────────────────┤
│ ┌─────────────────────────────────┐ │
│ │ 🔍 Search                       │ │
│ └─────────────────────────────────┘ │
│                                     │
│ Sort: Recent ▼    Filter: All ▼     │
│                                     │
│ Today                               │
│ ┌─────┬─────┬─────┐                │
│ │ 📷  │ 📷  │ 📷  │                │
│ │     │  ❤️  │     │                │
│ └─────┴─────┴─────┘                │
│                                     │
│ Yesterday                           │
│ ┌─────┬─────┬─────┐                │
│ │ 📷  │ 📷  │ 📷  │                │
│ └─────┴─────┴─────┘                │
│                                     │
│ Last Week                           │
│ ┌─────┬─────┬─────┐                │
│ │ 📷  │ 📷  │ 📷  │                │
│ └─────┴─────┴─────┘                │
│                                     │
│ ═══════════════════════════════════ │
│ │ Create │ Gallery │ Store │ Me │  │
└─────────────────────────────────────┘
```

**Screen: Multi-Select Mode**
```
┌─────────────────────────────────────┐
│ ✕ Cancel           3 selected       │
├─────────────────────────────────────┤
│                                     │
│ ┌─────┬─────┬─────┐                │
│ │ 📷✓ │ 📷  │ 📷✓ │                │
│ └─────┴─────┴─────┘                │
│ ┌─────┬─────┬─────┐                │
│ │ 📷  │ 📷✓ │ 📷  │                │
│ └─────┴─────┴─────┘                │
│                                     │
│ ┌─────────────────────────────────┐ │
│ │ 📁 Move │ 📤 Export │ 🗑 Delete │ │
│ └─────────────────────────────────┘ │
└─────────────────────────────────────┘
```

**Screen: Image Detail (S15)**
```
┌─────────────────────────────────────┐
│ ← Back        Dragon Book   ⋮ More  │
├─────────────────────────────────────┤
│                                     │
│   ┌─────────────────────────────┐   │
│   │                             │   │
│   │                             │   │
│   │    [Full Size Image]        │   │
│   │                             │   │
│   │    Swipe for more           │   │
│   │                             │   │
│   │                             │   │
│   └─────────────────────────────┘   │
│                                     │
│   ○ ● ○ ○ (multiple versions)       │
│                                     │
│   Details                           │
│   ├─ Style: Detailed                │
│   ├─ Created: Jan 10, 2025          │
│   ├─ Size: 2048 × 2048              │
│   └─ Source: Text Prompt            │
│                                     │
│   ┌────────┐ ┌────────┐ ┌────────┐ │
│   │   ❤️   │ │  📤    │ │  🖨    │ │
│   │Favorite│ │ Share  │ │ Print  │ │
│   └────────┘ └────────┘ └────────┘ │
│                                     │
└─────────────────────────────────────┘
```

---

### 3.4 Flow 4: Download / Print / Export

#### Export Options Screen (S16)

```
┌─────────────────────────────────────┐
│ ✕ Close              Export Options │
├─────────────────────────────────────┤
│                                     │
│   Format                            │
│   ┌──────────────────────────────┐  │
│   │ ◉ PNG (Standard)             │  │
│   │ ○ JPEG (Smaller file)        │  │
│   │ ○ SVG (Vector) 🔒 PRO        │  │
│   │ ○ PDF (Print-ready) 🔒 BASIC │  │
│   └──────────────────────────────┘  │
│                                     │
│   Size                              │
│   ┌──────────────────────────────┐  │
│   │ ◉ Original (2048px)          │  │
│   │ ○ A4 / Letter                │  │
│   │ ○ A3 (Large)    🔒 PRO       │  │
│   │ ○ Custom...     🔒 PRO       │  │
│   └──────────────────────────────┘  │
│                                     │
│   Options                           │
│   ┌──────────────────────────────┐  │
│   │ ☑ Include margins            │  │
│   │ ☐ Add page border            │  │
│   │ ☐ Include color palette      │  │
│   └──────────────────────────────┘  │
│                                     │
│   ┌──────────────────────────────┐  │
│   │        Export to Files        │  │
│   └──────────────────────────────┘  │
│   ┌──────────────────────────────┐  │
│   │        Send to Print          │  │
│   └──────────────────────────────┘  │
│                                     │
└─────────────────────────────────────┘
```

#### Print Flow

```
Export Options → Print Service Selection → Print Preview → Confirm
                         │
           ┌─────────────┼─────────────┐
           ▼             ▼             ▼
       AirPrint    Save to PDF    Third-Party
                                  Print Service
```

---

### 3.5 Flow 5: Subscription / Credit System

#### Subscription Screen (S18)

```
┌─────────────────────────────────────┐
│ ✕ Close                    Restore  │
├─────────────────────────────────────┤
│                                     │
│        🎨 Unlock Full Access        │
│                                     │
│   ┌─────────────────────────────┐   │
│   │         BASIC                │   │
│   │         $4.99/mo             │   │
│   │                              │   │
│   │  ✓ 30 credits/month         │   │
│   │  ✓ No watermarks            │   │
│   │  ✓ 6 styles                 │   │
│   │  ✓ HD export                │   │
│   └─────────────────────────────┘   │
│                                     │
│   ┌─────────────────────────────┐   │
│   │ ⭐ PRO          POPULAR     │   │
│   │    $9.99/mo                  │   │
│   │                              │   │
│   │  ✓ 100 credits/month        │   │
│   │  ✓ All 12 styles            │   │
│   │  ✓ SVG export               │   │
│   │  ✓ Priority generation      │   │
│   │  ✓ Bulk generation          │   │
│   └─────────────────────────────┘   │
│                                     │
│   ┌─────────────────────────────┐   │
│   │        BUSINESS              │   │
│   │        $29.99/mo             │   │
│   │                              │   │
│   │  ✓ 500 credits/month        │   │
│   │  ✓ Commercial license       │   │
│   │  ✓ API access               │   │
│   └─────────────────────────────┘   │
│                                     │
│   Save 40% with yearly billing ▼    │
│                                     │
│   ───────────────────────────────   │
│   Auto-renews. Cancel anytime.      │
│   Terms of Service | Privacy Policy │
│                                     │
└─────────────────────────────────────┘
```

#### Credits Store Screen (S19)

```
┌─────────────────────────────────────┐
│ ← Back                 Credit Store │
├─────────────────────────────────────┤
│                                     │
│   Your Credits: 5 🪙                │
│                                     │
│   ─────────────────────────────     │
│                                     │
│   Buy Credit Packs                  │
│                                     │
│   ┌─────────────────────────────┐   │
│   │   50 Credits                │   │
│   │   $1.99                     │   │
│   │   $0.04 per credit          │   │
│   └─────────────────────────────┘   │
│                                     │
│   ┌─────────────────────────────┐   │
│   │   150 Credits    BEST VALUE │   │
│   │   $4.99                     │   │
│   │   $0.03 per credit          │   │
│   └─────────────────────────────┘   │
│                                     │
│   ┌─────────────────────────────┐   │
│   │   500 Credits               │   │
│   │   $14.99                    │   │
│   │   $0.03 per credit          │   │
│   └─────────────────────────────┘   │
│                                     │
│   ─────────────────────────────     │
│                                     │
│   💡 Credits never expire!          │
│                                     │
│   Or get unlimited with a           │
│   subscription →                    │
│                                     │
└─────────────────────────────────────┘
```

#### Credit Usage Modal

```
┌─────────────────────────────────────┐
│                                     │
│         Use 2 Credits?              │
│                                     │
│    ┌─────────────────────────┐      │
│    │    [Preview Image]      │      │
│    └─────────────────────────┘      │
│                                     │
│    Style: Detailed                  │
│    Cost: 2 credits                  │
│    Remaining: 3 credits             │
│                                     │
│    ┌────────────┐ ┌────────────┐   │
│    │   Cancel   │ │  Generate  │   │
│    └────────────┘ └────────────┘   │
│                                     │
│    ☐ Don't ask again                │
│                                     │
└─────────────────────────────────────┘
```

---

## 4. State Transitions Summary

### 4.1 Global App States

```
┌─────────────────────────────────────────────────────────────────┐
│                      APP STATE MACHINE                           │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   ┌──────────┐        ┌──────────────┐        ┌──────────────┐ │
│   │LAUNCHING │───────→│ ONBOARDING   │───────→│AUTHENTICATED │ │
│   └──────────┘        └──────────────┘        └──────────────┘ │
│        │                     │                       │          │
│        │              [first_launch]          [logged_in]       │
│        │                     │                       │          │
│        ▼                     ▼                       ▼          │
│   ┌──────────┐        ┌──────────────┐        ┌──────────────┐ │
│   │  SPLASH  │        │ AUTH_REQUIRED│        │   MAIN_APP   │ │
│   └──────────┘        └──────────────┘        └──────────────┘ │
│                              │                       │          │
│                       [sign_in/up]            [log_out]         │
│                              │                       │          │
│                              └───────────────────────┘          │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 4.2 Generation State

```
IDLE ──[start]──→ PREPARING ──[ready]──→ UPLOADING ──[uploaded]──→
QUEUED ──[started]──→ PROCESSING ──[complete]──→ READY ──[viewed]──→ IDLE

Error paths:
  Any state ──[error]──→ ERROR ──[retry]──→ (previous state)
  Any state ──[cancel]──→ CANCELLED ──[dismiss]──→ IDLE
```

### 4.3 Subscription State

```
FREE ──[subscribe]──→ PAYMENT_PENDING ──[success]──→ SUBSCRIBED
                                       ──[failure]──→ FREE

SUBSCRIBED ──[cancel]──→ GRACE_PERIOD ──[expire]──→ FREE
           ──[renew_fail]──→ GRACE_PERIOD
```

---

## 5. Interaction Patterns

### 5.1 Loading States

| Context | Pattern | Duration |
|---------|---------|----------|
| Image upload | Progress bar | 1-5s |
| Generation | Animated progress with steps | 10-30s |
| Gallery load | Skeleton cards | 0.5-2s |
| Export | Spinner overlay | 1-3s |

### 5.2 Error Handling

| Error Type | UI Pattern | Action Options |
|------------|------------|----------------|
| Network error | Toast + retry | Retry, Cancel |
| Generation failed | Modal dialog | Retry, Different style, Report |
| Insufficient credits | Bottom sheet | Buy credits, Subscribe |
| Auth expired | Full-screen | Re-login |

### 5.3 Success States

| Action | Feedback | Duration |
|--------|----------|----------|
| Generation complete | Haptic + animation | Immediate |
| Save to gallery | Toast "Saved!" | 2s |
| Export complete | Share sheet | Interactive |
| Purchase complete | Confetti animation | 3s |

---

## 6. Accessibility Considerations

### 6.1 Screen Reader Support

- All images have descriptive alt text
- Buttons have accessible labels
- Progress is announced (25%, 50%, 75%, 100%)
- Error states are clearly announced

### 6.2 Motor Accessibility

- Minimum tap target: 44x44pt
- Swipe actions have button alternatives
- No time-limited interactions for core features
- Support for switch control navigation

### 6.3 Visual Accessibility

- Support for Dynamic Type (iOS) / Font scaling (Android)
- High contrast mode support
- No information conveyed by color alone
- Minimum 4.5:1 contrast ratio

---

## 7. Offline Behavior

### 7.1 Offline Capabilities

| Feature | Offline Support | Sync Behavior |
|---------|-----------------|---------------|
| View gallery | ✓ Cached images | Auto-sync on reconnect |
| Create new | ✗ Requires network | Queue for later |
| Export local | ✓ Full support | N/A |
| View credits | ✓ Cached balance | Verify on reconnect |

### 7.2 Offline UI Patterns

```
┌─────────────────────────────────────┐
│ ⚠️ You're offline                   │
│                                     │
│ Gallery is available. New creations │
│ will be queued until you reconnect. │
│                                     │
│ [Dismiss]                           │
└─────────────────────────────────────┘
```
