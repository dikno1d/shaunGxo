# BioPulse Ledger — Flutter app

Member/merchant client for BioPulse Ledger: verified climate actions, VIC wallet,
circular marketplace, community feed, KYC, and profile. Talks to the Express API
in `../backend`. Organisation admins use the web control room served by the
backend (Render), not this app.

## Run

```bash
flutter pub get
flutter run
```

Release builds target `https://shaungxo.onrender.com`; debug builds use
`http://10.0.2.2:4000` (Android) or `http://localhost:4000`. Override with:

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

Demo accounts: `demo@biopulse.earth / Demo@123` (member),
`merchant@biopulse.earth / Merchant@123` (seller). Admin org accounts are
rejected here — sign in on the web control room instead.

## Structure

- `lib/core` — API client, theme, data helpers
- `lib/state` — `AppState` store for member flows
- `lib/widgets` — shared UI kit
- `lib/screens` — member screens (admin screens retained for the web console build)
- `assets/icon` — app logo master artwork
