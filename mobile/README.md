# Shaun - Flutter app

Member client for Shaun: create an account, log verified climate
actions, use the VIC wallet, circular marketplace, community feed, KYC, and
profile. Talks to the Express API in `../backend`. Only member accounts
(role `user`) can sign in; merchants and organisation admins use the web.

## Run

```bash
flutter pub get
flutter run
```

The API address is baked in as `https://shaungxo.onrender.com` and is not
shown in the UI. Rebuild with a different host if needed:

```bash
flutter run --dart-define=API_BASE=https://your-deployment.onrender.com
```

## Build

```bash
flutter analyze
flutter test
flutter build apk --release   # -> build/app/outputs/flutter-apk/
flutter build web --release   # -> build/web
```

A prebuilt APK is committed at `../apk/BioPulse-Shaun-release.apk`.

New members create their account in the app. The seeded member demo is
`demo@biopulse.earth / Demo@123`; the admin account
(`admin@biopulse.earth / Admin@123`) is for the operator-only web control room
(users and merchants are rejected there).

The app bundles Manrope (body) and Sora (display) fonts and uses an indigo/cyan
theme; the server address is baked in and cannot be edited in the UI.

## Cycling with live GPS

Select **Cycling** on the Earn tab and tap **Start GPS ride**. The ride screen
asks for location permission, draws the route on an OpenStreetMap map, and
tracks distance, moving time and speed. Temperature and rainfall context come
from `GET /api/satellite/context` and are attached to the claim. The app
classifies the trip (cycling, walking, motorised) from the speed profile and
only submits cycling rides; the backend re-checks `rideSource`, `modeDetected`
and average speed and rejects motorised telemetry. The ride is then verified by
the normal AI pipeline, and VICs/CO2e are computed server-side.

Location permissions are declared in `android/app/src/main/AndroidManifest.xml`
(`ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`). No background location is
used - tracking stops when the ride screen closes.

## Structure

- `lib/core` — API client, theme, data helpers
- `lib/state` — `AppState` store for member flows
- `lib/widgets` — shared UI kit
- `lib/screens` — member screens (admin screens retained for the web console build)
- `assets/icon` — app logo master artwork
