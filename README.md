# MyInvestIn Mobile App (Flutter iOS & Android) + Modular FastAPI Backend

Cross-platform Flutter mobile application for **myinvestin.co.uk** featuring the website's exact color palette (`#08788A` primary teal, `#CBA135` gold, `#0F172A` navy/ink, `#F8FAFC` slate background, `Plus Jakarta Sans` typography) and a clean modular FastAPI backend matching the `myinvestin.co.uk/api/*` contract.

## Clean System Architecture

### 1. Flutter App (`myinvestin_app/lib/`) — Feature-First Clean Architecture
- `main.dart` — Entry point
- `app/` — `myinvestin_app.dart` (MaterialApp & Theme), `app_state.dart` (reactive state & persistence)
- `core/`
  - `config/api_config.dart` — Environment switcher (`--dart-define=API_BASE_URL=...`, Android `10.0.2.2`, iOS `127.0.0.1`, Live `https://myinvestin.co.uk`)
  - `network/api_client.dart` — Typed REST client for auth, listings, AI Finder, saved items, leads, notifications & billing
  - `theme/app_colors.dart`, `theme/app_theme.dart` — Website design tokens
  - `utils/uk_calculators.dart` — Mortgage repayment + UK SDLT / LTT / LBTT tax calculator
  - `widgets/` — Reusable UI components (`myinvestin_logo.dart`, `network_image_box.dart`, `property_card.dart`, `section_heading.dart`, `empty_state_card.dart`)
- `features/` — Isolated domain `models/` & `presentation/` per feature:
  - `auth/` (`splash_screen.dart`, `auth_screen.dart`, `user_profile.dart`)
  - `shell/` (`main_shell.dart`)
  - `properties/` (`home_screen.dart`, `property_search_screen.dart`, `property_details_screen.dart`, `map_explorer_screen.dart`, `list_property_screen.dart`, `my_listings_screen.dart`, `property_item.dart`)
  - `ai_finder/` (`ai_finder_screen.dart`, `ai_analysis_report.dart`)
  - `saved/` (`saved_screen.dart`)
  - `enquiries/` (`enquiries_screen.dart`, `inquiry_lead.dart`)
  - `notifications/` (`notifications_screen.dart`, `app_notification.dart`)
  - `profile/` (`profile_screen.dart`, `subscription_screen.dart`, `help_screen.dart`, `subscription_plan.dart`)

### 2. FastAPI Backend (`backend/app/`) — Modular Router + Service Architecture
- `main.py` — App factory, CORS, `/media` static mount, router registration
- `core/` — `config.py`, `database.py` (SQLite DDL & seed data), `security.py` (PBKDF2 + JWT auth)
- `schemas/` — `auth.py`, `property.py`, `engagement.py`
- `services/` — `serializers.py` (strict owner PII redaction + postcode geocoding)
- `routers/` — `auth.py`, `properties.py`, `ai_finder.py`, `engagement.py`

## Running Locally

### Backend API
```powershell
cd backend
.\.venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```
- Swagger Docs: `http://127.0.0.1:8000/docs`
- Demo Login: `investor@myinvestin.co.uk` / `Invest2026!`
- Run Tests: `$env:PYTHONPATH="$PWD\backend"; .\backend\.venv\Scripts\python.exe -m pytest backend\tests -v`

### Mobile (Android & iOS) & Web
```bash
cd myinvestin_app
flutter pub get
flutter test
flutter run                     # Runs on connected Android / iOS device or emulator
flutter run -d chrome           # Runs on Chrome Web
```

> **Note for Physical Phones:** Set your computer's LAN IP or production URL via **Profile → Backend API Settings** inside the app, or build with `--dart-define=API_BASE_URL=https://myinvestin.co.uk`.
> **App Store / Google Play Subscriptions:** Connect `in_app_purchase` (StoreKit / Google Play Billing) to `POST /api/subscriptions/verify-iap` before publishing digital subscriptions.
