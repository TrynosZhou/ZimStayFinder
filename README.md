# ZimStay Finder

Cross-platform rental property marketplace for **Zimbabwe**.

Monorepo layout:

```
ZimStay-Finder/
├── frontend/    # Flutter app (Dart)
├── server/      # TypeORM + Express API (Node.js)
└── README.md
```

## Quick start

### Backend

```bash
cd server
cp .env.example .env
npm install
npm run db:init
npm run seed
npm run dev
```

API: http://localhost:3000

### Frontend

```bash
cd frontend
cp .env.example .env
flutter pub get
flutter create . --org com.zimstay.finder   # first time only

flutter run              # mobile
flutter run -d chrome    # web
```

### Demo logins

| Role | Email | Password |
|------|-------|----------|
| Tenant | `tenant@zimstay.demo` | `demo1234` |
| Owner | `owner@zimstay.demo` | `demo1234` |

---

See [frontend/README.md](frontend/README.md) for Flutter details and [server/](server/) for API setup.
