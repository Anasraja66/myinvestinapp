# MyInvestIn — Production Deployment & Google Play Store Guide

Follow these steps to take **MyInvestIn** live for real Android (Play Store) & iOS (App Store) users.

---

## Step 1: Deploy Backend API (HTTPS)

Deploy `backend/` to **Render.com** (using `render.yaml`), **Railway**, or any Docker host using `backend/Dockerfile`:

1. Push this repository to GitHub.
2. On **Render.com** → **New → Blueprint** → select your GitHub repo (`render.yaml` is auto-detected).
3. Render builds `backend/Dockerfile` with persistent storage at `/var/data/myinvestin.db` and generates `MYINVESTIN_JWT_SECRET`.
4. After deployment, verify:
   - `https://<your-api-domain>/api/health` → `{"status":"ok","service":"myinvestin-api"}`
   - `https://<your-api-domain>/admin` → **Web Admin Dashboard** (`admin@myinvestin.co.uk` / change default password immediately!)

---

## Step 2: Create Android Release Signing Key (Play Store Requirement)

1. Install **Android Studio** (includes `keytool` and Android SDK).
2. Generate your upload keystore (keep this `.jks` file and passwords safely backed up!):
   ```powershell
   keytool -genkey -v -keystore myinvestin_app\android\app\upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
3. Copy `myinvestin_app\android\key.properties.example` → `myinvestin_app\android\key.properties` and fill in your real passwords.

---

## Step 3: Build Play Store Bundle (`.aab`)

### Option A — Locally (after installing Android Studio):
```powershell
cd myinvestin_app
flutter build appbundle --release --dart-define=API_BASE_URL=https://<your-api-domain>
```
Output file for Google Play Console:
`myinvestin_app\build\app\outputs\bundle\release\app-release.aab`

### Option B — Cloud Build (GitHub Actions):
`.github/workflows/build_release.yml` automatically builds `app-release.aab` and `app-release.apk` on GitHub without needing Android Studio locally.

---

## Step 4: Upload to Google Play Console

1. Create a **Google Play Console** developer account (`play.google.com/console`, \$25 one-time fee).
2. Create App → **MyInvestIn** (`uk.co.myinvestin.myinvestin_app`).
3. Complete **Store Listing**:
   - App icon (`512×512 PNG`), Feature graphic (`1024×500`), Phone screenshots.
   - Privacy Policy URL (`https://myinvestin.co.uk/privacy` — in-app Terms & Privacy screens are also built in).
   - Data Safety & Content Rating forms.
4. Upload `app-release.aab` to **Internal Testing** first (test on real phones), then promote to **Production**.

---

## Important Security & Store Checklist Before Public Launch
- Change seeded default passwords (`admin@myinvestin.co.uk`, `agent@myinvestin.co.uk`, `owner@myinvestin.co.uk`, `investor@myinvestin.co.uk`) in production.
- Set `android:usesCleartextTraffic="false"` in `AndroidManifest.xml` once your backend uses `https://`.
- For paid digital subscriptions inside the app, wire `in_app_purchase` (Google Play Billing / Apple StoreKit) to `POST /api/subscriptions/verify-iap`.
