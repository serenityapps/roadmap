# Resolution log: PLATFORM round 3b (app groups' requests)

Author: PLATFORM author (software-architect role) · 2026-12-25 · Spec version after resolution: **draft v3b**
("Change log, round 3b (app requests)" at the end of `specs/PLATFORM.md`).

Inputs: the "Requests for PLATFORM" sections of [resolution-sensors.md](resolution-sensors.md) (R1–R11),
[resolution-camera.md](resolution-camera.md) (1–16), [resolution-audio.md](resolution-audio.md) (1–9) and
[resolution-data.md](resolution-data.md) (1–14), checked against [DECISIONS-round1.md](DECISIONS-round1.md) and
[resolution-PLATFORM.md](resolution-PLATFORM.md). PLT ids were not renumbered. New items take a letter suffix of the
item they came from: PLT-14d, 22c, 39b, 40a/b, 49a/b/c.

Counts: **50 requests**:
- 36 accepted. 5 of these were adjusted (sensors R5; camera 1, 2, 3, 15) and 2 were accepted only in part: audio 4
  (its extras-row option was rejected) and audio 5 (its optional loop-frame check was rejected).
- 13 were already done in round 3 (camera 4 and 8 got a small addition).
- 1 was confirmed with no change needed (audio 8).

No request was rejected outright.

## Conflicts settled

| Conflict | Pick | Why |
| --- | --- | --- |
| Generated background entrypoints file: SE-111 `lib/background_entrypoints.dart` vs ARC-09 `lib/background/entrypoints.dart` (data 3) | `lib/background_entrypoints.dart` beside `main.dart` | One file, at composition-root level, which the layer policy already treats like `main.dart`. habits, water and meds now name the path. |
| meds' PDF text check now PDFium is out of kit (DECISIONS #8 vs SE-11; data 4, camera 1) | `PdfTextOracle` in `serenity_pdf/testing.dart`, cross-checked against `pdftotext` in kit CI (PLT-49b) | It tests real extraction, not only the builder's intent. It runs in `flutter test` and ships nothing. Poppler is a CI host tool only. |
| `WorkDir` in core or in `serenity_files` (data 12, camera 3) | core | dart:io + path_provider, which core already has. meds no longer pulls in `gal`, `receive_sharing_intent` or `image_picker`. `serenity_files`' intake copies into core sessions. |
| `WorkDir` API: `interrupted()`/`end()` (PLATFORM v3), `pendingSessions()`/`discard` (camera), `session()`/`cleanAllOnLaunch` (meds) | `start(kind, {restorable})`, `pendingSessions({kind})`, `WorkSession.discard()`, `cleanOnLaunch()`; expiry 24 h after the last change | Camera's shape, plus a `kind` so meds' non-restorable report sessions and image-resizer's restorable ones share one API. meds' spec is updated to match. |
| "Recently deleted" built 5 times (camera 11, data 13) | ds `RecentlyDeletedList` + `MissingMediaGroup`, core `TrashRetention` (PLT-39b, before VR-7) | Five users. doc-scanner has no DB, so retention logic sits in core and `SoftDelete` uses it. |
| UUID source (audio 3) | core `IdGenerator` (PLT-8) | Also needed by kit itself (intake file names, session ids). There's no `uuid` package in the version set. |
| `NudgePad` W7→W3, `ThumbnailGrid` PLT-49→PLT-40 (sensors R3, camera 9) | both moved: PLT-22c (before MAG-2), PLT-40b (before IR-4) | First user lands first. |
| PLT-16 before UNT-3 (sensors R7) | PLT-16c (integration-test workflow) lands before UNT-3 | Per-item AC integration tests (SE X2) start at UNT-3. The rest of PLT-16 stays "before units 1.0". |
| `network_exceptions` (pdf-tools) vs `network_dependency_exceptions` (PLATFORM) | PLATFORM's name; pdf-tools' schema adopted, plus `importers` and `adr`; banned names stay in the global `banned_entry_points` | The longer name isn't confused with `serenity.yaml network:`. pdf-tools' spec is edited to match. |
| `measureAndPlay` has no user (audio 6) vs voice-recorder needs its own session (camera 14) | `AudioSessionPolicy` = `playback`, `mixWithOthers`, `measure`, `record` | tuner stops the mic during the tone. voice-recorder needs `.playAndRecord` with Bluetooth input, which differs from `measure`. |

