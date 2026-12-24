# IponQuest

A personal app for saving money and tracking income and expenses, in Philippine pesos (₱). It's built with Flutter for Android, iOS and the web (PWA), and works offline with no login.

> **Status:** in development. The features below are the planned scope.

## Features

- Log income (School money, Work, Others) and expenses (Transport, Food, Others)
- View today's and previous days' entries, with daily totals
- Set and change a savings goal and track progress
- Add entries from a floating action button
- Label each entry as Cash or GCash
- Export and import data for backup
- Consistent currency format, such as ₱1,500.00

## Tech stack

- Flutter (Dart)
- Drift (SQLite), including WASM support for web

## Getting started

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install). Android builds need Android Studio, and iOS builds need a Mac with Xcode.

```bash
git clone <your-repository-url>
cd ipon-quest
flutter pub get
dart run build_runner build   # generates the Drift database code
flutter run                   # or: flutter run -d chrome
```

## Build

```bash
flutter build apk --release   # Android
flutter build ios --release   # iOS
flutter build web --release   # Web / PWA
```

The web build is in `build/web`. Host it over HTTPS so it can be installed as a PWA. The web database also needs `sqlite3.wasm` and `drift_worker.js` in the `web/` folder (see the Drift web documentation).

## Data and privacy

Records are stored only on your device or browser. Deleting the app or clearing browser data erases them, so export a backup regularly.

## Roadmap

- [ ] Database and screen layouts
- [ ] Income and expense logging
- [ ] History and savings goal
- [ ] PWA and offline support
- [ ] Backup and restore
- [ ] GCash tracking
