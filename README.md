# Linkbook

A link-saving app with categorized lists — offline-first, with optional cloud
sync when you sign in with Google.

Linkbook is published on [Google Play](https://play.google.com/store/apps/details?id=com.labirend.linkbook)
(Free, ad-free, no analytics). This repository exists for **transparency**: you
can audit exactly what the app does with your data.

## Transparency

The point of this repository is trust, not redistribution. You can verify for
yourself that:

- **No ads, no analytics, no trackers.** The app makes no tracking network
  calls. The only HTTP requests it sends are to your own saved pages (to fetch
  titles/icons), to Google Fonts, and — only if you sign in — to its backend.
- **Your data stays on your device by default.** Links and lists live in a
  local SQLite database. Cloud sync is strictly opt-in via Google sign-in.
- **The backend is separate.** All cloud CRUD goes through a REST API
  authenticated with your Supabase session token. The API server code is not
  part of this repository.
- **Nothing is hidden.** If you find anything in this code that contradicts
  the above, please open an issue.

## Features

- Save links into categorized lists with icons and colors
- Offline-first: everything works without an account
- Optional Google sign-in for cross-device sync
- Auto-fetch page title and favicon when saving a link
- Public list sharing via token (`linkbook://share/{token}` deep link) and
  share codes
- Full-text search, trash with 30-day restore, 4-digit PIN lock
- In-app or external browser mode, light/dark themes, Turkish & English UI
- Receive links shared from other Android apps

## Getting started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart SDK
  `^3.10.4`)
- An Android device or emulator

### Setup

```bash
git clone https://github.com/labirend/linkbook.git
cd linkbook
cp .env.example .env    # REQUIRED — the build fails without a .env file
flutter pub get
flutter run
```

Edit `.env` and fill in your own values:

| Variable | Purpose |
| --- | --- |
| `SUPABASE_URL` / `SUPABASE_ANON_KEY` | Supabase project used for authentication (anonymous + Google OAuth) |
| `API_BASE_URL` | Base URL of the data API |

> `.env` is intentionally **not** committed. Never commit real values.

### Release build

```bash
flutter build apk --release
```

Release signing reads `android/key.properties` (keystore path, alias,
passwords) — this file is gitignored and must be created locally if you build
your own release. See the
[Flutter Android deployment docs](https://docs.flutter.dev/deployment/android).

## Architecture

```
lib/
├── main.dart                  # App entry: dotenv + Supabase init, deep links
├── core/                      # Theme, TR/EN strings
├── data/models/               # ListModel, LinkModel, SettingsModel
├── providers/                 # ChangeNotifier state (Provider pattern)
├── screens/                   # intro, home, list detail, search, trash,
│                              # settings, PIN, shared list viewer
├── widgets/                   # Dialogs and list/link cards
├── services/
│   ├── local_database_service.dart  # SQLite (offline source of truth)
│   ├── api_client.dart              # REST client (Bearer JWT + X-App-Id)
│   ├── linkbox_service.dart         # Cloud CRUD via the API
│   ├── metadata_service.dart        # Title/favicon fetch
│   └── share_intent_service.dart    # Android share receiver
└── utils/                     # Google OAuth flow, share helpers
```

**Data flow:** screen → provider → service → local SQLite, or (when signed
in) → REST API. The `useLocalDatabase` flag switches between the two.

## Privacy

See [privacy_policy.html](privacy_policy.html). In short: no ads, no
analytics, data on your device unless you opt into cloud sync.

## License

[PolyForm Noncommercial License 1.0.0](LICENSE) — free for personal,
educational, research, and other noncommercial use. **Commercial use requires
a separate license from the copyright holder.**

> Required Notice: Copyright (c) 2026 Doğan Acar (Labirend) - Linkbook.
> Commercial use of this software requires a separate license from the
> licensor. Open a GitHub issue or contact the developer through the Google
> Play listing to discuss commercial licensing.
