<p align="center">
  <img src="docs/icon.png" width="112" alt="Daily app icon">
</p>

<h1 align="center">Daily</h1>

<p align="center">
  A cozy personal organizer for Android — calendar, habits, goals, weather and quick notes in one calm, warm app.
</p>

<p align="center">
  <a href="https://github.com/Jen9s/Daily/releases/latest/download/Daily.apk"><b>⬇️ Download for Android (APK)</b></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/Jen9s/Daily/releases">All releases</a>
  &nbsp;·&nbsp;
  <a href="README.ru.md">Русская версия</a>
</p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/platform-Android-3DDC84">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.50-02569B">
  <img alt="Languages" src="https://img.shields.io/badge/languages-EN%20%7C%20RU-D99C79">
  <img alt="Offline first" src="https://img.shields.io/badge/offline-first-514740">
</p>

---

## Screenshots

| Today | Calendar | Habits | New habit |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/today.png" width="200" alt="Today screen"> | <img src="docs/screenshots/calendar.png" width="200" alt="Calendar screen"> | <img src="docs/screenshots/habits.png" width="200" alt="Habits screen"> | <img src="docs/screenshots/habit-form.png" width="200" alt="New habit form"> |

## Features

- **📅 Calendar & schedule** — events, meetings, birthdays, classes and reminders with daily / weekly / monthly / yearly repeats. Month view that starts on Monday, gentle animated day selection, and a day card with everything planned.
- **✅ Habits** — daily or chosen-weekday habits, a Monday-to-Sunday check row for the current week, current and best streaks ("🔥 5 days"). Icons include sports, gaming and a CS2 badge.
- **🎯 Goals** — big and small goals with milestones. On Today, every unfinished goal can be moved forward right there — with the slider or milestone checkboxes. Track progress by hand, by milestones, or automatically from a linked habit ("Run 20 times" fills up as you log runs).
- **⏰ Deadline reminders** — notifications 7 days and 1 day before a goal or milestone deadline.
- **💼 Work day** — tap "I'm at work" and "I'm leaving" on the Today screen: see when you can leave, live worked time, and overtime or shortfall. "Step away" / "I'm back" pauses the day and shows how long you were away; the first 45 minutes away count as your lunch, only time beyond that moves the leave time. Built-in schedule: Mon–Thu 8 h 15 min, Fri 7 h of work plus a 45-minute lunch (9:00 → 18:00, Friday 9:00 → 16:45); times can be corrected.
- **🌤 Weather** — current conditions and a 5-day forecast with your city's name (Los Angeles in English / Minsk in Russian if location is off), cached so it still shows offline.
- **📝 Quick notes** — a note button on every screen that saves as you type. Notes can be linked to an event, habit or goal, and searched.
- **🌍 English & Russian** — switch any time with the EN/RU button; correct Russian plurals ("1 день · 2 дня · 5 дней").
- **🌙 Light & dark** — a soft "Warm Cream" look that follows your phone's theme.
- **🔒 Private & offline-first** — everything is stored on your phone. No account, no ads, no tracking. The only network request is the weather forecast.

## Download & install

### Android (phone or tablet, Android 7.0+)

1. On your phone, open **[Daily.apk](https://github.com/Jen9s/Daily/releases/latest/download/Daily.apk)** (or go to [Releases](https://github.com/Jen9s/Daily/releases) and tap **Daily.apk** under *Assets*).
2. When the download finishes, tap the file to open it.
3. Android will ask to allow installing apps from this source (your browser or Files app) — tap **Settings → Allow from this source**, then go back.
4. Tap **Install**, then **Open**.

> **Honor / Huawei:** if installation is blocked, go to *Settings → Security → More settings → Install apps from external sources* and allow your browser. You may also need to turn off *Pure mode* temporarily.
>
> **Samsung:** *Settings → Apps → ⋮ → Special access → Install unknown apps* → choose your browser → *Allow*.
>
> **"App not installed" when updating?** Uninstall the old version first (this deletes the app's data on that phone).

To update, download the newest `Daily.apk` from [Releases](https://github.com/Jen9s/Daily/releases) and install it over the old one — your data is kept.

### iPhone / iPad

**Not available yet.** Daily is built with Flutter, so the code can run on iOS, but Apple only allows installing apps through the App Store or TestFlight, which needs a Mac and a paid Apple Developer account. There is no iOS download for now.

If you have a Mac with Xcode, you can build and run it on your own iPhone from source (see below — run `flutter create --platforms ios .` once to add the iOS project).

## Build from source

Requirements: [Flutter](https://docs.flutter.dev/get-started/install) 3.50+ (stable), Android SDK with API 37, Java 17+.

```bash
git clone https://github.com/Jen9s/Daily.git
cd Daily
flutter pub get
flutter gen-l10n
flutter run                      # on a connected phone or emulator
flutter build apk --release      # build/app/outputs/flutter-apk/app-release.apk
```

Run the tests:

```bash
flutter test
flutter analyze
```

> Release builds are signed with the key referenced by `android/key.properties` (not in the repo). Without it, release builds fall back to the debug key, which is fine for trying the app yourself.

## How it's built

| Area | Choice |
|---|---|
| UI | Flutter, Material 3 (`material_ui`), custom "Warm Cream" theme, Nunito font |
| State | Riverpod 3 |
| Navigation | go_router with a bottom-nav shell |
| Storage | Drift (SQLite), sync-ready: UUID ids, UTC timestamps, soft delete |
| Weather | [Open-Meteo](https://open-meteo.com/) (free, no API key) + geolocator |
| Localization | ARB files with ICU plurals (English, Russian) |

```
lib/
  core/          theme, router, database, shared widgets, utils
  features/
    today/       dashboard
    calendar/    events, recurrence, month view
    habits/      habits, streaks
    goals/       goals, milestones, progress
    weather/     forecast + cache
    notes/       notes, quick-note sheet
      data/ domain/ presentation/   (per feature)
  l10n/          app_en.arb, app_ru.arb
test/unit/       336 tests for logic, repositories and migrations
prototype/       the original HTML/JS design prototype
```

## Roadmap

- Event and habit reminders (deadline reminders for goals are done)
- Delete or edit a single occurrence of a repeating event
- Home-screen widgets
- Optional cloud sync between devices
- iOS build

## Credits

Weather data by [Open-Meteo.com](https://open-meteo.com/) (CC BY 4.0).
