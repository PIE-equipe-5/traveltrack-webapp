# TravelTrack

> "Donnez un score à votre curiosité." Turns exploring a city into a real-world game — users discover geolocated cultural/food/history quests, validate them with a photo + GPS check, and track their progress across the city.

Flutter **web** app (MVVM, mobile-first) + Node.js/Express API, backed by Supabase. Usage analytics with PostHog (EU, opt-in only). The web app is hosted on Vercel, the API on Render. There is no native iOS/Android app.

## Structure

```
traveltrack-webapp/
├── frontend/                    Flutter web app (MVVM)
│   ├── lib/src/
│   │   ├── models/               # Quest, UserRole, form validators, ...
│   │   ├── viewmodels/           # ChangeNotifiers: AuthViewModel, MapLocationViewModel, ...
│   │   ├── views/                # Map, QuestsList, QuestDetail, Feed, Profile, AddQuest, ...
│   │   │   ├── auth/              # Login, Register, ForgotPassword, ResetPassword
│   │   │   └── legal/             # Terms of use
│   │   ├── widgets/               # Shared widgets (QuestCard, AuthFormField, ...)
│   │   ├── navigation/            # go_router config, redirects, screen-view tracking
│   │   ├── constants/             # AppStrings, AppColors, legal texts
│   │   └── services/              # Supabase, auth, quests, location, permissions, analytics
│   │       └── data/               # Legacy mock data (pre-Supabase)
│   ├── web/index.html            # PostHog configuration
│   ├── scripts/vercel_build.sh   # Vercel build script
│   └── vercel.json
└── backend/                     Node.js/Express API — Supabase (service role), deployed on Render
    ├── src/
    │   ├── routes/                # quests, trips
    │   ├── middleware/            # requireAuth, requireRole, requireQuestCreator, requireAdmin
    │   └── lib/                    # Supabase client, distance, input validation
    └── supabase/                  # SQL migrations (run in the Supabase SQL editor, in order)
```

## Getting started

