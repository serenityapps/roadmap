# habits: spec v1 (draft, 2026-12-25)

## 1. Summary
A small, private habit tracker: yes/no and number habits, flexible schedules, a 7-day check-in row on the home
screen, per-habit reminders, history with a calendar heatmap, and Android home-screen widgets. All data stays in
one local SQLite database with JSON/CSV export. Repo `habits`, app id `org.serenityapps.habits`.
Store names (≤30 chars): en **Habits: Simple Tracker** · pt **Hábitos: rastreador simples** · es **Hábitos: registro simple**.

## 2. Who it's for and the job
People who want to build or keep a few routines (drink less coffee, read, stretch, take a walk) without an account,
a coach persona or a subscription.
**Job:** "Tick off today's habits in one glance and see that I'm keeping them."
**Path from launch:** 0 taps to see today; **1 tap** to mark a habit done (the check box on its row). First launch
with no habits: 1 tap on "Add a habit" → name → Save (the form has working defaults: yes/no, every day, no reminder).

## 3. Why ours beats the built-in app, and incumbents
Neither iOS nor Android ships a habit tracker (Apple Reminders and Google Tasks repeat tasks but have no history,
streaks or per-day grid), so there's no built-in to beat. Incumbents (research/IDEAS-RESEARCH.md R#27):
- **Loop Habit Tracker** (5M+ installs, open source, ad-free) is the bar, but it is **Android only**; there is no
  equivalent on iOS. Ours runs on both, with the same export format, so a phone switch keeps your history.
- Most other trackers in the stores gate habits count, widgets or history behind subscriptions, or require an
  account. Ours: unlimited habits, all features free, no account.
- We don't copy Loop: it is GPL-3.0, so no code or assets are reused (clean-room, our own scoring rule, §8.4).

## 4. Feature list v1.0
MVP = first store-ready build. 1.0 = complete app. Each criterion is an integration- or widget-test check.

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | Create/edit a yes/no habit: name, colour (8 token colours), icon (Lucide subset of ~40) | Saving "Read" with defaults shows it on Today with an empty check box; edit renames it everywhere | MVP |
| F2 | Number habits: unit (free text), target, "at least"/"at most" | "Pages ≥ 20": logging 25 shows the day as done; "Coffee ≤ 2": logging 3 shows it as not met | MVP |
| F3 | Schedules: every day · chosen weekdays · X times per week · every N days | A Mon/Wed/Fri habit isn't due on Tuesday (row greyed "Not due"); a 3×/week habit shows "1 of 3 this week" | MVP |
| F4 | Today screen with a 7-day check-in row per habit; tap = done/undone, long-press or tap on a number habit = enter value | Tapping yesterday's cell toggles it; a number habit opens a numeric sheet with the last value prefilled | MVP |
| F5 | Skip a day ("Rest day") that doesn't break the streak | A skipped day shows a dash, and the current streak is unchanged | MVP |
| F6 | Streak and consistency: current streak, best streak, completion % over 30 days, shown neutrally | Fixture history of 10 done, 1 skipped, 2 done → current streak 12 (skips bridge); no copy contains blame words (string lint list) | MVP |
| F7 | Habit detail: calendar heatmap (shared `HistoryView`), monthly bar chart for number habits, stats | Detail of a fixture habit renders 12 months; tapping a heatmap day opens that day's value editor | MVP |
| F8 | Reminders per habit: one or more times, on the habit's due days | A reminder at 08:00 Mon–Fri appears in `Notifier.pending()` for the next due days only | MVP |
| F9 | "Done" action on a yes/no reminder, works without opening the app | Background handler records today as done; reopening shows the check; no notification left | MVP |
| F10 | Undo on every destructive or check action (snackbar ≥5 s) | Delete a habit → Undo restores it with history and reminders | MVP |
| F11 | Archive / unarchive, reorder (drag + "Move up/down" buttons) | Archived habits leave Today and keep history; order survives restart | MVP |
| F12 | Export JSON (full backup) and CSV (one row per habit-day), import JSON (replace, preview counts) | Export → wipe → import restores identical DB rows; CSV cells starting with `=+-@` are escaped | MVP |
| F13 | Android widgets: (a) 1×1 single habit, tap toggles today; (b) 4×2 "Today" summary (n of m done, tap opens app) | Toggling from the widget updates the DB and the app on resume; widget reflects in-app changes within 1 s of returning to home | 1.0 |
| F14 | Notes on a check-in (optional, 200 chars) | Note saved on a day shows an indicator in the heatmap day sheet | 1.0 |
| F15 | Week starts on the device's first day of week; 12/24 h times from the device | pt-BR device: week starts Sunday in the heatmap; en-GB: Monday, 24 h | MVP |
| F16 | iOS widgets (WidgetKit, read-only "Today", interactive toggle on iOS 17+) | Same tests as F13 on iOS | 1.0, after the Apple account (PLATFORM Q4) |

