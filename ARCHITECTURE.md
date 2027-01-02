# Architecture — Doctrine Discovered

## Project Overview

**Doctrine Discovered** (featuring **The Proving Ground** question-and-matching engine) is a theological profiling, peer-matching, and church discovery platform. The repository contains two decoupled web deliverables plus native mobile targets:

- **Application (`lib/`, `web/`, `android/`, `ios/`):** Cross-platform **Flutter** app (Dart SDK `^3.14.3`, `material_ui: ^1.1.0`, `supabase_flutter: ^2.18.6`, `url_launcher: ^6.3.3`) backed by **Supabase** (Auth, PostgreSQL 17, Row-Level Security, database triggers, and RPCs).
- **Marketing & Legal Site (`landing/`):** Zero-dependency static HTML/CSS site (with minimal vanilla JS for staging/production URL rewriting) deployed separately from the Flutter app.

---

## Repository Structure

```text
DoctrineDiscovered/
├── .github/workflows/
│   └── deploy-web.yml           # Builds Flutter Web and deploys to Cloudflare Pages via Wrangler
├── assets/images/               # Bundled Flutter brand assets (logo_mark.jpeg, logo_full.jpeg)
├── landing/                     # Standalone static marketing site deployed to doctrinediscovered.com
│   ├── index.html               # SEO landing page (Hero, What/Why, 10 Doctrines, Individuals vs. Churches)
│   ├── privacy.html             # App Store / Google Play structured Privacy Policy placeholder
│   ├── support.html             # Support & FAQ page (hello@doctrinediscovered.com)
│   ├── styles.css               # Unified Deep Navy + Gold stylesheet (Merriweather + Inter)
│   ├── _headers                 # Cloudflare Pages X-Robots-Tag noindex rules for staging & *.pages.dev
│   ├── robots.txt               # Crawler directives pointing to sitemap.xml
│   ├── sitemap.xml              # XML sitemap for doctrinediscovered.com
│   └── images/                  # Static site brand images (logo_mark.jpeg, logo_full.jpeg)
├── lib/
│   ├── main.dart                # Supabase init, AppThemeScope root, and _AuthGate session router
│   ├── config/
│   │   ├── app_config.dart      # Compile-time (--dart-define) & hostname-inferred staging/prod URLs
│   │   └── supabase_config.dart # Supabase URL & publishable key (--dart-define with defaults)
│   ├── data/
│   │   ├── sample_questions.dart# 21 curated core questions across 10 domains (used in tests)
│   │   ├── sample_matches.dart  # Mock churches & two-way people profiles (used in tests)
│   │   └── question_store.dart  # Legacy Milestone 4 in-memory helper (superseded by repository layer)
│   ├── models/
│   │   ├── question.dart        # DoctrinalDomain (10 pillars), TheologicalTradition, Question, QuestionSortMode
│   │   ├── question_feedback.dart # QuestionFeedbackCategory (Inappropriate/Misleading/General) & status
│   │   ├── match_profile.dart   # Unified Person/Church model, dual scores, multi-campus inheritance
│   │   └── user_profile.dart    # UserRole (member/veteran/admin), AppThemePreference, UserProfile
│   ├── repositories/
│   │   ├── doctrine_repository.dart          # Abstract data & auth contract
│   │   ├── supabase_doctrine_repository.dart # Live Supabase implementation (tables, RLS, RPCs)
│   │   └── in_memory_doctrine_repository.dart# Offline deterministic implementation for widget tests
│   ├── services/
│   │   └── matching_service.dart# Pure Dart scoring engine (100%/80% credit, importance, confidence scaling)
│   ├── screens/                 # 10 Navigator screens (Login, Welcome, QuestionEngine, Results, MatchDiscovery,
│   │                            #   MatchDetail, Profile & Settings, AddChurch, SubmitQuestion, AdminDashboard)
│   └── theme/
│       └── app_theme.dart       # AppTheme.lightTheme, AppTheme.darkTheme, AppThemeController, AppThemeScope
├── web/                         # Customized Flutter Web host (index.html fonts/bg, manifest.json, icons, _headers)
├── android/ & ios/              # Native mobile shells with generated adaptive Android & opaque RGB iOS app icons
├── test/
│   ├── matching_service_test.dart # Unit tests for scoring, 10-domain bank coverage, and sorting
│   └── widget_test.dart         # End-to-end UI tests using InMemoryDoctrineRepository
├── pubspec.yaml                 # Flutter dependencies and registered assets/images/
├── ARCHITECTURE.md              # This file (structural blueprint)
└── STATE.md                     # Living progress log & next priorities
```

---

## Deployment & Branch Strategy

No `.env` files are committed; build-time configuration uses `--dart-define` and GitHub Secrets (`CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`).

| Environment | Git Branch | Landing Site (`landing/` via Cloudflare Pages Git) | Flutter Web App (`build/web` via `.github/workflows/deploy-web.yml`) | Indexing |
| :--- | :--- | :--- | :--- | :--- |
| **Staging / Testing** | `preview` | `https://testing.doctrinediscovered.com` (CNAME → `preview.provingground.pages.dev`) | `https://testing.doctrinediscovered.app` (`doctrine-discovered` Pages project) | Blocked via `_headers` (`X-Robots-Tag: noindex, nofollow`) |
| **Production** | `main` | `https://doctrinediscovered.com` (`provingground.pages.dev`) | `https://doctrinediscovered.app` (`doctrine-discovered-prod`, currently commented out until launch) | Allowed (`robots.txt` + `sitemap.xml`) |

