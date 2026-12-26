# steps: spec v2 (round-1 findings resolved, 2026-12-25)

Round-1 resolutions: `reviews/round1/resolution-data.md`. Cross-app decisions applied: `reviews/round1/DECISIONS-round1.md`.

## 1. Summary
A private step counter: today's steps against your own goal, an hourly chart, history, a home-screen widget and CSV
export, counted by the phone's own step sensor with no account and no cloud. Android counts all day with a
foreground service (the only reliable way, see §9); iOS reads the system's CoreMotion pedometer, which keeps the
last 7 days. Repo `steps`, app id `org.serenityapps.steps`.
Store names: en **Steps: Pedometer** · pt **Passos: Pedômetro** · es **Pasos: Podómetro**.
**1.0 is Android only (critic CR-14, Q2; PLATFORM §7.12):** F6 and F15 and their items STP-6/STP-14 move to "later"; the
iOS build compiles with an `UnsupportedStepSource` (the "no sensor" state) and is never submitted.

## 2. Who it's for and the job
People who want to know how much they walk today and over weeks, without a fitness platform, a Google/Samsung
account, ads or a weight-loss coach.
**Job:** "See today's steps against my goal at a glance, and how this week compares."
**Path from launch:** 0 taps (Today shows the count). First launch on Android: **1 tap** "Start counting" →
system permission dialog → counting. On iOS: 1 tap "Show my steps" → Motion & Fitness dialog → the last 7 days fill in.

