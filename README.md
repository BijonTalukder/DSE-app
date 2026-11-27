# DSE Sim (Flutter)

Paper trading for the Dhaka Stock Exchange: real DSE prices, virtual money, short lessons.

## Run
1. Start the backend (`../paper-trading-bd-backend`):
   - Real data: `pnpm dev` (uses `MONGODB_URI` from `.env`)
   - Sample data, no MongoDB needed: `MARKET_ALWAYS_OPEN=true pnpm dev:memory`
2. Run the app:
   - Android emulator: `flutter run` (talks to `http://10.0.2.2:5000/api/v1`)
   - Real phone on Wi-Fi: `flutter run --dart-define=API_BASE_URL=http://<PC-LAN-IP>:5000/api/v1`
   - Chrome: `flutter run -d chrome`

## Test
- `flutter analyze`
- `flutter test` (unit + widget tests against an in-memory fake API)
- End to end against a running backend:
  `E2E_BASE_URL=http://localhost:5055/api/v1 flutter test test/e2e`

## Release
`flutter build appbundle --dart-define=API_BASE_URL=https://<your-api>/api/v1`
Signing is still the debug key: set up an upload keystore in `android/key.properties`
before the first Play Store upload.

## Structure
- `lib/core` config, API client (token refresh), theme, number formatting, glossary
- `lib/data` models and the repository (all server calls)
- `lib/state` Riverpod providers
- `lib/ui` shared widgets and screens
- `assets/lessons/lessons.json` bundled lessons and quizzes (Bangla)
- `assets/fonts` Hind Siliguri and Plus Jakarta Sans (SIL Open Font License)