- **Landing Environment Switching:** `landing/*.html` defaults to pre-launch **Coming Soon / Request Early Access** on `doctrinediscovered.com`. An inline script checks `window.location.hostname.startsWith('testing.')` to reveal live **Launch App / Log In** CTAs and rewrite `a[data-app-link]` targets to `https://testing.doctrinediscovered.app`.
- **Flutter Environment Switching:** `deploy-web.yml` injects `--dart-define=APP_ENV`, `APP_URL`, and `LANDING_URL` per branch, with runtime hostname fallback in `lib/config/app_config.dart`.

---

## Data & Domain Model

### Core Domain Models (`lib/models/`)
- **10 Foundational Doctrines (`DoctrinalDomain`):** `theology_proper`, `christology`, `pneumatology`, `bibliology`, `soteriology`, `ecclesiology`, `angelology`, `anthropology`, `hamartiology`, and `eschatology`.
- **Questions & Responses (`Question`, `AnswerOption`, `QuestionResponse`, `QuestionImportance`):** Each question belongs to one `DoctrinalDomain`, carries `answerCount`, `feedbackCount`, `openInappropriateFlags`, and `openMisleadingFlags`, and supports sorting (`QuestionSortMode`). User responses store `myAnswerIndex` (100% credit), `acceptableAnswerIndices` (80% credit), and `importance` (`0x`, `1x`, `3x`, `5x`).
- **Question Moderation (`QuestionFeedback`):** Supports `Inappropriate` and `Misleading / Leading Wording` flags (`isFlag: true`) plus `General / Wording Feedback`, with `open` / `resolved` / `dismissed` statuses.
- **Users & Roles (`UserProfile`, `UserRole`):** Roles are `member`, `veteran` (auto-promoted at threshold or promoted by admin), and `admin`. Profiles include per-field privacy flags (`showLocationPublicly`, `showAddressPublicly`, `showPhonePublicly`, `showSocialLinksPublicly`, `isDiscoverable`), optional church affiliation, and synced `themePreference` (`system`, `light`, `dark`).
- **Churches & Multi-Campus Hierarchy (`MatchProfile`, `ChurchDetails`):** Churches support self-referencing `parentChurchId`, `allowCommunityCampuses` locking, dual scoring (`officialAnswerDistributions` + `compiledAnswerDistributions`), and verification states (`unverified`, `communityVerified`, `claimed`). Campuses inherit official answers, claimed status, and blank shared attributes (`websiteUrl`, `denomination`, `phone`, `bio`) live from their parent while keeping location fields (`address`, `city`, `state`, `zipCode`, `googleBusinessUrl`) independent.

### Backend Schema (Supabase PostgreSQL 17)
- **Exposed `public` tables (all RLS-enabled):** `app_settings`, `church_answers`, `churches`, `match_connections`, `profiles`, `question_feedback`, `question_options`, `questions`, `user_responses`, `user_roles`.
- **Server-side logic:** Private `SECURITY DEFINER` triggers maintain church compiled rollups (for both campus and parent), member counts, veteran auto-promotion, and question answer/feedback/flag counters. Privacy-safe two-way people matching runs via `public.get_discoverable_people_matches()` so users' private acceptable-answer sets never leave the database.

### State & Navigation (Flutter)
- **Navigation:** Imperative `Navigator` (`push`, `pushReplacement`, `pop` with typed return values for reload triggers). `_AuthGate` in `main.dart` listens to `authStateChanges` and routes between `LoginScreen` and `WelcomeScreen`.
- **State Management:** Built-in Flutter primitives only—`StatefulWidget` for screen state, `AppThemeController` (`ValueNotifier<ThemeMode>`) exposed via `AppThemeScope` (`InheritedNotifier`) for instant app-wide theme switching, and dependency injection of `DoctrineRepository` from `main.dart` downward.

---

## Design System & Conventions

- **Palette (`lib/theme/app_theme.dart` & `landing/styles.css`):**
  - Dark Mode (matches `/landing`): Background `#0D1522`, Surface/Cards `#162133`, Elevated `#1E2C42`, Primary Text `#F4F6F9`, Muted Text `#94A3B8`, Illuminated Gold Accent `#D4A137` (highlight `#E6B955`), Borders `#26344A`.
  - Light Mode (Flutter option): Material 3 seed `#2E4057` with crisp light surfaces; `MaterialApp` defaults to `ThemeMode.system` and syncs per-user preference from Supabase.
- **Typography:** `Merriweather` (display/headings, `Georgia` fallback) + `Inter` (body/UI, `system-ui` fallback), loaded via Google Fonts in `web/index.html` and `landing/*.html`.
- **Flutter SDK & Architectural Conventions:**
  - Always import `package:material_ui/material_ui.dart` (not deprecated `package:flutter/material.dart` on Dart 3.14 / Flutter 3.47+).
  - All backend I/O sits behind `DoctrineRepository`, keeping UI screens decoupled from Supabase so widget tests run fast and offline against `InMemoryDoctrineRepository`.
  - Prefer `const` constructors, dispose all `TextEditingController`s/`ValueNotifier`s, and run `flutter analyze` (0 issues) + `flutter test` after changes.