## Requests

| Request | Source | Decision | Change |
| --- | --- | --- | --- |
| `rawGravity` → `Stream<GravitySample>` (vector + sensor timestamp) | sensors R1 | accepted | §2.3 sensors; PLT-17a |
| `Heading` carries both axes, pitch, roll, accuracy, field, timestamp; pure `PointingAxisSelector` 65°/55°; selector fixtures + emulator tilt check | sensors R2 | accepted | §2.3 sensors (`axis` removed from native); PLT-17a selector fixtures, PLT-17b 35° tilt case, PLT-18 both axes |
| `NudgePad` W7 → W3 | sensors R3 | accepted | §5 W3/W7; new PLT-22c (`ResultSheet`, `NudgePad`) before MAG-2; PLT-39 drops it; voice-recorder, pdf-tools, doc-scanner prerequisites cite PLT-22c |
| `CsvWriter`: escape String cells only; `num` locale-free, never prefixed | sensors R4 | accepted | §2.3 text, §7.8, PLT-29 done-when (`-2.5` number vs `"-2.5"` text) |
| CSV alone for an app with no import | sensors R5 | accepted (adjusted) | §7.4. When the CSV is shared alone, metadata needed to read it goes in per-row columns (§7.8), never preamble lines |
| `BigReadout` trailing throttle + `announceChanges: always` with no settings row | sensors R6 | accepted | §5 spoken values: `AnnounceChanges.off/band/always`, `settle`, trailing 2 s throttle. `always` only for readouts that change from the user's own input |
| Split PLT-16; 16c before UNT-3 | sensors R7 | split already done; 16c moved | PLT-16c lands before UNT-3 |
| Lands-before updates PLT-17/18/19/20 | sensors R8 | accepted | PLT-17a → CMP-2, LVL-2 (fakes); PLT-18 → CMP-12, LVL-13; PLT-19 → CMP-3, LVL-4; PLT-20 → LVL-5, LVL-8, SND-4, MAG-9 (tiles kept) |
| `StreamWorker` in PLT-28's scope | sensors R9 | already done (PLT-28b) | now names `StreamWorkerFactory` (audio 9) |
| `RegionDefaults` in PLT-10 | sensors R10 | already done | UNT-13 added to PLT-10's lands-before |
| `CaptureQuality` lists `max` | sensors R11 | accepted | §2.3 camera (`standard/high/max`), PLT-22a |
| `serenity_pdf` writer reshape, PLT-49 writer-only, PLT-51 removed, PDFium app-direct | camera 1 | accepted (adjusted) | Already mostly round 3. Added: whole-document-in-memory note and page caps; PLT-49 split into 49a (writer) and 49b (report + oracle); `pdfium_dart` added to `app_direct_dependencies`; `PageSizeDefaults.forLocale` kept (not `forRegion`, matching `RegionDefaults.of(Locale)`) |
| Network-exception schema, checks and upstream importer check | camera 2 | accepted (renamed) | §2.2 pdfrx row (option A recorded); §3.1 `network_dependency_exceptions` example entry (`via`, `apps`, `importers`, `reason`, `adr`, `review_by`); two banned names added; §3.2 check line; new PLT-49c before PDF-1; PLT-54 runs the importer check |
| `WorkDir` sessions with manifest, `pendingSessions`, `discard`, 24 h after last change | camera 3 | accepted (adjusted) | §2.3 core "Work sessions" (moved to core, `kind` added); `serenity_files` points to core; PLT-23 done-when |
| `FileSaver.saveAllTo` | camera 4 | already done; one addition | " (2)" clash naming; PLT-26 done-when. PLT-26 lands before QR-7, so before IR-6 |
| `FreeSpace` interface | camera 5 | already done (round 3) | — |
| `ClipboardService.copy(sensitive:)` | camera 6 | already done (PLT-9c, before UNT-3) | — |
| Header-first 100 MP guards | camera 7 | already done (round 3) | — |
| Intake rules (content URIs, generated names, sniffed type, caps) | camera 8 | already done (round 3) | generated names now come from `IdGenerator` |
| `ThumbnailGrid` PLT-49 → PLT-40 | camera 9 | accepted | PLT-40 split into 40a (image) and 40b (`ThumbnailGrid`, before IR-4); §5 W8 |
| ARC-19 moves; decide `BeforeAfterCompare`/`MetadataList` | camera 10 | accepted | Moves already done. `BeforeAfterCompare` and `MetadataList` have one named user, so they move to image-resizer `lib/ui/core/` (built in IR-4/IR-5; image-resizer spec edited) |
| Shared Recently deleted + Not on this phone | camera 11 | accepted | PLT-39b; §5 W7; §7.4, §7.9; core `TrashRetention` |
| Risk-register rows | camera 12 | accepted | §2.2.1: pdfium trio (dates from pub.dev Dec 25), flutter_foreground_task **2027-09-07**, local_auth 2027-12-15, just_audio 2027-06-29 (conditional); flutter_zxing and gal were already listed |
| `foreground_services: [microphone]` derivation; `android.remove` | camera 13 | accepted | §6 yaml `android.remove` + derived-table note; exported-components note; PLT-14d |
| Voice-recording session value; `Recorder` leaves session to owner | camera 14 | accepted | `AudioSessionPolicy.record`; §2.3 core and mic; PLT-28a; voice-recorder spec edited |
| Privacy-manifest capability table | camera 15 | accepted (adjusted) | FileTimestamp `C617.1` moves to core with `WorkDir`; files keeps DiskSpace `E174.1`; qr spec edited |
| iOS compile switch excludes `gal` | camera 16 | already done (§6) | — |
| `SessionEvent.becomingNoisy` + fake | audio 1 | accepted | §2.3 audio; PLT-31b |
| `NotifyContent.timeoutAfter` (Android) | audio 2 | accepted | §2.3 notify; PLT-35a done-when |
| Core UUID v4 generator | audio 3 | accepted | core `IdGenerator`, `SecureIdGenerator`, `SeededIdGenerator`; PLT-8; focus-timer spec edited |
| App entry in "Help and about" for sound credits | audio 4 | accepted (option B); extras row rejected | Sync generates `assets/third_party_assets.json` from `ASSETS.yaml`, and core's licences page lists it (PLT-14d). An extras row would erode the fixed 4-row shell (DECISIONS #1). white-noise spec edited (no credits screen) |
| `ASSETS.yaml` example; optional loop-frame check | audio 5 | example accepted; check rejected | §6: runtime data stays in app JSON. A kit check that reads white-noise's JSON schema would put app logic in the shared tool; white-noise tests its frames itself |
| `measureAndPlay` has no user | audio 6 | accepted | dropped; catalog test is now `measure` → `playback` → `record` (PLT-30) |
| Plan rows for `AudibleSession`, PLT-42a | audio 7 | already done (round 3 table) | — |
| `PrefStore` enum names | audio 8 | confirmed | §2.3 `enum PrefStore { backedUp, deviceLocal, session }`, plus a lowerCamelCase const-name rule (PLT-9a) |
| Static `StreamWorker.spawn` | audio 9 | accepted | `StreamWorkerFactory` (`IsolateStreamWorkerFactory`, `InlineStreamWorkerFactory`); PLT-28b; sound-meter and tuner specs edited |
| `Recurrence` `isDue`, `Result`, `"v"`, cap | data 1 | already done (round 3) | — |
| `ReconcileResult`, `lastKeptNote`, iOS "Scheduled until" | data 2 | accepted | §2.3 notify; PLT-35b, PLT-45 |
| Background path; `BackgroundHarness`; `system-events`; checklist rows | data 3 | path settled; rows added | See conflicts. §6 docs: release-checklist rows (shade taps, widget taps, reboot); PLT-45 |
| `PdfTextOracle` without PDFium | data 4 | accepted | §2.3 pdf; `poppler-utils` on the `apt-packages` allowlist (kit only); PLT-49b before MED-15 |
| `AppLockGate`, outcome enum, `app_lock: true` | data 5 | accepted | `AuthOutcome` (7 values); `serenity.yaml app_lock` now derives `USE_BIOMETRIC`, `NSFaceIDUsageDescription` and `FlutterFragmentActivity` (needs the `local_auth` allowlist entry); PLT-52b before MED-16; meds spec edited |
| Android `authenticationRequired` | data 6 | already done (round 3) | — |
| `RegionDefaults` with distance and volume | data 7 | accepted | §2.3 text; PLT-10; steps and water specs cite PLT-10 |
| Gradle JVM tests for app Kotlin | data 8 | accepted | `serenity.yaml tests.android_unit` → `build-android.yml` input `android-unit-tests`; PLT-14d; steps yaml sets it |
| Base45 v40-L test | data 9 | already done (PLT-27) | — |
| Drop `MoneyField`/`PersonChip`, keep `QuickAddChips` | data 10 | already done (round 3) | — |
| `exported: false` per component; derive boot permission | data 11 | accepted | §6: per-component `exported: false` allowed and is the only valid value; derivation was already in |
| `WorkDir` in core | data 12 | accepted | See conflicts. meds drops `files` from capabilities |
| Shared "Recently deleted" | data 13 | accepted | merged with camera 11 (PLT-39b); habits, bill-split and meds prerequisites cite it |
| `ScheduleEditor` kind selector as chips | data 14 | accepted | §5 W9; PLT-43c done-when |

