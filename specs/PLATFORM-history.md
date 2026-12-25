# PLATFORM.md change history (rounds 2 to 4)

Moved here verbatim from `specs/PLATFORM.md` in the critic round (2026-12-25) to keep the platform spec short.
Nothing below is current where it disagrees with PLATFORM.md; the critic round retired or deferred several items
named here (see "Change log, critic round" in PLATFORM.md and `reviews/critic/resolution.md`). Per-finding records:
`reviews/round1/resolution-PLATFORM.md`, `reviews/round1/resolution-PLATFORM-3b.md`, `reviews/round2/resolution.md`,
`reviews/round3/resolution.md`, `reviews/round4/resolution.md`.

## Change log, round 2 (2026-12-25)

Reconciles the change requests in the 20 app specs (§8–§9 of each). Decision: **Accepted**, **Adjusted** (accepted
with a different home or shape) or **Rejected**, each with a one-line reason. *Superseded in round 3:* #21 (bar holds
2–4 content destinations), #24/#25 (`WaveformView`/`RecordButton` move to voice-recorder; handles stay), #64
(`Storage.freeBytes` → `FreeSpace`), #71–#75 (PDFium engine moves to pdf-tools), #76/#91 (`pdf` is now in
`serenity_pdf`), #101 (`AppLockGate` moves to core).

### Packages added or reshaped
- **New `serenity_time`** (foundation, pure Dart): `Clock`, `SegmentClock`, `DayKey`/`DailySeries`/`SeriesStats`/
  `PeriodWindow`, `Recurrence`. 7 apps. Keeps time logic out of core and notify.
- **New `serenity_text`** (foundation, pure Dart): `LocaleNumberParser`, `SignificantFormatter`, `foldForSearch`,
  `CsvWriter`, `UrlInspector`, `Punycode`. 12 apps + core.
- **New `serenity_barcode`** (capability): zxing-cpp via `flutter_zxing`, moved from qr-only. qr + bill-split.
- **`serenity_sensors` is native on both platforms**; `sensors_plus` dropped.
- **`serenity_core`** gains only plumbing: `ClipboardService`, `ShareService`, `DocumentPicker`, `LiveSourceLifecycle`,
  `JobRunner`, `UndoableList`, `KeyValueStore.deviceLocal`, shared types `PickedFile` and `LumaFrame`. Loses
  `Countdown` and `Clock` (now `serenity_time`).
- Layer rule (§1): foundation → ui → core → capability → app; shared cross-capability types live in core.

### Decisions on every request

