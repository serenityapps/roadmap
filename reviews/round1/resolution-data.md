# Round 1 resolution log: habits, steps, water, bill-split, meds

Author's resolution of every round-1 finding on `specs/habits.md`, `specs/steps.md`, `specs/water.md`,
`specs/bill-split.md` and `specs/meds.md` (now spec v2), following `agents/README.md` and the lead's
`DECISIONS-round1.md`. Sections in "what changed" are the v2 spec sections. Nothing was disputed without a reason;
two findings became maintainer questions.

## App-specific findings

| finding id | spec | decision | what changed or why |
| --- | --- | --- | --- |
| UX-47 (major) | habits | fixed | §6.1 row layout: one line at ≥ 400 dp and ≤ 1.3× text, otherwise two lines with 7 cells ≥ 48 dp; below 7 × 56 dp, today + 2 previous days + "Week" button. F4 AC and HAB-4 add goldens at 320 dp × 2.0 and pseudo-locale. |
| UX-48 | habits | fixed | F4: every day cell has custom actions "Mark as rest day" and "Add note"; Help tip names the tap path (HAB-12). |
| UX-49 | habits | fixed | §7: names hidden on the lock screen by default (public version "Habit reminder"); the setting is now "Show habit names on the lock screen" (off). |
| SE-85 (major) | habits | fixed | F9, F13 ACs use `BackgroundHarness.fireNotificationAction` / `fireWidgetAction`, then resume and assert; shade and widget taps moved to the manual release protocol (HAB-0, HAB-9, HAB-14). |
| SE-86 (major) | habits | fixed | §10 header: every item ships en/pt/es; HAB-13 is wording review + listing only. |
| SE-87 | habits | fixed | §8.4: one domain model `HabitSchedule` (daily, weekdays, perWeek, everyN) with `toRecurrence(times)` and `isDue`; stored JSON is `HabitSchedule` v1 (§8.5); round-trip and mapping tests in HAB-3. |
| SEC-23 | habits | fixed | §7, §8.6, F13, F16: `HomeWidgetBackgroundReceiver` `exported="false"`; widget/notification handlers check the habit exists and isn't archived or deleted before `ToggleToday`; with names hidden, lock-screen-capable widgets publish generic labels and the "Done" action requires authentication (iOS and Android 12+). |
| ARC-57 (major) | habits | fixed | §8.1, §8.3 item 4, HAB-0: kit `BackgroundTask.run` + sync-generated entrypoints; habits supplies only `buildDeps` and the use case. |
| ARC-58 | habits | fixed (reviewer's alternative) | Kept app-owned schedule JSON, now with `"v":1`, because `PerWeek` has a habit-specific due rule (due daily until n done) that isn't a `Recurrence` concept. The three fixed shapes delegate to `Recurrence.isDue` (requested below). |
| ARC-59 | habits | fixed | §8.8: `RECEIVE_BOOT_COMPLETED` no longer declared (derived from `notify.system_changes`). |
| UX-50 | steps | fixed | §6.1 first run: "Android will ask to count your steps and to show a small counting notification." |
| SE-89 (major) | steps | fixed | §8.2: Kotlin appends raw samples only (`{"v":1, elapsedNs, wallMs, counter, bootCount}`) and keeps a trivial running sum for the notification; all folding (deltas, reboots, hours, midnight) is Dart `CounterFolder`. STP-4 split into 4a (service + journal) and 4b (channel + boot receiver). Pure Kotlin classes get JVM unit tests (needs a PLATFORM workflow input, below); the service itself is a device-protocol row. |
| SE-90 (major) | steps | fixed | §10 header: every item ships en/pt/es; STP-11 is wording review + listing. |
| SE-91 | steps | fixed (needs PLATFORM) | F10 reads km/mi from kit `RegionDefaults.distance`; the AC is table-driven from it so steps and units can't disagree. Table requested below. |
| SE-92 | steps | fixed | F2, F4 ACs assert through the `StepSource` channel fake and a JVM test of `NotificationThrottle`; the real notification is a device-protocol row. |
| SEC-28 | steps | fixed | §8.2, §8.6: `StepCounterService` and `StepBootReceiver` `android:exported="false"` in `android.components`; checked by SEC-08's APK comparison. |
| ARC-60 | steps | fixed | §7, §8.6: only `ACTIVITY_RECOGNITION`, `POST_NOTIFICATIONS`, `NSMotionUsageDescription` declared; FGS, FGS_HEALTH and RECEIVE_BOOT_COMPLETED derived. |
| ARC-61 | steps | fixed | §8.2, §8.4: every journal line carries `"v":1`; Dart fixture test per version. |
| UX-51 (major) | water | fixed | New F14 + §8.4: last kept reminder reads "Reminders pause after this one. Open Water or log a drink to keep them coming."; Reminders screen and status card show "Scheduled until …"; AC with budget 60 and 25/day. Same pattern applied to habits (F8) and meds (F18) as the cross-app iOS reminder window rule. |
| UX-52 | water | fixed | F2 + §6.1: "of 2,000 ml" is a labelled "Change goal" button opening the goal sheet. |
| SE-93 (major) | water | fixed | F8, F11 ACs use `BackgroundHarness`; shade/widget taps in the release protocol (WTR-7, WTR-11). |
| SE-94 (major) | water | fixed | §10 header: every item ships en/pt/es; WTR-10 is wording review + listing. |
| SE-95 | water | fixed | F6: after a drink, every interval from the last drink, clipped to the window; before the first drink, the grid from the window start; table cases (10:05 → 11:35, 13:05 … 20:35; 20:00 → none). |
| ARC-62 | water | fixed | §8.1: entrypoints via `BackgroundTask.run`. |
| ARC-63 | water | fixed | §7, §8.6: `RECEIVE_BOOT_COMPLETED` derived, not declared. |
| UX-53 (major) | bill-split | fixed | §6.8, F10, BSP-11: MVP "Replace my copy" names the loss ("2 local expenses will be lost") and is followed by a "Replaced Rio" toast with Undo restoring the snapshot. |
| UX-54 | bill-split | fixed | §6.2 per-locale tip defaults (en-US 15/18/20/25, default 18, tax shown; pt-BR 0/10/12/15, default 10, tax behind "Add tax"; es 0/5/10/15, default 10) + Help line; F1 AC tests each locale. |
| UX-55 | bill-split | fixed | F3 + §6.4: "Ana pays 1 cent more (rounding)" when a split leaves a remainder. |
| SE-96 (major) | bill-split | fixed | BSP-7 split into 7a (form, equal split, other currency, F3/F7) and 7b (exact/shares/percent editors, F4). |
| SE-97 (major) | bill-split | fixed | §10 header: every item ships en/pt/es; BSP-14 is wording review + listing. |
| SE-98 | bill-split | fixed | F5: "at most n−1 transfers (greedy; not the minimum)"; property test asserts the bound and zero balances. |
| SE-99 | bill-split | fixed | §8.4, BSP-4, BSP-9: `Random(seed)` per case, seeds 0…9,999, failures print the seed. |
| SE-100 | bill-split | fixed (needs PLATFORM) | §8.4: alphanumeric-mode assumption tested in PLT-27 (4,200-char base45 string at v40-L); mode hint in `BarcodeWriter.encode` if it fails. Requested below. |
| SEC-24 | bill-split | fixed | §8.4: `GroupValidator` strips Unicode bidi controls and C0/C1 controls from names and titles, on imports, backups and local input; fuzz fixtures include bidi names. |
| SEC-25 | bill-split | fixed | F7, F11, §8.4: imported `updated_at` clamped to now + 24 h and flagged in the preview; `rate_e6` 1…10^12; `Rate.apply` uses `BigInt` and the result must fit 1…10^13. |
| ARC-64 | bill-split | fixed (needs PLATFORM) | §8.2: `MoneyField` and `PersonChip` live in the app's `lib/ui/core/` on `NumberField`/`SerenityChip`; `QuickAddChips` stays in kit (water also uses it). PLT-48 change requested below. |
| ARC-65 | bill-split | disputed + question (Q4) | Live scanning is the main import moment (a friend shows the QR at the table); photo-only means photographing it with another app and picking it (two apps, 5+ taps). The camera is already asked only on "Scan QR" (decision 2) with photo/paste/file always available. Added a measured gate instead: BSP-1 measures the arm64 APK with and without `serenity_camera`; above 3 MB extra, live scan moves to 1.1 and Q4 returns with the number. |
| UX-57 (major) | meds | fixed | F7, §6.1, §6.10: all banners dismissible and shown once per state change; after dismissal the always-visible Next-reminder line carries the fact ("Reminders are off", "may be a few minutes late") and opens the health check. |
| UX-58 | meds | fixed | F5, §6.3: "Taken (2)" via ICU plural; slots with 2+ medicines add a foreground "Choose…" action opening the slot's dose sheet (behind the app lock). |
| UX-59 | meds | fixed | §7: exact-alarm "When asked" is the inline card after the first save that the user taps; never chained to the notification dialog. |
| SE-101 (major) | meds | fixed | MED-6 split into 6a (permission, channels, grouped notifications, public version; F5 foreground, F16), 6b (exact-alarm flow and late note; F7), 6c (follow-ups and reconcile triggers; F6). |
| SE-102 (major) | meds | fixed | F9 + §8.2 Tests: two-phase integration test with `system-events: true` (broadcasts and force-idle from the host); reboot, shade taps and the 7-day soak stay in `docs/reliability.md`. |
| SE-103 (major) | meds | fixed (needs PLATFORM) | F14, §8.5, MED-15: text oracle is `serenity_pdf/testing.dart` `PdfTextOracle`; test finds each row's date, time and status. Because decision 8 moves PDFium out of kit, the oracle needs a new backing (request below). |
| SE-104 (major) | meds | fixed | §10 header: every item ships en/pt/es; MED-13 keeps the native-speaker medical-wording review + listing. |
| SE-105 | meds | fixed | §8.2, MED-0: no meds-only Patrol ADR; meds follows the org-wide runner decision (ARC-04) and uses `runner: patrol` only if PLATFORM adopts it; otherwise `BackgroundHarness` + `system-events`. |
| SEC-18 (major) | meds | fixed | F15, §6.8, §8.1, §8.3 item 4, MED-16: core `AppLockGate` above the Navigator (decision 15); notification, catch-up, banner, deep-link and restore routes queue until unlock; Back leaves the app; monotonic timeout; ACs for cold/warm notification taps and a clock change. |
| SEC-19 | meds | fixed | F15: cancel, lockout, permanent lockout and errors keep it locked (device PIN allowed); only "no screen lock / not available" unlocks, turns App lock off and says why; unit test per outcome with a fake authenticator. |
| SEC-20 | meds | fixed | F16, §8.2 channels: Taken and Snooze require authentication on iOS and Android 12+ (`setAuthenticationRequired(true)`) when App lock is on or names are shown on the lock screen. |
| SEC-21 | meds | fixed | F14, §8.5: report files in `WorkDir.session()`, cleaned by `cleanAllOnLaunch`, not on sheet close. |
| SEC Q1 (meds) | meds | question (Q5) | Added to §11 with the reviewer's recommendation (keep in backups, one line in Help and Privacy); §7 states it. |
| ARC-67 | meds | fixed | §8.1, §8.5, §8.6: report via kit `serenity_pdf` `PdfReportBuilder` (decision 8); `pdf: [meds]` allowlist line removed. |
| ARC-68 | meds | fixed | Same change as SE-105. |
| ARC-69 | meds | fixed | §8.1: entrypoints via `BackgroundTask.run`. |

## Cross-app findings and decisions applied to these five specs

| finding / decision | specs | decision | what changed or why |
| --- | --- | --- | --- |
| UX-01 (major at app level) / decision 1 | all five | fixed | Settings lists only app rows (habits 3, steps 5, water 5, bill-split 3, meds 5) per the UX-01 table; Export/Import is one "Back up" row opening a sheet; core contributes Appearance, [Haptics], Support and rate, Help and about. |
| UX-02 / decision 3 | all five | fixed | Each spec states `isIdle` and the slot from the UX-02 table (habits: bottom of Today list; steps: below the hourly chart; water: below today's log; bill-split: below the groups list), measured on the injected `Clock`. Meds shows no unrequested card (§6.1) and asks it as Q6. |
| UX-03 | all five (habits and bill-split required) | fixed | Settings is the labelled gear at the trailing end of the app bar; habits and bill-split have no overflow menu (habits' Archived/Recently deleted are rows under the list; bill-split's Import is a button). steps, water, meds use `SerenityNavigationBar` for 2–3 content destinations only. |
| UX-05 | water, bill-split (+ habits) | fixed | Water cup chips wrap (F1 golden); bill-split tip chips and the 4-way split mode use `SerenityChip`s in a `Wrap`; habits' four schedule kinds are chips. Remaining `SegmentedControl`s have 2–3 options. |
| UX-06 / decision 4 | all five | fixed | Undo through core `SerenityToast` (platform accessibility timeout, stays while a screen reader is on). "Recently deleted" for 30 days added to habits (F17), meds (F17) and bill-split (F17; tombstones kept for merge). Water and steps entries keep toast Undo only (small, re-loggable data). |
| UX-07 | steps | fixed | F3: count is one `BigReadout` node read on focus, "Announce" button only with a screen reader, no live announcements; steps defines no "announce changes" band. |
| UX-10 | steps (+ others) | fixed | steps `haptics: false` and no Haptics row; habits, water, bill-split, meds declare `haptics: true` and name their haptic events. |
| SE X1 / decision 6 | all five | fixed | §10 header in each spec; pt = Brazilian, es = neutral Latin American. |
| SE X4 / SE-09 / decision 7 | habits, water, meds, steps | fixed | `BackgroundHarness` for notification actions and widget taps; `system-events` host phase for broadcasts and force-idle; reboot, shade and widget taps in the manual protocol. |
| SE-111 | habits, water, meds | fixed (path deferred to PLATFORM) | No hand-written `lib/background/` folder: entrypoints are generated by `serenity_tool sync` (ARC-09) and treated like `main.dart` by the layer policy. ARC-09 says `lib/background/entrypoints.dart`, SE-111 says `lib/background_entrypoints.dart`; the specs say "path per PLATFORM" (request below). |
| SE-112 | steps, water (+ habits, meds) | fixed | VMs and use cases with time behaviour take `Clock`; no `Timer`/`DateTime.now()` outside `SystemClock`. |
| SEC-07 | all five | fixed | Each spec's data-model section lists value limits enforced by repositories and by `EnvelopeMigrator` before the import preview, with semantic-mutation fuzz cases; habits and meds rely on `Recurrence.fromJson` limits too. |
| SEC-08 | habits, steps, water, meds | fixed | Generated services and receivers `exported="false"`; handlers look ids up before writing. |
| ARC-05 / decision 13 | habits, steps, water, meds | fixed | `"v"` on habits' schedule JSON, water's reminder plan, steps' journal lines; meds' stored `Recurrence` is kit-versioned. |
| ARC-06 / decision 12 | all five | fixed | Preferences as core `PrefKey`s (`<app>.v1.<name>`). |
| ARC-09 / decision 12 | habits, water, meds | fixed | `BackgroundTask.run` (see ARC-57/62/69). |
| ARC-12 | habits, steps, water, meds | fixed | Derived permissions removed from `permissions:` lists (see ARC-59/60/63; meds drops `SCHEDULE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED`, `USE_BIOMETRIC`). |
| Decision 2 | bill-split | already met | Camera asked only on "Scan QR"; photo, paste, file stay usable. |
| Decision 8 | meds | fixed | See ARC-67. |
| Decision 15 | meds | fixed | See SEC-18/19. |
| iOS reminder window (cross-app) | habits, water, meds | fixed | habits F8 and §6.7, water F14 and §8.4, meds F18: "Scheduled until" on the status card/health check and a note on the last kept reminder (meds keeps its separate safety-net notification as before). |

## Requests for PLATFORM

1. **`Recurrence` (PLT-42):** add `bool isDue(DayKey d)`; `fromJson` returns `Result` with the SEC-07 limits; JSON
   carries `"v"` with frozen fixtures; `occurrences()` hard cap per call. Users: habits (ARC-58), water, meds.
2. **iOS reminder window (PLT-35/45):** `RollingScheduler.reconcile` returns `ReconcileResult {kept, scheduledUntil,
   truncated}` and accepts an optional `lastKeptNote` (localized text appended to the body of the last kept
   occurrence when the budget truncated the window); `ReminderStatusCard` shows "Scheduled until <time>" on iOS.
   Users: habits, water, meds (meds also keeps its own safety-net slot).
3. **Background path (PLT-44):** `BackgroundTask.run` and sync-generated entrypoints; choose one path and record it
   (ARC-09 `lib/background/entrypoints.dart` vs SE-111 `lib/background_entrypoints.dart`; recommend the single file
   beside `main.dart`, generated, classified like `main.dart` by the layer policy). Ship `BackgroundHarness`
   (`fireNotificationAction`, `fireWidgetAction`) and the `integration-test.yml` input `system-events: true`
   (two-phase run; `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED`, `TIMEZONE_CHANGED`, `TIME_SET`, exact-alarm permission
   change, `deviceidle force-idle`). Release-protocol template gets rows for shade taps, widget taps and reboot.
4. **`PdfTextOracle` without PDFium in kit (decision 8 vs SE-11):** meds F14 needs text extraction of PDFs written
   by `serenity_pdf`. Recommend a pure-Dart oracle in `serenity_pdf/testing.dart` limited to PDFs our writer
   produces (inflate content streams, map glyph ids through the ToUnicode CMap the `pdf` package embeds; ~150 lines,
   runs in `flutter test`), cross-checked once in kit CI against `pdftotext` from the runner's poppler-utils (a CI
   host tool, never linked or shipped).
5. **`AppLockGate` (decision 15):** core defines the gate, a `DeviceAuthenticator` interface with an outcome enum
   (success, cancelled, lockout, permanentLockout, notAvailable, noCredentials, error), the route queue for
   notification payloads, deep links and restore, and a monotonic elapsed-time source; the `local_auth` adapter
   stays app-direct in meds so `USE_BIOMETRIC` and `FlutterFragmentActivity` don't reach apps without a lock. Add
   `serenity.yaml` `app_lock: true` to turn the gate on.
6. **`NotifyAction.authenticationRequired` (SEC-20):** map to Android 12+ `setAuthenticationRequired(true)` as well
   as iOS; today PLATFORM §7.1 describes it as iOS-only for meds. Users: meds, habits.
7. **`RegionDefaults` (SE-91, X9):** one kit table (distance, volume, paper size, first weekday from `intl`
   `DateSymbols`), used by units, steps, water, pdf-tools. Recommend `serenity_text` (locale data, pure Dart).
8. **Gradle JVM unit tests for app Kotlin (SE-89):** a `build-android.yml` (or `ci.yml`) step running
   `./gradlew :app:testDebugUnitTest` when `serenity.yaml` sets `tests.android_unit: true`. User: steps (also useful
   for qr/compass/level native helpers).
9. **PLT-27 (SE-100):** add a round-trip test that a 4,200-character base45 string encodes at QR v40-L in
   alphanumeric mode; if not, expose a mode hint in `BarcodeWriter.encode`.
10. **PLT-48 (ARC-64, ARC-19):** drop `MoneyField` and `PersonChip` (app-owned in bill-split); keep `QuickAddChips`
    (bill-split, water).
11. **`android.components` (SEC-28, ARC-12):** accept `exported: false` per component and derive
    `RECEIVE_BOOT_COMPLETED` from a component that listens to `BOOT_COMPLETED`.
12. **`WorkDir` placement (SEC-21):** meds now needs `WorkDir` only. Recommend moving `WorkDir` (dart:io +
    path_provider) to core so meds doesn't pull `serenity_files`' plugins (`gal`, `receive_sharing_intent`); otherwise
    ARC-13's compile switches must exclude `gal` for meds. meds' `serenity.yaml` lists `files` until this is decided.
13. **Shared "Recently deleted" (decision 4):** habits, meds and bill-split (and voice-recorder, doc-scanner) each get
    a 30-day restore list. Recommend a `serenity_ui` `RecentlyDeletedList` (rows with "Deleted 3 days ago", Restore,
    optional "Delete now" with confirm, empty state) and a core helper for the purge-at-launch rule, so five apps
    don't write the same screen.
14. **`ScheduleEditor` (PLT-43, UX-05):** its schedule-kind selector has 4 options (daily, weekdays, per week, every
    N days), so it should use `SerenityChip`s in a `Wrap`, not a `SegmentedControl`.
