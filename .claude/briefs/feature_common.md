# Shared brief for feature coders (Daily Flutter app)

Read `E:\Daily\CLAUDE.md` first. The working web prototype in `E:\Daily\prototype\` (js/app.js, css/styles.css) is the behavioural and visual reference — the Flutter screens should look and behave like it (Warm Cream style), adapted to native Material widgets.

## Environment
- Every PowerShell command: `Set-Location E:\Daily; . .\tools\env.ps1` first (flutter on PATH, caches on E: — drive C: is almost full).
- Flutter 3.50 / Dart 3.14. **Import Material as `package:material_ui/material_ui.dart`** — never `package:flutter/material.dart`.
- Riverpod 3 (`flutter_riverpod`): use `ConsumerWidget` / `ConsumerStatefulWidget`, `ref.watch(provider)` returns `AsyncValue` for StreamProvider/FutureProvider — handle with `.when(...)` or `.value ?? []`.
- No new packages. No tests (testing-expert does that).
- Three coders work in parallel. **Only edit files inside your own feature folders listed in your task, plus the ARB files.** Never edit lib/core/**, lib/app.dart, lib/main.dart, other features, pubspec.yaml, android/.

## What already exists (use it, don't duplicate)
- Theme: `lib/core/theme/app_theme.dart`. Colors via `Theme.of(context).colorScheme` and `context.palette` (extension): `accent` (terracotta), `onAccent`, `accentSoft`, `accentText`, `muted`, `track`.
- Shared widgets `lib/core/widgets/common.dart`: `pagePadding`, `SectionCard(title:, trailing:, child:)`, `PageHeader(title:, action:)`, `DailyProgressBar(percent:)`, `EmptyHint(text)`, `confirmDelete(context, name)`, `confirmDiscard(context)`, `showFormSheet(context, builder)` (rounded bottom sheet for add/edit forms).
- The app shell (`lib/core/widgets/app_shell.dart`) already provides the Scaffold, AppBar with logo + EN/RU toggle, bottom navigation and the quick-note FAB. **Your screen widgets must NOT create their own Scaffold/AppBar** — return a scrollable body (e.g. `ListView(padding: pagePadding, children: [...])`).
- Data: `lib/core/providers.dart`:
  - Repos: `eventsRepositoryProvider`, `habitsRepositoryProvider`, `goalsRepositoryProvider`, `notesRepositoryProvider`, `weatherRepositoryProvider`.
  - Streams: `eventsProvider`, `habitsProvider`, `habitLogsProvider`, `goalsProvider`, `milestonesProvider`, `notesProvider` (StreamProvider<List<…>>), `weatherProvider` (FutureProvider<WeatherResult>), `todayKeyProvider` (Provider<String>).
  - Domain models/logic: read the files in `lib/features/*/domain/` — Event/EventType/RepeatRule/occurrencesInRange; Habit/HabitLog/ScheduleType (weekdays 1=Mon…7=Sun) + isDue/currentStreak/bestStreak/completionRate; Goal/GoalSize/GoalMode/Milestone + goalProgress; Note/NoteLinkType; WeatherKind (+ `.emoji`), WeatherResult, describeCode. Dates are 'YYYY-MM-DD' strings; helpers in `lib/core/utils/date_utils.dart` (toDateKey, fromDateKey, addDays, startOfWeek (Monday), monthGrid(year, month 1-based) → 42 days).
- Localization: `AppLocalizations.of(context)` from `lib/l10n/app_localizations.dart`. ~156 keys already exist (ported from the prototype) — look in `lib/l10n/app_en.arb` and reuse them (e.g. `navHabits`, `habitsAdd`, `commonSave`, `unitDay(n)`, `goalsMilestoneCount(done, total)`, `typeBirthday`, `wxRain`, …).
  - If you need a NEW string: add it to BOTH `lib/l10n/app_en.arb` and `lib/l10n/app_ru.arb` (Russian must be correct, with ICU plurals `{n, plural, one{…} few{…} many{…} other{…}}` where counts appear), keys prefixed with your feature name. Placeholder metadata (`"@key": {"placeholders": …}`) goes in app_en.arb. **Other coders edit these files too: re-read the ARB file immediately before each edit, keep each edit small (insert right after the opening `"@@locale"` line), and never rewrite the whole file.** Then run `flutter gen-l10n`.
  - Never hard-code user-visible text.
- Dates/weekdays: format with `intl` `DateFormat(pattern, Localizations.localeOf(context).toString())`. Russian month names in running text are lowercase ("14 ноября"); capitalize only the first letter of a sentence/heading. Weeks always start on Monday.

## Look & feel
Soft, friendly, cozy: rounded cards (SectionCard), pill buttons (FilledButton for primary, FilledButton.tonal / TextButton for secondary), terracotta accents for selection/progress/checks, generous spacing. Dropdowns: use `DropdownMenu` or `DropdownButtonFormField` (the theme rounds their menus). Pickers: `showDatePicker` (firstDate 2000, lastDate 2100) / `showTimePicker`. Forms open with `showFormSheet`. Deleting always asks `confirmDelete`. Use small animations where they add warmth (AnimatedContainer, AnimatedSwitcher) but keep it simple.

## Quality gate (before reporting)
`flutter analyze lib` — zero errors and zero warnings in your files (infos ok if unavoidable). Re-read your files for overflow risks on a 360dp-wide phone (use Expanded/Flexible, `overflow: TextOverflow.ellipsis`, Wrap).

## Report (concise)
Files created/changed, new ARB keys added, anything not done, analyzer result.