## 5. Out of scope / later, and anti-features
**Later:** import from Loop's CSV export; habit groups/folders; per-habit "day ends at" hour for night owls; Wear OS /
watchOS; Apple Health/Health Connect sync; sharing a habit with friends (would need a server: never).
**Anti-features specific to habits** (on top of ANTI-FEATURES.md):
- No guilt copy: never "You broke your streak!", "Don't let yourself down". A broken streak just shows the new count.
  A blocklist of words (broke, failed, lost, lazy, shame…) in en/pt/es is checked by a string test.
- No badges, trophies, levels, confetti after streaks, or red dots (ANTI-FEATURES 25: streaks are the app's job; nothing more).
- No reminder the user didn't set; no "you haven't opened the app" nudges; no default reminder on a new habit.
- No suggested habit packs or "discover" lists; the empty state offers one action.
- No streak "repair" purchases (nothing is ever for sale but the supporter item).

## 6. Screens
1. **Today (home).** App bar: title, "+" (add), overflow (Archived, Settings). Body: list of habit rows: icon,
   name, schedule hint ("3 of 5 this week" / "Not due today"), 7 day cells (dates labelled for screen readers:
   "Tuesday 23, done"), today's cell biggest. Number habits show the value in the cell. States: **empty** (one
   sentence + "Add a habit" button), **all done today** (a quiet "All done for today" line, no animation beyond a
   200 ms fade, none with reduce motion), **error** (DB failed to open → `ErrorState` with "Export what we can" and
   "Try again"). Supporter `SupportCard` may appear at the bottom only when idle (PLATFORM §7.5).
2. **Add/Edit habit.** Name, type (`SegmentedControl` Yes/No · Number), unit + target + at least/at most (number only),
   schedule (`ScheduleEditor`), reminders (list of `TimeField`s + "Add reminder"), colour and icon pickers, Delete
   (edit only). Validation inline (name required, target > 0). Leaving with unsaved changes asks "Discard changes?"
   (Discard / Keep editing).
3. **Value sheet** (number habits / long-press). `NumberField` with unit, quick ± `Stepper`, note field (F14),
   Save, Clear day, Skip day.
4. **Habit detail.** Header stats (`StatTriplet`: current streak, best streak, 30-day %), `HistoryView`
   (Week/Month/Year; heatmap + bar chart for number habits), recent notes. Empty history: "Your progress will show
   here after your first check-in."
5. **Archived.** List with Unarchive and Delete (Undo).
6. **Settings** (core `SettingsScreen` + app section): Reminders status (`ReminderStatusCard`: notifications
   allowed? channel on?), Export, Import, Haptics, Appearance, Help/tips, Support, About.
7. **Permission states** (notifications): the first time a reminder is saved, the system dialog shows (Android 13+, iOS);
   denied → the reminder row shows "Notifications are off — reminders won't appear" with "Turn on" (opens settings on
   that tap only). The app stays fully usable.
8. **Widgets (Android):** single habit (icon, name, check state; config activity picks the habit) and Today summary
   ("3 of 5 done", next undone habit name). Empty state: "Add a habit in the app".

## 7. Permissions and privacy
| Permission | When asked | Denied → |
| --- | --- | --- |
| Notifications (Android 13+ `POST_NOTIFICATIONS`, iOS authorization) | On saving the first reminder | Reminders saved but marked off; everything else works |
| `RECEIVE_BOOT_COMPLETED` (install-time, Android) | — (manifest via `notify.system_changes: true`) | n/a; needed to restore reminders after reboot |
No exact alarms (habit reminders are inexact, PLATFORM §7.1). `network: false`. No location, contacts, health data.
**Store answers:** Play Data safety: no data collected or shared. Play Health apps declaration: none of the health
categories (it's a general habit tracker; we don't market it as health) **(verify wording at store setup)**.
App Store privacy label: Data Not Collected. Notification text is the habit name the user typed; Android channel
`lockscreenVisibility` is public by default, with a setting "Hide habit names on the lock screen" (private + generic
public version "Habit reminder").