| # | Request (from) | Decision | Reason |
| --- | --- | --- | --- |
| 1 | Native heading mandatory: Android rotation vector + accuracy, iOS Core Motion (compass) | Accepted | sensors_plus iOS gives the raw uncalibrated magnetometer; heading can be tens of degrees off |
| 2 | — (architect) drop `sensors_plus` | Accepted | with native fusion on both platforms the plugin supplies nothing we use |
| 3 | `Heading.fieldMicroTesla`, `axis`, typed `SensorUnavailable` (compass) | Accepted | needed for interference warning, edge/flat switching and honest unsupported state |
| 4 | Display-rotation correction inside the package (compass) | Accepted | every consumer would otherwise get landscape wrong |
| 5 | `CircularSmoother`/`Hysteresis` (compass, level) | Accepted in `serenity_sensors` | both sensor apps use them; tuner keeps its own needle smoothing instead of a sensors dependency |
| 6 | Unsmoothed gravity stream + `TYPE_GRAVITY`/`CMDeviceMotion.gravity` (level) | Accepted | Hold must average raw data once; fused gravity is steadier |
| 7 | `ClipboardService` in core (units) | Accepted | 5 apps copy; tests need a seam; write-only |
| 8 | `LocaleNumberParser` in core (units) | Adjusted → `serenity_text` | pure text logic, not shell plumbing |
| 9 | `SignificantFormatter` in core (units) | Adjusted → `serenity_text` | same |
| 10 | `foldForSearch` in core (units) | Adjusted → `serenity_text` | same |
| 11 | `LiveSourceLifecycle` in core (compass, level, magnifier, sound-meter) | Accepted | identical lifecycle need across camera/mic/sensor apps; it is app plumbing |
| 12 | `ShareService` shareText/shareFile/shareFiles (magnifier, qr) | Accepted in core | already owns share_plus; `ExportService` now sits on it |
| 13 | `CsvWriter` with formula-injection escaping in core (sound-meter, habits) | Adjusted → `serenity_text` (§7.8) | pure text; one escaping rule for every CSV |
| 14 | `JobRunner` in core (image-resizer) | Accepted | pdf-tools, doc-scanner, image-resizer batch work; uses `ScreenAwake` |
| 15 | `UndoableList` in core (pdf-tools) | Accepted | pdf-tools and doc-scanner page editing |
| 16 | `UrlInspector` with own punycode decoder (qr) | Adjusted → `serenity_text` | core's `SafeLauncher` also needs it; `punycode` on pub.dev fails §13.1 |
| 17 | `SafeLauncher` per-call `allowedSchemes` (qr) | Accepted with a cap (§7.7) | callers may add only http/tel/sms/geo; dangerous schemes refused whatever is passed |
| 18 | `DayKey`/`DailySeries`/`SeriesStats`/`PeriodWindow` in core (habits) | Adjusted → `serenity_time` | 5 apps; date logic, not shell |
| 19 | `SegmentClock` covering `Countdown` in core (interval-timer) | Adjusted → `serenity_time`, pure Dart (streams, not `ChangeNotifier`) | one timer engine; foundation packages import no Flutter |
| 20 | `SerenityChip` and `BigReadout` in W1 (units) | Accepted | units is the first user of both |
| 21 | `SerenityNavigationBar` (level) | Accepted, W2 / PLT-19 | 6 apps; built once in kit (LVL-3 becomes adoption only) |
| 22 | `OutputPanel` (image-resizer) | Accepted, PLT-41 | image-resizer, pdf-tools, doc-scanner |
| 23 | `WarningLine`, `CodePreview` (qr) | Accepted, PLT-27 | `CodePreview` takes a module grid so ui never imports barcode |
| 24 | `DraggableHandle`/`NudgePad` (pdf-tools) | Accepted, moved to W7 / PLT-39 | voice-recorder's trim handles use them first |
| 25 | `WaveformView`/`RecordButton` APIs (voice-recorder) | Accepted as specified | fixes the round-1 placeholders |
| 26 | `HistoryView` composite (habits) | Accepted, PLT-46 | habits, steps, water, meds; text-table alternative included |
| 27 | `ScheduleEditor` window mode + per-time quantities (water, meds) | Accepted, PLT-43 | edits a `serenity_time` `Recurrence` |
| 28 | `ReorderList`, `SwatchPicker`, `TimerReadout` (interval-timer) | Accepted, W5 / PLT-32 | 3–4 apps each |
| 29 | `ReminderStatusCard` (habits) | Accepted in `serenity_notify` | reads notification state, so it can't live in ui |
| 30 | — (architect) `VolumeSlider`, `ProgressPanel` used before their wave | Moved to W5 / W7 | interval-timer and voice-recorder use them first |
| 31 | Camera exposure range/offset (magnifier) | Accepted, PLT-22 | magnifier, qr, doc-scanner |
| 32 | Camera torch stream (magnifier) | Accepted | the system can switch the torch off; UI must not lie |
| 33 | No-location EXIF captures (magnifier) | Accepted via the permission model | camera apps hold no location permission; checked on device in PLT-22 |
| 34 | `FakeCameraSession` (magnifier) | Accepted | goldens and integration tests for 4 apps |
| 35 | `FrameGeometry`, orientation on capture (doc-scanner) | Accepted, moved to PLT-24 (before qr) | qr maps code corners first |
| 36 | Configurable analysis size (qr, doc-scanner) | Accepted (`FrameOptions`) | 640×480 for edges, larger for dense codes |
| 37 | Android unprocessed-if-supported else voice recognition; report source and rate (sound-meter, tuner) | Accepted (`MicSession`) | default offset depends on source; pitch math needs the real rate; tuner's "fall back to MIC" text aligned |
| 38 | iOS measurement-mode Swift code (sound-meter) | Accepted as the plan | AGC would flatten loud readings; small native code |
| 39 | Float samples, mean-square energy, clipping ratio (sound-meter) | Accepted | Leq needs energy; over-range and clip warnings |
| 40 | `PcmWindow` (tuner, PLT-A5) | Accepted, PLT-28 | tuner and sound-meter windowing |
| 41 | Crash-safe ADTS `Recorder`, `recover()`, native remux/trim (voice-recorder) | Accepted in `serenity_mic`, gated by VR-0 | same plugin and native audio code; package has 3 users |
| 42 | `CueScheduler` (pending cap), `keepAlive`, `duckOthersDuring`, `outputLatency`, `SerenitySounds` (interval-timer, metronome) | Accepted, PLT-31 (engine parts PLT-30) | sample-accurate cues for 2 apps; iOS ducking may no-op per INT-0 |
| 43 | `loadBytes`, loop frames, `protect`, `shouldResume` (white-noise) | Accepted, PLT-30 | generated noise and gapless loops |
| 44 | Voice limit 64 (metronome) | Accepted | pending scheduled voices count against SoLoud's default 16 |
| 45 | `FilePlayer` interface, SoLoud vs just_audio by VR-0 (voice-recorder) | Adjusted | kit ships the interface + SoLoud impl; a just_audio impl, if chosen, lives in voice-recorder (one user) |
| 46 | `tone()` waveform parameter (tuner) | Accepted | triangle makes low notes audible on phone speakers |
| 47 | `SpeechRenderer` native TTS to files (interval-timer, metronome) | Accepted, PLT-34 | 2 apps; `flutter_tts` rejected (one call, staleness) |
| 48 | `registerBackgroundHandler` (habits, water, meds) | Accepted, PLT-44 | actions with the app closed |
| 49 | `Recurrence` in `serenity_notify` (habits) | Adjusted → `serenity_time` | pure date math; notify only takes occurrences |
| 50 | `registerSystemChangeHandler`: boot, update, tz/time, exact-alarm change (meds) | Accepted, PLT-45; replaces `android.boot` with `notify.system_changes` | local-time reminders move with the clock; plugin boot receiver kept as native safety net |
| 51 | `NotifyContent` actions/public version/group/category/interruption level/chronometer (meds, focus-timer) | Accepted, PLT-35 | content fields belong in the package |
| 52 | `channelState`, battery-optimisation state (meds, habits) | Accepted read-only, PLT-45 | status card shows why reminders fail; no exemption request (§7.2) |
| 53 | `RollingScheduler` priorities (meds) | Accepted, PLT-35 | iOS budget drops follow-ups/refills before doses |
| 54 | focus-timer `USE_EXACT_ALARM` + `SCHEDULE_EXACT_ALARM` maxSdk 32 (focus-timer) | Accepted (`exact_alarm: use`) | `USE_EXACT_ALARM` exists from API 33; 31–32 need the other one |
| 55 | Media-session apps need no notification permission (interval-timer) | Accepted | Android 13+ exempts media-session notifications; fewer prompts |
| 56 | `open(background: true)`, WAL, busy_timeout, change counter (habits) | Accepted; WAL + busy_timeout always on (PLT-33), background open + counter in PLT-44 | two engines, one file |
| 57 | Background write path spike (habits HAB-0 / PLT-34) | Accepted as PLT-44 | proves it before 3 apps depend on it |
| 58 | `FileSaver.saveAs` SAF / UIDocumentPicker (qr) | Accepted, PLT-26 | file_selector_android has no save dialog; 4 apps |
| 59 | `GallerySaver` on gal (qr) | Accepted, PLT-26 | gal 3.0.2 verified (midoridesign.studio, BSD-3, 2026-12-15); add-only access requested by gal itself |
| 60 | `photoLibraryAdd` permission (image-resizer, doc-scanner) | Adjusted → inside `GallerySaver` | gal asks add-only access on the save tap; saves image-resizer a permissions package |
| 61 | `IncomingShare` files + text (qr) | Accepted; `IncomingFiles` renamed | receive_sharing_intent supports text |
| 62 | `DocumentPicker` in `serenity_files` (pdf-tools) | Adjusted → `serenity_core` | core already owns file_selector for import; one picker |
| 63 | `WorkDir` (image-resizer) | Accepted, PLT-23 | per-session temp dirs for 4 apps |
| 64 | `Storage.freeBytes` (voice-recorder) | Accepted, PLT-38 | voice-recorder first; image-resizer, doc-scanner too |
| 65 | iOS Open-in document types without App Group (pdf-tools) | Accepted, PLT-50 + `files.open_with` | iOS intake before the Apple-account share extension |
| 66 | Keep `WRITE_EXTERNAL_STORAGE` maxSdk 28 for gallery savers (qr) | Accepted (`permissions.android` with `max_sdk`, PLT-20) | Android ≤9 needs it to write to the gallery |
| 67 | `MetadataReport` (image-resizer) | Accepted, PLT-40 | honest report of what's removed |
| 68 | `stripMetadata(StripPolicy)` (image-resizer) | Accepted, PLT-40 | lossless removal with user-chosen keeps |
| 69 | `TargetSizeSearch` (image-resizer, doc-scanner) | Accepted, PLT-41 | 2 apps |
| 70 | `ImagePrimitives` (doc-scanner) | Accepted, PLT-53 | `filter` needs them; app detector reuses them |
| 71 | `composeToFile` (pdf-tools) | Accepted; bytes `compose` dropped | 150 MB files won't fit in memory |
| 72 | `stampStrokes` (pdf-tools) | Accepted, PLT-51 behind the PLT-49 spike | vector signatures; raster fallback per page |
| 73 | `ImagesToPdf`/`PageLayout`/`PageSizeDefaults` (pdf-tools, doc-scanner) | Accepted, PLT-49 | identical code in 2 apps |
| 74 | Encryption/signature flags (pdf-tools) | Accepted | warnings before edits drop signatures |
| 75 | `rasterCompress` to file + estimate (pdf-tools) | Accepted, PLT-51 | memory; doc-scanner target size |
| 76 | meds needs `pdf` (nfet.net) + Noto Sans (meds) | Accepted app-direct | one user; verified 3.14.0, Apache-2.0, pure Dart; font OFL |
| 77 | New `serenity_barcode` (bill-split) | Accepted, PLT-27 before qr | 2 apps need flutter_zxing |
| 78 | `QrView` widget in `serenity_barcode` (bill-split) | **Rejected** | `serenity_ui` `CodePreview` already renders codes; one widget |
| 79 | Own `GrayFrame` type in `serenity_barcode` (bill-split) | **Rejected** → core `LumaFrame` | one frame type shared by camera and barcode, no adapters |
| 80 | — (architect) barcode content parsers | Added: `BarcodeContent` sealed types | qr keeps flutter_zxing's parsers without importing the plugin |
| 81 | Steps `health` FGS + own boot receiver (steps) | Accepted as an exception, conditional on steps Q1 | Android 9+ gives no step events to background apps |
| 82 | Sync generates manifest for app-owned services/receivers (steps) | Accepted (`android.components`, PLT-47) | managed manifest stays the one source |
| 83 | Native estimate ~300 Kotlin + 120 Swift (steps) | Accepted | noted in §2.1 |
| 84 | `serenity.yaml` `android.tiles` (magnifier) | Accepted, PLT-20 | managed manifest; reusable for any tile |
| 85 | Backup exclusions (level, sound-meter, voice-recorder, doc-scanner) | Accepted: `backup.exclude` + `KeyValueStore.deviceLocal` | backup rules are per file, so per-key exclusion is replaced by a separate store |
| 86 | `files.open_with` (pdf-tools) | Accepted | Android VIEW + iOS document types |
| 87 | `ios.time_sensitive` (focus-timer, meds) | Accepted | entitlement waits for the Apple account (Q4) |
| 88 | `audio.speech` (interval-timer, metronome) | Accepted | TTS `<queries>` intent on Android 11+ |
| 89 | Keep-permission-with-maxSdk (qr, image-resizer, doc-scanner) | Accepted | see 66 |
| 90 | `app_direct_dependencies`: `local_auth` (meds) | Accepted | one user; verified flutter.dev 3.0.4 |
| 91 | `app_direct_dependencies`: `pdf` (meds) | Accepted | see 76 |
| 92 | `app_direct_dependencies`: possibly `just_audio` (voice-recorder) | Accepted conditionally | added only by the VR-0 ADR PR |
| 93 | §7.2 rewording on background audio keep-alive (interval-timer) | Accepted | renders only while a session with audible output runs |
| 94 | D24 exception: large media out of Android Auto Backup (voice-recorder, doc-scanner) | Accepted (§7.4) | 25 MB quota: going over means no cloud backup at all |
| 95 | Matrix: magnifier uses `serenity_files` | Accepted | photo magnifying |
| 96 | Matrix: voice-recorder uses `serenity_files` | Accepted | save as file, free space |
| 97 | Matrix: pdf-tools uses `serenity_image` | Accepted | images → PDF strips EXIF |
| 98 | Matrix: bill-split uses camera/files/permissions/barcode | Accepted | QR import of group codes |
| 99 | Matrix: metronome and interval-timer use `serenity_db` | Accepted; `serenity_db` moved before interval-timer (PLT-33) | saved workouts and setlists |
| 100 | Matrix: remove `serenity_permissions` for interval-timer | Accepted | see 55 |
| 101 | `AppLock` in core later (meds) | Accepted as stated: stays in meds | one user |
| 102 | Timeline alert planner (focus-timer) | Accepted as stated: stays in focus-timer | one user |
| 103 | `SerenityPermission.locationApproximate` (compass, if Q1) | Accepted conditionally | one enum value, compiled in only for compass |