## 3. Why ours beats the built-in app, and incumbents
| Built-in | What it does | Why ours is better (honestly) |
| --- | --- | --- |
| **iOS Health app** | Counts steps from the iPhone's motion coprocessor; full history; free, no ads | Weakest case of the five apps. Ours adds: a one-screen goal view with an hourly chart, a plain CSV of just your steps (Health's export is one archive of all health data), and the same app and export format on Android. If you're happy with Health, you don't need us; the listing says that tone, not "better than Apple". |
| **Google Fit** | Steps via Play services, needs a Google account, syncs to Google's cloud. Android's own docs say the Google Fit APIs will be deprecated during 2027 ([Android docs banner](https://developer.android.com/health-and-fitness/fitness/basic-app/read-step-count-data)) | No account, nothing leaves the phone, no Play services (works on de-Googled phones), not tied to a service that's being wound down |
| **Samsung Health** | Steps with a Samsung account, broad health platform | Single purpose, no account, works on any Android phone with a step sensor |
Incumbents (R#29): Leap Step Counter 100M+, StepsApp 10M+; complaint in the research: fake "virus" ads. Ours: no ads.

## 4. Feature list v1.0
| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | Today: big step count, goal progress (`ProgressBarGoal`), estimated distance, hourly bar chart | With fake source data of 4,213 steps, Today shows "4,213" (locale format), "53% of 8,000", hourly bars sum to 4,213 | MVP |
| F2 | Android: "Start counting" starts the counting service in one tap (after permission) | Integration test with the `StepSource` channel fake: tap → `ACTIVITY_RECOGNITION` request (permission fake granted) → notifications request → `start()` called and `isRunning` true. The real notification is checked in the device protocol | MVP |
| F3 | Live count while the app is open | Fake source emits +10 → Today updates within 1 s (FakeClock); the count is one `BigReadout` node read with its unit on focus, an "Announce" button appears only while a screen reader is on, and no live announcements are made (PLATFORM `BigReadout` rule; steps defines no "announce changes" band) | MVP |
| F4 | Counting notification (Android, required by the foreground service) shows today's steps, with a "Stop counting" action | Dart side (channel fake): a "stopped by notification" event → `isRunning` false and Today shows "Not counting". Native side: JVM unit test of `NotificationThrottle` (≤ 1 update per minute). The real notification is a device-protocol row | MVP |
| F5 | Survives reboot (Android): service restarts after boot if it was on | `StepBootReceiver` logic (`shouldRestart(countingOn)`) has a JVM unit test; the `system-events` host phase of `integration-test.yml` sends `BOOT_COMPLETED` to the app with counting on and phase 2 asserts `isRunning`; real reboot keeps pre-reboot steps (manual release protocol) | MVP |
| F6 | iOS: backfill the last 7 days hour by hour from CoreMotion on launch and resume | Fake pedometer with 7 days of hours → DB has 168 hour rows; re-running doesn't duplicate | later (CR-14: 1.0 is Android only) |
| F7 | Own goal (default 8,000, any value 100–100,000) | Change goal → progress and history goal line update; past days keep the goal they had | MVP |
| F8 | History: `HistoryView` (week/month/year bars, goal line, days-at-goal count, average) | Fixture 30 days → month view average equals fixture mean; "12 days at goal" | MVP |
| F9 | Honest gaps: hours/days with no data show "Not recorded", never zero | A day with no rows renders hatched with "Not recorded" label, excluded from averages | MVP |
| F10 | Distance estimate: steps × step length; km or mi from kit `RegionDefaults.distance` (the same table units and water use) unless set; step length editable (default 0.70 m / 2.3 ft) | 10,000 steps × 0.70 → "7.0 km" or "4.3 mi" as `RegionDefaults` gives for en-GB and en-US (table-driven test reads the expected unit from `RegionDefaults`, so the two apps can't disagree) | MVP |
| F11 | Export CSV (daily and hourly) and JSON backup; import JSON (replace) with value limits | Round trip restores rows; CSV escaped via `serenity_text` `CsvWriter`; a backup with an hour of 60,000 steps, a goal of 0 or a bad hour key is refused with nothing written | MVP |
| F12 | No-sensor and denied states | Device without step sensor → "This phone has no step sensor" state, no crash; denied → `PermissionCard` | MVP |
| F13 | Android widget: today's steps + goal bar, tap opens Today | Widget shows the same number as the notification within 1 min | 1.0 |
| F14 | Pause counting from the app (Settings → "Count steps in the background" switch) | Off → service stops, Today shows "Not counting" with "Start counting" | MVP |
| F15 | iOS widget (WidgetKit) | Shows last published count; after the Apple account (PLATFORM Q4) | later (CR-14: 1.0 is Android only) |

## 5. Out of scope / later, and anti-features
**Later:** Health Connect / Apple Health write or read (needs Play health-permission declarations and HealthKit
entitlement; would give watch steps and older iOS history); manual "add steps"; Wear OS/watchOS; accelerometer-based
counting on phones without a step sensor (battery cost); floors/cadence.
**Anti-features specific to steps:**
- **No calories**, weight, BMI or "fat burned" (needs body data and drifts into diet advice; research flags wellbeing risk).
- No streaks, badges, leaderboards or "you're behind today" notifications (ANTI-FEATURES 24–25). No goal-reached
  notification in v1 (could be a user-enabled option later; never on by default).
- No health claims ("10,000 steps for health"): the goal is the user's number.
- No Google Play services Recording API (Android's docs recommend it, but it's GMS; ENGINEERING §0/§13.1).
- No background location, GPS routes or maps.

## 6. Screens
1. **Today (home).** `BigReadout` step count, `ProgressBarGoal` with "x% of goal", distance, hourly `BarChart`
   (00–23, current hour highlighted, text alternative), status line ("Counting" / "Not counting — Start counting" on
   Android; "Updated 14:05" on iOS). States: **first run** (Android: "Android will ask to count your steps and to
   show a small counting notification." + "Start counting" — one tap leads to both system dialogs back to back,
   and the line names both up front; iOS: "Show my steps"), **no sensor**, **permission denied** (`PermissionCard`;
   "Open settings" only on the next tap), **not counting** (Android), **error** (sensor/DB error with cause + "Try
   again"). Settings is the labelled gear at the trailing end of the app bar (PLATFORM §5); Today and History are
   the two `SerenityNavigationBar` destinations.
   **Supporter card** (decision 3): `isIdle` true only when Today is visible, no sheet is open, and ≥ 2 s have passed
   on the injected `Clock` since the last screen change; slot below the hourly chart.
2. **History.** `HistoryView` with goal line; tap a day → day sheet with that day's hourly chart and total.
   Empty: "Your history starts today."
3. **Goal sheet.** `NumberField` + `Stepper` (±500), Save.
4. **Settings** (core adds Appearance, Support and rate, Help and about; no Haptics row because steps fires no
   haptics, `haptics: false`). App rows (5): **Count steps in the background** (Android only), **Goal**, **Step
   length** (`NumberField` with unit), **Units** (Automatic / km / mi, radio list), **Back up** (sheet: Export CSV,
   Export JSON, Import). Help tips (in core's Help and about) explain the notification, the iOS 7-day window, and why
   some days show "Not recorded".
5. **Notification (Android).** Low-importance, silent channel "Step counting": "4,213 steps today", action "Stop counting".
6. **Widget (Android).** Count, mini goal bar, "Not counting" state.

## 7. Permissions and privacy
| Permission | Platform | When asked | Denied → |
| --- | --- | --- | --- |
| `ACTIVITY_RECOGNITION` (runtime, Android 10+) | Android | Tap "Start counting" | No counting; `PermissionCard`; history and export still work |
| `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_HEALTH` (install-time, derived from `android.foreground_services: [health]`, not declared) | Android | — | n/a; the `health` type requires `ACTIVITY_RECOGNITION` granted ([FGS types](https://developer.android.com/develop/background-work/services/fgs/service-types)) |
| `POST_NOTIFICATIONS` (Android 13+) | Android | Same tap, after activity recognition | Service still runs; its notification is hidden from the shade (system behaviour); Today says "Counting (notification hidden)" |
| `RECEIVE_BOOT_COMPLETED` (derived from the `BOOT_COMPLETED` receiver in `android.components`, not declared) | Android | — | n/a; restart after reboot (the `health` type is not in Android 15's boot-start restriction list) |
| Motion & Fitness (`NSMotionUsageDescription`) | iOS | Tap "Show my steps" | No data; card explains Settings → Privacy → Motion & Fitness |
`network: false`. **Store answers:** Play Data safety: no data collected (processed on device only, not transmitted).
Play **Health apps declaration** (required for every app, [Play Help](https://support.google.com/googleplay/android-developer/answer/14738291)):
category **Activity and Fitness**. Play **foreground service declaration** for type `health` (describe "counts
steps with the step sensor while the user has counting on"; Play may ask for a video) — maintainer at store setup.
App Store: Data Not Collected; no HealthKit. `PrivacyInfo.xcprivacy`: no tracking.

## 8. Implementation plan
### 8.1 Architecture
```
domain/models/     HourBucket(hourStart: local DateTime + DayKey, steps, source), StepDay, Goal(effectiveFrom, value)
domain/steps/      DayAggregator (hours → DailySeries, gap detection), DistanceEstimator, CounterFolder
                   (Android raw samples → hour buckets; handles reboot resets and hour splits)
data/services/     StepSource (interface) → AndroidStepCounterService | IosPedometerService (method/event channels)
                   StepsDatabase (serenity_db)
data/repositories/ StepRepository (sync from source, query series), GoalRepository, SettingsRepository
ui/today/ ui/history/ ui/settings/
```
VMs and `StepRepository` take the `serenity_time` `Clock` (the 60 s sync, the 15-minute heartbeat check, the 2 s
idle rule); no `Timer`/`DateTime.now()` outside `SystemClock`.
Preferences are core `PrefKey`s.
`StepSource` interface: `availability()`, `start()`/`stop()`/`isRunning` (Android; iOS no-ops), `live` stream
(today's total), `sync(since)` → `List<HourBucket>` (Android: drain raw samples, fold them with `CounterFolder`,
upsert, then ack the journal offset; iOS: query CoreMotion hours).
`StepRepository.sync()` runs on launch, resume and every 60 s while visible, upserting hours (idempotent by hour key).

### 8.2 Native code (app-only; PLATFORM §2.2 already rejected `pedometer` in favour of ~100 lines here; realistic size ~300 lines Kotlin + ~120 Swift)
**Android** (`android/app/src/main/kotlin/org/serenityapps/steps/`):
- `StepCounterService` (foreground service, `foregroundServiceType="health"`, `android:exported="false"`): registers
  `Sensor.TYPE_STEP_COUNTER` through a small `StepSensorSource` seam (production: `SensorManager`; tests: a fake that
  emits `TYPE_STEP_COUNTER` values, because the emulator may have no step counter, SE-C1) with batching (`maxReportLatencyUs` 5 min) so the CPU sleeps. **Kotlin records raw
  samples only:** each event appends one line `{"v":1,"elapsedNs":…,"wallMs":…,"counter":…,"bootCount":…}` to the
  journal `files/step_samples.jsonl` (append + fsync; a torn last line is skipped by the reader), and keeps one
  trivial running number for the notification (today's sum since the service's first sample of the local day,
  reset when the local date changes). All folding (deltas, reboot resets via counter drop or a new
  `Settings.Global.BOOT_COUNT`, hour attribution, hour splits, midnight) happens once, in Dart `CounterFolder`,
  100% tested with recorded sample sequences. Updates the notification at most once a minute (`NotificationThrottle`,
  a pure Kotlin class with a JVM unit test).
- `StepBootReceiver` (`BOOT_COMPLETED`, `android:exported="false"`; the system broadcast is still delivered)
  restarts the service if the user left counting on (`shouldRestart` pure function, JVM unit test).
- `StepChannel`: `MethodChannel` (`availability`, `start`, `stop`, `isRunning`, `drainSamples(afterOffset)` → raw
  sample lines + new offset; Dart folds them and truncates the journal through `ackSamples(offset)` once the DB
  transaction commits) and `EventChannel` (live raw samples while the activity is visible).
- Kotlin pure logic (`SampleJournal` encode/append, `NotificationThrottle`, `shouldRestart`) gets JVM unit tests run
  by `./gradlew :app:testDebugUnitTest` in CI (requested from PLATFORM, see the resolution log); the service and
  receiver themselves are thin and checked in the device protocol (and with `adb emu sensor` in the emulator job if
  the emulator exposes a step counter **(verify in STP-0)**).
- Only events received while the service runs are counted (Android 9+ delivers no sensor events to background apps
  without a foreground service, [Android 9 changes](https://developer.android.com/about/versions/pie/android-9.0-changes-all)).
**iOS** (`ios/Runner/Pedometer.swift`): `CMPedometer.isStepCountingAvailable`, `authorizationStatus`,
`queryPedometerData(from:to:)` per hour for missing hours in the last 7 days (≤168 calls, batched off the main
thread), `startUpdates(from: startOfDay)` while visible. `NSMotionUsageDescription` set via `serenity.yaml`.

### 8.3 Shared packages and new shared pieces
Uses `serenity_core`, `serenity_time` (**DayKey/DailySeries/SeriesStats**, PLT-42), `serenity_text` (**CsvWriter**, PLT-29), `serenity_ui`
(W1 `BigReadout`, W5 `BarChart`, W9 `ProgressBarGoal`, `CalendarHeatmap`, **`HistoryView`** PLT-46),
`serenity_db`, `serenity_permissions` (`activityRecognition`, `notifications`), `serenity_homewidget`.
Not `serenity_notify`: the service's notification is native (it must exist before Dart runs after boot).
**PLATFORM changes needed** (all accepted in PLATFORM round 2: §7.2 exception, §2.1 note, `android.components` in PLT-47): §7.2 row for steps becomes "Android `health` FGS + own boot receiver, only while the
user has counting on"; §7.2's "no boot receivers except notify's" gets the steps exception; §2.2's "~100 lines"
note becomes ~300; `serenity.yaml` needs `android.foreground_services: [health]` and `android.components` to generate
the managed manifest block for an app-owned service/receiver (`serenity_tool sync` template for an app-declared
service class).

### 8.4 Data model (serenity_db v1)
```sql
CREATE TABLE step_hours (hour_key TEXT PRIMARY KEY,   -- local 'YYYY-MM-DDTHH' when counted
  day TEXT NOT NULL, utc_start INTEGER NOT NULL, steps INTEGER NOT NULL CHECK(steps >= 0),
  source TEXT NOT NULL CHECK(source IN('android_counter','ios_pedometer','import')), updated_at INTEGER NOT NULL);
CREATE INDEX step_hours_day ON step_hours(day);
CREATE TABLE goals (effective_day TEXT PRIMARY KEY, steps INTEGER NOT NULL);
```
Daily totals are computed (`SELECT day, SUM(steps)`), not stored. Hours are keyed by local time when counted, so a
timezone change doesn't move past hours (a 25-hour DST day just has two "01" hours merged — documented). Settings as
core `PrefKey`s (`steps.v1.counting`, `steps.v1.strideM`, `steps.v1.units`). The native journal is a versioned cache
(`"v"` on every line; Dart has a fixture test per version, D23) drained into the DB; the DB is the source of truth
for history. Export: hours + goals; CSV daily (`date,steps,goal,distance`) and hourly.
**Value limits** (repositories and `EnvelopeMigrator` before the import preview; SEC-07): steps per hour 0–50,000,
hour keys valid local `YYYY-MM-DDTHH` within ±100 years, goal 100–100,000, stride 0.30–1.50 m, ≤ 100,000 hour rows,
`source` from the enum; fuzz tests add semantic mutations.

### 8.5 Third-party packages
None app-direct. Kit plugins only (`sqflite`, `permission_handler`, `home_widget`). Android uses only framework
`SensorManager` and `androidx.core` (already in the Flutter embedding); iOS only CoreMotion. No GMS, no network.

### 8.6 serenity.yaml
`capabilities: [db, permissions, homewidget, time, text]`, `haptics: false`, `permissions: {android: [ACTIVITY_RECOGNITION,
POST_NOTIFICATIONS], ios: [NSMotionUsageDescription]}` (FGS, FGS_HEALTH and RECEIVE_BOOT_COMPLETED are derived),
`android: {foreground_services: [health], components: [{kind: service, class: .StepCounterService, fgs_type: health, exported: false},
{kind: receiver, class: .StepBootReceiver, actions: [BOOT_COMPLETED], exported: false}]}`, `homewidget: {android: [today_steps]}`, `tests: {android_unit: true}` (Gradle JVM tests of the step-counter Kotlin), size budget first
measure + 10% (expected ~10 MB). The release APK's exported components are checked against this list (PLATFORM SEC-08).

## 9. Risks and unknowns
1. **Background counting needs a foreground service on Android.** Android 9+ gives background apps no step-counter
   events; Android's own guide ties step-sensor registration to a foreground service ([Android guide](https://developer.android.com/health-and-fitness/fitness/basic-app/read-step-count-data)).
   That means a permanent (silent, low-importance) notification and a Play FGS declaration. Without it the app would
   only count while open, which is useless for a pedometer. → maintainer question 1.
2. **Battery.** Step counter + batching should be cheap, but it's unmeasured. **Spike STP-0a** (agent, emulator) sets
   conservative defaults (batching on, notification throttle) in an ADR; **protocol row STP-P1** (maintainer's phone,
   24 h with counting on; target ≤2% battery/day *(proposed)*; log in `docs/perf.md`) confirms them, and if worse the
   agent raises batching latency (critic CR-14).
3. **OEM task killers** (Xiaomi, Huawei, some Samsung) may kill the FGS. Help explains the system battery page; we
   don't request battery-optimisation exemption (PLATFORM §7.2). The status line shows "Not counting since 10:42"
   when the service died (last heartbeat older than 15 min) so data gaps are visible.
4. **Reboot losses:** steps between the last batch delivery and shutdown are lost (≤5 min of walking). Documented.
5. **iOS 7-day window:** Apple's pedometer docs, as quoted in Expo's `Pedometer` API, say "Only the past seven days
   worth of data is stored and available for you to retrieve" ([expo-sensors Pedometer.d.ts](https://app.unpkg.com/expo-sensors@15.0.7/files/build/Pedometer.d.ts));
   Apple's current class page doesn't repeat the number, so STP-6 confirms it on a device. If the user doesn't open the
   app for over a week, older days show "Not recorded". A widget refresh could extend this if WidgetKit
   extensions can query CMPedometer **(verify)**.
6. **Sensor accuracy differs by phone**; we show the sensor's count without "correction". Distance is labelled "estimated".
7. **Store review:** Play may reject the `health` FGS if the declaration is weak; keep the service strictly tied to the
   visible switch and the notification. Health apps declaration must say Activity and Fitness.

## 10. Plan items
Kit prerequisites (PLATFORM round 2 ids): PLT-33 (db), PLT-21 (permissions, + `activityRecognition`), PLT-43 (homewidget, W9), PLT-42 (days),
PLT-29 (CsvWriter), PLT-46 (`HistoryView`), the `serenity_tool sync` support for app-owned services/receivers (PLT-47),
`RegionDefaults` (PLT-10, incl. `distance`), and Gradle JVM unit tests for app Kotlin in CI (`serenity.yaml tests.android_unit: true`, PLT-14d; both accepted in PLATFORM round 3b).
**Every item adds its strings in en, pt (Brazilian) and es (neutral Latin American) in the same PR and writes the
integration test for its own ACs; STP-11 only reviews wording.**
| Id | Item | Done when |
| --- | --- | --- |
| STP-0 | Split in the critic round (CR-14). **STP-0a** (agent): Kotlin FGS + step counter on the emulator, whether `adb emu sensor` exposes a step counter (`sensor set step-counter`), CoreMotion API notes for later; ADR with conservative defaults (batching on, notification throttle). **STP-0b** (maintainer): protocol rows STP-P1/P2 on the test APK when he chooses | STP-0a: `docs/decisions/0002-counting.md` with emulator numbers and the defaults |
| STP-1 | Repo from template, serenity.yaml, PRODUCT.md (F1–F15) | CI green; Today renders with a fake source |
| STP-2 | Domain: CounterFolder (raw samples → hours: deltas, reboot by counter drop or boot count, hour split, midnight, torn lines), DayAggregator (gaps), DistanceEstimator | 100% coverage with recorded fixture sequences |
| STP-3 | DB v1 + StepRepository/GoalRepository + fakes; migration fixtures; value limits | Repo tests: idempotent upsert, corrupt journal line skipped and logged, out-of-range values refused |
| STP-4a | Android native: StepCounterService behind a `StepSensorSource` seam (raw-sample journal, notification running sum + throttle) | JVM unit tests for `SampleJournal`, `NotificationThrottle`; an instrumented or JVM test feeds fake `TYPE_STEP_COUNTER` events through `StepSensorSource` into the service and they reach the journal; if STP-0a found an emulator step counter, an `adb emu sensor` run is added too (real counts: protocol row STP-P2) |
| STP-4b | Android native: StepChannel (drain/ack, live samples) + StepBootReceiver | JVM unit test for `shouldRestart`; `system-events` phase: BOOT_COMPLETED with counting on → `isRunning`; Dart integration test drains a fixture journal through the channel |
| STP-5 | Today screen + VM (states: first run naming both dialogs, counting, not counting, denied, no sensor; supporter slot) | Goldens ×4 + a11y; F1, F2, F3, F4 (Dart side), F12, F14 ACs |
| STP-6 | **Later (critic CR-14):** iOS native Pedometer + backfill, only if the maintainer asks for iOS | — |
| STP-7 | Goal sheet + goal history | F7 AC |
| STP-8 | History screen with `HistoryView`, day sheet, gaps | F8, F9 ACs |
| STP-9 | Settings (5 app rows, no Haptics row), Help tips | F10, F14 ACs |
| STP-10 | Export CSV/JSON, import JSON with value limits | F11 AC |
| STP-11 | Wording check en/pt/es (es machine-checked; pt review is protocol row STP-P3), listing (no health claims), store answers incl. FGS + Health declarations text, icon | **MVP done** |
| STP-12 | Android widget | F13 AC |
| STP-13 | 1.0 RC: DELIGHT pass, emulator numbers, restore test, `docs/device-protocol.md` | Release PR ✅ (battery is protocol row STP-P1) |
| STP-14 | **Later (critic CR-14):** iOS widget, only if the maintainer asks for iOS | — |

### Maintainer protocol (critic CR-02/CR-14: not done-whens; on the test APK whenever you choose)

| Row | What | How | Minutes |
| --- | --- | --- | --- |
| STP-P1 | Battery | Turn counting on, live a normal day; Settings → Battery shows Steps under ~2% for 24 h; note it in an issue | 2 (+ a day) |
| STP-P2 | Accuracy | Walk 500 steps counting them yourself; the app is within ±5% | 10 |
| STP-P3 | pt wording (optional) | Read the pt screens and store text | 10 |
| STP-P4 | Reboot and widget | Reboot with counting on: it resumes and the widget updates | 5 |
| STP-P5 | Cold start and "Don't keep activities" (D06, D22) | As in units' protocol | 5 |

## 11. Questions for the maintainer
1. **On Android, count in the background with a foreground service and a permanent silent notification
   ("4,213 steps today")?** Recommended: **yes**. It's the only way Android delivers step-sensor events to an app
   that isn't on screen; the notification doubles as a glanceable count; one switch turns it off.
2. **(Sharpened in the critic round, CR-14) Ship steps on Android only for 1.0 (no iOS build in the App Store)?**
   Recommended: **yes**. Apple Health already counts steps on every iPhone and this spec calls iOS its weakest case;
   leaving it out lowers the 4.3 risk for the other apps (PLATFORM §7.12, Q21). If you want iOS later, STP-6 and
   STP-14 (~2 nights, CoreMotion) bring it back.
3. **Default goal 8,000 steps?** Recommended: **yes**, editable in one tap and never presented as health advice.
   (Any round number works; 10,000 invites "is that healthy?" debates.)
