# CLAUDE.md

Guidance for Claude Code when working in this repository.

## Project

**Daily** — a personal organizer app for Android, built with Flutter.

Features:
- **Calendar & schedule** — events, meetings, birthdays, classes, reminders (with recurrence).
- **Habits** — daily habits, check-ins, streaks, progress stats.
- **Goals** — large and small goals, milestones, progress.
- **Weather** — current + forecast for the user's location, shown on the Today screen.
- **Quick notes** — instant capture, autosaved, available from every screen.

Status: Flutter project scaffolded (Android only). `prototype/` holds the earlier HTML/JS prototype — the behavioural and visual reference (Warm Cream style).

## Product decisions

- **Offline-first, local storage now, cloud sync later.** No accounts in v1. Data model and repositories must be sync-ready (see "Data rules").
- **Calendar is in-app only** for now. No device / Google Calendar integration in v1.
- **Cross-feature links (in scope for v1):**
  - Habits can feed goals (e.g. goal "Run 100 km" progresses from a "Run" habit's check-ins).
  - Goal and milestone deadlines appear in the calendar and Today agenda.
  - Notes can be attached to an event, habit, or goal.
- **Not in v1:** Android home-screen widgets, device calendar sync, cloud sync.
- **Localization:** English (`app_en.arb`, template) + Russian (`app_ru.arb`). All user-facing strings go through ARB files from day one — no hard-coded UI text. Use ICU plural rules for counts (Russian has one/few/many forms, e.g. "1 день / 2 дня / 5 дней"), and format dates/weekdays via `intl` with the active locale. Weeks start on Monday in every language so the calendar looks the same.

## Tech stack

| Concern | Choice |
|---|---|
| State management / DI | `flutter_riverpod` 3 with hand-written providers (no codegen) |
| Navigation | `go_router` (shell route with bottom nav) |
| Local DB | `drift` (SQLite) + `drift_flutter` |
| Models | Plain immutable Dart classes with hand-written `copyWith` (no freezed) |
| Notifications | `flutter_local_notifications` + `timezone` (exact alarms) |
| Weather | Open-Meteo API (no key) via `dio`, location via `geolocator` |
| Localization | `flutter_localizations` + `intl`, ARB files in `lib/l10n/` |
| UI | Material 3 via `package:material_ui`, custom "Warm Cream" theme in `lib/core/theme/app_theme.dart` (`context.palette` for accent colors), Nunito via `google_fonts` |
| Tests | `flutter_test`, `mocktail`, in-memory Drift DB for repository tests |

## Architecture

Feature-first, with three layers per feature.

```
lib/
  main.dart
  app.dart                 # MaterialApp.router, theme, localization
  core/
    database/              # Drift AppDatabase, table defs, migrations
    router/                # go_router config, shell with bottom nav
    notifications/         # scheduling service
    theme/
    l10n/ (or lib/l10n/)   # ARB files
    widgets/               # shared widgets
    utils/                 # date helpers, recurrence expansion, id generation
  features/
    today/                 # dashboard: agenda, habits due, weather, goals summary
    calendar/
    habits/
    goals/
    weather/
    notes/
      data/                # Drift DAOs, repository implementations, API clients
      domain/              # freezed models, repository interfaces, pure logic
      presentation/        # screens, widgets, Riverpod providers/controllers
```

Navigation: bottom nav tabs **Today · Calendar · Habits · Goals · Notes**. Weather lives on Today (with a detail screen). A global quick-note FAB opens a bottom sheet that autosaves.

### Layer rules

- `presentation` → `domain` only. Widgets never touch Drift or HTTP directly.
- `data` implements `domain` repository interfaces. Repositories expose `Stream`s for reactive UI.
- `domain` is pure Dart (no Flutter imports) — streak calculation, recurrence expansion, goal progress live here and are unit-tested.
- A feature must not import another feature's `data` layer. Cross-feature composition (Today agenda, goal progress from habits, calendar showing goal deadlines) goes through the other feature's `domain` interfaces / providers.

### Data rules (sync-ready)

- Every synced table has: `id` (UUID v4 text, generated client-side), `createdAt`, `updatedAt` (UTC), `deletedAt` (nullable — soft delete).
- Store timestamps in UTC; convert to local only in presentation.
- Never hard-delete user data in v1; filter `deletedAt IS NULL` in queries.
- Schema changes go through Drift migrations with a bumped `schemaVersion` — never edit an existing migration.

### Domain notes

- **Events:** one row per series, with an optional RRULE-style recurrence rule and exception dates; occurrences are expanded on the fly for a date range. Event types: event, meeting, birthday, class, reminder.
- **Habits:** habit definition (schedule: daily / specific weekdays / N times per week) + `habit_logs` (one row per completed date). Streaks are computed from logs, not stored.
- **Goals:** goal → milestones. Progress mode: `manual`, `milestones` (% completed), or `habit` (count of linked habit's logs toward a target). Goals and milestones have optional deadlines.
- **Notes:** markdown-free plain text with optional title; optional link via `linkedType` (`event` | `habit` | `goal`) + `linkedId`.
- **Weather:** last successful response cached in DB so Today shows data offline; refresh on app open if older than ~30 min.

## Commands

Toolchain: Flutter at `D:\flutter`, Android SDK at `E:\Android\Sdk`. Drive C: is nearly full, so dot-source the env script first in every PowerShell session — it keeps Gradle and pub caches on E: without changing system settings.

```powershell
. .\tools\env.ps1
```

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # codegen: drift
flutter gen-l10n
flutter analyze
flutter test
flutter run
```

## Conventions

- **Material import:** Flutter 3.50 deprecated `package:flutter/material.dart`. Always import `package:material_ui/material_ui.dart` (it also provides `GlobalMaterialLocalizations`).
- Run `build_runner` after changing any Drift table; generated `*.g.dart` files are committed.
- App icon: `tools/make_icon.ps1` draws `assets/icon/*.png`, then `dart run flutter_launcher_icons`. In-app logo: `DailyLogo` / `DailyMark` in `lib/core/widgets/daily_logo.dart`.
- Weeks start on Monday everywhere (`startOfWeek`, month grid, weekday pickers).
- Lint with `flutter_lints` (or `very_good_analysis`); `flutter analyze` must be clean.
- Android: request `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, and location permissions at the point of use, not at startup.
