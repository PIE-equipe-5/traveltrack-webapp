# TravelTrack (Flutter)

Flutter web frontend for TravelTrack — bottom-tab navigation, a FlutterMap view with OpenFreeMap vector tiles, and Supabase auth/data via [supabase_flutter](https://pub.dev/packages/supabase_flutter).

The map style is defined in `assets/map_style.json`. It shows roads, street and city names, water and green areas without buildings or points of interest. Labels appear at different zoom levels. OpenFreeMap uses OpenStreetMap data and does not require an API key.

## Getting started

```bash
cp .env.example .env   # fill in SUPABASE_URL and SUPABASE_ANON_KEY
flutter pub get
flutter run -d chrome
flutter test
```

The quest list and map read the Supabase `quests` table using the signed-in
user's session. Each marker uses the stored `lat` and `lng`; `start_address`
is displayed on the quest detail page, rather than geocoded by the app. Enable
RLS and grant authenticated users SELECT access to the table as described in
the root README. An empty list can indicate either no quests or an RLS policy
that does not permit the current user to read them.

## Structure

```
lib/
└── src/
    ├── models/
    ├── viewmodels/   # ChangeNotifiers
    ├── views/        # Map, Quests, Feed, Profile, AddQuest, auth/, legal/
    ├── widgets/      # shared widgets
    ├── services/     # Supabase, auth, quests, location, permissions, analytics
    ├── navigation/   # go_router config, redirects, screen-view tracking
    └── constants/    # AppStrings, AppColors
```

Deployed on Vercel (see `vercel.json` and `scripts/vercel_build.sh`).