## 8. Implementation plan
### 8.1 Architecture (ENGINEERING §3–§9)
```
domain/models/      Habit, HabitKind, Target, CheckIn, CheckStatus, HabitStats
domain/scoring/     StreakCalculator (schedule-aware; skips bridge), CompletionRate, DueCalculator
                    (is a habit due on DayKey d; "x of n this week")
domain/use_cases/   ToggleToday, LogValue (used by UI, widget and notification handlers alike)
data/services/      HabitsDatabase (serenity_db open + migrations)
data/repositories/  HabitRepository, CheckInRepository, ReminderRepository, HabitExport (EnvelopeMigrator)
ui/today/ ui/edit/ ui/detail/ ui/archived/ ui/settings/   one ChangeNotifier VM per screen, Commands
background/         entrypoints.dart: @pragma('vm:entry-point') handlers for notification actions and widget taps
```
`ToggleToday` is the single write path for "done": the Today VM, the notification "Done" action and the widget
toggle all call it, so the three can't diverge. After every write: `RollingScheduler.reconcile(nextOccurrences)`
(removes today's remaining reminders for that habit once it's done) and `HomeWidgetBridge.publish/refresh`.

### 8.2 Shared packages used
`serenity_core` (shell, settings, export/import, KeyValueStore), `serenity_time` (Clock, **DayKey/DailySeries**,
**Recurrence** — new, below), `serenity_text` (**CsvWriter**, `foldForSearch`),
`serenity_ui` (W1, W5 `BarChart`, `Stepper`, W9 `CalendarHeatmap`, `StreakBadge`, `ScheduleEditor`, `TimeField`,
**`HistoryView`** — new), `serenity_db`, `serenity_notify` (Notifier, RollingScheduler, background and system-change handlers, ReminderStatusCard),
`serenity_permissions` (notifications), `serenity_homewidget`, `serenity_test`, `serenity_tool`.

### 8.3 New shared pieces this app needs (go in kit, not the app)
Shared with water, steps and meds; listed once here and referenced from their specs.
1. **`serenity_time` time series** (pure Dart; PLATFORM round 2 moved these from core, PLT-42): `DayKey` (local calendar date, DST-safe, `fromInstant(t, tz)`,
   `weekStart(firstDayOfWeek)`), `DailySeries<T>` (sparse map DayKey→value with fill rules),
   `SeriesStats` (total, mean of non-empty days, best day, days meeting a goal), `PeriodWindow` (week/month/year
   containing a day). Users: habits, steps, water, meds (adherence), focus-timer.
2. **`serenity_ui` `HistoryView`** (PLT-46): period `SegmentedControl` (Week · Month · Year), previous/next period buttons,
   `BarChart` or `CalendarHeatmap` body, `StatTriplet`, optional goal line, day tap callback; fed by a
   `DailySeries<num>` and a value formatter. Every chart has a text table alternative for screen readers
   ("Show as list"). Users: habits, steps, water, meds.
3. **`Recurrence`** (pure Dart, sealed; in `serenity_time` per PLATFORM round 2, PLT-42): `DailyTimes(times, weekdays)`, `TimesPerWeek(n)`
   (reminders on chosen days), `EveryNDays(n, anchor, times)`, `IntervalWindow(start, end, every, weekdays)` (water),
   with `occurrences(from, to, tz)` handling DST gaps (02:30 on spring-forward → 03:00) and overlaps (fires once).
   Feeds `RollingScheduler`. Users: habits, water, meds.
4. **Background write path** (accepted in PLATFORM round 2, PLT-44): notification actions (flutter_local_notifications'
   `onDidReceiveBackgroundNotificationResponse`, which starts a separate Flutter engine) and interactive widget
   taps (home_widget interactivity callback) both run in a background isolate. Needed in kit:
   `serenity_notify.registerBackgroundHandler(entrypoint)`, `serenity_homewidget.registerActionHandler(entrypoint)`,
   and `SerenityDatabase.open(..., background: true)` that sets `PRAGMA busy_timeout=3000`, WAL, and bumps a
   `serenity_changes` counter row on each write; the foreground app re-reads that counter on `resumed` and reloads
   view models when it moved. Users: habits, water, meds.
5. **`ReminderStatusCard`** in `serenity_notify` (PLT-45) (built from serenity_ui): notification permission, channel
   enabled (Android `getNotificationChannels` importance ≠ none), exact-alarm state where relevant, next reminder
   time, "Send a test reminder" (fires in 10 s via the same path). Users: habits, water, meds.
