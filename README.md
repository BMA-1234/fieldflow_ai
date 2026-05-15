# FieldFlow AI

A Flutter mobile app for field service technicians. Capture field notes by typing or voice, process them with Claude AI, and get structured job summaries, issue lists, recommended actions, and professional follow-up messages — all stored locally on device.

## Features

- **AI-powered job extraction** — paste or dictate raw field notes; Claude extracts title, location, issues, actions, and a follow-up message
- **Voice input** — record notes hands-free in the field
- **Local SQLite storage** — all jobs saved on device, no cloud required
- **Follow-up regeneration** — rewrite the customer message in Professional / Friendly / Brief tone
- **Job history** — searchable list with priority color coding
- **OpenRouter support** — works with Anthropic API or OpenRouter

## Prerequisites

- [Flutter SDK 3.x](https://docs.flutter.dev/get-started/install) (tested on 3.19+)
- Android Studio or VS Code with Flutter extension
- A Claude API key from [console.anthropic.com](https://console.anthropic.com) or an OpenRouter key from [openrouter.ai](https://openrouter.ai)

## Setup

### 1. Install Flutter

Follow the official guide: https://docs.flutter.dev/get-started/install

Verify installation:
```bash
flutter doctor
```

### 2. Clone and install dependencies

```bash
git clone https://github.com/YOUR_USERNAME/fieldflow_ai.git
cd fieldflow_ai
flutter pub get
```

### 3. Configure local.properties (Android)

Edit `android/local.properties` and set your Flutter SDK path:

```
sdk.dir=C:\\Users\\YOU\\AppData\\Local\\Android\\Sdk
flutter.sdk=C:\\Users\\YOU\\flutter
```

### 4. Run the app

```bash
flutter run
```

Or build an APK:

```bash
flutter build apk --release
```

### 5. Add your API key

1. Open the app
2. Tap the settings icon (top right)
3. Enter your Claude API key
4. Optionally change the API endpoint (default: Anthropic; can switch to OpenRouter)
5. Tap **Save Settings**

## Project Structure

```
lib/
  main.dart                    # App entry point, theme setup
  models/
    job.dart                   # Job data model + enums
  services/
    ai_service.dart            # Claude API calls (extract + regenerate)
    job_service.dart           # SQLite CRUD operations
  screens/
    home_screen.dart           # Job list, search, stats
    new_job_screen.dart        # Text / voice input tabs
    job_detail_screen.dart     # AI results, copy/share, save
    settings_screen.dart       # API key + base URL config
  widgets/
    job_card.dart              # Job list card widget
android/
  app/src/main/
    AndroidManifest.xml        # Permissions: INTERNET, RECORD_AUDIO
```

## Permissions

- **INTERNET** — required for Claude API calls
- **RECORD_AUDIO** — required for voice input (requested at runtime)

## Tech Stack

| Layer | Technology |
|-------|-----------|
| UI | Flutter 3 / Material Design 3 |
| Language | Dart |
| AI | Claude claude-sonnet-4-6 (Anthropic / OpenRouter) |
| Storage | SQLite via `sqflite` |
| Voice | `speech_to_text` |
| Share | `share_plus` |

## License

MIT