### Prerequisites
- Node.js 18+
- Flutter SDK (stable channel) and Chrome
- A [Supabase](https://supabase.com) project

### Backend

```bash
cd backend
cp .env.example .env   # fill in your Supabase credentials
npm install
npm run dev
npm test               # unit tests (node --test)
```

### Frontend

```bash
cd frontend
cp .env.example .env   # fill in SUPABASE_URL and SUPABASE_ANON_KEY
flutter pub get
flutter run -d chrome
flutter test
flutter analyze
```

## Map

The map is rendered with [flutter_map](https://pub.dev/packages/flutter_map) (`latlong2` for coordinates) and OpenFreeMap vector tiles (OpenStreetMap data, no API key). The style is defined in `frontend/assets/map_style.json`.

## Analytics (PostHog)

PostHog only runs on the web build, and only after the user accepts analytics on the consent screen: without consent the SDK is not even downloaded. The choice can be changed later from the profile. PostHog is configured in `frontend/web/index.html` and called only through `AnalyticsService`. Never send emails, names, GPS coordinates or photos to PostHog.

## Environment variables

| Variable | Where | Description |
|---|---|---|
| `SUPABASE_URL` | backend + frontend | Supabase project URL |
| `SUPABASE_SERVICE_ROLE_KEY` | backend only | Service role key (never expose to client) |
| `SUPABASE_ANON_KEY` | frontend only | Public anon key |
| `ALLOWED_ORIGIN` | backend | CORS allowed origin |
| `PORT` | backend | Backend listen port (defaults to `3000`) |

The frontend `.env` is not committed. On Vercel it is generated at build time from the project's environment variables.

## Deploy (frontend → Vercel)

The Vercel project is connected to `PIE-equipe-5/traveltrack-webapp` with `frontend/` as Root Directory. Every push to `main` deploys to production; other branches get preview deployments. `vercel.json` runs `scripts/vercel_build.sh`, which downloads Flutter, writes `.env` from `SUPABASE_URL` and `SUPABASE_ANON_KEY`, and runs `flutter build web --release` (output: `build/web`). Set both variables in the Vercel project settings and redeploy after changing them.

## Deploy (backend → Render)

Push the repo and connect `backend/` as a Render Web Service. Set env vars in the Render dashboard. The `render.yaml` in `backend/` documents the expected configuration.

The frontend reads quests and GPS progress directly from Supabase using the
signed-in user's session; Express is not required for this feature. Configure
`SUPABASE_URL` and `SUPABASE_ANON_KEY` in Vercel and redeploy after changes.
Never put the service role key in the frontend.

The quest preview shows the distance from the current position when location
access is already available; otherwise it displays that distance as unavailable.

Starting a quest shows its numbered steps, or its own marker if it has no steps.
The map centers on the first step, or on the quest if it has no steps; the
active quest panel lists all step titles and descriptions.
Swipe the panel down to minimize it; tap or swipe its tab up to reopen it.
The nearby-quest panel shows filtered quests ordered by distance. Swipe
horizontally or use its arrows to select another quest and center the map on it.
GPS checks validate steps in order; the last step marks the location verified,
or the quest's own position is used when there are no steps. After confirmation,
stopping hides the route but keeps stored progress. Apply
[005_quest_gps_progress.sql](backend/supabase/005_quest_gps_progress.sql)
in Supabase first. Its security-definer functions let authenticated users read
all quests regardless of other RLS policies: apply it only if all quests are
intended to be visible to all authenticated users, and review other existing
grants and policies. Position is provided by the client and can be spoofed.
Until photo validation exists, the app treats a verified location as a
succeeded quest: it shows a success message with the XP earned, leaves the map,
gets a "Réussie" badge in the list and appears in the profile (succeeded quest
count, total XP and the list of succeeded quests). This history comes from
[006_finished_quests.sql](backend/supabase/006_finished_quests.sql)
(`get_my_finished_quests`), to apply in Supabase after 005. The database status
stays `location_verified`, not `completed`: photo and AI verification are not
available in the frontend yet. The existing backend
photo-upload endpoint currently completes quests without AI validation and must
not be treated as an AI-verified proof.

The profile displays the signed-in Supabase Auth user's email, registration
name (`first_name` and `last_name`), and, when provided by an OAuth provider,
name and avatar, with the number of succeeded quests, the total XP earned and
the list of succeeded quests. Badges, country progress and photos are shown as
unavailable until their data sources are connected; the screen does not use
mock values.

Before enabling direct access, inspect the existing `quests` grants and RLS
policies in Supabase. Authenticated users need `SELECT` permission and a
matching RLS policy. For a table intended to expose all quests to every
authenticated user, the following SQL can be applied in the Supabase SQL
editor after checking for conflicting existing policies:

```sql
alter table public.quests enable row level security;
grant select on public.quests to authenticated;
create policy "Authenticated users can read quests"
  on public.quests for select to authenticated using (true);
```

This policy grants read access to every row, not write access. Other existing
permissive policies and grants can still allow anonymous access or writes;
review them separately. Enabling RLS may affect other existing clients.
If authenticated users see no quests, check the table data and RLS policies;
an empty response can also mean the current user cannot see any rows.

### Roles and quest creation

Each account has a role: `user` (default), `editor` (can create quests) or
`admin` (full rights). Roles are stored in Supabase Auth **App Metadata**
(`role`) and kept in sync with the `public.user_roles` table, where they can be
changed from the Supabase Table Editor (see
[004_user_roles.sql](backend/supabase/004_user_roles.sql)). Never use editable
User Metadata for authorization. The quest list shows an add button to
editors and admins. Sign out and back in after changing a role to refresh the
session and JWT. A revoked role may remain in an existing JWT
until that token expires or is refreshed.

Creation calls the `create_quest_with_steps` function with the user's JWT and
does not require Express. Apply the migrations in `backend/supabase/` in order
before deploying the frontend:
[004_create_quest_with_steps.sql](backend/supabase/004_create_quest_with_steps.sql)
creates the quest and zero to five ordered steps in one transaction (each step
requires a title, description, coordinates and a positive validation radius) and
does not grant direct access to `quest_steps`;
[004_user_roles.sql](backend/supabase/004_user_roles.sql) replaces the
admin-only INSERT policy of `quests_admin_insert.sql` with one allowing admins
and editors;
[007_editor_quest_creation.sql](backend/supabase/007_editor_quest_creation.sql)
lets `create_quest_with_steps` accept editors as well as admins. The button and route are not security boundaries: permissive
policies combine with OR, so any other INSERT policy or grant for
`anon`/`authenticated` may allow writes by plain users and must be reviewed
separately. Enabling RLS can affect other clients.

The start address and each step are placed with an address search that
suggests addresses and places as you type (French government geocoding API,
IGN Géoplateforme `https://data.geopf.fr/geocodage/search/`: free, no API key,
France only; only the typed text is sent). Picking a suggestion fills the
latitude and longitude, which can then be adjusted by tapping the small map,
with the "Use my location" button, or by editing the fields. The optional
image field accepts an HTTP(S) URL, not a file upload.
Quests without an image use the default Picsum image
`https://picsum.photos/seed/eiffel/400/300`, which requires network access.