6. **`CsvWriter`** in `serenity_text` (PLT-29, PLATFORM round 2): RFC 4180 quoting plus formula-injection escaping (prefix `'` for cells
   starting with `=`, `+`, `-`, `@`, tab, CR). Users: every app with CSV export.

### 8.4 Domain rules
- **Day attribution:** check-ins are keyed by `DayKey` (local date when logged/edited), never by instant, so travel
  doesn't move past ticks.
- **Due days:** `DueCalculator` from the habit's `Recurrence`-like schedule (stored separately from reminder times).
  "X times per week" habits are due every day until n are done that week (week per F15).
- **Streak:** count of consecutive *due* days (or completed weeks for X/week habits) that are done; skipped and
  not-due days bridge; today not yet done doesn't break it until the day ends. Number habits count as done when the
  target rule holds. Our own definition, written in `docs/decisions/0002-streak-rule.md`; no Loop "score".
- **Values:** stored as `REAL`; displayed with `intl` number formats; at most 2 decimals.

### 8.5 Data model (serenity_db, schema v1)
```sql
CREATE TABLE habits (id TEXT PRIMARY KEY, name TEXT NOT NULL, kind TEXT NOT NULL CHECK(kind IN('yesno','number')),
  unit TEXT, target REAL, target_rule TEXT CHECK(target_rule IN('atLeast','atMost')),
  schedule TEXT NOT NULL,            -- JSON: {"type":"daily"} | {"type":"weekdays","days":[1,3,5]} | {"type":"perWeek","n":3} | {"type":"everyN","n":2,"anchor":"2026-12-25"}
  color INTEGER NOT NULL, icon TEXT NOT NULL, position INTEGER NOT NULL,
  archived_at INTEGER, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL);
CREATE TABLE checkins (habit_id TEXT NOT NULL REFERENCES habits(id) ON DELETE CASCADE, day TEXT NOT NULL,
  status TEXT NOT NULL CHECK(status IN('done','skipped','value')), value REAL, note TEXT, updated_at INTEGER NOT NULL,
  PRIMARY KEY(habit_id, day));
CREATE TABLE reminders (id INTEGER PRIMARY KEY, habit_id TEXT NOT NULL REFERENCES habits(id) ON DELETE CASCADE,
  minutes INTEGER NOT NULL CHECK(minutes BETWEEN 0 AND 1439), enabled INTEGER NOT NULL DEFAULT 1);
CREATE INDEX checkins_day ON checkins(day);
```
Undo of delete: soft-delete for the snackbar window (in-memory copy of rows, re-inserted on Undo), then hard delete.
Export `data`: `{habits:[…], checkins:[…], reminders:[…]}`; schema fixtures from v1 go into `test/fixtures/db/`
for `MigrationHarness`. Settings (hide names, haptics) in `KeyValueStore` keys `habits.v1.*`.

### 8.6 Widgets
Android providers generated by `serenity_tool` templates (PLATFORM §5 homewidget): `SingleHabitWidget` (1×1,
config activity lists habits from data published by Dart: id, name, icon codepoint, colour, doneToday) and
`TodayWidget` (4×2). Taps on the single widget call the Dart action handler (`ToggleToday`) through home_widget
interactivity; the summary widget opens the app (`launches` URI → Today). Published data is only names and
booleans (no history). iOS WidgetKit extension in F16.

### 8.7 Third-party packages
None app-direct. Everything comes through kit (`sqflite`, `flutter_local_notifications`, `timezone`,
`flutter_timezone`, `home_widget`, `permission_handler`), all already checked in PLATFORM §2.2 (no GMS/ML Kit/Firebase,
no network).

### 8.8 Platform-specific
Android: widget providers + XML (generated), system-change receivers via `notify.system_changes: true`, backup rules include the DB.
iOS: WidgetKit extension + App Group `group.org.serenityapps.habits` (needs Apple account); notification category
with a "Done" action (non-foreground, `authenticationRequired` when names are hidden). `serenity.yaml`:
`capabilities: [db, notify, permissions, homewidget, time, text]`, `notify: {system_changes: true}`,
`permissions: {android: [POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED], ios: []}`,
`homewidget: {android: [single_habit, today], ios: []}`, `size_budget_kb: {apk_arm64: 11000}` (first measure + 10%).