### Id mapping for spec authors (old → new)
Round-1 PLATFORM: 1–9 unchanged; 10→11, 11→12, 12→13, 13→14, 14→15, 15→16, 16→17/18 (sensors) and 19 (W2),
17→21, 18→22, 19→23, 20→28, 21→30, 22→31 (BackgroundPlayback) and 32 (W5), 23→33, 24→35, 25→36, 26→39, 27→43,
28→40, 29→49, 30→53, 31→52, 32→48, 33→54.
Proposed: A1→32, A2→31 (engine additions →30), A3→34, A4→32, A5→28; habits' 34→44, 35→42 (time series) and 29
(CsvWriter), 36→46, 37→42 (Recurrence) and 45 (status card, system changes); bill-split's 38→27; steps' 39→47.
Kit sub-items: QR-K1→25, QR-K2→26 (+ `ShareService` in 9), QR-K3→27, VR-K1→37, VR-K2→38, IR-K1→40, IR-K2→41,
PDF-K1→49, PDF-K2→50, PDF-K3→51, DS-K1→53, DS-K2→24, HAB-0→44, UNT-4/8 kit parts→10, SND-8 kit part→29,
LVL-3 component→19, MAG-9 sync part→20.

### Contradictions left open
- `serenity_sensors` iOS native and Android native are each ~1 night; compass CMP-2 waits on both (PLT-17/18).
- Whether `SoloudFilePlayer` is good enough is unknown until VR-0; the interface is fixed either way.
- `pdf` + `image` and `flutter_zxing` + `camera` co-resolution is unverified (listed above); if either fails, the
  fallback is an `override_exceptions` entry with an expiry while the upstream constraint is fixed.

