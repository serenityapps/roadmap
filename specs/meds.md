# meds: spec v2 (round-1 findings resolved, 2026-12-25)

Round-1 resolutions: `reviews/round1/resolution-data.md`. Cross-app decisions applied: `reviews/round1/DECISIONS-round1.md`.

## 1. Summary
A medication reminder that is built to not miss: the schedule you enter (times, weekdays, every N days, courses with
an end date, as-needed), reminders with Taken / Snooze actions and follow-ups, exact alarms on Android where the user
allows them, a visible "next reminder" and a reminder health check, refill counts, history, an optional app lock and a
report for your doctor (PDF + CSV). It never gives dosing or medical advice. Repo `meds`, app id `org.serenityapps.meds`.
Store names: en **Meds: Pill Reminder** · pt **Remédios: Lembrete** · es **Medicinas: Recordatorio**.
**Critic round (CR-15, CR-03):** meds stays in the build list only on the maintainer's answer to Q1; if kept, it is built
in its list place (#19, before doc-scanner; SE-C2), ships on **Google Play only** (iOS 16+ Health has Medications with dose reminders; PLATFORM §7.12), in **en and pt
only** until es medical wording has a named reviewer or the maintainer accepts machine-checked es, and its store **release** waits
until the maintainer's device protocol (`docs/reliability.md`, rows MED-P1–P3) has passed once. Store-ready (and so
the start of doc-scanner) doesn't wait for the protocol (PLATFORM §8, SE-C2).

## 2. Who it's for and the job
People on regular medication (and people managing their own course of antibiotics or supplements) who want
reminders they can trust, without an account or a company holding their health data.
**Job:** "Remind me at the right time, let me mark it taken in one tap, and show me (or my doctor) what I took."
**Path from launch:** 0 taps to see today's doses and the next reminder; **1 tap** to mark a dose taken (in the app
or from the notification). Adding the first medicine: "Add medicine" → name → time → Save (defaults: 1 dose, daily).

