# CLAUDE.md

This file gives Claude the context and rules it needs to work effectively in this repository.

**Claude must read this file in full before making any edit in this repository, every time — not just at the start of a session.**

## Project Overview

**Pitch:** "Travel Track — Donnez un score à votre curiosité." Travel Track turns exploring a city into a real-world game: users discover geolocated cultural, food and history quests, validate them with a photo + GPS check, and track their progress across the city.

- **Product:** a Flutter **web** app, designed mobile-first (mostly used from a phone's browser). There is no native mobile app anymore.
- **Architecture:** MVVM (Model-View-ViewModel)
- **Language:** Dart (Flutter web) — package name: `traveltrack`
- **State management:** Flutter's `ChangeNotifier` / `ValueNotifier`, listened to in views with `ListenableBuilder`. No Provider, Riverpod or Bloc.
- **Database & auth:** Supabase (EU hosting)
- **Analytics:** PostHog (EU hosting), only after user consent
- **Hosting:** Vercel (Flutter web frontend) · Render (Node.js API)

## Functional scope — MVP

The MVP strictly covers what is needed to demonstrate the value proposition: a user opens the web app, discovers quests around them, completes some, and tracks their progress in the pilot city (Paris).

| Module | Features | Priority |
|---|---|---|
| Auth & onboarding | Email/password sign-up, login, forgot / reset password, browser permission requests (geolocation, camera), analytics consent choice | Must |
| Quests (core) | Map with geolocated quests, list sorted by distance, detail page (title, photo, description, location, type), real-time geolocation, validation by photo + GPS check, nearby notifications | Must |
| Progress | Profile (username, photo, stats), wall of completed quests, city progress bar in %, simple badges (1 per neighborhood/theme) | Must |
| Favorites | Bookmark a quest to find it later | Should |
| Quest management | In-app quest creation form (`/admin/quests/new`), restricted to the `editor` and `admin` roles; photo moderation | Must |
| Legal | Terms of use, legal notice, privacy policy accessible from the app | Must |

**Post-MVP backlog (not prioritized yet):** social (friends, feed, sharing), UGC (user-created quests, AI photo validation), advanced gamification (XP/levels, avatar, duo/group quests, leaderboards), enrichment (AI itinerary suggestions, translation, audio guides, memories), new cities and local partnerships.

### Out of scope
Ticket/transport/accommodation booking, in-app payments, guide marketplace, native iOS/Android apps.

## Tech stack

### Frontend — `frontend/`
- Flutter web, Material 3
- Navigation: `go_router` (`lib/src/navigation/app_router.dart`)
- Map: `flutter_map` + `flutter_map_vector_tiles`, OpenFreeMap tiles (OpenStreetMap data, no API key), style in `assets/map_style.json`, coordinates with `latlong2`
- Geolocation: `geolocator` (browser geolocation API)
- Data & auth: `supabase_flutter` (single client in `lib/src/services/supabase_client.dart`)
- Analytics: `posthog_flutter`, configured in `web/index.html`
- Configuration: `flutter_dotenv` (`.env` loaded as an asset)
- Local storage: `shared_preferences` (e.g. the analytics consent choice)

### API — `backend/`
- Node.js + Express, Supabase client using the service role key
- Routes: `quests` (creation, steps, location check, proof photo) and `trips`
- Access middlewares: `requireAuth`, `requireRole`, `requireQuestCreator`, `requireAdmin`
- Deployed on Render (`backend/render.yaml`)
- The frontend currently reads and writes Supabase directly (under RLS); it does not call this API yet.

### Supabase
- Main tables: `quests` (+ steps, completions), `user_roles`
- RLS enabled: the frontend only accesses data with the signed-in user's session
- Roles: `user` (default), `editor`, `admin`, read from App Metadata (`role`) and managed through the `user_roles` table (see `lib/src/models/user_role.dart`)
- SQL scripts live in `backend/supabase/`, numbered (`002_…`, `003_…`, `004_…`). Any schema or RLS policy change goes into a new numbered script.

### PostHog
- Active **on the web only** and **only after consent**: without consent, the SDK is not even downloaded.
- Single entry point: `AnalyticsService.instance` (`lib/src/services/analytics_service.dart`). Never call `Posthog()` anywhere else.
- Event names are declared in `AnalyticsEvents`; adding an event means adding a constant there.
- Page views are sent automatically by `RouterScreenViewTracker` on every route change.
- **Never send** emails, names, GPS coordinates or photos to PostHog.
- An analytics failure must never break the app: errors are logged, never propagated.

### Hosting
- **Vercel** — project connected to `PIE-equipe-5/traveltrack-webapp`, Root Directory `frontend/`. Every push to `main` deploys to production; other branches get preview deployments.
  - `frontend/vercel.json` runs `scripts/vercel_build.sh`, which downloads Flutter (version pinned in the script), recreates `.env` from the Vercel environment variables, then runs `flutter build web --release` (output: `build/web`).
  - Variables to set in Vercel: `SUPABASE_URL`, `SUPABASE_ANON_KEY`.
- **Render** — Node.js API (`backend/`).

### Environment variables

| Variable | Where | Description |
|---|---|---|
| `SUPABASE_URL` | frontend + API | Supabase project URL |
| `SUPABASE_ANON_KEY` | frontend only | Public (anon) key |
| `SUPABASE_SERVICE_ROLE_KEY` | API only | Service role key — **never expose it to the frontend** |
| `ALLOWED_ORIGIN` | API | Allowed CORS origin |
| `PORT` | API | Listen port (defaults to 3000) |

The frontend `.env` is not committed (`frontend/.env.example` is the template).

### Tools
Git/GitHub · Vercel · Render · Supabase · PostHog · Figma · Notion/Jira · Discord/Slack

### Non-functional requirements (MVP)
- **Compatibility:** recent browsers (Chrome, Safari, Firefox, Edge), mobile first. On large screens the app is shown in a centered frame with a 430 px max width (see `builder` in `main.dart`).
- **Performance:** first render < 3s · map < 2s · quest validation < 5s.
- **Security & GDPR:** explicit consent (including for analytics), right to be forgotten, data export, passwords handled by Supabase Auth, geolocation never sold nor sent to analytics.
- **Accessibility:** WCAG AA contrast, adjustable font sizes, screen reader support on the main screens.
- **Maintainability:** documented code, `flutter analyze` with no errors, tests on critical functions (quest validation, progress calculation), semantic versioning.

## Architecture — MVVM

The codebase follows strict MVVM separation:

- **Model** — Plain data classes and pure business logic. No Flutter widget imports.
- **View** — UI only (screens/widgets). No business logic, no direct data access, no async orchestration. Delegates every action to a ViewModel.
- **ViewModel** — A `ChangeNotifier` that owns the screen's state, exposes it to the view and calls services. No references to widgets.

Actual frontend layout:
```
frontend/lib/
  main.dart              # dotenv, Supabase, consent + PostHog init, theme, router
  src/
    models/              # data and business logic (Quest, UserRole, validators…)
    viewmodels/          # ChangeNotifiers (AuthViewModel, MapLocationViewModel…)
    views/               # screens (auth/, legal/, map, quests, profile…)
    widgets/             # shared reusable widgets
    services/            # Supabase, auth, quests, location, permissions, analytics
    navigation/          # go_router, redirects, screen-view tracking
    constants/           # AppStrings, AppColors, legal texts
frontend/test/           # tests (models/, viewmodels/, screens)
```

- Shared ViewModels are exposed as module-level singletons (e.g. `authViewModel`, `analyticsConsentViewModel`).
- Platform-specific code uses conditional imports: `xxx.dart` + `xxx_web.dart` + `xxx_non_web.dart` (see `permission_service*` and `analytics_sdk_loader*`).
- Redirects in `app_router.dart` apply in this order: password reset → analytics consent choice → public pages → login → roles. Keep this order when adding a protected route.
- The `android/`, `ios/`, `macos/`, `linux/` and `windows/` folders are leftovers from the Flutter template: they are not targets, do not edit them.
- `services/data/mock_data.dart` holds fake data from before the Supabase integration: do not use it for new features.

Before adding a new file, check whether the layer already exists and put the code in the right place rather than creating a parallel structure.

## Code conventions

- **Naming:** every variable, parameter, function or class name must be explicit and clearly reflect its role. No obscure abbreviations or generic names (`data`, `tmp`, `x`, `val`, `res`) except for trivial scope (loop counter `i`). Prefer a slightly longer but clear name.
- **Language:** code comments are written in French. User-facing text exists in French (default) and English: `main.dart` picks the language from the browser preferences (`AppLanguage`), and every text provides both versions through `localized(french: …, english: …)`. A text identical in both languages stays a plain `const`.
- **Imports:** package imports only (`package:traveltrack/src/...`).

## Always Do

- **Handle loading, error, and success states explicitly in the UI.** Every screen that depends on async data must visibly represent all three states — no silent failures, no infinite spinners.
- **Clear error state on user input.** As soon as the user starts correcting a field or retries an action that errored, reset the associated error state.
- **Wrap async methods in proper error handling** (`try/catch`, `.catchError`…). Never let an unhandled exception reach the user.
- **Check `lib/src/widgets/` before creating a widget.** Reuse or extend before duplicating.
- **Extract a reusable widget** whenever the same UI pattern appears more than once.
- **Go through existing services:** `supabase` (single client), `AnalyticsService.instance`, `LocationService`, `PermissionService`.
- **Respect Supabase RLS:** every new table or policy comes with a numbered SQL script in `backend/supabase/`.

## Never Do

- **No hardcoded strings in the UI.** All user-facing text goes through `AppStrings` (`lib/src/constants/app_strings.dart`), or a dedicated constants file in the same folder.
- **No hardcoded colors.** Colors come from `AppColors` (`lib/src/constants/app_colors.dart`) or the theme defined in `main.dart`; never `Color(0x…)` or `Colors.xxx` inside a widget.
- **No `print()` / `debugPrint()` / `console.log()`.** Log with `developer.log` (`dart:developer`), passing `name`, `error` and `stackTrace`, as `AnalyticsService` does.
- **No relative imports** (e.g. `../models/quest.dart`).
- **No `TODO` comments in pull requests.** Finish the work, open a ticket, or leave the code out of the PR.
- **No duplicated logic across files.** Extract a shared function, widget or service instead.
- **No service role key or secret in the frontend**, and no committed `.env`.
- **No personal data in PostHog** (email, name, GPS position, photo).

## Before Opening a PR

- [ ] `flutter analyze` has no errors and `flutter test` passes
- [ ] No `print` / `debugPrint` / `console.log` in the diff
- [ ] No `TODO` comments in the diff
- [ ] No hardcoded strings or colors introduced
- [ ] All new async methods have error handling
- [ ] Loading/error/success states covered in any new/changed UI
- [ ] No relative imports introduced
- [ ] Checked `lib/src/widgets/` before adding new widgets
- [ ] No logic duplicated from another file
- [ ] Supabase schema change → numbered SQL script added in `backend/supabase/`
- [ ] New analytics event → declared in `AnalyticsEvents`, with no personal data

## Commands

```bash
# Frontend (from frontend/)
cp .env.example .env          # then fill in SUPABASE_URL and SUPABASE_ANON_KEY
flutter pub get               # install dependencies
flutter run -d chrome         # run the web app locally
flutter test                  # run tests
flutter analyze               # lint
dart format lib test          # format
flutter build web --release   # production build (output: build/web)

# API (from backend/)
npm install
npm run dev                   # dev server with reload (nodemon)
npm test                      # tests (node --test)
```

## Notes for Claude

- When editing a View, don't add business logic — push it to the ViewModel.
- When adding a new screen, create the model, view and ViewModel together as needed, declare the route in `app_router.dart` and add its strings to `AppStrings`.
- When in doubt about where shared UI belongs, put it in `lib/src/widgets/` with a descriptive, reusable name (not tied to one feature).
- Flag any existing violations of these rules encountered while working nearby, rather than silently leaving them.
