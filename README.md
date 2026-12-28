# UniPulse — Production Campus Super-App Monorepo

UniPulse is an offline-first, free-tier-optimized campus super-app built with **Flutter**, **Cloudflare Workers (Hono + R2 + KV + Turnstile)**, **Firebase (Firestore + Auth + Play Integrity App Check)**, and a **React + Vite + Tailwind CSS Admin CMS**.

---

## Architecture & Monorepo Layout

```
├── apps/
│   ├── api/        # Cloudflare Worker (Hono + TypeScript + Zod + R2 Snapshot Builder + KV Rate Limiter)
│   ├── admin/      # React + Vite + Tailwind Web Admin Portal (Module Builder, Listings, UGC Queue, Waiver Editor)
│   └── mobile/     # Flutter (Riverpod + go_router + Dio + Hive 0ms SWR + Firebase App Check)
├── firebase/
│   ├── firestore.rules
│   ├── firestore.indexes.json
│   └── firebase.json
└── package.json
```

### Core Guarantees
- **0ms Snapshot-First SWR Boot:** Flutter hydrates immediately from Hive (`@unipulse_swr_snapshot`, `@unipulse_meta_version`) and silently polls `GET /v1/sync?since={localVersion}` in the background. When unchanged, the Worker returns `{ upToDate: true }` or `304 Not Modified` with **0 Firestore reads**.
- **Strict Write Boundaries:** Only `cab_share`, `sell_stuff`, and `anon_tea` accept student submissions, and **all** student writes go through the Cloudflare Worker (Turnstile, KV per-device/IP cooldowns, Idempotency-Key deduplication, Zod schemas, profanity/phishing filtering). Direct Firestore client writes are denied in `firebase/firestore.rules`.
- **Incognito Night Mode Lock:** Unlocking Night Mode displays a mandatory click-wrap **Self-Risk & Zero-Liability Terms & Conditions** modal pulled dynamically from `config/waiver`. Riverpod's `ModeController` sits above `MaterialApp.router` so all tabs and routes stay locked in Obsidian Dark Mode (`#09090B`) until the user taps the single top-right **`Exit Night`** button.
- **Play Store UGC Guardrail:** Reports (`POST /v1/tea/:id/report`, `POST /v1/items/:id/report`) are deduplicated per device. At `3` unique reports, the Worker automatically hides the post from the public R2 snapshot and queues it in `/apps/admin` for 24-hour review.

---

## 1. Local Development Setup

### A. Start the Cloudflare Edge API (`/apps/api`)
```bash
npm install
cp apps/api/.dev.vars.example apps/api/.dev.vars
npm run dev:api
```
> Runs locally on `http://localhost:8787` with an automatic KV-backed seeded campus store until you add `FIREBASE_SERVICE_ACCOUNT_JSON`.

Run API typecheck and tests:
```bash
npm run typecheck --workspace=apps/api
npm run test --workspace=apps/api
```

### B. Start the Web Admin Portal (`/apps/admin`)
```bash
cp apps/admin/.env.example apps/admin/.env
npm run dev:admin
```
> Open `http://localhost:5173`. Before Firebase keys are configured, click **Enter Local Dev Admin Mode (`wrangler dev`)** to test Module Builder, Listings Manager, UGC Moderation Queue, and Waiver Editor live against `localhost:8787`.

---

## 2. Running on Your Android Phone (USB Debugging + `adb`)

1. Enable **USB Debugging** on your Android phone and verify connection:
   ```bash
   adb devices -l
   ```
2. Forward the local Cloudflare Worker port (`8787`) over USB so the phone reaches your local Edge API at `http://127.0.0.1:8787` without needing LAN IP firewall changes:
   ```bash
   adb reverse tcp:8787 tcp:8787
   ```
3. Bootstrap Flutter platform files (if `flutter` is installed) and launch on the connected device:
   ```bash
   cd apps/mobile
   flutter pub get
   flutter create . --platforms=android
   flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8787
   ```

---

## 3. Provisioning Cloudflare (R2 + KV + Turnstile + Worker Deploy)

1. Authenticate Wrangler:
   ```bash
   npx wrangler login
   ```
2. Create the R2 bucket and KV namespace:
   ```bash
   npx wrangler r2 bucket create unipulse-snapshots
   npx wrangler kv namespace create META_KV
   ```
3. Update `apps/api/wrangler.toml` with the returned KV `id` / `preview_id`, set `ENVIRONMENT = "production"`, `TURNSTILE_BYPASS_IN_DEV = "false"`, `FIREBASE_PROJECT_ID`, and `ADMIN_EMAILS`.
4. Create a **Turnstile** widget in the Cloudflare Dashboard and set secrets on the Worker:
   ```bash
   cd apps/api
   npx wrangler secret put TURNSTILE_SECRET_KEY
   npx wrangler secret put FIREBASE_SERVICE_ACCOUNT_JSON
   ```
5. Deploy the Worker:
   ```bash
   npm run deploy:api
   ```

---

## 4. Firebase Setup (Firestore Rules, Auth & Play Integrity App Check)

1. Deploy `firestore.rules` and `firestore.indexes.json`:
   ```bash
   cd firebase
   firebase deploy --only firestore:rules,firestore:indexes
   ```
2. In **Firebase Console → Authentication**:
   - Enable **Anonymous** sign-in (for students).
   - Enable **Email/Password** sign-in and create your admin account (add the email to `ADMIN_EMAILS` in `wrangler.toml` and/or set custom claim `admin: true` and a document in `/admins/{uid}`).
3. In **Firebase Console → App Check**:
   - Register your Android app (`com.unipulse.campus`) with **Play Integrity** (using your Play App Signing SHA-256 certificate fingerprint).
   - Download `google-services.json` into `apps/mobile/android/app/google-services.json` and uncomment `id("com.google.gms.google-services")` in `apps/mobile/android/app/build.gradle.kts`.

---

## 5. Building Signed Android `.aab` for Google Play Store

1. Generate an upload keystore (keep it safe & never commit):
   ```bash
   keytool -genkey -v -keystore unipulse-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias unipulse
   ```
2. Configure `signingConfigs.release` in `apps/mobile/android/app/build.gradle.kts` via `key.properties`.
3. Build the production App Bundle pointing at your deployed Worker URL and Turnstile Site Key:
   ```bash
   cd apps/mobile
   flutter build appbundle --release \
     --dart-define=API_BASE_URL=https://unipulse-edge-api.<your-subdomain>.workers.dev \
     --dart-define=TURNSTILE_SITE_KEY=<your-turnstile-site-key>
   ```
   Output: `apps/mobile/build/app/outputs/bundle/release/app-release.aab`.

4. Deploy `/apps/admin` to Cloudflare Pages:
   ```bash
   npm run build:admin
   npx wrangler pages deploy apps/admin/dist --project-name unipulse-admin
   ```