---

## Change log, round 3 (review fixes, 2026-12-25)

Resolves every PLATFORM and cross-app finding of the four round-1 reviews (`reviews/round1/ux-expert.md`,
`software-engineer.md`, `security-expert.md`, `software-architect.md`) and applies `DECISIONS-round1.md` #1–#15.
Per-finding decisions: `reviews/round1/resolution-PLATFORM.md`. No PLT id was renumbered.

### Shared code
- **Testability (#7):** no static factories on interfaces (`CameraService`, `AudioEngineFactory`, `DatabaseOpener`);
  adapter + `lib/src/native/` port rule with the coverage exclusion tied to the kit integration job (Q12); host-run
  verification before a done-when relies on a native engine. `Clock` gains `timer`/`periodic`; `FakeClock.elapse`;
  no direct `Timer`/`DateTime.now()` outside `SystemClock`. `serenity_test` `relaunch()`; `serenity_notify`
  `BackgroundHarness`; `FakeAudioEngine` time from `FakeClock`. (SE-01/03/05/06/08/09/54/112, X3/X4)
- **New core plumbing (#12, #15):** `PrefKey<T>` (`<app>.v<N>.<name>`), `KeyValueStore.session()`, `StreamWorker`,
  `BackgroundTask.run`, `AppLockGate` + `DeviceAuthenticator` (reverses round 2 #101), `AudioSessionPolicy`,
  `SupportPromptSlot`; `ClipboardService.copy(sensitive:)`; Settings shell = 4 core rows + ≤8 app rows (#1).
  (ARC-06/07/09/18, SEC-11/12/18/19, SE-10, UX-01)
- **`serenity_audio`:** `AudibleSession` is the only caller of `keepAlive`/`BackgroundPlayback` (#12, ARC-08).
- **`serenity_time`/`serenity_text`:** v-tagged formats with frozen fixtures (#13, ARC-05); `Recurrence.fromJson`
  validates and returns `Result`, `isDue`, occurrence cap (SEC-07, ARC-58); `stableHash` (SE-12, X8);
  `ignoredSuffix` (SE-13); `RegionDefaults` (X9); renames `TiltReading`, `DigitPrecision`, `DeliveryTiming` plus a
  name-clash policy and compile test (SE-02, ARC-17).
- **`serenity_files`:** intake hardening (SEC-05); `WorkDir`/`WorkSession` with manifest, restore and 24 h cleanup in
  backup-excluded `work/` (UX-09); `FileSaver.saveAllTo` (UX-43); `FreeSpace` (SE-15).
- **`serenity_pdf` reshaped (#8, ARC-10):** writer on pure-Dart `pdf` (images → PDF, `PdfReportBuilder` with a text
  oracle) for pdf-tools, meds and doc-scanner; PDFium (`pdfrx_engine` + `pdfium_flutter`) is app-direct in pdf-tools;
  PLT-51 retired; `pdf` leaves meds' allowlist. (SE-11, SEC-10)
- **Other API changes:** `PreviewQuality` (SE-16); barcode/image 100 MP caps and native downsampled decode (SEC-14,
  SE-78); `SafeLauncher` refuses phone service codes (#14, SEC-15); Android 12+ `authenticationRequired` (SEC-20);
  `serenity_db` `SoftDelete` (#4); layer 3.5 for `serenity_permissions` (ARC-20).
- **Design system:** 2+ named users rule, eight single-app composites moved to their apps (ARC-19); Settings gear in
  the app bar and 2–4 content destinations (UX-03); `SegmentedControl` 2–3 options with radio fallback, wrapping chips
  (UX-05); accessible undo toast (UX-06, #4); one spoken-value rule (UX-07); `FreezeToggle` (UX-11); `SupportCard`
  owned by ui (ARC-18).

### Versions, CI and supply chain
- Dev tooling in the version set (`app_direct_dev_dependencies`, `integration_test` via `serenity_test`); Patrol not
  adopted (kit ADR 0007) but a `runner` input exists (ARC-04, SE-105).
- `serenity_tool check`: transitive forbidden/licence scan, network-API and banned-entry-point scan, derived
  permissions, assets manifest, privacy manifest, dual-SHA mode (SEC-01/04/06/09, ARC-12/14).
- Rollout: required `downstream` job (#10, ARC-01); batched releases, in-progress app on kit `main`, `platform-noop`
  (#10, ARC-02, Q15); tokenless `fan-out-sync` + per-repo-token `fan-out-push` (SEC-03); 7-day minimum age for
  upstream versions, `lockdiff` required check, Dependabot for actions only (SEC-04, ARC-24); `deps-health` and a
  plugin risk register (ARC-11).
- Gates (#11): maintainer code owner for gate paths, rulesets with no bypass, nightly never merges gate-path PRs,
  publish secrets only in per-app `release` environments with required review, bot key only in `platform-bot`
  environments, bot installed on selected repos, Play account limited to testing tracks (SEC-01/02/03, Q13/Q14).
- Workflows: `apt-packages`, coverage scope (SE-17, SE-68/79); `pseudo-locales`, `system-events`, `app-path`,
  `ios-simulator` inputs (ARC-22, SE-09); provenance attestation (SEC-13); publish `needs` (ARC-21); exported
  components and privacy symbol checks (SEC-08/06); iOS compile switches (ARC-13); kit integration job PLT-55
  (SE-04, ARC-15).

### Template and policies
- `serenity.yaml`: `haptics`, `supporter.card`, `tests`, size caps on `files.incoming`; derived-permission table;
  exported-component rule; generated privacy manifest; `ASSETS.yaml`; `domain/use_cases/*_session.dart` and
  `lib/background_entrypoints.dart` in the layout (UX-10, UX-02, SEC-05/06/08, ARC-12/14, SE X5, SE-111).
- §7.3 no permission dialog before a start tap, first launch included (#2); §7.4 "Not on this phone" (#5) and session
  state off backups (SEC-12); §7.5 supporter rules a–e (#3); §7.7 value ranges, service codes, intake, network scan;
  new §7.9 undo and "Recently deleted" (#4), §7.10 translations and locales (#6, X1/X2), §7.11 repository gates (#11).

### Plan
- New: PLT-1b/1c (maintainer), PLT-3a (test APK from today's repos, #9, ARC-03), PLT-15b/15c, PLT-28b, PLT-52b,
  PLT-55. Split (SE-07): PLT-4a–c, 9a–d, 12a–h, 13a–b, 14a–c, 16a–f, 17a–b, 22a–b, 31a–b, 32a–e, 35a–d, 42a–b (42a
  moved before focus-timer, ARC-16), 43a–c. PLT-20 now lands before LVL-2 and SND-4 (ARC-34/41). PLT-51 retired.

### Questions added
Q9 supporter defaults, Q10 no card in meds, Q11 pt-BR / es-419, Q12 native-adapter coverage exclusion, Q13 gate
paths, Q14 release environments and Play account scope, Q15 release batching, Q16 Play Billing data disclosure,
Q17 federated-plugin 12-month rule (`file_selector`). Q3 and Q8 reworded to match the gates.

### Disputed
- ARC-26 (minor, merge `serenity_time` + `serenity_text`, move `UndoableList` out of core): kept as is. The two
  packages have different users (7 vs 12) and dependencies (`timezone` vs `intl`), the cost of a second lockstep
  pubspec is one file, and `UndoableList` is view-model plumbing used next to `Command`/`ViewModelHost` by two apps.

## Change log, round 3b (app requests, 2026-12-25)

Answers the "Requests for PLATFORM" logged by the four app groups while they resolved round 1 in parallel with
round 3 (`reviews/round1/resolution-sensors.md` R1–R11, `resolution-camera.md` 1–16, `resolution-audio.md` 1–9,
`resolution-data.md` 1–14). One line per request; the table with source and change is
`reviews/round1/resolution-PLATFORM-3b.md`. No PLT id was renumbered; new items take a letter suffix of the item
they came from (PLT-14d, 22c, 39b, 40a/b, 49a/b/c).

### Conflicts settled
- **Background entrypoints path (SE-111 vs ARC-09; data 3):** `lib/background_entrypoints.dart` beside `main.dart`,
  generated, policy-classified like `main.dart`. habits, water and meds now name that path.
- **meds' PDF text check without PDFium in kit (DECISIONS #8 vs SE-11; data 4, camera 1):** `PdfTextOracle` in
  `serenity_pdf/testing.dart` reads our own writer's output; kit CI cross-checks it against `pdftotext` (PLT-49b).
- **`WorkDir` in core vs files (data 12, camera 3):** core. One API (`start(kind)`, `pendingSessions`,
  `WorkSession.discard`, `cleanOnLaunch`, 24 h after last change); meds drops `files`; FileTimestamp reason moves to
  core's privacy-manifest row.
- **Recently deleted (camera 11, data 13):** one shared set: ds `RecentlyDeletedList` + `MissingMediaGroup`,
  `TrashRetention` (PLT-39b; in `serenity_time` since round-2 review ARC-73, labels from core), `serenity_db` `SoftDelete` unchanged.
- **UUIDs (audio 3):** core `IdGenerator` (PLT-8), also used for intake file names and session ids.
- **Wave moves (sensors R3, camera 9):** `NudgePad` W7 → W3 (PLT-22c, before MAG-2); `ThumbnailGrid` PLT-49 → PLT-40b
  (before IR-4).
- **PLT-16c before UNT-3 (sensors R7):** done; per-item AC tests start at UNT-3.
- **`network_exceptions` vs `network_dependency_exceptions` (camera 2):** PLATFORM's name kept, pdf-tools' schema
  adopted (plus `importers`, `adr`); banned names stay in the global `banned_entry_points`.
- **`measureAndPlay` (audio 6) vs a voice-recording session (camera 14):** `AudioSessionPolicy` = `playback`,
  `mixWithOthers`, `measure`, `record`.

### Per request
- sensors R1 `rawGravity` → `Stream<GravitySample>`: accepted.
- sensors R2 `Heading` with both axes, pitch, roll, timestamp + `PointingAxisSelector` (65°/55°): accepted (PLT-17a/b, PLT-18).
- sensors R3 `NudgePad` to W3: accepted (PLT-22c).
- sensors R4 `CsvWriter` escapes String cells only, `num` never prefixed: accepted (§2.3, §7.8, PLT-29).
- sensors R5 CSV alone for an app with no import: accepted; metadata then goes in per-row columns (§7.4, §7.8).
- sensors R6 trailing throttle + `announceChanges: always`: accepted (§5 spoken values).
- sensors R7 PLT-16 split, 16c before UNT-3: split already done in round 3; 16c now lands before UNT-3.
- sensors R8 lands-before ids: accepted (PLT-17a, 18, 19, 20; MAG-9 kept on PLT-20 for tiles).
- sensors R9 `StreamWorker` in PLT-28: already PLT-28b; now with `StreamWorkerFactory`.
- sensors R10 `RegionDefaults` in PLT-10: already there; UNT-13 added to lands-before.
- sensors R11 `CaptureQuality.max`: accepted (§2.3 camera, PLT-22a).
- camera 1 `serenity_pdf` reshape: accepted with adjustments (`PageSizeDefaults.forLocale` kept; whole-document memory
  note and page caps; PLT-49 split 49a/49b; `pdfium_dart` app-direct).
- camera 2 network-exception schema and checks: accepted, renamed to `network_dependency_exceptions` (§3.1–3.2, PLT-49c, PLT-54).
- camera 3 `WorkDir` sessions: accepted with one API, in core (see conflicts).
- camera 4 `FileSaver.saveAllTo`: already in; clash names " (2)" added; PLT-26 lands before IR-6 through QR-7.
- camera 5 `FreeSpace`: already done (round 3).
- camera 6 `ClipboardService.copy(sensitive:)`: already done (PLT-9c, before UNT-3, so before QR-5).
- camera 7 100 MP guards: already done (round 3).
- camera 8 intake rules: already done (round 3); names now from `IdGenerator`.
- camera 9 `ThumbnailGrid` to PLT-40: accepted (PLT-40b).
- camera 10 ARC-19 moves: already done; `BeforeAfterCompare` and `MetadataList` (one user) moved to image-resizer.
- camera 11 shared Recently deleted / Not on this phone: accepted (PLT-39b).
- camera 12 risk-register rows: accepted (pdfium trio, flutter_foreground_task 2027-09-07, local_auth, just_audio).
- camera 13 `foreground_services: [microphone]` + `android.remove`: accepted (§6, PLT-14d).
- camera 14 voice-recording audio session: accepted as `AudioSessionPolicy.record`; `Recorder` leaves the session alone.
- camera 15 privacy-manifest table: accepted, adjusted (FileTimestamp on core with `WorkDir`; DiskSpace on files).
- camera 16 no `gal` without the Photos-add key: already in (§6 iOS compile switches).
- audio 1 `SessionEvent.becomingNoisy`: accepted (PLT-31b).
- audio 2 `NotifyContent.timeoutAfter`: accepted (PLT-35a).
- audio 3 UUID generator: accepted (core `IdGenerator`, PLT-8).
- audio 4 app entry in Help and about: licences page lists generated `third_party_assets.json` (accepted); app extras row rejected (keeps 4 core rows simple).
- audio 5 `ASSETS.yaml` example: accepted (runtime data stays in app JSON); optional loop-frame check rejected (app schema in the kit tool).
- audio 6 `measureAndPlay` without a user: accepted, dropped.
- audio 7 plan rows for `AudibleSession` / PLT-42a: already in the table (round 3).
- audio 8 `PrefStore` names: confirmed (`backedUp`, `deviceLocal`, `session`); key-name rule added.
- audio 9 static `StreamWorker.spawn`: accepted, `StreamWorkerFactory` (DECISIONS #7).
- data 1 `Recurrence` `isDue`, `Result`, `"v"`, cap: already done (round 3).
- data 2 `ReconcileResult` + `lastKeptNote` + "Scheduled until": accepted (PLT-35b, PLT-45).
- data 3 background path, harness, `system-events`, checklist rows: path settled; checklist rows added (§6, PLT-45).
- data 4 `PdfTextOracle`: accepted (PLT-49b).
- data 5 `AppLockGate`, `AuthOutcome`, `app_lock: true`: accepted; `app_lock` now derives `USE_BIOMETRIC`, `NSFaceIDUsageDescription`, `FlutterFragmentActivity`.
- data 6 Android `authenticationRequired`: already done (round 3).
- data 7 `RegionDefaults` with distance and volume: accepted (PLT-10).
- data 8 Gradle JVM tests for app Kotlin: accepted (`tests.android_unit`, `build-android` input, PLT-14d).
- data 9 base45 v40-L test: already done (PLT-27).
- data 10 drop `MoneyField`/`PersonChip`, keep `QuickAddChips`: already done (round 3).
- data 11 `exported: false` per component, derived boot permission: accepted (only `false` is valid); derivation already in.
- data 12 `WorkDir` in core: accepted.
- data 13 shared Recently deleted: accepted (PLT-39b).
- data 14 `ScheduleEditor` kind selector as chips: accepted (§5 W9, PLT-43c).

### Consistency sweep (app specs edited)
PrefKey names made lowerCamelCase const names (interval-timer `cueSettings`, `lastForms`, `lastWorkoutId`,
`runSnapshot`; metronome `activeSetlist`; tuner `customTunings`); derived permissions removed from `permissions`
lists (focus-timer, habits, water, meds); meds' capabilities drop `files`; pdf-tools uses
`network_dependency_exceptions` and lists `pdfium_dart`; sound-meter and tuner use `StreamWorkerFactory`; core
`WorkDir` named in qr, voice-recorder, image-resizer, pdf-tools, doc-scanner, meds; image-resizer builds
`BeforeAfterCompare`/`MetadataList` app-locally; white-noise's sound credits live on the core licences page; habits,
water and meds name `lib/background_entrypoints.dart`; steps and water cite PLT-10 / PLT-14d; plan prerequisites cite
PLT-22c and PLT-39b where used.

## Change log, round-2 review fixes (2026-12-25)

Fixes for the round-2 majors; full table in `reviews/round2/resolution.md`.
- **SEC-29:** release-build network tree-shaking step in `build-android.yml` for apps with a
  `network_dependency_exceptions` entry; upstream surface check widened to `dart:io` network classes (§3.1, §3.2,
  §4, PLT-49c). pdf-tools §8.7 and Q5 now claim only what CI proves.
- **SEC-30:** native supply chain: `sync` manages the app Gradle `dependencies {}` block and Runner package
  references (PLT-14e); `forbidden_native_groups` checked in `build-android`/`build-ios` (PLT-16a/b) and kit
  `native-deps`; `lockdiff` flags added native artifacts (PLT-15c); app Gradle/Xcode project files are gate paths
  until PLT-14e (§3.1–3.3, §4, §6, §7.11).
- **SE-113:** PLT-55 proves itself with an existing kit channel; the `bmgr` test stays in PLT-20, which needs PLT-55.
- **SE-114:** `system-events` uses a non-Play image with `adb root` and real triggers; PLT-45 proves each event
  reaches the receiver on the runner image (§4).
- **SE-115:** PLT-11 lands before UNT-3 (units UNT-3/UNT-11 need it).
- **ARC-72:** `apps.yaml` = `{repo, state}`; the pubspec `ref` is the only kit-SHA record; `sync` refuses
  downgrades; fan-out skips `ahead` repos (§1 step 6, §3.3 rules 1/1a, PLT-6, PLT-14c, PLT-15a/b).
- **ARC-73:** `TrashRetention` moved to `serenity_time`; `RecentlyDeletedList`/`MissingMediaGroup` take labels as
  parameters; core supplies the labels and `RecentlyDeletedSection` (§2, §2.3, §5 W7, §7.9, PLT-39b).

## Change log, round-3 review fixes (2026-12-25)

Fixes for the round-3 majors and the reviewers' notes; full table in `reviews/round3/resolution.md`.
- **SEC-31** (made inline in the workflows `ci.yml`, running no kit code, in round 4): `serenity_tool kit-ancestry`, the one online step in `ci.yml`, fails unless the `serenity_*` ref is kit
  `main` or an ancestor of it; `sync --kit` refuses non-main SHAs (`--candidate` only for `downstream`); refs must be
  full SHAs (§3.2, §3.3 rule 1a, §4, §7.11, PLT-15b).
- **SE-116 / ARC-74:** every `android_app_dependencies` entry has a required `when` (`plugin`, `serenity_yaml`,
  `apps`); desugaring is derived from `flutter_local_notifications` (the `notify` capability) and also writes
  `isCoreLibraryDesugaringEnabled`; junit from `tests.android_unit` (§3.1, §3.2, §6 table and managed files, PLT-14e,
  PLT-35a).
- **SE-117:** the Runner pbxproj is check-only: no remote SwiftPM reference, no local one but Flutter's generated
  package; `sync` never writes it (§3.2, §6, §7.11, PLT-14e).
- **SE-118:** committed `native-deps.lock` built from `native-probe/` (every kit package and app-direct plugin);
  `lockdiff` diffs it from git, no artifacts (§1 tree, §3.3, §4, §7.11, PLT-15c).
- **SE-119:** the tree-shaking step compares with a control baseline from the unmodified template app,
  `workflows/tree-shake-baseline.json`, keyed by Flutter version (§4, PLT-49c; pdf-tools §8.7, PDF-E0). Moved to
  kit's `tree-shake-baseline.json` in round 4.
- **Architect notes:** `downstream` syncs to the PR's merge ref; only a kit PR sets `apps.yaml` `state: released`, and
  `state` gates nothing (§3.3); `TrashRow` and the label types are defined in `serenity_ui` (§2.3, §5 W7, PLT-39b).
- **UX note:** `RecentlyDeletedLabels.deletedDaysAgo` and `MissingMediaLabels.groupTitle` are `String Function(int)`
  with ICU plurals in en/pt/es (§5 W7, PLT-39b).
- **Security hand-off:** Play Billing transitive-GMS verify in PLT-13b with an exclude-then-allow fallback through
  `forbidden_native_exceptions`; PLT-16a asserts units passes (§3.1, §3.3, Not verified).

## Change log, round-4 review fixes (2026-12-25)

All four round-4 questions and both engineer notes were accepted with the reviewers' recommended answers, so none is
left for the maintainer; table in `reviews/round4/resolution.md`.
- **Architect Q1:** the tree-shake baseline moved to kit `tree-shake-baseline.json` (gate path), regenerated in the
  PR that bumps Flutter and checked by a kit job; `build-android.yml` reads it from the pinned kit (§1, §3.3, §4,
  §7.11, PLT-49c; pdf-tools §8.7, PDF-E0).
- **Architect Q2:** `native-probe` is a kit workspace member resolving from the kit lock; `sync` writes its
  `android/`/`ios/` with every capability and every `forbidden_native_exceptions` entry (§1, §3.3, PLT-15c).
- **Security Q1:** the kit ancestry step is inline in the workflows `ci.yml`, before `pub get`, runs no kit code,
  checks pubspec refs and lock `resolved-ref`s and fails on any non-zero exit; fixture with a patched tool (§3.2, §4,
  §7.11, PLT-15b).
- **Security Q2:** an `allow` entry enforces `via` on every path to the artifact (§3.1, §3.3, PLT-16a).
- **Engineer notes:** `xcodebuild -resolvePackageDependencies` in `native-deps`; SwiftPM binary targets recorded from
  `swift package dump-package` (§3.3, PLT-15c, Not verified).
