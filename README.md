# TravelTrack

> "Donnez un score à votre curiosité." Turns exploring a city into a real-world game — users discover geolocated cultural/food/history quests, validate them with a photo + GPS check, and track their progress across the city..

Flutter frontend (MVVM) + Node.js/Express backend, backed by Supabase.

## Structure

```
traveltrack-webapp/
├── frontend/                    Flutter app (MVVM)
│   └── lib/src/
│       ├── models/               # Quest, FeedItem, ...
│       ├── viewmodels/           # AuthViewModel, ...
│       ├── views/                # Home, Map, Feed, QuestsList, Search, Profile, AddQuest, TripDetail
│       │   └── auth/              # Login, Register
│       ├── widgets/               # Shared widgets (QuestCard, ...)
│       ├── navigation/            # go_router config + tab shell
│       └── services/
│           ├── auth_service.dart
│           ├── supabase_client.dart
│           └── data/               # Mock data (pre-backend-integration)
└── backend/                     Node.js/Express — Supabase (service role) + Render deployment
    └── src/
        ├── routes/                # trips, ...
        ├── middleware/            # requireAuth
        └── lib/                    # Supabase client
```

## Getting started

### Prerequisites
- Node.js 18+
- Flutter SDK (stable channel) + Android Studio / Xcode (for device/emulator)
- A [Supabase](https://supabase.com) project

### Backend

```bash
cd backend
cp .env.example .env   # fill in your Supabase credentials
npm install
npm run dev
```

### Frontend

```bash
cd frontend
cp .env.example .env   # fill in your Supabase credentials + API URL
flutter pub get
flutter run   # pick an Android/iOS device or emulator
```

## Map

The map is rendered natively with [flutter_map](https://pub.dev/packages/flutter_map) (`latlong2` for coordinates) — no WebView involved.

## Environment variables

| Variable | Where | Description |
|---|---|---|
| `SUPABASE_URL` | backend + frontend | Supabase project URL |
| `SUPABASE_SERVICE_ROLE_KEY` | backend only | Service role key (never expose to client) |
| `SUPABASE_ANON_KEY` | frontend only | Public anon key |
| `ALLOWED_ORIGIN` | backend | CORS allowed origin |
| `PORT` | backend | Backend listen port (defaults to `3000`) |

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
The GPS state does not mark the quest completed: photo and AI
verification are not available in the frontend yet. The existing backend
photo-upload endpoint currently completes quests without AI validation and must
not be treated as an AI-verified proof.

The profile displays the signed-in Supabase Auth user's email, registration
name (`first_name` and `last_name`), and, when provided by an OAuth provider,
name and avatar. Profile statistics, badges, country progress, completed
quests, and photos are shown as unavailable until their data sources are
connected; the screen does not use mock values.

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

### Admin quest creation

The quest list exposes an add button when Supabase Auth **App Metadata**
contains `{"role": "admin"}`. Configure this trusted metadata using the
Supabase dashboard or Admin API with the service role; never use editable
User Metadata for authorization. Sign out and back in after changing the role
to refresh the session and JWT. A revoked role may remain in an existing JWT
until that token expires or is refreshed.

Creation uses the user's JWT and does not require Express. Apply
[004_create_quest_with_steps.sql](backend/supabase/004_create_quest_with_steps.sql)
in Supabase after creating `quests` and `quest_steps`, before deploying the
frontend. The function checks trusted admin metadata and creates the quest and
zero to five ordered steps in one transaction. Each step requires a title,
description, coordinates and a positive validation radius. It does not grant
direct access to `quest_steps`. The button and route are not security
boundaries: review existing grants and RLS policies separately, as other
permissive policies may allow direct writes.

Enter latitude and longitude separately from the address; the app does not
geocode it. The optional image field accepts an HTTP(S) URL, not a file upload.
Quests without an image use the default Picsum image
`https://picsum.photos/seed/eiffel/400/300`, which requires network access.
