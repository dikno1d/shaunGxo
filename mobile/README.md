# BioPulse Ledger — Flutter app

Cross-platform client for BioPulse Ledger: verified climate actions, VIC wallet,
circular marketplace, community feed, KYC, and the admin org panel. Talks to the
Express API in `../backend`.

## Run

```bash
flutter pub get
flutter run
```

The API base URL defaults to `http://10.0.2.2:4000` on Android and
`http://localhost:4000` elsewhere. Override it with:

```bash
flutter run --dart-define=API_BASE=https://your-deployment.onrender.com
```

You can also change the server URL from Profile → server settings at runtime.

## Build

```bash
flutter analyze
flutter test
flutter build apk --release   # -> build/app/outputs/flutter-apk/
flutter build web --release   # -> build/web
```

A prebuilt APK is committed at `../apk/BioPulse-Shaun-release.apk`.

Demo accounts: `admin@biopulse.earth / Admin@123` (org panel),
`demo@biopulse.earth / Demo@123` (member),
`merchant@biopulse.earth / Merchant@123` (seller).

## Structure

- `lib/core` — API client, theme, data helpers
- `lib/state` — `AppState` store for member and admin flows
- `lib/widgets` — shared UI kit
- `lib/screens` — member screens plus `screens/admin/*`
- `assets/icon` — app logo master artwork
