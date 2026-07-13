# ZimStay Finder — Frontend

Flutter cross-platform app (Android, iOS, Web).

## Setup

```bash
cd frontend
cp .env.example .env
flutter pub get
flutter create . --org com.zimstay.finder   # first time: gradle wrapper, icons
```

## Run

```bash
# Mobile (device/emulator)
flutter run

# Web
flutter run -d chrome
```

## Environment (`.env`)

```env
GEMINI_API_KEY=
MAPS_API_KEY=
FIREBASE_ENABLED=false
REST_API_URL=http://localhost:3000/api
REST_API_KEY=zimstay_dev_api_key

DB_HOST=localhost
DB_PORT=5432
DB_NAME=zim_db
DB_USER=postgres
DB_PASSWORD=admin
```

Start the backend first (`cd ../server && npm run dev`), then use **Cloud Sync** in the app.

## Project structure

```
frontend/
├── lib/
│   ├── core/           # theme, config, utils
│   ├── domain/models/  # data models
│   ├── data/           # local DB, API services
│   ├── features/       # auth, search, listings, maps, owner...
│   └── shared/         # reusable widgets
├── android/
├── ios/
├── web/
└── test/
```

## Demo accounts

| Role | Email | Password |
|------|-------|----------|
| Tenant | `tenant@zimstay.demo` | `demo1234` |
| Owner | `owner@zimstay.demo` | `demo1234` |

## Tests

```bash
flutter test
flutter test integration_test/app_test.dart
```
