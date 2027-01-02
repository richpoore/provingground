# Project State — Doctrine Discovered

- **Last Updated:** 2027-01-01
- **Git Branch:** `preview` (base commit `c4ede36` — *"More robust questions"*, with uncommitted working-tree changes for question stats/sorting/filtering and this doc update)
- **Verification Status:** `flutter analyze` **0 issues** · `flutter test` **20/20 tests passing**

---

## Completed Features & Milestones

- **Authentication & Onboarding:** Email/password Sign In & Create Account (`LoginScreen`), session restore + `authStateChanges` listener (`_AuthGate`), email confirmation handling, and Welcome hub (`WelcomeScreen`).
- **The Proving Ground (Question Engine):**
  - **21 curated core questions** covering all **10 Foundational Doctrines** (≥2 core questions per pillar) in Supabase and `sample_questions.dart`.
  - Progressive 3-step answer flow: own belief (100%), acceptable alternatives (80%), and 4-step importance slider (`0x`, `1x`, `3x`, `5x`), plus Skip Question and immediate per-question auto-save on Next, Previous, Skip, Topic Jump, and Back navigation.
  - Defaults to **Unanswered** questions in **Random order** (scaling cleanly to hundreds of questions), with 1-tap switching to **Review Answered**, **All**, **Focus on Topic / Domain** browser sheet, and 5-way sorting (**Random**, **Doctrinal Domain**, **Most Answered**, **Most Feedback**, **Flagged First**).
  - Real-time DB triggers maintaining `answer_count`, `feedback_count`, `open_inappropriate_flags`, and `open_misleading_flags`.
  - In-question **Feedback / Flag** bottom sheet supporting **Inappropriate**, **Misleading / Leading Wording**, and **General / Wording Feedback**.
- **Matching & Discovery:**
  - `MatchingService` with asymmetric directional scores (`matchesYou` / `youMatchThem`), geometric `mutualMatch`, OkCupid confidence scaling (`raw - 1 / (n + 1)`), and `Mutual` vs. `Matches You` sort toggle.
  - `ResultsScreen` linear tradition breakdown (5 traditions) and `MatchDiscoveryScreen` (`All`, `Churches`, `People` tabs) + `MatchDetailScreen` topic-by-topic comparison and Save/Invite persistence.
  - Privacy-safe server-side people matching (`get_discoverable_people_matches()` RPC) respecting opt-in visibility toggles for location, home address/ZIP, phone, and social links.
- **Churches & Multi-Campus Support:**
  - Community church creation/editing (`AddChurchScreen`) with dual Official Staff + Compiled Member score support, verification badges (`Unverified`, `Community Verified`, `Claimed by Staff`), and Admin editing without affiliation.
  - Multi-campus hierarchy (`parent_church_id`), `allow_community_campuses` lock, parent-grouped discovery cards (`N campuses`), inline **Create Parent Church** from a child, **Link Existing** campus selector from a parent, and live inheritance of official beliefs and shared fields (`website`, `denomination`, `phone`, `bio`) while keeping location data independent.
- **Roles & Admin Dashboard:**
  - `Member` → `Veteran` (auto-promotion at threshold or Admin promotion) → `Admin` roles.
  - Veteran question submission (`SubmitQuestionScreen` with Doctrinal Domain picker) and 3-tab `AdminFeedbackScreen` (**Feedback** triage, sortable/filterable **Questions** editor, and **Churches** manager).
- **Branding, Theme & Marketing Site:**
  - Unified Deep Navy + Illuminated Gold branding (`AppTheme.darkTheme` + `AppTheme.lightTheme`), `ThemeMode.system` default, and instant persisted **Appearance** (`System` / `Light` / `Dark`) switcher in **Profile & Settings**.
  - Custom Double-D Venn logo integrated into Flutter screens plus generated **Web**, **Android** (standard + adaptive), and **iOS** (15 opaque RGB sizes) app icons.
  - Static `/landing` site live on `doctrinediscovered.com` (pre-launch Coming Soon) and `testing.doctrinediscovered.com` (auto-rewriting live CTAs to `testing.doctrinediscovered.app`, with `noindex, nofollow`).

---

## Mock vs. Real Data

- **Live / Persistent (Production & Staging App):** Auth, user profiles, privacy toggles, theme preferences, roles, questions/options, question stats & feedback, user responses, churches/campuses, church compiled rollups, people matches, and saved connections all run live against **Supabase** (`igwbccndtxmhqbylhckv`, currently shared across local dev and `testing.doctrinediscovered.app`).
- **Mock / Hardcoded (Tests Only):** `lib/data/sample_questions.dart`, `lib/data/sample_matches.dart`, and `InMemoryDoctrineRepository` are used exclusively by automated unit/widget tests (`test/`).

---

## In Progress / Known Issues & Technical Debt

- **10-Pillar Radar Visualization Not Built in Flutter Yet:** `ResultsScreen` currently shows linear progress bars for 5 traditions (`Reformed`, `Catholic`, `Lutheran`, `Baptist`, `Pentecostal`); the interactive 10-pillar radar chart only exists as a static SVG preview on `landing/index.html`.
- **Unbuilt Product Flows:**
  - Church claiming verification workflow & staff UI to submit/edit **Official Staff** answers.
  - Direct messaging / chat after sending a match invitation (currently saves connection status with a placeholder SnackBar noting chat arrives in a future milestone).
  - Geographic distance / "near me" filtering (address/city/state/ZIP are stored, not yet geocoded or distance-filtered).
  - Supporting essays, Scripture references, and videos attached to questions (mentioned on `/landing`, not yet modeled in DB/UI).
- **Pre-Launch & Store Compliance Gaps:**
  - `landing/privacy.html` is a beta placeholder pending final legal review.
  - Mobile store requirements not yet implemented in-app: **Delete Account** button in Profile & Settings, and **Report / Block User** on member profiles.
  - Production Flutter deployment (`main` branch → `doctrinediscovered.app`) is intentionally commented out in `.github/workflows/deploy-web.yml`, and a separate production Supabase project + versioned `supabase/migrations/` folder have not been created yet.
  - Email confirmation is temporarily disabled / using built-in Supabase SMTP (2 emails/hr cap); custom SMTP (e.g., Resend) is needed before public launch.
- **Minor Cleanup:** `lib/data/question_store.dart` is an unused Milestone 4 file left over from before `DoctrineRepository`.

---

## Next Priorities

1. **Review & Refine the 21 Core Questions:** Audit wording/options across all 10 domains (live on `testing.doctrinediscovered.app` via Admin Dashboard → Questions) and commit/push the current working tree.
2. **Build the 10-Pillar Doctrinal Radar Visualization:** Design and implement the 10-domain radar chart on `ResultsScreen` and `MatchDetailScreen` (comparing user vs. church/peer alignment across all 10 pillars).
3. **Church Claiming & Official Staff Answers:** Add a staff claim flow and an Official Staff answer editor (with parent → campus inheritance) plus congregation variance insights.
4. **Match Chat & Near-Me Discovery:** Add distance filtering using stored location data and member-to-member messaging for accepted match invitations.
5. **Pre-Launch Hardening & Store Readiness:** Add in-app Delete Account and Report/Block User controls, configure custom SMTP, spin up a dedicated Production Supabase project with committed `supabase/migrations/`, and enable `main` deploys to `doctrinediscovered.app`.

---

> **Update Rule:** Update `STATE.md` at the end of every completed milestone or feature push; only edit `ARCHITECTURE.md` when repository structure, deployment topology, core data models, or architectural conventions change.
