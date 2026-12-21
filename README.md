# Fasting

A personal Android intermittent-fasting app built with Flutter. Start and stop fasts, follow popular protocols (12:12 to 23:1), see what your body is doing in each fasting phase, and keep a calendar of past fasts. Everything is stored on the device.

<p align="center">
  <img src="docs/screenshots/timer.png" width="220" alt="Timer screen with an active fast" />
  <img src="docs/screenshots/calendar.png" width="220" alt="Calendar with streak and history stats" />
  <img src="docs/screenshots/log.png" width="220" alt="Water and weight log" />
  <img src="docs/screenshots/settings.png" width="220" alt="Settings with light, dark and system themes" />
</p>

## Features

- **Timer:** a gradient ring with fasting-phase milestones. A flame marker shows your current position on the ring. Start, stop, and edit the start time.
- **Protocols:** 12:12, 14:10, 16:8, 18:6, 20:4, 23:1, or a custom fast length.
- **Phases:** what happens in the body at each stage, from the fed state to extended fasting. Each phase has a summary, what you may feel, and tips.
- **Calendar:** streak, best streak and average length. Add a fast manually, tap a completed fast to edit it, and confirm before deleting.
- **Log:** water intake against a daily goal, and a weight trend chart.
- **Eating-window schedule:** optional daily window that drives the next fast start and end.
- **Notifications:** phase changes and goal reached during a fast.
- **Home-screen widget:** shows the current phase and the elapsed time.
- **Themes:** light, dark, or follow the system.

> The phase information is general educational content, not medical advice. Talk to a clinician before starting a fasting regimen, especially if you are pregnant, diabetic, or take medication.

## Tech stack

- Flutter (Material 3), Dart
- Riverpod for state management
- drift (SQLite) for storage, SharedPreferences for settings
- flutter_local_notifications with timezone support
- home_widget with a native Android widget
- table_calendar and fl_chart

## Getting started

Requirements: Flutter (stable), JDK 17, and the Android SDK. `scripts/env.sh` sets the paths for a macOS install.

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

## Scripts

| Script | What it does |
| --- | --- |
| `scripts/build.sh` | Code generation, analyzer, tests, and a debug APK. Add `--release` for a release APK, or `--skip-checks` to skip analyze and test. |
| `scripts/deploy_emulator.sh` | Builds the debug APK, starts the `fasting_pixel` emulator if needed, and installs and launches the app. Options: `--no-build`, `--fresh`. |
| `scripts/build_release.sh` | Runs the checks and builds release APKs split per ABI into `dist/`. |

## Project layout

```
lib/
  data/        drift database, repositories, app settings
  domain/      protocols, fasting phases, schedule, stats
  features/    timer, calendar, log, phases, settings
  services/    notifications, home-screen widget
android/        native code (widget provider, manifest)
test/           unit tests for domain and data logic
assets/icon/    app icon source (1024×1024 PNG)
```

## Testing

```sh
flutter test
flutter analyze
```

## Status

This is a personal project and is not yet published. The release builds are signed with the debug key.
