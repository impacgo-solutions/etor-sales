# Etor Sales

A Flutter app for real-estate sales teams to upload plot-tour videos and photos, boost them as ads on Instagram, Facebook and YouTube, and manage the incoming buyer leads. Built from the Stitch designs in the parent folder (`../*_etor_sales/` and `etor_sales_mobile_design_system/DESIGN.md`).

## Run

```bash
flutter pub get
flutter run                 # Android / iOS device or emulator
flutter test                # 19 tests: data logic, screen layouts, integrations
flutter build apk --release
flutter build web --release --base-href /etor-sales/
```

**Web demo:** https://impacgo-solutions.github.io/etor-sales/. Every push to `main` runs the tests, builds the web app and publishes it to the `gh-pages` branch (`.github/workflows/deploy-web.yml`). On the web, photos and videos picked from the device play for the current session only; the bundled sample media always works.

## Screens

| Design screen | Flutter file | Extras beyond the mock |
|---|---|---|
| Home | `screens/home/home_screen.dart`, `upload_card.dart` | Count-up stats, spend breakdown sheet, campaign progress bar, more-options menu (view leads, edit, pause/resume, end, duplicate, delete with undo), pull to refresh |
| Leads CRM | `screens/leads/leads_screen.dart` | Live search (name, phone, ad, location), platform chips, stage filter and sort sheet, per-ad filter, loads more as you scroll, empty state |
| Lead Details | `screens/leads/lead_details_screen.dart` | Tap the phone number to copy it, pipeline stage picker, notes, activity timeline, Call and WhatsApp buttons that also log the contact |
| Upload | `screens/upload/upload_screen.dart` | Real gallery and camera picking (200 MB limit), recents, view-all grid, floating Next bar |
| Upload Video Details | `screens/upload/upload_details_screen.dart` | Character counters, validation, tag chips, replace media, Clear, Save as draft, edit mode |
| Boost Campaign | `screens/boost/boost_sheet.dart` | Connect YouTube from the sheet, budget slider with hints, audience picker, live lead estimate, activating → active states |
| Boost Success | `screens/boost/boost_success_screen.dart` | Animated confetti, summary built from the real campaign |
| Not in the mocks | Notifications, Profile & Settings, All Uploads, Add/Edit Lead, full-screen media preview | — |

## Architecture

```
lib/
  core/theme/     design tokens (colors, Inter type scale, radii, shadows) + ThemeData
  core/utils/     formatting (₹ Indian notation, time ago), contact launchers, media picker
  data/models/    Upload, Lead (+activity), MediaRef, SocialAccount, AppNotification
  data/repository.dart   JSON persistence (SharedPreferences)
  data/seed.dart         demo data that matches the designs (128 leads, ₹42K spent…)
  state/app_state.dart   the single source of truth (ChangeNotifier + Provider)
  widgets/        Pressable, AppButton, AppCard, pills, platform glyphs, toast, sheets
  screens/        one folder per feature
```

- **Data:** every change is saved immediately. Picked media is copied into the app's documents folder so the OS can't clean it up. Campaign spend is worked out from the daily budget × days elapsed, and pausing freezes it. Campaigns end themselves when their run is over.
- **Swapping in a backend:** replace `Repository` with an API client. The screens only talk to `AppState`.
- **Demo lead simulation:** live ads produce sample leads in real time (in-app toast plus a notification). Turn it off in Profile → Preferences. Profile → Data can reset the demo data or wipe everything.
- **Icons and fonts:** Phosphor Icons (regular, bold, fill and duotone styles, including brand logos) and the Inter font, bundled in `assets/fonts` so text looks right offline. Sample photos are bundled in `assets/images`.

## Integrations (company-managed, admin only)

Profile → Company → **Integrations** (visible when *Admin access* is on).

- **Workspace:** company name, server URL, optional workspace ID, and **Demo / Live** mode, with a connection test. To set the app up for another company, change these and reconnect.
- **Meta (Facebook + Instagram):** App ID, App secret and a System User token → pick the ad account, Page and Instagram account → copy the webhook URL and verify token into Meta → add the privacy policy URL.
- **Google Ads (YouTube):** developer token, OAuth client ID and secret, refresh token, customer ID (and manager ID if any) → pick the YouTube channel → copy the webhook URL and key into the Google lead form.
- **Security:** secrets are write-only. They're sent once over HTTPS and the phone keeps only a masked hint (`EAA…4f2a`). Leaving a secret field blank keeps the current value.
- Sales reps only see whether each platform is connected. On an unconnected platform, the Boost sheet tells them to ask their admin.

**Server calls the app makes in Live mode** (`lib/data/integration_service.dart`, JSON over HTTPS with an `X-Workspace-Id` header):

| Method & path | Purpose |
|---|---|
| `GET /health` | Connection test |
| `POST /integrations/meta/verify` | `{appId, appSecret?, systemUserToken?}` → `{setupId, adAccounts[], pages[], instagramAccounts[]}` |
| `POST /integrations/meta/connect` | `{setupId, adAccountId, pageId, instagramId?, verifyToken, privacyPolicyUrl}` |
| `POST /integrations/meta/test` · `DELETE /integrations/meta` | Test / disconnect |
| `POST /integrations/google/verify` | `{clientId, clientSecret?, refreshToken?, developerToken?, customerId, loginCustomerId?}` → `{setupId, channels[]}` |
| `POST /integrations/google/connect` | `{setupId, channelId, webhookKey}` |
| `POST /integrations/google/test` · `DELETE /integrations/google` | Test / disconnect |

Each asset is `{id, name, subtitle?}`. On failure the server returns an error status with `{message}`, which the app shows as-is.