## Consistency sweep across the 20 app specs

Fixed directly (small edits):
- **PrefKey names** now follow the new const lowerCamelCase rule: interval-timer `cueSettings`, `lastForms` (one JSON
  map instead of the computed `last_form.<kind>`), `lastWorkoutId`, `runSnapshot`; metronome `activeSetlist`; tuner
  `customTunings`. All 20 apps already use `<appKey>.v1.<name>`, with appKey = the last segment of the id.
- **Derived permissions** removed from `serenity.yaml permissions`: `POST_NOTIFICATIONS` (+ `VIBRATE`) in focus-timer,
  habits, water and meds. `NSFaceIDUsageDescription` in meds now comes from `app_lock`. `CAMERA`/`RECORD_AUDIO` stay
  explicit everywhere: they aren't in the derived table.
- **Capabilities vs matrix**: they match for every app that has a `capabilities:` line. meds drops `files`. compass
  `permissions` and level `text` are the matrix's optional ○ entries.
- **Names**: pdf-tools `network_dependency_exceptions` and `pdfium_dart`; sound-meter and tuner `StreamWorkerFactory`;
  focus-timer `IdGenerator`; voice-recorder `AudioSessionPolicy.record`; qr's privacy-manifest line; core `WorkDir`
  in qr, voice-recorder, image-resizer, pdf-tools, doc-scanner and meds (`start('report')`, `cleanOnLaunch()`;
  "cache" became `work/`); habits, water and meds name `lib/background_entrypoints.dart`; steps and water cite
  PLT-10/PLT-14d; steps sets `tests: {android_unit: true}`.