## 3. Why ours beats the built-in app, and incumbents
| Built-in | What it does ([Apple Support](https://support.apple.com/en-ca/105064)) | Why ours is better (honestly) |
| --- | --- | --- |
| **iOS Health → Medications** (iOS 16+) | Schedules, dose reminders, a follow-up reminder 30 min after an unlogged dose, logging, a PDF of your *current medication list*, drug interactions in the US only; cyclical and specific-days schedules need iOS 18 | Same app and data on Android and iPhone (family members with mixed phones; switching phones); **configurable follow-ups** (count and interval) and snooze; **refill counts with a low-supply reminder**; a **doctor report of what was taken over a date range** (PDF + CSV), not only the current list; optional app lock with hidden app-switcher preview. We deliberately do *not* offer interactions (that's medical advice); Apple's US-only interaction check is a reason some people should keep using Health. |
| **Android / Google** | No built-in medication reminder (Google Fit has none) | Ours fills the gap with no Google account and no cloud |
| **Samsung Health → Medications** | Launched in the US in 2023 ([Samsung Newsroom](https://news.samsung.com/us/samsung-announces-new-medications-tracking-feature-for-samsung-health/)), later India ([Samsung India](https://news.samsung.com/in/samsung-announces-new-medications-tracking-feature-for-samsung-health-in-india)); users elsewhere report it missing ([Samsung community, Canada](https://r1.community.samsung.com/t5/samsung-health/medication-tracker-still-not-available-in-canada/m-p/30402804/highlight/true)) | Available in every country on any Android phone; no Samsung account |
Incumbents (R#31): **Medisafe** 5M+; complaints in the research: **missed reminders**; a study found 79% of sampled
medicine-related apps shared user data ([PubMed 30894349](https://pubmed.ncbi.nlm.nih.gov/30894349/)). Ours: reliability is the
first feature, and nothing leaves the phone.

## 4. Feature list v1.0
Reliability features are MVP, not polish.
| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | Add/edit medicine: name, strength (free text, e.g. "10 mg"), form (tablet, capsule, liquid, drops, inhaler, injection, cream, other), dose text ("1 tablet") + optional numeric quantity, the user's own instructions ("with food"), colour | Saved medicine shows on Today with its next dose; no field is ever filled from a drug database | MVP |
| F2 | Schedules: times per day (each with its own quantity), every day / chosen weekdays / every N days, start date, end date or "for N days", as-needed (no reminders) | "Every 8 h from 06:00 for 7 days" (06:00, 14:00, 22:00) generates exactly 21 doses and none on day 8 | MVP |
| F3 | Today: doses grouped by time (due, upcoming, done/skipped), **next reminder time** always visible | With fixtures, Today lists 08:00 (2 meds), 20:00 (1 med) and "Next reminder: today 20:00" | MVP |
| F4 | Mark Taken (now, or "Taken at…" a chosen time), Skip, Undo; quantity deducted from supply | Taken at 08:20 stores 08:20; Undo restores "due" and the supply count | MVP |
| F5 | Reminders: one notification per time slot listing that slot's medicines, with actions **Taken** (all in the slot, labelled with the count: "Taken (2)", ICU plural) and **Snooze** (10/15/30 min, setting); a slot with more than one medicine adds a foreground action **Choose…** that opens the dose sheet for that slot (behind the app lock when it's on) | Two meds at 08:00 produce one notification with "Taken (2)", "Snooze", "Choose…"; `BackgroundHarness.fireNotificationAction(id, 'taken')` logs both and cancels their follow-ups; 'choose' opens the slot's dose sheet after unlock | MVP |
| F6 | Follow-up reminders for unlogged doses: 0–3 follow-ups, every 10/15/30/60 min (default 1 after 30 min) | Unlogged 08:00 dose re-alerts at 08:30; logging at 08:10 cancels the 08:30 follow-up | MVP |
| F7 | Exact timing on Android: after the first schedule is saved, an inline card "Allow exact reminders" (the user taps it to open "Alarms & reminders"); denied → inexact. Today shows a dismissible banner once; after dismissal the always-visible "Next reminder" line carries the fact ("Next reminder: 20:00 · may be a few minutes late") and tapping that line opens the Reminder health check, where the fix lives | `exactAlarmState` denied → schedule mode inexact; the banner shows until dismissed, never again for the same state; the Next-reminder line and the health check keep the note | MVP |
| F8 | Reminder health check screen: notifications allowed, channel enabled, exact alarms, battery-optimisation status (read-only, with a button to the system page), next reminder, **Send a test reminder** (through the same path, in 10 s) | Each failing check shows its fix; test reminder appears in `pending()` with the real channel | MVP |
| F9 | Reminders survive reboot, app update, time change and **time-zone change** (doses follow local clock time; a one-time banner says so after a change) | Two-phase integration test with `integration-test.yml` `system-events: true`: phase 1 schedules; the host sends `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED`, `TIMEZONE_CHANGED`, `TIME_SET` and `dumpsys deviceidle force-idle`; phase 2 asserts each led to a reconcile (`pending()` matches the plan) and 08:00 stays 08:00 local after the tz change. A real reboot and the 7-day soak are in `docs/reliability.md` | MVP |
| F10 | Catch-up: on open, doses from the last 24 h with no log are listed "Not logged" with Taken/Skip | Fixture: missed 22:00 yesterday → shown at top with both actions | MVP |
| F11 | As-needed medicines: log a dose any time; Today shows "Last taken 14:20 (3 h ago)" | No reminders created; history shows the entries | MVP |
| F12 | Supply: count on hand, "Refilled +N", low-supply threshold, optional refill reminder at a time the user picks when at or below it | 5 left with threshold 5 → refill notification at the chosen time next day only once until refilled | 1.0 |
| F13 | History: per-day list and calendar (`HistoryView` heatmap of logged/scheduled per day, neutral colours with text, no score) | Day sheet shows each dose with status and time | MVP |
| F14 | Doctor report: date range → PDF (medicines, schedules, instructions as typed, dose log, counts of taken/skipped/not logged) and CSV; optional name on the report | Text extracted from every page with `serenity_pdf`'s `PdfTextOracle` contains each log row's date, time and status in the range; CSV escaped; share sheet shows a "contains your medication history" line; report files are written to `WorkDir.session()` and removed at the next launch, not when the sheet closes | 1.0 |
| F15 | App lock (optional): device biometrics or PIN/pattern, on launch and after 0/1/5 min in background (monotonic clock); hides the app-switcher preview; built on core `AppLockGate` above the Navigator (decision 15) | Lock on → the lock screen shows on resume after the timeout; a notification tap (cold and warm start), a catch-up or banner route and a process-death restore all show the lock first and open their target only after unlock; Back from the lock screen leaves the app; moving the system clock back doesn't skip the lock; cancel, lockout, permanent lockout and errors keep it locked (unit test per outcome with a fake authenticator); only "no screen lock set / not available" unlocks, turns App lock off and says why; recents preview blank (Android 13+, iOS overlay) | 1.0 |
| F16 | Lock-screen privacy: on Android, reminders show "Medication reminder" (no names, no actions) on a secure lock screen, full content after unlock; setting "Show names on the lock screen". When App lock is on or names are shown on the lock screen, Taken and Snooze require device authentication (iOS `authenticationRequired`, Android 12+ `setAuthenticationRequired(true)`) | Channel and notification use private visibility with a generic public version by default; with App lock on, both actions carry the authentication flag on both platforms (notification content test) | MVP |
| F17 | Backup export/import (JSON envelope, value limits per §8.4), archive a medicine (keeps history), delete with Undo; deleted medicines stay in **Recently deleted** for 30 days with their history | Round trip identical; archived meds have no reminders; a backup with `everyN n:0`, 50 times a day or a 10,000-unit quantity is refused with nothing written; Restore after 10 days (FakeClock) brings back the medicine, schedules and logs; purge after 30 days at launch | MVP |
| F18 | iOS horizon safety net: if the scheduling window (64-notification limit) runs out because the app wasn't opened, the last scheduled notification says "Open Meds to keep your reminders coming"; the health check and Today show "Scheduled until <time>" on iOS | With budget 60 and 12 notifications/day, the 60th slot is the safety notice and the health check shows the time of the last pending dose reminder | MVP |

## 5. Out of scope / later, and anti-features
**Later:** multiple people/profiles (caregivers); cyclical schedules (21 on / 7 off) and tapering; iOS AlarmKit or
Critical Alerts (needs Apple entitlement approval); Apple Health / Health Connect medication records; Wear OS / watchOS.
**Anti-features specific to meds** (all hard rules):
- **No dosing or medical advice**: no drug database, no interaction checks, no "what to do if you missed a dose"
  guidance beyond "follow your prescriber's or pharmacist's instructions", no dose calculations except counting
  supply, no maximum-dose warnings. The app reminds you of the schedule *you* entered.
- No adherence scores, grades, streaks or praise/blame copy ("Great job!", "You missed again").
- No caregiver/family sharing over a network, no "send report automatically".
- No ads for pharmacies, no refill ordering, no affiliate links.
- No notification the user didn't schedule, except the iOS safety net (F18), which only protects their own reminders.
- Never log medicine names (ENGINEERING §7); never put names in widgets (no widget in v1).

## 6. Screens
1. **Today (home).** `SerenityNavigationBar` destinations Today · Medicines · History; the labelled Settings gear sits
   at the trailing end of the app bar on each (PLATFORM §5). "Next reminder: 20:00" line (or "No reminders scheduled"), always visible; it carries any
   reminder problem as plain text ("Reminders are off", "Next reminder: 20:00 · may be a few minutes late",
   "Scheduled until Thu 08:00" on iOS when the window is short) and tapping it opens the Reminder health check.
   Catch-up section (F10), slots (time header, medicine rows with colour dot + name + dose text, Taken / Skip
   buttons, "Taken at 08:20" when done), as-needed section with "Log a dose". Banners (one at a time, **all
   dismissible**, each shown once per state change): exact alarms off, notifications off, time zone changed; after
   dismissal the Next-reminder line keeps the fact (ANTI-FEATURES 22: no repeated pressure after a denial; people who
   use Meds as a log only aren't nagged). Empty: "Add your first medicine" + one-line disclaimer ("Meds reminds you
   of the schedule you enter. It doesn't give medical advice."). Error: DB failure → cause + "Export what we can".
   **No unrequested supporter card** anywhere in Meds (decision 3): Support, Rate and Restore live only under
   Settings → Support and rate.
2. **Add/Edit medicine.** Name, strength, form, dose text/quantity, instructions, colour; Schedule section
   (`ScheduleEditor` times mode: times with per-time quantity, repeat, start/end or N days, as-needed switch);
   Reminders section (follow-ups count/interval; inherits defaults); Supply (1.0). Save → if first schedule on
   Android 12+ and exact alarms not granted: inline card "Allow exact reminders" → system page; returns and re-checks.
3. **Dose sheet** (tap a dose, or a notification's body or "Choose…" action, after unlock when App lock is on):
   one row per medicine in the slot, each with Taken now, Taken at… (`TimeField`), Skip; Snooze for the slot; note.
4. **Medicines list.** Active and archived, each with next dose and supply; reorder; archive/unarchive.
5. **History.** `HistoryView` (Week/Month) with per-day logged/scheduled; day sheet; filter by medicine.
6. **Reminder health check** (`ReminderStatusCard` expanded): each check with ✓/✗ text, fix buttons, test reminder,
   help on OEM battery settings (plain steps, no links needed).
7. **Doctor report.** Date range (presets 30/90 days), optional name, include instructions switch, preview counts,
   "Share PDF", "Share CSV".
8. **Lock screen** (F15, core `AppLockGate`): app name, "Unlock" button (system prompt, device PIN allowed), no
   content behind it; queued routes (notification, catch-up, restore) open after unlock; Back leaves the app.
9. **Settings** (core adds Appearance, Haptics, Support and rate, Help and about; Help covers how reminders work on
   your phone and what Meds doesn't do; About includes the "not medical advice" line). App rows (5): **Reminder
   defaults** (one sheet: follow-ups count and interval, snooze length), **Show names on the lock screen**, **App
   lock** (+ timeout), **Reminder health check**, **Back up** (sheet: Export, Import). "Recently deleted (n)" sits at
   the bottom of the Medicines list when n > 0.
10. **Permission states:** notifications denied → one dismissible Today banner, then the Next-reminder line says
    "Reminders are off" and the health check holds "Turn on" (opens settings on that tap). Exact alarms denied → F7.
    Biometrics unavailable / no device lock → App lock switch disabled with the reason. Haptics (core switch):
    light confirmation on Taken.

## 7. Permissions and privacy
| Permission | When asked | Denied → |
| --- | --- | --- |
| Notifications (Android 13+ `POST_NOTIFICATIONS`, iOS) | On saving the first scheduled medicine | Banner on Today: "Reminders are off"; logging works |
| `SCHEDULE_EXACT_ALARM` (Android 12+; special access page) | Inline card after the first save; the user taps "Allow exact reminders" (never a dialog chained to the notification prompt) | Inexact reminders (may be late): banner once, then the note on the Next-reminder line and in the health check (PLATFORM §7.1; we don't claim `USE_EXACT_ALARM`: not an alarm-clock app) |
| `RECEIVE_BOOT_COMPLETED` (derived from `notify.system_changes`, not declared) | — | n/a (re-schedules after reboot) |
| `USE_BIOMETRIC` (derived from the `local_auth` allowlist entry, not declared) | Only when the user turns on App lock | Lock unavailable; app works |
| iOS `NSFaceIDUsageDescription` | First unlock with Face ID | Falls back to passcode |
| iOS Time Sensitive Notifications capability | — (entitlement; user can turn it off in Settings) | Normal-level notifications |
No `USE_FULL_SCREEN_INTENT`, no `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, no DND override. `network: false`.
**Store answers:** Play Data safety: no data collected or shared (health data stays on device; exports are user-initiated).
Play **Health apps declaration: Medication and Treatment Management** ([Play Help](https://support.google.com/googleplay/android-developer/answer/14738291)).
Play exact-alarm: none needed for `SCHEDULE_EXACT_ALARM`. App Store: Data Not Collected; Health & Fitness category;
description and screenshots make no medical claims. Data at rest: app sandbox + OS file encryption; no extra DB
encryption (MASVS L1; adding SQLCipher would mean a new native dependency for little gain since the lock covers
the "someone has my unlocked phone" case). The database is in Android Auto Backup and iOS backups so a history
survives a phone change; Help and the privacy page say so in one line (maintainer question 5).

## 8. Implementation plan
### 8.1 Architecture
```
domain/models/      Medication, Form, DoseAmount, Schedule (Recurrence + start/end + per-time quantity), DoseKey
                    (medId + local due "YYYY-MM-DDTHH:MM"), DoseLog(status taken|skipped, actedAt, qty, note), Supply
domain/planning/    DosePlanner: (schedules, logs, now, tz, horizon) → due doses + Occurrences for RollingScheduler
                    (slots grouped by minute; follow-ups; refill reminder; iOS safety-net slot)
domain/report/      ReportBuilder (pure: range → ReportModel rows/counts), CsvReport (serenity_text CsvWriter)
domain/use_cases/   LogDose, SnoozeSlot, SkipDose, Refill (single write path for UI, notification actions)
data/services/      MedsDatabase (serenity_db via the injected `DatabaseOpener`), ReportRenderer (kit `serenity_pdf`
                    `PdfReportBuilder`), LocalAuthAuthenticator (local_auth adapter implementing core's authenticator
                    interface for `AppLockGate`), PrivacyScreen (native: recents preview hiding)
data/repositories/  MedicationRepository, ScheduleRepository, DoseLogRepository, SupplyRepository, ReminderSettingsRepository
ui/today/ ui/medicine/ ui/dose/ ui/history/ ui/health_check/ ui/report/ ui/settings/   (lock screen: core AppLockGate)
(entrypoints)       generated by `serenity_tool sync` (`lib/background_entrypoints.dart`, PLATFORM §6; treated like main.dart): notification actions
                    (Taken, Snooze) and system changes, each `BackgroundTask.run(buildDeps: MedsDeps.background,
                    body: …)` calling `LogDose`/`SnoozeSlot` or reconcile
```
`DosePlanner`, the VMs and the use cases take the `serenity_time` `Clock`; the lock timeout uses core's monotonic
elapsed-time source, never wall time. Preferences are core `PrefKey`s (`meds.v1.*`).
**Invariant:** after any write, launch, resume, notification response, boot, package update, exact-alarm permission
change, time or time-zone change: `RollingScheduler.reconcile(DosePlanner.next(horizon))`. Pending notifications
are derived state, never the source of truth; the DB is. A reconcile is idempotent and cheap.

### 8.2 Reliability engineering (the core of this app)
- **Android delivery:** `exactAllowWhileIdle` when `canScheduleExactAlarms()`; else `inexactAllowWhileIdle`.
  Allow-while-idle alarms are rate-limited in Doze, so one notification per time slot (grouped meds) keeps us under
  the limit. Not `alarmClock` mode (it exposes the next alarm to the system clock UI and other apps; revisit only
  if the PLT-52 device tests show exact alarms arriving late under Doze).
- **Exact-alarm revocation:** when the user revokes the permission, Android cancels our exact alarms;
  `ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED` and every resume trigger a reconcile in the right mode.
- **Time-zone/time change while the app is closed:** a native receiver for `TIMEZONE_CHANGED`/`TIME_SET` (plus boot
  and `MY_PACKAGE_REPLACED`) starts the background Dart entrypoint that reconciles (kit, below). On iOS, reconcile on
  launch/resume and on `NSSystemTimeZoneDidChange` while running; scheduled triggers use local calendar components
  so wall-clock times hold **(verify the plugin's iOS trigger in MED-0)**.
- **iOS 64 limit:** `RollingScheduler` budget 60 shared by doses, follow-ups and refill reminders; horizon shrinks
  gracefully (follow-ups beyond 48 h are dropped first); F18 safety notice in the last slot. Every Taken/Snooze action
  runs reconcile in the background, which rolls the window forward.
- **Visible state:** Today always shows the next scheduled reminder read from `pending()` (not from the plan), so a
  mismatch is visible; the health check compares plan vs pending and offers "Repair reminders" (forced reconcile).
- **Channels:** "Medication reminders" (high importance, default sound, private lockscreen visibility, public
  version generic, category `reminder`), "Refill reminders" (default importance). iOS: interruption level
  time-sensitive; category with Taken/Snooze/Choose… actions. Taken and Snooze require device authentication when
  App lock is on or names are shown on the lock screen: iOS `authenticationRequired`, Android 12+
  `setAuthenticationRequired(true)` (F16).
- **Tests:** pure planner tests with `FakeClock` across DST gaps/overlaps, tz changes, end-of-course, every-N-days,
  follow-up cancellation, budget truncation; repository tests; background actions through `BackgroundHarness`
  (`fireNotificationAction`) in emulator integration tests; system events (`BOOT_COMPLETED`,
  `MY_PACKAGE_REPLACED`, `TIMEZONE_CHANGED`, `TIME_SET`, exact-alarm permission change, `dumpsys deviceidle
  force-idle`) through the two-phase `system-events: true` host step of `integration-test.yml`; a maintainer device
  protocol in `docs/reliability.md` (rows MED-P1–P4 in §10: real reboot, notification-shade taps, Doze, OEM battery
  saver, airplane mode, 7-day soak) that must pass once before the first store release and again before any release
  that touches scheduling (critic CR-02/CR-15). No meds-only Patrol ADR: meds follows the org-wide
  runner decision (PLATFORM ARC-04); if Patrol is adopted there, the permission-dialog tests use `runner: patrol`.

### 8.3 Shared packages and new shared pieces
Uses `serenity_core`, `serenity_time` (**DayKey/DailySeries**, **Recurrence** — PLT-42), `serenity_text` (**CsvWriter** — PLT-29), `serenity_ui` (W1, W5 `BarChart`, W9
`ScheduleEditor` times mode with per-time quantity, `TimeField`, `CalendarHeatmap`, **`HistoryView`** — PLT-46),
`serenity_db` (+ background open — PLT-44), `serenity_notify` (Notifier, RollingScheduler, exact-alarm state,
**background handler**, **system-change handler**, **ReminderStatusCard**, PLT-52 hardening), `serenity_permissions`
(`notifications`, `exactAlarm`).
**Kit additions this spec needs** (accepted in PLATFORM round 2: PLT-35 content fields and priorities, PLT-44 background path, PLT-45 system changes and status card, PLT-52 hardening):
1. `serenity_notify.registerSystemChangeHandler(entrypoint)`: native receivers for `BOOT_COMPLETED`,
   `MY_PACKAGE_REPLACED`, `TIMEZONE_CHANGED`, `TIME_SET`, `SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED` that start the
   background engine and call the app's reconcile. habits and water use it too (their local-time reminders also move
   with the time zone), so it replaces the plugin-only boot receiver of PLATFORM §2.3.
2. `NotifyContent` gains `actions` (id, label, background/foreground, `authenticationRequired`), `publicVersion`,
   `groupKey`, `category`, `interruptionLevel`; `Notifier.channelState(channelId)`; `batteryOptimizationState()`
   (read-only `PowerManager.isIgnoringBatteryOptimizations`) + `openBatterySettings()` (`ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS`,
   no special permission). Users: meds (all), habits/water (actions, public version, channel state).
3. `RollingScheduler` priorities (`Occurrence.priority`) so the budget drops follow-ups and refills before doses.
4. **`AppLockGate`** in core (decision 15): sits above the Navigator; routes from notification payloads, catch-up,
   banners, deep links and process-death restore are queued and pushed only after unlock; monotonic timeout; cancel,
   lockout and errors keep it locked. Meds supplies the `local_auth` adapter (app-direct, so `USE_BIOMETRIC` stays out
   of apps without a lock).
5. **`RollingScheduler` window report** (shared with habits and water, requested): reconcile returns the time of
   the last kept occurrence for the "Scheduled until" line.

### 8.4 Data model (serenity_db v1)
```sql
CREATE TABLE medications (id TEXT PRIMARY KEY, name TEXT NOT NULL CHECK(length(name) BETWEEN 1 AND 80),
  strength TEXT, form TEXT NOT NULL, dose_text TEXT NOT NULL, instructions TEXT, color INTEGER NOT NULL,
  as_needed INTEGER NOT NULL DEFAULT 0, position INTEGER NOT NULL, archived_at INTEGER, deleted_at INTEGER,
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL);
CREATE TABLE schedules (id TEXT PRIMARY KEY, med_id TEXT NOT NULL REFERENCES medications(id) ON DELETE CASCADE,
  recurrence TEXT NOT NULL,          -- JSON Recurrence (serenity_time), times as minutes-of-day
  quantities TEXT NOT NULL,          -- JSON {"480":1,"1200":0.5}
  start_day TEXT NOT NULL, end_day TEXT, followups INTEGER NOT NULL DEFAULT 1, followup_every_min INTEGER NOT NULL DEFAULT 30,
  updated_at INTEGER NOT NULL);
CREATE TABLE dose_logs (id TEXT PRIMARY KEY, med_id TEXT NOT NULL REFERENCES medications(id) ON DELETE CASCADE,
  due_local TEXT,                    -- 'YYYY-MM-DDTHH:MM' local; NULL for as-needed
  status TEXT NOT NULL CHECK(status IN('taken','skipped')), acted_at INTEGER NOT NULL, qty REAL, note TEXT,
  updated_at INTEGER NOT NULL, UNIQUE(med_id, due_local));
CREATE TABLE supply (med_id TEXT PRIMARY KEY REFERENCES medications(id) ON DELETE CASCADE, on_hand REAL NOT NULL,
  low_at REAL, remind_minutes INTEGER, updated_at INTEGER NOT NULL);
CREATE TABLE snoozes (slot_local TEXT PRIMARY KEY, until INTEGER NOT NULL);   -- active snoozes only
```
"Not logged" is derived (planned dose with no log), never stored, so changing a schedule doesn't rewrite history;
schedule edits apply from the edit day forward (old doses keep their logs; plan uses the schedule version valid on
that day — `schedules` rows are versioned by `start_day`/`end_day` splits on edit). Settings as core `PrefKey`s
(`meds.v1.*`: snooze length, lock, lock timeout, show names, dismissed banner states). Export: all tables except
`snoozes`. Delete sets `deleted_at` (reminders cancelled by reconcile, history kept); Restore clears it; rows older
than 30 days are hard-deleted at launch.
**Value limits** (repositories and `EnvelopeMigrator` before the import preview; PLATFORM SEC-07): the `recurrence`
column goes through `Recurrence.fromJson` (`Result`, `"v"`-tagged; `n` 1–365, ≤ 24 times per day, minutes 0–1439,
weekdays non-empty subset of 1–7, anchors within ±100 years); quantities 0 < q ≤ 1,000 per time; followups 0–3 and
`followup_every_min` ∈ {10, 15, 30, 60}; supply `on_hand` 0–100,000, `low_at` ≤ `on_hand` bound, `remind_minutes`
0–1439; text fields within their column limits (name ≤ 80, strength ≤ 40, dose text ≤ 80, instructions ≤ 500,
note ≤ 200); `start_day ≤ end_day`; ≤ 200 medications, ≤ 500,000 dose logs. Fuzz tests add semantic mutations
(zero, negative, huge, empty lists). A refused file shows "This backup has values Meds can't use" and writes
nothing; the planner also caps occurrences per reconcile, so no stored value can stall scheduling.

### 8.5 Doctor report (F14)
`ReportBuilder` (pure, unit-tested) → `ReportRenderer` on kit `serenity_pdf` `PdfReportBuilder` (the pure-Dart
writer on `pdf`, decision 8): A4/Letter from `PageSizeDefaults`, header "Medication report · <range> · generated
<date> by Meds (entered by the patient)", optional name, medicines table, daily log table, totals. Embedded **Noto
Sans** regular + bold (OFL-1.1, entry in `assets/ASSETS.yaml`, NOTICE block generated from it) so any typed name
renders and text stays searchable (built-in PDF fonts only cover Latin-1). Report files go to a non-restorable core
`WorkDir.start('report')` session and are removed by `WorkDir.cleanOnLaunch()` at the next launch (deleting on sheet close can break the receiving app's
read). The F14 test extracts text with `PdfTextOracle` from `serenity_pdf/testing.dart` (PLATFORM round 3b, PLT-49b: a
pure-Dart reader of our own writer's output, cross-checked against `pdftotext` in kit CI). CSV via `CsvWriter`.

### 8.6 Third-party packages
| Package | Version | Publisher | Licence | GMS/Firebase/network | Why |
| --- | --- | --- | --- | --- | --- |
| `local_auth` (+ `local_auth_android` 2.4.0) | 3.0.4 | flutter.dev | BSD-3 | none; adds `USE_BIOMETRIC` | App lock adapter for core `AppLockGate`; already pre-listed for meds in PLATFORM §2.2 |
`local_auth` goes into `policy.yaml` `app_direct_dependencies` (`local_auth: [meds]`) and `serenity_versions`.
The `pdf` package is no longer app-direct: it is inside kit `serenity_pdf` (decision 8), so the `pdf: [meds]`
allowlist line is removed. `local_auth` needs `MainActivity : FlutterFragmentActivity` (managed by sync for this app).

### 8.7 Platform-specific
Android: receivers via kit (item 1), `setRecentsScreenshotEnabled(false)` when locked (API 33+, ~10 lines Kotlin;
below 33 nothing, documented — no `FLAG_SECURE`, so users can still screenshot their own schedule). iOS: privacy
overlay on `inactive` when locked; Time Sensitive capability (needs the Apple account); notification category with
actions. `serenity.yaml`: `capabilities: [db, notify, permissions, time, text, pdf]` (no `files`: `WorkDir` is in
core since PLATFORM round 3b), `haptics: true`,
`permissions: {android: [], ios: []}` (`POST_NOTIFICATIONS` derived from `notify`, `SCHEDULE_EXACT_ALARM` from
`exact_alarm: schedule`, `RECEIVE_BOOT_COMPLETED` from `notify.system_changes`, `USE_BIOMETRIC`,
`NSFaceIDUsageDescription` and `FlutterFragmentActivity` from `app_lock: true`, which needs the `local_auth`
allowlist entry), `android: {exact_alarm: schedule}`, `notify: {system_changes: true}`, `ios: {time_sensitive: true}`,
`app_lock: true` (core `AppLockGate` on), size budget first measure + 10% (Noto fonts ≈ +0.6 MB). Kit receivers are
`exported="false"` (PLATFORM SEC-08).

## 9. Risks and unknowns
1. **A missed reminder can hurt someone.** Mitigations above (exact alarms, follow-ups, visible next reminder,
   health check, test reminder, catch-up, reconcile on every system change, release device protocol). Residual risks
   we can't remove: user force-stops the app (Android cancels its alarms), aggressive OEM killers, Do Not Disturb, iOS
   app unused past the horizon. Help states them plainly; the store text says "reminders depend on your phone's
   settings" and never "never miss a dose".
2. **Time-zone semantics:** we follow local clock time. Some regimens need fixed intervals across time zones; v1
   doesn't support "keep home time" (later option); the banner after a tz change tells the user what happened.
3. **Background isolate + DB + notifications** (PLT-44 spike) is on the critical path for Taken-from-notification.
   Fallback: Taken opens the app (worse, still correct).
4. **iOS trigger semantics** for local wall-clock times and the 64 cap with follow-ups **(MED-0 spike)**.
5. **App Store 5.1.1(ix):** apps in highly regulated fields "such as healthcare" may need to come from a legal entity,
   not an individual ([forum thread with Apple's reasoning](https://developer.apple.com/forums/thread/750018)).
   A reminder app with no services is probably fine, but enrolling the Apple account as an organization avoids the
   question → PLATFORM Q18 (store accounts as your LTDA).
6. **Play policy:** Health apps declaration (Medication and Treatment Management); no misleading health claims;
   store text reviewed by the critic for claims.
7. **Not medical advice / medical-device scope:** keeping out dosing logic, interaction checks and clinical decisions
   is what keeps a reminder app outside medical-device rules; any future feature that "decides" needs a new review.

## 10. Plan items
Kit prerequisites (PLATFORM round 2 ids): PLT-33, PLT-39b (`RecentlyDeletedList`, round 3b), PLT-35 (incl. §8.3 item 2 content fields and item 3 priorities), PLT-21, PLT-43 (W9),
PLT-44 (incl. `BackgroundTask.run`, `BackgroundHarness`), PLT-45 (§8.3 item 1, status card, window report), PLT-42 (incl. `Recurrence` limits and `"v"`), PLT-29, PLT-46, PLT-52; PLT-49a/49b (`serenity_pdf` writer, `PdfReportBuilder`, `PdfTextOracle`; decision 8); PLT-52b (core `AppLockGate`, decision 15); the `system-events` input of `integration-test.yml`.
**Every item adds its strings in en, pt (Brazilian) and es (neutral Latin American) in the same PR and writes the
integration test for its own ACs (critic round: es strings are written but stay off in release builds until Q1's es
condition is met); MED-13 keeps the wording check and the listing.**
| Id | Item | Done when |
| --- | --- | --- |
| MED-0 | Spike on the emulator (critic CR-15): exact vs inexact delivery under `dumpsys deviceidle force-idle`; tz change with app killed; iOS simulator wall-clock trigger + 64 cap | `docs/decisions/0002-reliability.md` with emulator measurements; ADR default: `exactAllowWhileIdle` when granted, inexact allow-while-idle otherwise; real-phone confirmation is protocol row MED-P1 |
| MED-1 | Repo from template, serenity.yaml, PRODUCT.md (F1–F18), `docs/reliability.md` protocol | CI green |
| MED-2 | Domain: Schedule/Recurrence mapping, DosePlanner (slots, follow-ups, courses, every-N, DST, tz, budget priorities, safety net) | 100% coverage; fixture table of 40+ cases |
| MED-3 | DB v1 + repositories (versioned schedules) + migration fixtures | Repo tests incl. edit-forward semantics |
| MED-4 | Add/Edit medicine + schedule editor (times mode, quantities, course) | F1, F2 ACs; goldens; a11y |
| MED-5 | Today + dose sheet + Undo + catch-up + as-needed; Next-reminder line with status text; dismissible banners | F3, F4, F10, F11 ACs; banner dismissal test |
| MED-6a | Notification permission + channels + grouped slot notifications ("Taken (n)", "Choose…") + public version + authentication flags | F5 (foreground), F16 ACs with FakeNotifier |
| MED-6b | Exact-alarm state flow (inline card) + late note on the Next-reminder line and health check | F7 AC |
| MED-6c | Follow-ups + reconcile on every trigger (launch, resume, write, response, system change, import) | F6 AC; reconcile trigger table test |
| MED-7 | Background actions (Taken, Snooze) via `BackgroundTask.run` + system-change reconcile | F5 (`BackgroundHarness`), F9 (`system-events` two-phase test) ACs on emulator |
| MED-8 | Reminder health check + test reminder + repair | F8 AC |
| MED-9 | iOS budget + safety-net slot + "Scheduled until" | F18 AC |
| MED-10 | History with `HistoryView` + day sheet | F13 AC |
| MED-11 | Medicines list, archive, delete Undo, Recently deleted, backup export/import with value limits | F17 AC; semantic-mutation fuzz cases refused with no write |
| MED-12 | Settings (5 app rows), Help ("how reminders work on your phone", "what Meds doesn't do", backups line), About disclaimer | goldens; copy reviewed against anti-features |
| MED-13 | Medical wording check (en; pt machine-checked, maintainer review is protocol row MED-P4; es machine-checked and off in release until Q1's es condition), listing without claims, store answers, icon | **MVP done**. The store *release* waits for protocol rows MED-P1–P3 (§1, below); store-ready doesn't wait for them (SE-C2) |
| MED-14 | Supply + refill reminders | F12 AC |
| MED-15 | Doctor report (ReportBuilder, `serenity_pdf` `PdfReportBuilder` with Noto, CSV, core `WorkDir` session files) | F14 AC (`PdfTextOracle` finds every row) |
| MED-16 | App lock on core `AppLockGate` + `local_auth` adapter + recents hiding | F15 AC (every route, monotonic timeout, each auth outcome) |
| MED-17 | 1.0 RC: DELIGHT pass, emulator 4 h soak in one CI job (real alarms every 15 min, forced idle every hour; none later than the ADR tolerance), restore test, `docs/reliability.md` final | Release PR ✅; the 7-day soak is protocol row MED-P2 |

### Maintainer protocol (critic CR-02/CR-15: not done-whens, but **meds goes to the store only after P1–P3 pass once**)

| Row | What | How | Minutes |
| --- | --- | --- | --- |
| MED-P1 | Doze and exact alarms | Add a test medicine with reminders every 30 min, unplug, leave the phone untouched 3 h: every reminder on time (±1 min with Alarms & reminders on; note the delay with it off) | 5 (+ 3 h) |
| MED-P2 | 7-day soak | Keep 2 test medicines (morning and evening) for a week of normal use; log any late or missed reminder in an issue | 5 (+ 7 days) |
| MED-P3 | Reboot, update, time zone, shade actions | Reboot; install the next test APK over it; change the time zone; tap Taken and Snooze from the shade and the lock screen (app lock on and off) | 15 |
| MED-P4 | pt medical wording (optional) | Read the pt screens, Help and store text for wrong medical terms | 15 |

## 11. Questions for the maintainer
1. **(Sharpened in the critic round, CR-15) You held back the period tracker because you "don't want that risk
   yet". A medication reminder where a missed alert can cause harm carries at least as much risk. Keep meds in the
   20 (built in its list place, Google Play only, en and pt only, and not in the store until your own device protocol MED-P1–P3
   has passed once), or swap it for the next-ranked idea (breathing timer or video compressor; water is already
   in)?** Recommended: **keep it on those terms**; otherwise swap. The research shows real demand and real harm from
   the incumbents (missed reminders, data sharing), store text never promises "never miss a dose", and the protocol is
   about 30 minutes of your time plus a week of carrying the phone. Spanish ships only once a named reviewer has read
   the medical wording, or you accept machine-checked es.
2. **Enroll the Apple Developer account as an organization (your LTDA) rather than as an individual?** Folded into
   PLATFORM Q18 (critic CR-08: both store accounts as the LTDA). Meds itself is Google Play only for now (§1), so the
   5.1.1(ix) question applies only if meds ever goes to iOS.
3. **Doses follow local clock time after a time-zone change (with a banner), no "keep home time" option in v1?**
   Recommended: **yes**: matches what Apple Health and most users expect; the option can come later.
4. **App lock optional and off by default; no database encryption?** Recommended: **yes**: the lock covers someone
   holding your unlocked phone; OS encryption covers the rest; SQLCipher would add a native dependency for little gain.
5. **Keep meds data in Android Auto Backup and iCloud backup (restored on a new phone), with one line in Help and
   Privacy saying so?** Recommended: **yes**. Losing a medication history on a phone change is the bigger harm;
   Android backups are end-to-end encrypted with the screen lock on Android 9+, and export stays the user's own act.
6. **No unrequested supporter card in Meds (Support, Rate and Restore only in Settings)?** Recommended: **yes**
   (PLATFORM question; decision 3 already applies it here). Asking for money next to dose actions feels wrong.
