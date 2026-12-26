# focus-timer: Focus timer (work and break blocks)

Status: draft v2, 2026-12-25, spec writer. Round-1 findings resolved (log: `reviews/round1/resolution-audio.md`);
DECISIONS-round1 applied. Follows `specs/_BRIEF.md` and `specs/PLATFORM.md`. Reuses the shared
timer engine and audio pieces defined in `specs/interval-timer.md` §8.3 (**PLT-32** `SegmentClock`, **PLT-31**
`SerenitySounds`, **PLT-32** `ReorderList`/`SwatchPicker`/`TimerReadout`), plus PLATFORM's `serenity_notify` and
`serenity_db`, and `serenity_time`'s calendar days (`DayKey`, `DailySeries`, `SeriesStats`, `PeriodWindow`; PLT-42a).

## 1. Summary

A calm focus timer: work and break cycles that run correctly with the app closed, a label for what you worked
on, and honest stats of your focused time. No login to lose your purchases, no trees to kill, no streak guilt.

- Repo: `focus-timer` · app id `org.serenityapps.focustimer`
- Display name: en **Focus Timer** · pt **Timer de Foco** · es **Temporizador de Enfoque**
- Store title (≤30): en "Focus Timer: Work & Breaks" · pt "Timer de Foco: Pausas" · es "Enfoque: Trabajo y Descansos"
  (critic CR-17: "Pomodoro Technique" is a registered trademark; "Focus timer" in names and store text, "pomodoro" at
  most once in the full description and in keywords where the store allows it **(verify registrations)**)
- Stores: Google Play, then the App Store as the 5th iOS submission (PLATFORM §7.12: Focus modes time nothing)

## 2. Who it's for and the job

Students, writers, developers and anyone who works in timed blocks.

**Job:** start a focus block now, get told reliably when it ends, and see later how much focused time went where.

**Path from launch:** 0 taps to see the ready 25:00 ring with the last label; **1 tap** (Start). Changing the label
before starting: 2 taps (label chip, pick). A 50-minute block now: 3 taps (readout, pick 50, Done), then Start.

## 3. Why ours beats the built-in app, and incumbents

**Built in:** iOS **Focus** modes and Android **Digital Wellbeing Focus mode** filter notifications or pause apps;
neither times work blocks, cycles breaks or records focused time. The **Clock** app's timer is a single countdown:
no automatic break after it, no long break every fourth cycle, no labels, no history. (Platform knowledge, not
re-verified today.)

| Why ours is better | |
| --- | --- |
| Cycles | Focus → short break → … → long break after N blocks, automatic or one tap at a time. The Clock app needs a new timer each time. |
| Reliable with the app closed | The whole cycle is scheduled as exact alarms (Android) / notifications (iOS) when you start, so it ends on time even if the app is killed. |
| Labels and stats | Every block can carry a label; today, week and month totals per label; CSV export. Built-ins record nothing. |
| Works with Focus modes | Use iOS Focus / Android Do Not Disturb for silence and this app for time; our session-end alert can break through as time-sensitive (iOS) when you allow it. |