- **Component moves**: image-resizer builds `BeforeAfterCompare`/`MetadataList` app-locally (IR-4/IR-5); white-noise's
  sound credits move to the core licences page (no `ui/credits/`); `NudgePad` is cited as W3/PLT-22c and
  `RecentlyDeletedList`/`MissingMediaGroup` as PLT-39b in the plan prerequisites.
- **Component inventory**: every `serenity_ui` component an app spec names exists in PLATFORM §5. The only extras are
  `ReminderStatusCard` (in `serenity_notify`), `SerenityIcons` (the icon class) and qr's app-local `QrView`.
- **PLT ids**: every id the app specs cite exists in PLATFORM, either bare (= all parts) or suffixed. PLT-51 is cited
  only as "was PLT-51" in pdf-tools.

Bigger items, left to the app authors:
1. **white-noise**: confirm that the credits section on the core licences page meets CC-BY attribution, or ask for a
   credits sub-row again. WNZ-10/11 wording was adjusted, but the item scope wasn't re-planned.
2. **image-resizer**: IR-4 and IR-5 grow by one app-local component each. The author may want to re-split them.
3. **voice-recorder**: put the exact `android.remove` component class names into the spec once read from
   flutter_foreground_task 11.0.3 (also in PLATFORM "Not verified").
4. **interval-timer, metronome, white-noise**: the `becomingNoisy` handling in their ACs (ignore, stop, pause) now has
   a kit event. No edit was needed, but their FakeAudibleSession tests should name it.
5. **doc-scanner**: `scan.json` `deletedAt` now uses core `TrashRetention`; DS-7's done-when could cite the
   day-29/day-30 retention test.
