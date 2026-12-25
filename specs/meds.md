# meds: spec v1 (draft, 2026-12-25)

## 1. Summary
A medication reminder that is built to not miss: the schedule you enter (times, weekdays, every N days, courses with
an end date, as-needed), reminders with Taken / Snooze actions and follow-ups, exact alarms on Android where the user
allows them, a visible "next reminder" and a reminder health check, refill counts, history, an optional app lock and a
report for your doctor (PDF + CSV). It never gives dosing or medical advice. Repo `meds`, app id `org.serenityapps.meds`.
Store names: en **Meds: Pill Reminder** · pt **Remédios: Lembrete** · es **Medicinas: Recordatorio**.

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
| F5 | Reminders: one notification per time slot listing that slot's medicines, with actions **Taken** (all in the slot) and **Snooze** (10/15/30 min, setting) | Two meds at 08:00 produce one notification; "Taken" from the background logs both and cancels their follow-ups | MVP |
| F6 | Follow-up reminders for unlogged doses: 0–3 follow-ups, every 10/15/30/60 min (default 1 after 30 min) | Unlogged 08:00 dose re-alerts at 08:30; logging at 08:10 cancels the 08:30 follow-up | MVP |
| F7 | Exact timing on Android: asks for "Alarms & reminders" when the first schedule is saved; denied → inexact with a persistent "Reminders may be a few minutes late" note and a "Fix" action | `exactAlarmState` denied → schedule mode inexact and the note shows on Today and in the health check | MVP |
| F8 | Reminder health check screen: notifications allowed, channel enabled, exact alarms, battery-optimisation status (read-only, with a button to the system page), next reminder, **Send a test reminder** (through the same path, in 10 s) | Each failing check shows its fix; test reminder appears in `pending()` with the real channel | MVP |
| F9 | Reminders survive reboot, app update, time change and **time-zone change** (doses follow local clock time; a one-time banner says so after a change) | Instrumented tests: boot, `MY_PACKAGE_REPLACED`, `TIMEZONE_CHANGED` each lead to a reconcile; 08:00 stays 08:00 local after a tz change | MVP |
| F10 | Catch-up: on open, doses from the last 24 h with no log are listed "Not logged" with Taken/Skip | Fixture: missed 22:00 yesterday → shown at top with both actions | MVP |
| F11 | As-needed medicines: log a dose any time; Today shows "Last taken 14:20 (3 h ago)" | No reminders created; history shows the entries | MVP |
| F12 | Supply: count on hand, "Refilled +N", low-supply threshold, optional refill reminder at a time the user picks when at or below it | 5 left with threshold 5 → refill notification at the chosen time next day only once until refilled | 1.0 |
| F13 | History: per-day list and calendar (`HistoryView` heatmap of logged/scheduled per day, neutral colours with text, no score) | Day sheet shows each dose with status and time | MVP |
| F14 | Doctor report: date range → PDF (medicines, schedules, instructions as typed, dose log, counts of taken/skipped/not logged) and CSV; optional name on the report | PDF contains every log row in the range (text-searchable); CSV escaped; share sheet shows a "contains your medication history" line | 1.0 |
| F15 | App lock (optional): device biometrics or PIN/pattern, on launch and after 0/1/5 min in background; hides the app-switcher preview | Lock on → app shows the lock screen on resume after the timeout; recents preview blank (Android 13+, iOS overlay) | 1.0 |
| F16 | Lock-screen privacy: on Android, reminders show "Medication reminder" (no names, no actions) on a secure lock screen, full content after unlock; setting "Show names on the lock screen" | Channel and notification use private visibility with a generic public version by default | MVP |
| F17 | Backup export/import (JSON envelope), archive a medicine (keeps history), delete with Undo | Round trip identical; archived meds have no reminders | MVP |
| F18 | iOS horizon safety net: if the scheduling window (64-notification limit) runs out because the app wasn't opened, the last scheduled notification says "Open Meds to keep your reminders coming" | With budget 60 and 12 notifications/day, the 60th slot is the safety notice | MVP |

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
1. **Today (home).** "Next reminder: 20:00" line (or "No reminders scheduled"), catch-up section (F10), slots
   (time header, medicine rows with colour dot + name + dose text, Taken / Skip buttons, "Taken at 08:20" when done),
   as-needed section with "Log a dose". Banners (one at a time, dismissible except safety ones): exact alarms off,
   notifications off, time zone changed. Empty: "Add your first medicine" + one-line disclaimer ("Meds reminds you of
   the schedule you enter. It doesn't give medical advice."). Error: DB failure → cause + "Export what we can".
2. **Add/Edit medicine.** Name, strength, form, dose text/quantity, instructions, colour; Schedule section
   (`ScheduleEditor` times mode: times with per-time quantity, repeat, start/end or N days, as-needed switch);
   Reminders section (follow-ups count/interval; inherits defaults); Supply (1.0). Save → if first schedule on
   Android 12+ and exact alarms not granted: inline card "Allow exact reminders" → system page; returns and re-checks.
3. **Dose sheet** (tap a dose or notification): Taken now, Taken at… (`TimeField`), Skip, Snooze, note.
4. **Medicines list.** Active and archived, each with next dose and supply; reorder; archive/unarchive.
5. **History.** `HistoryView` (Week/Month) with per-day logged/scheduled; day sheet; filter by medicine.
6. **Reminder health check** (`ReminderStatusCard` expanded): each check with ✓/✗ text, fix buttons, test reminder,
   help on OEM battery settings (plain steps, no links needed).
7. **Doctor report.** Date range (presets 30/90 days), optional name, include instructions switch, preview counts,
   "Share PDF", "Share CSV".
8. **Lock screen** (F15): app name, "Unlock" button (system prompt), no content behind it.
9. **Settings.** Reminder defaults (follow-ups, snooze length), Show names on the lock screen, App lock (+ timeout),
   Reminder health check, Export/Import backup, Haptics, Appearance, Help (how reminders work on your phone; what we
   don't do), Support, About (includes "not medical advice" line).
10. **Permission states:** notifications denied → Today banner + health check; "Turn on" opens settings on that tap.
    Exact alarms denied → note (F7). Biometrics unavailable / no device lock → App lock switch disabled with the reason.

## 7. Permissions and privacy
| Permission | When asked | Denied → |
| --- | --- | --- |
| Notifications (Android 13+ `POST_NOTIFICATIONS`, iOS) | On saving the first scheduled medicine | Banner on Today: "Reminders are off"; logging works |
| `SCHEDULE_EXACT_ALARM` (Android 12+; special access page) | Right after notifications, on the first save, with a one-line reason | Inexact reminders (may be late) + persistent note (PLATFORM §7.1; we don't claim `USE_EXACT_ALARM`: not an alarm-clock app) |
| `RECEIVE_BOOT_COMPLETED` | — | n/a (re-schedules after reboot) |
| `USE_BIOMETRIC` (added by local_auth) | Only when the user turns on App lock | Lock unavailable; app works |
| iOS `NSFaceIDUsageDescription` | First unlock with Face ID | Falls back to passcode |
| iOS Time Sensitive Notifications capability | — (entitlement; user can turn it off in Settings) | Normal-level notifications |
No `USE_FULL_SCREEN_INTENT`, no `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, no DND override. `network: false`.
**Store answers:** Play Data safety: no data collected or shared (health data stays on device; exports are user-initiated).
Play **Health apps declaration: Medication and Treatment Management** ([Play Help](https://support.google.com/googleplay/android-developer/answer/14738291)).
Play exact-alarm: none needed for `SCHEDULE_EXACT_ALARM`. App Store: Data Not Collected; Health & Fitness category;
description and screenshots make no medical claims. Data at rest: app sandbox + OS file encryption; no extra DB
encryption (MASVS L1; adding SQLCipher would mean a new native dependency for little gain since the lock covers
the "someone has my unlocked phone" case).

## 8. Implementation plan
### 8.1 Architecture
```
domain/models/      Medication, Form, DoseAmount, Schedule (Recurrence + start/end + per-time quantity), DoseKey
                    (medId + local due "YYYY-MM-DDTHH:MM"), DoseLog(status taken|skipped, actedAt, qty, note), Supply
domain/planning/    DosePlanner: (schedules, logs, now, tz, horizon) → due doses + Occurrences for RollingScheduler
                    (slots grouped by minute; follow-ups; refill reminder; iOS safety-net slot)
domain/report/      ReportBuilder (pure: range → ReportModel rows/counts), CsvReport (serenity_text CsvWriter)
domain/use_cases/   LogDose, SnoozeSlot, SkipDose, Refill (single write path for UI, notification actions)
data/services/      MedsDatabase (serenity_db), PdfReportRenderer (app-direct `pdf`), AppLockService (local_auth),
                    PrivacyScreen (native: recents preview hiding)
data/repositories/  MedicationRepository, ScheduleRepository, DoseLogRepository, SupplyRepository, ReminderSettingsRepository
ui/today/ ui/medicine/ ui/dose/ ui/history/ ui/health_check/ ui/report/ ui/lock/ ui/settings/
background/         entrypoints: notification actions (Taken, Snooze), time/boot change → reconcile
```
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
  time-sensitive; category with Taken/Snooze actions; `authenticationRequired` for Taken when App lock is on.
- **Tests:** pure planner tests with `FakeClock` across DST gaps/overlaps, tz changes, end-of-course, every-N-days,
  follow-up cancellation, budget truncation; repository tests; integration tests on the emulator with
  `adb shell dumpsys deviceidle force-idle` and a reboot step for boot rescheduling; a manual device protocol in
  `docs/reliability.md` (reference phones, Doze, OEM battery saver, airplane mode, 7-day soak) run before every release.
  **Patrol** for the notification-shade action tests needs an ADR (ENGINEERING §12) — proposed in MED-0.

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
4. A reusable **`AppLock`** could live in core later; v1 keeps it in the app (one user), behind an interface, so it can move.

### 8.4 Data model (serenity_db v1)
```sql
CREATE TABLE medications (id TEXT PRIMARY KEY, name TEXT NOT NULL CHECK(length(name) BETWEEN 1 AND 80),
  strength TEXT, form TEXT NOT NULL, dose_text TEXT NOT NULL, instructions TEXT, color INTEGER NOT NULL,
  as_needed INTEGER NOT NULL DEFAULT 0, position INTEGER NOT NULL, archived_at INTEGER,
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
that day — `schedules` rows are versioned by `start_day`/`end_day` splits on edit). Settings in `KeyValueStore`
(`meds.v1.*`: snooze length, lock, lock timeout, show names). Export: all tables except `snoozes`.

### 8.5 Doctor report (F14)
`ReportBuilder` (pure, unit-tested) → `PdfReportRenderer` with the `pdf` package: A4/Letter by locale, header
"Medication report · <range> · generated <date> by Meds (entered by the patient)", optional name, medicines table,
daily log table, totals. Embedded **Noto Sans** regular + bold (OFL-1.1, credited in NOTICE) so any typed name renders
and text stays searchable (built-in PDF fonts only cover Latin-1). Temp files in cache dir, deleted after the share
sheet closes. CSV via `CsvWriter`.

### 8.6 Third-party packages
| Package | Version | Publisher | Licence | GMS/Firebase/network | Why |
| --- | --- | --- | --- | --- | --- |
| `local_auth` (+ `local_auth_android` 2.4.0) | 3.0.4 | flutter.dev | BSD-3 | none; adds `USE_BIOMETRIC` | App lock; already pre-listed for meds in PLATFORM §2.2 |
| `pdf` | 3.14.0 (2026-12-18) | nfet.net (verified) | Apache-2.0 | pure Dart (deps: xml, bidi, image, crypto, archive, barcode, vector_math, path_parsing); no network | Text PDF report; `serenity_pdf` (pdfrx) can compose/render but not lay out text |
Both go into `platform.yaml` `app_direct_dependencies` (`local_auth: [meds]`, `pdf: [meds]`) and `serenity_versions`.
If a second app needs text PDFs, `pdf` moves into `serenity_pdf` as `PdfReportBuilder`. `local_auth` needs
`MainActivity : FlutterFragmentActivity` (managed by sync for this app).

### 8.7 Platform-specific
Android: receivers via kit (item 1), `setRecentsScreenshotEnabled(false)` when locked (API 33+, ~10 lines Kotlin;
below 33 nothing, documented — no `FLAG_SECURE`, so users can still screenshot their own schedule). iOS: privacy
overlay on `inactive` when locked; Time Sensitive capability (needs the Apple account); notification category with
actions. `serenity.yaml`: `capabilities: [db, notify, permissions, time, text]`, `permissions: {android: [POST_NOTIFICATIONS,
SCHEDULE_EXACT_ALARM, RECEIVE_BOOT_COMPLETED, USE_BIOMETRIC], ios: [NSFaceIDUsageDescription]}`,
`android: {exact_alarm: schedule}`, `notify: {system_changes: true}`, `ios: {time_sensitive: true}`, size budget first measure + 10% (Noto fonts ≈ +0.6 MB).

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
   question → maintainer question 2.
6. **Play policy:** Health apps declaration (Medication and Treatment Management); no misleading health claims;
   store text reviewed by the critic for claims.
7. **Not medical advice / medical-device scope:** keeping out dosing logic, interaction checks and clinical decisions
   is what keeps a reminder app outside medical-device rules; any future feature that "decides" needs a new review.

## 10. Plan items
Kit prerequisites (PLATFORM round 2 ids): PLT-33, PLT-35 (incl. §8.3 item 2 content fields and item 3 priorities), PLT-21, PLT-43 (W9),
PLT-44, PLT-45 (§8.3 item 1, status card), PLT-42, PLT-29, PLT-46, PLT-52.
| Id | Item | Done when |
| --- | --- | --- |
| MED-0 | Spike: exact vs inexact delivery under forced Doze on the reference phone; tz change with app killed; iOS wall-clock trigger + 64 cap; Patrol ADR draft | `docs/decisions/0002-reliability.md` with measurements; go/no-go for `exactAllowWhileIdle` |
| MED-1 | Repo from template, serenity.yaml, PRODUCT.md (F1–F18), `docs/reliability.md` protocol | CI green |
| MED-2 | Domain: Schedule/Recurrence mapping, DosePlanner (slots, follow-ups, courses, every-N, DST, tz, budget priorities, safety net) | 100% coverage; fixture table of 40+ cases |
| MED-3 | DB v1 + repositories (versioned schedules) + migration fixtures | Repo tests incl. edit-forward semantics |
| MED-4 | Add/Edit medicine + schedule editor (times mode, quantities, course) | F1, F2 ACs; goldens; a11y |
| MED-5 | Today + dose sheet + Undo + catch-up + as-needed | F3, F4, F10, F11 ACs |
| MED-6 | Reminders: permission flow, exact-alarm flow, reconcile everywhere, grouped slot notifications, follow-ups, public version | F5–F7, F16 ACs with FakeNotifier |
| MED-7 | Background actions (Taken, Snooze) + system-change reconcile | F5 (background), F9 ACs on emulator |
| MED-8 | Reminder health check + test reminder + repair | F8 AC |
| MED-9 | iOS budget + safety-net slot | F18 AC |
| MED-10 | History with `HistoryView` + day sheet | F13 AC |
| MED-11 | Medicines list, archive, delete Undo, backup export/import | F17 AC |
| MED-12 | Settings, Help ("how reminders work on your phone", "what Meds doesn't do"), About disclaimer | goldens; copy reviewed against anti-features |
| MED-13 | l10n pt/es (medical wording reviewed by a native speaker before release), listing without claims, store answers, icon | **MVP done**; device protocol run 1 logged |
| MED-14 | Supply + refill reminders | F12 AC |
| MED-15 | Doctor report (ReportBuilder, PDF with Noto, CSV) | F14 AC; PDF text extraction test finds every row |
| MED-16 | App lock + recents hiding | F15 AC |
| MED-17 | 1.0 RC: DELIGHT pass, 7-day device soak per `docs/reliability.md`, restore test | Release PR ✅ |

## 11. Questions for the maintainer
1. **Ship meds even though a missed reminder can cause harm?** Recommended: **yes, last in the build order as
   planned**, with reliability as MVP scope, the device protocol before every release, and store text that never
   promises "never miss a dose". The research shows real demand and real harm from the incumbents (missed reminders,
   data sharing).
2. **Enroll the Apple Developer account as an organization (your LTDA) rather than as an individual?**
   Recommended: **yes**: it removes the App Store 5.1.1(ix) "regulated field" question for meds, and the seller name
   then matches across all 20 apps. Decide before buying the Apple account.
3. **Doses follow local clock time after a time-zone change (with a banner), no "keep home time" option in v1?**
   Recommended: **yes**: matches what Apple Health and most users expect; the option can come later.
4. **App lock optional and off by default; no database encryption?** Recommended: **yes**: the lock covers someone
   holding your unlocked phone; OS encryption covers the rest; SQLCipher would add a native dependency for little gain.