**Incumbents** (research R34): [Forest 10M+](https://play.google.com/store/apps/details?id=cc.forestapp),
[Focus To-Do](https://play.google.com/store/apps/details?id=com.superelement.pomodoro). Complaint: purchases lost
with a lost login. Our answer: no account; everything free; the optional supporter purchase unlocks nothing and is
restorable from the store.

## 4. Feature list v1.0

ACs are checkable with `FakeClock`, `FakeNotifier`, `FakeAudioEngineFactory` and an in-memory `DatabaseOpener`
injected through `AppDependencies` (DECISIONS-round1 #7), unless marked *device*: a *device* row is a maintainer
protocol row (§10), never a done-when (critic CR-02). "Relaunch" means `serenity_test`
`relaunch()`; real process death is the manual "Don't keep activities" release-checklist row.

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | **Focus / short break / long break** with durations (defaults 25 / 5 / 15 min, 1–120 min) and long break every N focus blocks (default 4) | With defaults and auto-start on for both, the timeline is F S F S F S F L (8 segments), total 2 h 10 min (4×25 + 3×5 + 15), shown in the cycle preview | MVP |
| F2 | **Start / pause / resume / stop**; stop asks nothing but shows an Undo toast (platform accessible timeout; stays while a screen reader is on, DECISIONS-round1 #4). When stopped, tapping the readout opens a `DurationPicker` for the selected phase; the value saves to that phase's setting | Stop during focus at 10:00 elapsed → toast with Undo; Undo restores running at the same position. Stopped on Focus, tap readout, pick 50 → ring shows 50:00 and Settings › Durations shows Focus 50 min | MVP |
| F3 | **Auto-start**: breaks (default on), next focus (default off) | Breaks-on/focus-off: after a focus block ends, the break starts by itself and the next focus waits for a tap | MVP |
| F4 | **Exact end alert while backgrounded or killed**: notification with sound at every scheduled boundary | On start, `FakeNotifier.scheduleAt` receives one entry per boundary in the auto-run part of the timeline with `DeliveryTiming.exact` (renamed from `Precision`, SE-02); pause cancels them all; resume reschedules from the new position | MVP |
| F5 | **Lock-screen countdown (Android)**: ongoing silent notification with a counting-down chronometer while a segment runs; it removes itself at the segment end even if the app was killed | Notification content has `usesChronometer: true`, `chronometerCountDown: true`, `when` = segment end and `timeoutAfter` = remaining ms of the segment; removed on pause/stop; *device* (protocol row FOC-P1): kill mid-segment → no stale or negative chronometer after the boundary | MVP |
| F6 | **Foreground end cue**: chime (`SerenitySounds.chime`) + `Haptics.success()` (core Haptics switch) when the app is visible | Boundary while foregrounded plays chime once and posts no notification; with core Haptics off no haptic | MVP |
| F7 | **+1 min** during focus; **skip** break; **skip** focus (counts as stopped early) | +1 min on 0:30 left → 1:30 left and the end notification moves by 60 s | 1.0 |
| F8 | **Labels**: pick for the current block (chip on the timer screen); create, rename, colour (swatch + name), reorder, delete with Undo | Created label persists across restart; deleting a used label keeps its sessions as "No label" and offers Undo | MVP (pick/create), 1.0 (manage) |
| F9 | **Session log**: each completed focus block stores start, end, planned and focused seconds, label, completed flag; stopped-early blocks ≥1 min stored as partial (see Q1) | Completing 25 min writes one row with `completed=1, focused_sec=1500`; stopping at 7 min writes `completed=0, focused_sec=420`; stopping at 40 s writes nothing | MVP |
| F10 | **Process-death safe**: after a kill or reboot, the app restores the right phase and position, and logs blocks that finished meanwhile exactly once | Start, advance FakeClock past two boundaries, `relaunch()` → timer shows the right segment and two focus rows exist; relaunch again → still two; log at a boundary, relaunch, restore across the same boundary → still one row for it | MVP |
| F11 | **Stats: Today** (focused time, blocks) and **This week** bar chart by day (`BarChart`), week starting on the device region's first day (`RegionDefaults.of(locale).firstWeekday`, CLDR data via `intl` `DateSymbols.FIRSTDAYOFWEEK`, passed to `DayKey.weekStart`) | Fixture of 5 days → 7 bars with correct minutes; first bar: pt-BR Sunday, pt-PT Monday, es-ES Monday, es-MX Sunday, en-US Sunday, en-GB Monday | MVP |
| F12 | **Stats: by label** for week / month / year (`SegmentedControl`, 3 options; falls back to a radio list when a label doesn't fit, PLATFORM §5), minutes and share, sorted by time | Fixture with 3 labels → rows sorted by minutes with percentages summing to 100% ± 1 | 1.0 |
| F13 | **History**: sessions grouped by local day; change label; delete with Undo | Delete → Undo restores the row; totals update immediately | 1.0 |
| F14 | **Export/import** via one "Back up" row (sheet: Export JSON, Export CSV, Import): JSON envelope (labels + sessions) and CSV (one row per session) via share sheet; import validates value ranges (§8.5) before the preview | Export → wipe → import restores identical stats; CSV has header `date,start,end,label,focused_minutes,completed`; a file with `focused_sec` > `planned_sec`, negative values or 101 labels is refused whole | 1.0 |
| F15 | **End sound** on/off (in-app chime and notification sound) and **Vibrate with block alerts** on/off (notification vibration only; in-app haptics follow core Haptics, UX-04) | Sound off → foreground boundary plays nothing; notification posts on the channel matching (sound, vibrate) | MVP |
| F16 | **Keep screen on** option (default off) | With it on, `ScreenAwake` is held only while running | 1.0 |
| F17 | **Screen reader**: phase changes announced; tapping the readout reads "12 minutes left in Focus, block 2 of 4" | a11y test: live region updates on segment change only | MVP |
| F18 | **Time changes**: time-zone change keeps history on the day it happened; DST change doesn't alter durations | Tests with fixtures across a DST boundary and a tz change | MVP |

## 5. Out of scope / later, and anti-features for this app

**Later:** iOS Live Activity / Dynamic Island countdown (needs a widget extension; PLATFORM Q4), notification
action buttons (Pause/Skip from the shade, needs a background isolate handler), home-screen widget, daily goal,
manual session entry, ambient/ticking sound during focus (would need background audio; white-noise exists),
Wear OS / Watch, task lists.

**Out of scope:** app blocking, Do Not Disturb automation (changes device settings, needs notification-policy
access; ANTI-FEATURES 30), trees/pets/coins, social or leaderboards.

**Anti-features specific to this app:**
- No streaks, "don't break the chain" or guilt copy ("You gave up!"); stopped-early blocks are a neutral fact
  ("Stopped at 7 min") (ANTI-FEATURES 10, 25).
- No reminders to "come back and focus"; notifications only for a timer the user started (ANTI-FEATURES 24).
- No supporter card while a timer runs or a break is pending; only when stopped and idle on the timer screen ≥2 s
  (ANTI-FEATURES 13; PLATFORM §7.5 rules per DECISIONS-round1 #3). Slot: below the primary Start control, in the
  layout flow, Timer screen only.

## 6. Screens

| Screen | Main elements | States |
| --- | --- | --- |
| **Timer** (home) | `SegmentedControl` Focus · Short break · Long break (manual switch when stopped; switches to a vertical radio list when "Pausa longa"-length labels don't fit at the current width and text scale, PLATFORM §5); `TimerRing` + `TimerReadout` (tap when stopped → `DurationPicker`, F2); block dots "2 of 4"; label chip; primary Start/Pause; secondary Stop, +1 min, Skip; bottom nav: Timer · Stats (2 destinations); Settings gear at the trailing end of the app bar (UX-03) | Ready; Running; Paused; Break waiting for tap ("Break over. Start focus?" inline, not a dialog); Restored after kill (inline tip "Picked up where you left off"); Notifications denied: inline `PermissionCard` once, under the ring: "Turn on notifications to be told when a block ends while you're in another app" with Turn on (system dialog or Settings on 2nd tap) and Dismiss |
| **Label picker** (`SerenitySheet`) | Labels with swatch + name; "No label"; New label field | Empty: "Add a label to see where your time goes" + text field |
| **Labels** (from Settings) | `ReorderList` of labels; edit name, `SwatchPicker`; delete → Undo | Empty state with "New label" |
| **Stats** | Today: `BigReadout` focused time + blocks; Week `BarChart` (7 bars, labelled days, values as text for screen readers); By label (1.0) with week/month/year `SegmentedControl`; History link | Empty: `EmptyState` "Finish a focus block to see stats here"; loading (DB on first open) skeleton ≤400 ms else spinner |
| **History** | Day sections; rows: time range, label chip, minutes, "Stopped early" text tag; swipe or menu → Change label / Delete | Empty; delete Undo toast |
| **Settings** | 7 app rows: **Durations** (sheet: Focus, Short break, Long break with `DurationPicker`, Long break after with `Stepper`); **Auto-start** (sheet: breaks, focus); **End sound**; **Vibrate with block alerts**; **Keep screen on**; **Labels**; **Back up**. Core adds Appearance, Haptics, Support and rate, Help and about (DECISIONS-round1 #1): 11 rows (D15 ≤12) | Notifications off: End sound row shows "Alerts off" with Turn on |

## 7. Permissions and privacy

| Permission | Why | When asked | Degraded mode if refused |
| --- | --- | --- | --- |
| `POST_NOTIFICATIONS` (Android 13+) / iOS notification authorization (alert, sound) | End-of-block alerts and the lock-screen countdown when the app isn't visible | On the **first tap of Start**; the timer starts at once and the system dialog appears over it (PLATFORM §7.3: asked at the moment of use) | Timer works fully in the app; boundaries are caught up on return (F10); inline card offers "Turn on" once; Settings row shows "Alerts off" |
| `USE_EXACT_ALARM` (API 33+) and `SCHEDULE_EXACT_ALARM` with `maxSdkVersion="32"` (API 31–32, pre-granted there) | Block end on the second, as a timer app (Play policy names timer apps; PLATFORM §7.1, Q5) | Install-time; Play Console declaration by the maintainer | If Play rejects the declaration: fall back to `SCHEDULE_EXACT_ALARM` asked in context, then inexact with the note "Alerts may be a little late" |
| `VIBRATE` | Added by flutter_local_notifications for channel vibration | Install-time | — |
| iOS time-sensitive interruption level (entitlement `com.apple.developer.usernotifications.time-sensitive`) | Let the end alert through a Focus mode the user allows it in | System-managed; the user controls it per Focus | Without the entitlement (no Apple account yet), alerts use `active` level |

- `USE_EXACT_ALARM` and `SCHEDULE_EXACT_ALARM` (max SDK 32) are derived by sync from `exact_alarm: use` and not
  listed in `serenity.yaml` (PLATFORM ARC-12). No mic: sync builds `audio_session` without microphone code (ARC-13).
- No `RECEIVE_BOOT_COMPLETED`: a reboot mid-block loses that alarm; the next launch reconciles (F10). Stated in Help.
- `network: false`. Store privacy: no data collected (sessions stay on the device; export is the user's act).
- Lock-screen privacy: notification text shows the phase and label; label text hidden on the lock screen when the
  device setting hides sensitive content (Android `VISIBILITY_PRIVATE` with a public version "Focus timer").

## 8. Implementation plan

### 8.1 Architecture

```
lib/
  domain/models/     cycle_config.dart, phase.dart (focus|shortBreak|longBreak), label.dart, focus_session.dart
  domain/cycle/      cycle_planner.dart   CycleConfig + auto-start flags + block index → List<Segment> up to the next
                                          manual stop (max 16 segments / 8 h)
  domain/stats/      focus_stats.dart     thin mapping of sessions to serenity_time DailySeries/SeriesStats/PeriodWindow
                                          (by day, by label); no own day or week math
  domain/use_cases/  focus_run.dart       SegmentClock + alert scheduling + session logging; held by AppDependencies,
                                          streams out, VMs observe (was ui/timer/timer_controller.dart)
  data/repositories/ session_repository.dart, label_repository.dart (serenity_db),
                     settings_repository.dart, timer_snapshot_repository.dart (PrefKey; snapshot device-local)
  data/services/     (kit: Notifier, AudioEngine)
  ui/timer/ ui/labels/ ui/stats/ ui/history/ ui/settings/
```

- **FocusRun** (use case in `focus_run.dart`; renamed from `FocusSession` so it no longer shares a name with the
  logged-record model `domain/models/focus_session.dart`, SE-61 note) owns one `SegmentClock` (PLT-32) built from `CyclePlanner`. On start/resume: schedule one
  notification per boundary via `Notifier.scheduleAt(..., timing: DeliveryTiming.exact)` (ids `1000 + index`), post
  the ongoing chronometer notification (Android) for the current segment with `timeoutAfter` = remaining ms. On
  pause/stop: `cancel` those ids. On each boundary while alive: log the session (if focus), play chime if foreground,
  update the ongoing notification.
- **Idempotent logging:** Start generates a `timelineId` (UUID v4 from the injected core `IdGenerator`) stored in the snapshot;
  a session's primary key is the string `"$timelineId:$segmentIndex"`, inserted with `INSERT OR IGNORE`. Resume keeps
  the same `timelineId` (the wall anchor changes, the id doesn't); restore walks `positionAt(now)` and logs every
  finished focus segment since the snapshot. This is what makes F10 exact (SE-57; never `hashCode`/`Object.hash`).
- **Notification channels:** Android channel sound and vibration are fixed once a channel exists, so "Block alerts"
  has one channel per (sound, vibrate) combination (4 ids) plus "Running timer" (low, silent, ongoing); the settings
  pick the channel.
- Every class with time behaviour takes the injected `Clock`.
- **Alert planning** is a 40-line pure function in the app (`AlertPlan.from(boundaries)`); if a second app needs
  timeline-based alerts it moves to `serenity_notify` (one user today, so it stays here per PLATFORM §2 rule).
- Lifecycle: `AppLifecycleListener` → on resume, reconcile position, cancel alerts in the past, refresh stats.

### 8.2 Kit packages and components used

| Package | Use |
| --- | --- |
| `serenity_core` | shell, settings, supporter, `KeyValueStore` + `PrefKey<T>`, `ExportService`/`ImportService` (JSON + CSV), `Haptics`, `ScreenAwake`, `IdGenerator.uuidV4()` (core, PLT-8; PLATFORM round 3b) |
| `serenity_time` / `serenity_text` | `Clock`, **`SegmentClock` (PLT-32)**, `DayKey`/`DailySeries`/`SeriesStats`/`PeriodWindow` (PLT-42a) / `CsvWriter` (PLT-29), `RegionDefaults` |
| `serenity_notify` | `Notifier` (channels "Block alerts" ×4 and "Running timer"), `scheduleAt` exact, `cancel`, `exactAlarmState`, `ensurePermission`; Android chronometer fields and `timeoutAfter` (**API addition, see §9 R2**) |
| `serenity_permissions` | `PermissionGate`/`PermissionCard` for notifications |
| `serenity_audio` | `AudioEngine.play(SerenitySounds.chime)` foreground only (PLT-31); no background playback |
| `serenity_db` | `labels`, `sessions`, migrations, export/replace |
| `serenity_ui` | W1; W5 `TimerRing`, `TransportControls`, `DurationPicker`, `Stepper`, `BarChart`; `SegmentedControl`, `BigReadout`; **PLT-32** `TimerReadout`, `SwatchPicker`, `ReorderList` |

No new shared component beyond PLT-31/PLT-32 and the `NotifyContent` chronometer fields.

### 8.3 Third-party packages

None app-direct (flutter_local_notifications 23.2.0, timezone, flutter_timezone, sqflite, flutter_soloud via kit;
vetted in PLATFORM §2.2). flutter_local_notifications 23.2.0 exposes `usesChronometer`, `chronometerCountDown`,
`when` and Darwin `interruptionLevel` (read in its source, `notification_details.dart`).

### 8.4 Platform-specific code

None in the app. `serenity.yaml` (derived permissions not repeated, PLATFORM ARC-12):
```yaml
id: org.serenityapps.focustimer
capabilities: [notify, permissions, audio, db, time, text]
android: {foreground_services: [], exact_alarm: use}   # sync derives USE_EXACT_ALARM + SCHEDULE_EXACT_ALARM maxSdk 32
ios: {time_sensitive: true}                            # entitlement once the Apple account exists
haptics: true
permissions: {android: [], ios: []}                    # POST_NOTIFICATIONS and VIBRATE derived from `notify` (ARC-12)
size_budget_kb: {apk_arm64: 11000}
```

### 8.5 Data model and migrations

```sql
CREATE TABLE labels (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, swatch INTEGER NOT NULL,
  sort_index INTEGER NOT NULL, created_at INTEGER NOT NULL);
CREATE TABLE sessions (
  id TEXT PRIMARY KEY,                       -- deterministic, see 8.1
  label_id TEXT REFERENCES labels(id) ON DELETE SET NULL,
  started_at INTEGER NOT NULL,               -- UTC ms
  ended_at INTEGER NOT NULL,
  day TEXT NOT NULL,                         -- DayKey.toIso() of the local date at start (same rule as habits/steps/water)
  planned_sec INTEGER NOT NULL, focused_sec INTEGER NOT NULL,
  completed INTEGER NOT NULL CHECK (completed IN (0,1)));
CREATE INDEX sessions_day ON sessions(day);
```
Schema v1 fixture for `MigrationHarness` committed at 1.0. Preferences are `PrefKey<T>`s (`<app>.v1.<name>`,
DECISIONS-round1 #12): `focustimer.v1.config`, `focustimer.v1.ui` (backed up) and `focustimer.v1.snapshot`
(`PrefStore.deviceLocal`: `{"v":1,"clock":<ClockSnapshot v-tagged JSON>,"timelineId":…,"cycleIndex":…,"labelId":…}`,
v1 fixture kept forever, DECISIONS-round1 #13). Not the 1-hour `session` store: the snapshot also drives exactly-once
logging of blocks that finished while the app was dead, which can be many hours later (F10); not backed up, because a
running cycle means nothing on another phone (SEC-12). Only focus blocks are stored; breaks are not history.

**Value ranges** (form, settings and import `EnvelopeMigrator`, checked before the preview; SEC-07): durations 1–120
min; long break after 1–12; labels ≤100, name ≤40 chars; per session `planned_sec` 60–43 200, `focused_sec` 0…
`planned_sec`, `ended_at` ≥ `started_at`, `day` a valid ISO date within ±100 years; ≤200 000 sessions per file.
Outside → the import is refused whole.

## 9. Risks and unknowns

| # | Risk | Mitigation |
| --- | --- | --- |
| R1 | Play rejects the `USE_EXACT_ALARM` declaration | Fallback in §7 row 2; decision is PLATFORM Q5 |
| R2 | PLATFORM's `NotifyContent` doesn't list Android chronometer / `when` / `timeoutAfter` / visibility / public version, or iOS interruption level | Add those optional fields to `NotifyContent` in PLT-35 (chronometer, visibility and level accepted in PLATFORM round 2; `timeoutAfter` requested in round 1, SE-59) |
| R3 | iOS kills or suspends the app: no lock-screen countdown without a Live Activity | Accept for 1.0; end alerts still exact; Live Activity in "later" |
| R4 | OEM battery savers delaying alarms (exact alarms are usually honoured) | emulator test with the app killed and `dumpsys deviceidle force-idle` (10 boundaries, delay logged); a real phone is protocol row FOC-P1 |
| R5 | Double logging or missed logging across kills | Deterministic ids + reconcile tests (F10) |
| R6 | iOS 64-pending limit with other notifications | ≤16 boundaries per timeline, far below 64 |

## 10. Plan items

Prerequisites: PLT-32 (SegmentClock + W5 incl. `TimerReadout`, `SwatchPicker`, `ReorderList`), PLT-33 (db), PLT-35 (notify + `BarChart`,
with R2 fields), **PLT-42a (`DayKey`, `DailySeries`, `SeriesStats`, `PeriodWindow`) before FOC-2** (ARC-16), PLT-21
(permissions), PLT-30/PLT-31 (audio engine, `SerenitySounds`), PLT-29 (CsvWriter), `PrefKey` (PLT-9) and
`serenity_test` `relaunch()` before FOC-3.

Every item adds its strings in en, pt (Brazilian) and es (Latin American) in the same PR and writes the integration
tests for its own ACs (DECISIONS-round1 #6); FOC-12 only reviews wording and takes screenshots.

| Id | Item | Done when |
| --- | --- | --- |
| FOC-1 | Repo from template; `serenity.yaml`; size budget measured | CI green; test-build APK |
| FOC-2 | Domain: `CycleConfig`, `CyclePlanner`, `FocusStats` mapping onto `serenity_time` days (week start per region) | 100% domain coverage incl. DST/tz fixtures and the six week-start locales of F11 |
| FOC-3 | `FocusRun` use case on fakes: SegmentClock, alert scheduling, UUID timeline ids, idempotent logging, restore (F2–F4, F9, F10) | Use-case tests incl. `relaunch()` across 2 boundaries and log-at-boundary-then-restore = one row |
| FOC-4 | Timer screen (F1, F2 incl. tap-readout picker, F6, F17) + first-Start notification permission flow | Goldens (incl. 2× text pt for the phase control fallback); a11y; integration test cold start → Start in 1 tap |
| FOC-5 | Notifications: 4+1 channels, exact boundary alerts, Android chronometer with `timeoutAfter`, iOS levels (F4, F5, F15) | Integration test on `FakeNotifier`; emulator killed-app test (no stale chronometer after `timeoutAfter`); real phone: protocol row FOC-P1 |
| FOC-6 | Labels: picker sheet + create (F8 MVP); DB schema v1 + harness fixture | Restart persistence test |
| FOC-7 | Stats: Today + Week (F11) | Fixture-based widget + golden tests |
| — | **MVP done**: test build to maintainer | |
| FOC-8 | +1 min, skips (F7); keep screen on (F16) | Tests move scheduled alerts correctly |
| FOC-9 | Labels management with `ReorderList` / `SwatchPicker` (F8 1.0) | Delete-with-Undo test |
| FOC-10 | Stats by label (F12) + History (F13) | Fixture tests; Undo test |
| FOC-11 | Export/import JSON + CSV (F14); time-change tests (F18) | Round-trip test; CSV header test |
| FOC-12 | Store listing (titles above; "pomodoro" at most once in the description), screenshots, `store-answers.md` (incl. exact-alarm declaration text), `docs/device-protocol.md`, icon, DELIGHT pass, 1.0.0 RC | `test-build` at 1.0.0 |

### Maintainer protocol (critic CR-02: not done-whens; on the test build whenever you choose)

| Row | What | How | Minutes |
| --- | --- | --- | --- |
| FOC-P1 | Alerts with the app closed (F4, F5) | Start a 5-min focus, swipe the app away, lock the phone: the boundary alert rings on time (note the delay); the lock-screen countdown disappears at the end | 10 (passive) |
| FOC-P2 | Notification taps | Tap each alert from the shade: opens the right screen | 3 |
| FOC-P3 | Cold start and "Don't keep activities" (D06, D22) | As in units' protocol | 5 |

## 11. Questions for the maintainer

1. **Blocks stopped early (≥1 minute) count in stats as partial time, marked "Stopped early"?** Recommended: yes.
   It's honest about time actually spent; dropping them would under-report, and the neutral tag avoids guilt.
2. **Defaults: breaks start by themselves, the next focus block waits for your tap?** Recommended: yes. A break
   starting itself costs nothing; a focus block starting while you're away silently logs time you didn't focus.
3. **No Do Not Disturb or app blocking, now or later?** Recommended: yes. Both change device settings or need
   special access, and Focus modes already do it well; we point to them in Help.