## 9. Risks and unknowns
1. **Background isolate writes** (F9, F13): two Flutter engines with separate SQLite connections to one file.
   WAL + busy_timeout should serialise writes; the risk is the foreground VM showing stale data. Spike in PLT (§10
   HAB-0) before F9: toggle from the shade while the app is open, check reload. Fallback: actions with
   `showsUserInterface: true` (opens the app) — worse UX, still correct.
2. **home_widget interactive callbacks** on both platforms (iOS needs iOS 17 AppIntents) **(verify in PLT-43)**.
3. **OEM battery killers** can delay or drop inexact reminders (Xiaomi, some Samsung). Habit reminders are
   low-stakes; the status card links to the system battery page (no ignore-optimisation request, PLATFORM §7.2).
4. **Streak definition disputes**: users of Loop expect a "score". We show streak + 30-day %; documented rule.
5. **Store:** none specific. Keep the listing free of health claims to stay out of the Play Health categories.

## 10. Plan items (each ≤1 night, MVP first)
Kit prerequisites (PLATFORM round 2 ids): PLT-33 (db), PLT-35 (notify incl. actions/public version), PLT-42 (time series + Recurrence), PLT-43 (homewidget + W9), PLT-44 (background write path), PLT-45 (system-change handler, ReminderStatusCard), PLT-46 (`HistoryView`), PLT-29 (CsvWriter).
| Id | Item | Done when |
| --- | --- | --- |
| HAB-0 | (kit = PLATFORM PLT-44) Background write path: `registerBackgroundHandler`, `registerActionHandler`, `open(background:)`, change counter + resume reload helper; spike note | Integration test on emulator: a background-isolate write is visible in the foreground app after resume |
| HAB-1 | Repo from template, `serenity_tool new-app habits`, serenity.yaml, PRODUCT.md with F1–F16 | CI green; app opens on an empty Today |
| HAB-2 | DB schema v1 + migrations harness fixtures + repositories with fakes | Repo tests incl. corrupt schedule JSON → habit shown with "Fix schedule" |
| HAB-3 | Domain: DueCalculator + StreakCalculator + CompletionRate (uses `serenity_time` DayKey, kit PLT-42) | 100% branch coverage; DST and week-start fixtures |
| HAB-4 | Today screen + VM: rows, 7-day cells, toggle, empty state, Undo | Widget + golden + a11y tests; F4, F10 ACs |
| HAB-5 | Add/Edit screen: yes/no + number, schedule editor, validation, discard dialog | F1–F3 ACs |
| HAB-6 | Value sheet + skip day + streak display | F2, F5, F6 ACs |
| HAB-7 | Detail screen with `HistoryView` (kit PLT-46 lands first) | F7 AC; list alternative read by screen reader test |
| HAB-8 | Reminders (kit PLT-42 Recurrence + PLT-45 status card first): Recurrence mapping, reconcile on launch/resume/write, permission flow, status card | F8 AC with FakeNotifier; denied state golden |
| HAB-9 | Notification "Done" action via background handler | F9 AC (integration test on emulator) |
| HAB-10 | Archive, reorder, delete with Undo | F11 AC |
| HAB-11 | Export JSON/CSV, import with preview + EnvelopeMigrator | F12 AC; import of a newer schemaVersion shows "Update the app" |
| HAB-12 | Settings, hide names on lock screen, Help tips, About | Settings golden; channel visibility test |
| HAB-13 | l10n pt/es, store listing, screenshots, store answers, icon | `serenity_tool check` + store length checks green — **MVP done** |
| HAB-14 | Android widgets (single toggle + Today) | F13 AC on emulator |
| HAB-15 | Check-in notes | F14 AC |
| HAB-16 | 1.0 RC: DELIGHT pass, perf numbers, restore test from Auto Backup | Release PR checklist ✅ |
| HAB-17 | iOS widgets (after Apple account) | F16 AC |

## 11. Questions for the maintainer
1. **Keep streaks (current/best) at all?** Recommended: **yes**, neutral copy only; tracking a streak is the job of
   a habit tracker and ANTI-FEATURES 25 allows it here. No badges or celebrations.
2. **Ship Android widgets in 1.0 and iOS widgets only after the Apple account (App Group)?** Recommended: **yes**,
   same as PLATFORM Q4.
3. **Import from Loop's CSV in 1.0?** Recommended: **no, later**: it's the best switching hook on Android, but the
   format needs a fixture from a real export first; ship our own backup first.
