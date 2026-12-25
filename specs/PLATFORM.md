# PLATFORM.md: the shared platform for all 20 serenityapps

Status: draft v2 (round 2), 2026-12-25, by the software-architect role. Final word on shared code, versions and CI
(supersedes the "tentative" platform notes in `_BRIEF.md`). App specs name the shared APIs they use from here;
where an app spec needs something this file doesn't have, the app spec says so and this file gets a PLT item.
Round 2 reconciled the 20 app specs' requests: every decision is in "Change log, round 2" at the end.

Facts checked on 2026-12-25 are linked. Package versions, publishers and licences come from the pub.dev API
(`/api/packages/<name>`, `/publisher`, `/score`) on that date; plugin manifest permissions come from reading each
plugin's `android/src/main/AndroidManifest.xml` in its pub.dev archive. Things not verified are marked **(verify)**.

Contents: 1 repo map · 2 capability packages · 3 one version set · 4 workflows · 5 design system ·
6 app template · 7 shared policies · 8 plan items · 9 questions · 10 gh commands · not verified · change log, round 2.

---

## 1. Repo and package map

### Decision: one shared-code monorepo, `serenityapps/kit`, released as one version

All shared Dart/Flutter packages live in a new repo **`kit`** as a [Dart pub workspace](https://dart.dev/tools/pub/workspaces)
(native since Dart 3.6; we're on Dart 3.14.4). No melos: the workspace gives one resolution and one lockfile, and the
few multi-package chores (`test each package`) are a 30-line script in `serenity_tool`. Every package in `kit` has the
same version number and moves together; **a platform release is one `kit` commit**.

`workflows` stays a separate repo (it exists, holds YAML only, and reusable workflows must sit in a repo's
`.github/workflows/`), but its blessed SHA is recorded inside `kit/platform.yaml`, so one kit SHA still identifies
the whole platform: code, third-party versions, Flutter version and CI.

```
serenityapps/
  kit/                         # NEW. pub workspace, lockstep version (0.3.0 at migration)
    pubspec.yaml               # workspace root: lists packages/*
    pubspec.lock               # THE org-wide version set (one resolution of everything below)
    platform.yaml              # Flutter/Dart/Android/iOS versions, workflows SHA, app allowlist
    apps.yaml                  # app repos that receive platform bump PRs
    CHANGELOG.md               # one changelog, sections per package, "Migration" notes
    packages/
      serenity_time/           # foundation, pure Dart: Clock, SegmentClock, DayKey/DailySeries, Recurrence
      serenity_text/           # foundation, pure Dart: number parse/format, search folding, CSV, URL inspection
      serenity_ui/             # design system (from design-system repo, history kept)
      serenity_core/           # app shell + plumbing (from app-core repo, history kept)
      serenity_test/           # golden + a11y harness, shared fakes (dev dependency)
      serenity_tool/           # CLI: platform check, sync, policy, store metadata (dev dependency)
      serenity_permissions/    # runtime permission service + PermissionGate UI
      serenity_sensors/        # orientation, gravity, heading (native on both platforms, no plugin)
      serenity_camera/         # preview, torch, zoom, exposure, freeze, capture, frame stream
      serenity_barcode/        # barcode decode/encode (zxing-cpp via flutter_zxing)
      serenity_mic/            # mic PCM/level streams, crash-safe recording to file
      serenity_audio/          # low-latency playback, cue scheduling, generated audio, TTS, background playback
      serenity_notify/         # local notifications, scheduling, exact alarms, system-change handling
      serenity_db/             # sqflite + migrations + export/import of tables + background open
      serenity_files/          # photo picker, incoming share/open-with, save as, gallery, work dirs
      serenity_image/          # inspect/resize/strip metadata/perspective/filters
      serenity_pdf/            # PDF read/render/compose/create/stamp
      serenity_homewidget/     # home-screen widget data bridge
      serenity_versions/       # resolution probe: lists app-only third-party deps (no code)
    catalog/                   # component catalog app (workspace member, never shipped)
  workflows/                   # reusable workflows only (exists)
  app-template/                # template repo (exists, already `is_template: true`)
  roadmap/  .github/           # unchanged
  <19 app repos> + units
  design-system/  app-core/    # ARCHIVED after migration (old SHAs stay fetchable)
```

Package names stay `serenity_ui` and `serenity_core`, so app imports don't change.

### Why this beats keeping separate repos

| Concern | Separate repos (today) | `kit` monorepo |
| --- | --- | --- |
| Pins per app | One SHA per shared repo (2 today, ~15 with capability packages) | One SHA |
| Skew between shared packages | Already happened (G2: units on ds v0.2, core/template on v0.1; adding core to units would fail `pub get`) | **Impossible.** Siblings depend on each other by `path:`; pub resolves them from the same git checkout. Tested locally with Flutter 3.50.4: an app pinning `serenity_core` at SHA A and `serenity_ui` at SHA B fails resolution with "version solving failed" |
| One version set | Each repo has its own lock; nothing ties them | The workspace `pubspec.lock` resolves every package and every plugin together: that *is* the org version set |
| Cross-package change (e.g. new ds component used by core) | 2 PRs, 2 SHAs, then bump core's pin to ds, then apps | 1 PR |
| CI | Per repo, copies drift (G3) | One kit CI |
| Tags | Build session can't push tags | Not needed for pinning; CI creates a `vX.Y.Z` release for humans |

Verified locally (Flutter 3.50.4 / Dart 3.14.4, `/tmp/wstest`): workspace members with `resolution: workspace` and
`path: ../sibling` dependencies resolve correctly when an app consumes them as
`git: {url, ref: <sha>, path: packages/<name>}`, both when the app lists the sibling and when it only gets it
transitively. The lockfile records `source: git`, `path`, `resolved-ref`.

How an app depends on the kit (every `serenity_*` entry carries the same `ref`):

```yaml
environment:
  sdk: ^3.14.0
  flutter: 3.50.4          # exact; pub enforces it for root packages with language ≥3.9 (tested: 3.50.3 fails)
dependencies:
  serenity_core:
    git: {url: https://github.com/serenityapps/kit, ref: <kit-sha>, path: packages/serenity_core}  # kit 0.3.0
  serenity_ui:
    git: {url: https://github.com/serenityapps/kit, ref: <kit-sha>, path: packages/serenity_ui}    # kit 0.3.0
dev_dependencies:
  serenity_test:
    git: {url: https://github.com/serenityapps/kit, ref: <kit-sha>, path: packages/serenity_test}
  serenity_tool:
    git: {url: https://github.com/serenityapps/kit, ref: <kit-sha>, path: packages/serenity_tool}
```

Dependency layers (enforced by `serenity_tool policy`; round 2 added the foundation layer):
1. **Foundation** `serenity_time`, `serenity_text`: pure Dart (no `package:flutter`), depend only on the Dart SDK and
   pure-Dart allowlisted packages (`intl`, `timezone`, `meta`); every layer below may import them.
2. **`serenity_ui`**: imports foundation only.
3. **`serenity_core`**: imports ui + foundation.
4. **Capability packages**: import core, ui, foundation and `serenity_permissions`; never each other otherwise.
   A type two capability packages must share (e.g. `LumaFrame` from camera to barcode, `PickedFile` from files to
   image/pdf) lives in core.
5. **Apps** import anything above; nothing imports an app. `serenity_test` and `serenity_tool` are dev-only.

### Migration plan from today's repos

1. **Maintainer:** create `kit` (command in §10) and the platform bot (§3.5). One sitting, ~15 minutes.
2. **PLT-2:** import history: `git subtree add --prefix=packages/serenity_ui https://github.com/serenityapps/design-system main`,
   same for `app-core` → `packages/serenity_core`. Add the workspace root, switch `serenity_core`'s
   `serenity_ui` dependency to `path: ../serenity_ui`, set every package to `version: 0.3.0`,
   `environment: {sdk: ^3.14.0, flutter: 3.50.4}`, `resolution: workspace`. Commit `platform.yaml` v1.
3. **PLT-3/4:** kit CI through `workflows`; `serenity_tool check` exists.
4. **PLT-5:** units and app-template switch to kit git dependencies at one SHA (fixes G2 for good).
   Backlog items that targeted `ds`/`core` (G2, G6, G4, B1–B4, B10) now target `kit`.
5. **Maintainer:** archive the old repos (§10). Archived repos stay readable, so any old SHA still resolves.
   Before archiving, PLT-5 adds a README line "Moved to serenityapps/kit/packages/…".
6. Remove `SHARED_PINS.md` from ENGINEERING §13.2 in favour of "latest kit release" (PLT-6 edits ENGINEERING/DECISIONS).

---

## 2. Capability packages

Rule: a capability package exists only if 2+ approved apps use it, and it wraps plugins so apps never import those
plugins directly. Plugins that only one app needs go in that app (listed in `platform.yaml` `app_direct_dependencies`
and in `serenity_versions` so they're still part of the one version set). Each package exports one library
`lib/serenity_<x>.dart`, plus `lib/testing.dart` with fakes of its interfaces (ENGINEERING §3 amended: a second,
test-only library is allowed). Every fallible call returns `Result<T>`; streams are broadcast and closed by
`dispose()`. No package declares Android permissions in its own manifest; apps declare them from `serenity.yaml`
through `serenity_tool sync` (§6), and manifest entries third-party plugins add that we don't use are removed with
`tools:node="remove"` in the managed manifest block.

**Keeping `serenity_core` from becoming a dumping ground (round 2).** Pure logic that several apps share but that has
nothing to do with the app shell goes into two small *foundation* packages instead of core:
- `serenity_time` (pure Dart): `Clock`, `SegmentClock`, calendar days (`DayKey`, `DailySeries`, `SeriesStats`,
  `PeriodWindow`) and schedules (`Recurrence`). 7 apps.
- `serenity_text` (pure Dart): `LocaleNumberParser`, `SignificantFormatter`, `foldForSearch`, `CsvWriter`,
  `UrlInspector` + `Punycode`. 12 apps (and core itself, for `SafeLauncher`).

Foundation packages import no Flutter and only pure-Dart allowlisted packages (`intl`, `timezone`, `meta`), so they
test with `dart test` and can be imported by every layer (§1). Core keeps only app plumbing: architecture, storage,
shell, supporter, links, sharing/clipboard, lifecycle, jobs, and the few data types capability packages must share
(`PickedFile`, `LumaFrame`).

### 2.1 App × package matrix

| App | time | text | permissions | sensors | camera | barcode | mic | audio | notify | db | files | image | pdf | homewidget | app-only plugins / native code |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| units | | ● | | | | | | | | | | | | | |
| compass | | ● | ○ | ● | | | | | | | | | | | location MethodChannel (only if compass Q1) |
| level | | ○ | | ● | | | | | | | | | | | Android screen-density MethodChannel |
| magnifier | | | ● | | ● | | | | | | ● | | | | Quick Settings tile service |
| qr | | ● | ● | | ● | ● | | | | ● | ● | | | | native actions (Wi-Fi, contact, event) |
| sound-meter | | ● | ● | | | | ● | | | | | | | | |
| interval-timer | ● | | | | | | | ● | | ● | | | | | |
| focus-timer | ● | ● | ● | | | | | ● | ● | ● | | | | | |
| metronome | | | | | | | | ● | | ● | | | | | |
| tuner | | | ● | | | | ● | ● | | | | | | | |
| white-noise | ● | | | | | | | ● | | | | | | | |
| voice-recorder | | ● | ● | | | | ● | ● | | ● | ● | | | | flutter_foreground_task; just_audio only if VR-0 picks it |
| image-resizer | | | | | | | | | | | ● | ● | | | |
| habits | ● | ● | ● | | | | | | ● | ● | | | | ● | |
| steps | ● | ● | ● | | | | | | | ● | | | | ● | native step counter + `health` FGS (~300 Kotlin, ~120 Swift) |
| water | ● | ● | ● | | | | | | ● | ● | | | | ● | |
| bill-split | | ● | ● | | ● | ● | | | | ● | ● | | | | |
| pdf-tools | | | | | | | | | | | ● | ● | ● | | 3 OFL handwriting fonts |
| meds | ● | ● | ● | | | | | | ● | ● | | | | | local_auth, pdf; Noto Sans (OFL); recents-preview hiding |
| doc-scanner | | | ● | | ● | | | | | | ● | ● | ● | | |

● uses · ○ optional (the app spec decides; the package exists anyway). Every app uses `serenity_core`, `serenity_ui`,
`serenity_test`, `serenity_tool`. Users per package: time 7, text 12, permissions 13, sensors 2, camera 4, barcode 2,
mic 3, audio 6, notify 4, db 10, files 7, image 3, pdf 2, homewidget 3. interval-timer, metronome and white-noise need
no `serenity_permissions`: their only notification is the media-session one, which Android 13+ exempts from
`POST_NOTIFICATIONS` (§7.1).

### 2.2 Wrapped third-party plugins (all checked against ENGINEERING §13.1)

| Plugin | Version (Dec 25) | Publisher (verified) | Licence | Last release | GMS / ML Kit / Firebase | Network | Manifest permissions it adds | Used by |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| [permission_handler](https://pub.dev/packages/permission_handler) | 13.1.1 | baseflow.com | MIT | 2026-12-07 | no | no | none (app declares); iOS: compiled in per `Info.plist` key under SwiftPM | permissions |
| [camera](https://pub.dev/packages/camera) (+ camera_android_camerax 0.7.6+5) | 0.12.2 | flutter.dev | BSD-3 | 2026-10-27 | no (CameraX) | no | CAMERA, **RECORD_AUDIO, WRITE_EXTERNAL_STORAGE** → removed in managed manifest | camera |
| [flutter_zxing](https://pub.dev/packages/flutter_zxing) | 4.2.0 | khoren.dev | MIT (zxing-cpp Apache-2.0) | 2026-12-09 | no ML Kit, no GMS | `readBarcodeImageUrl` exists, never called | none | barcode (round 2: moved from qr-only) |
| [record](https://pub.dev/packages/record) (record_android 2.3.0) | 7.2.0 | cow-level.ovh | BSD-3 | 2026-11-11 | no | no | RECORD_AUDIO | mic |
| [flutter_soloud](https://pub.dev/packages/flutter_soloud) | 5.6.1 | marcobavagnoli.com | MIT (SoLoud core zlib; bundled third-party sources vary **(verify in PLT-30 licence audit)**) | 2026-12-19 | no | no (only `loadUrl`, never called) | none | audio |
| [audio_session](https://pub.dev/packages/audio_session) | 0.2.4 | ryanheise.com | MIT | 2026-06-29 | no | no | none | audio |
| [audio_service](https://pub.dev/packages/audio_service) | 0.18.19 | ryanheise.com | MIT | 2026-06-29 | no | no | none in plugin; app adds WAKE_LOCK, FOREGROUND_SERVICE, FOREGROUND_SERVICE_MEDIA_PLAYBACK, service, receiver; MainActivity must extend `AudioServiceActivity` | audio (background playback) |
| [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications) | 23.2.0 | dexterx.dev | BSD-3 | 2026-12-15 | no | no | VIBRATE, POST_NOTIFICATIONS | notify |
| [timezone](https://pub.dev/packages/timezone) | 0.11.2 | tools.dart.dev | BSD-2 | 2026-10-12 | no | no | — (pure Dart) | time, notify |
| [flutter_timezone](https://pub.dev/packages/flutter_timezone) | 5.1.1 | wolverinebeach.net | Apache-2.0 | 2026-10-03 | no | no | none | notify (device zone name) |
| [sqflite](https://pub.dev/packages/sqflite) (+ sqflite_common_ffi 2.4.8 dev) | 2.4.8 | tekartik.com | BSD-2 | 2026-12-18 | no | no | none | db |
| [image_picker](https://pub.dev/packages/image_picker) | 1.2.4 | flutter.dev | Apache-2.0/BSD-3 | 2026-10-06 | no (Android Photo Picker, PHPicker; a disabled GMS module-dependency manifest hint, not a library) | no | none | files |
| [receive_sharing_intent](https://pub.dev/packages/receive_sharing_intent) | 1.9.0 | kasem.dev | Apache-2.0 | 2026-06-24 | no | no | none (app adds intent filters; iOS share extension target) | files (files and text) |
| [gal](https://pub.dev/packages/gal) | 3.0.2 | midoridesign.studio | BSD-3 | 2026-12-15 | no | no | none (app adds `WRITE_EXTERNAL_STORAGE` maxSdk 28; iOS `NSPhotoLibraryAddUsageDescription`) | files (`GallerySaver`) |
| [image](https://pub.dev/packages/image) | 4.14.0 | taosengine.com | MIT | 2026-12-23 | no | no | — (pure Dart) | image |
| [flutter_image_compress](https://pub.dev/packages/flutter_image_compress) | 2.5.1 | fluttercandies.com | MIT | 2026-07-25 | no | no | none | image |
| [pdfrx_engine](https://pub.dev/packages/pdfrx_engine) + [pdfium_flutter](https://pub.dev/packages/pdfium_flutter) | 0.11.0 / 0.4.4 | espresso3389.jp | MIT; PDFium BSD-3 **(verify)** | 2026-12 | no | depends on `http` for `openUri` only; we never call it and release builds have no INTERNET permission. PDFium binaries are **downloaded at build time** (Android: bblanchon/pdfium-binaries, checked by `verifyPdfiumArchive`; iOS: XCFramework via SwiftPM with a pinned checksum) | none | pdf |
| [home_widget](https://pub.dev/packages/home_widget) | 0.11.0 | antonborri.es | BSD-3 | 2026-12-14 | no | no | none | homewidget |
| [wakelock_plus](https://pub.dev/packages/wakelock_plus) | 1.8.2 | fluttercommunity.dev | BSD-3 | 2026-10-22 | no | no | none | core (`ScreenAwake`) |
| [share_plus](https://pub.dev/packages/share_plus) | 13.3.1 | fluttercommunity.dev | BSD-3 | 2026-10-01 | no | no | none | core (`ShareService`) |
| [file_selector](https://pub.dev/packages/file_selector) | 1.1.0 | flutter.dev | BSD-3 | 2025-11-21 | no | no | none | core (`DocumentPicker`, import) |
| [in_app_purchase](https://pub.dev/packages/in_app_purchase) | 3.3.2 | flutter.dev | BSD-3 | 2026-12-10 | Play Billing Library (not GMS; pre-approved) | store only | Billing lib adds `com.android.vending.BILLING` **(verify with aapt2 in PLT-16)** | core (supporter) |
| shared_preferences, path_provider, url_launcher, intl | 2.5.6, 2.1.7, 6.3.3, 0.20.3 | flutter.dev / dart.dev | BSD-3 | 2026 | no | no | none | core (`intl` also text) |

**`serenity_sensors` wraps no plugin** (round 2): it is native on both platforms (§2.3). `sensors_plus` is dropped.

App-only plugins (in `serenity_versions`, not wrapped):

| Plugin | Version | Publisher | Licence | Notes | App |
| --- | --- | --- | --- | --- | --- |
| [flutter_foreground_task](https://pub.dev/packages/flutter_foreground_task) | 11.0.3 | pravera.me | MIT | Supports Android 14 `microphone` type. Its manifest adds FOREGROUND_SERVICE, WAKE_LOCK, **RECEIVE_BOOT_COMPLETED**, POST_NOTIFICATIONS → app removes RECEIVE_BOOT_COMPLETED. | voice-recorder |
| [local_auth](https://pub.dev/packages/local_auth) (+ local_auth_android 2.4.0) | 3.0.4 (2026-12-15) | flutter.dev | BSD-3 | system biometrics/PIN for the app lock; adds `USE_BIOMETRIC`; needs `MainActivity : FlutterFragmentActivity` (sync, §6) | meds |
| [pdf](https://pub.dev/packages/pdf) | 3.14.0 (2026-12-18) | nfet.net | Apache-2.0 | pure Dart text-PDF layout for the doctor report (pdfrx can't lay out text); deps xml, bidi, image, crypto, archive, barcode, vector_math, path_parsing; no network. Must resolve with `image` 4.14.0 in the kit lock **(verify in PLT for meds)**. Moves into `serenity_pdf` as `PdfReportBuilder` if a second app needs text PDFs | meds |
| [just_audio](https://pub.dev/packages/just_audio) | 0.10.6 (2026-06-29) | ryanheise.com | Apache-2.0/MIT | **Conditional:** added to the allowlist only by the VR-0 ADR PR if SoLoud fails as a long-file player (memory or pitch). It then implements kit's `FilePlayer` inside voice-recorder. 12-month rule turns in June 2027: watch | voice-recorder |

Rejected: `mobile_scanner` (ML Kit on Android), `zxing2` (last release 2025-06-06, fails the 12-month rule),
`flutter_compass` (last release 2024-11-17, stale), `sensors_plus` (round 2: its iOS magnetometer is the raw,
uncalibrated `CMMotionManager.startMagnetometerUpdates` stream, read in its `FPPStreamHandlerPlus.swift`; heading must
come from native fusion on both platforms anyway, so the plugin adds nothing), `geolocator` (Android implementation
depends on Play services location **(verify at compass Q1)**), `syncfusion_flutter_pdf` (commercial licence), `pdfrx`
widgets package (pulls `material_ui`; we use `pdfrx_engine` directly), `pedometer` (steps writes its own native
code, so no CoreMotion pedometer symbols or ACTIVITY_RECOGNITION leak into other apps), `just_audio` as the kit
engine (`flutter_soloud` covers playback, sample-accurate scheduling and generated PCM in one engine; just_audio is
only a conditional single-app file player, above), `flutter_tts` (one call, native `SpeechRenderer` is under 200
lines per platform, and its last release turns 12 months old in Jan 2027), `punycode` (last release 2021-02-25, no
verified publisher; RFC 3492 decoding is ~80 lines in `serenity_text`), `fftea` (unverified publisher, stale; tuner
writes its FFT), `opencv_dart` (deferred: size; doc-scanner's fallback with an ADR), `melos` (not needed with pub
workspaces).

### 2.3 Package APIs

Signatures are the target interface; names may change in review, shapes shouldn't.

**`serenity_time`** (foundation, pure Dart; deps `timezone`, `meta`). Users: interval-timer, focus-timer, white-noise
(`SegmentClock`); habits, steps, water, meds (+ focus-timer stats if it adopts them) (days); habits, water, meds
(`Recurrence`); every package that needs time (`Clock`).
```dart
abstract interface class Clock { DateTime now(); Stopwatch stopwatch(); }   // SystemClock; FakeClock in testing.dart

// One timer engine for all timers (round-1 `Countdown` is a one-segment SegmentClock and no longer exists).
@immutable class Segment { const Segment({required this.duration, required this.tag}); final Duration duration; final Object tag; }
class SegmentClock {                        // plain Dart: streams, not ChangeNotifier; view models adapt
  SegmentClock({required Clock clock, required List<Segment> segments, Duration tick = const Duration(milliseconds: 250)});
  void start(); void pause(); void resume(); void stop();
  void skip(); void back();                 // back: start of segment, or previous if < 2 s in
  void extend(Duration d);                  // adds to the current segment
  ClockPosition get position;               // from a monotonic Stopwatch while the process lives
  ClockPosition positionAt(DateTime wall);  // pure; restore and planning
  Iterable<Boundary> boundariesFrom(ClockPosition p);   // for cue plans and notification plans
  Stream<ClockPosition> get ticks;          // UI only; never drives audio
  Stream<int> get segmentChanges;           Stream<ClockState> get states;
  ClockSnapshot snapshot();                 // JSON-able; wall anchor used only after process death
  static SegmentClock restore(ClockSnapshot s, {required Clock clock, required List<Segment> segments});
  void dispose();
}

// Calendar days (DST-safe; local calendar dates, never instants)
class DayKey implements Comparable<DayKey> {
  factory DayKey.fromLocal(DateTime local); factory DayKey.fromInstant(DateTime utc, tz.Location loc);
  DayKey plusDays(int n); DayKey weekStart(int firstWeekday); String toIso();   // 'YYYY-MM-DD'
}
class DailySeries<T> { /* sparse DayKey → T; range(from, to, {T? fill}) */ }
class SeriesStats { /* total, meanOfNonEmpty, best, daysMeeting(goal) over a DailySeries<num> */ }
class PeriodWindow { /* week | month | year containing a DayKey; previous(), next(), days */ }

// Schedules → occurrences (feeds serenity_notify's RollingScheduler; the scheduler never sees a Recurrence)
sealed class Recurrence {   // DailyTimes(times, weekdays) | TimesPerWeek(n, weekdays) | EveryNDays(n, anchor, times)
                            // | IntervalWindow(start, end, every, weekdays); toJson()/fromJson()
  Iterable<DateTime> occurrences(DateTime from, DateTime to, tz.Location loc);  // DST gap → shifted forward (02:30 → 03:00);
}                                                                                // overlap → fires once
```

**`serenity_text`** (foundation, pure Dart; deps `intl`, `meta`). Users: units, compass, level(○), qr, sound-meter,
focus-timer, voice-recorder, habits, steps, water, bill-split, meds; core (`SafeLauncher`).
```dart
class LocaleNumberParser {                  // forgiving: grouping/decimal per locale, spaces, unicode minus, "1/2"
  LocaleNumberParser(String locale);
  NumberParse parse(String input);          // Ok(value, readAs?) | Invalid(reason); readAs set when a separator was read as grouping
}
class SignificantFormatter { SignificantFormatter(String locale); String format(double v, {Precision p = const Precision.auto()}); }
String foldForSearch(String s);             // lowercase + diacritics removed (table-driven) + whitespace collapsed
class CsvWriter {                           // RFC 4180 quoting; cells starting with = + - @ TAB CR are prefixed with '
  CsvWriter(List<String> header); void row(List<Object?> cells); String build();   // numbers locale-free ('.' decimal)
}
abstract final class Punycode { static String? decodeLabel(String xnLabel); }      // RFC 3492, tested with its vectors
class UrlInspector {                        // pure; never resolves or fetches anything
  UrlReport inspect(Uri u);                 // host (decoded), warnings: punycode(+mixed script), userinfo, ipHost, http,
}                                           // shortener (list passed in by the app), port, overlong/bidi/control, blockedScheme
```

**`serenity_core`** (existing, grows). Used by all apps. Imports `serenity_ui`, `serenity_text`, `serenity_time`.
- Architecture: `Result<T>` (`Ok`/`Error`), `Command0<T>`, `Command1<T, A>`, `ViewModelHost<T>`, `AppScope`,
  `Log`, `installErrorHandlers()` (G6). Re-exports `Clock` from `serenity_time`.
- Storage: `KeyValueStore` on `SharedPreferencesWithCache`, setters return `Future<Result<void>>` (G29).
  `KeyValueStore.deviceLocal()`: a second store **excluded from backups on both platforms** for per-device values
  (level calibration and ruler scale, sound-meter offset). Android: a separate prefs file excluded by the managed
  backup rules; iOS: a JSON file in Application Support marked `isExcludedFromBackup` (~15 lines of Swift in core).
  Backup rules exclude whole files, so per-key exclusion isn't possible; this store is the mechanism.
- Shared data types: `PickedFile` (path, name, mime, length; produced by files/core pickers, consumed by image/pdf),
  `LumaFrame` (Y plane bytes, width, height, rowStride, rotation, timestamp; produced by camera, consumed by barcode
  and app detectors). They live here because capability packages don't import each other.
- Export/import: `ExportEnvelope` (§7.4), `ExportService.share(envelope, {CsvWriter? csv})`,
  `ImportService.pick() → Result<ExportEnvelope>`, `EnvelopeMigrator` interface the app implements.
- `DocumentPicker.pick(List<String> mimes, {bool multiple}) → Result<List<PickedFile>>` (file_selector; the one
  document picker; `ImportService` uses it).
- `ShareService`: `shareText(String)`, `shareFile(ShareFile)`, `shareFiles(List<ShareFile>)` (`ShareFile` = bytes or
  path, mime, suggested name) on share_plus.
- `ClipboardService.copy(String) → Result<void>` (never reads the clipboard; ENGINEERING §18).
- `LiveSourceLifecycle`: stops a live source (camera, mic, sensors) on `paused`/`hidden`, restarts on `resumed`,
  debounces rapid toggles.
- `JobRunner<I, O>`: runs items through an async step; progress stream, cancellation token, per-item `Result`,
  concurrency 1–2, `ScreenAwake` while running. `UndoableList<T>`: move/insert/remove/replace with bounded undo/redo
  and a change stream.
- Shell: `SerenityShell`, `SettingsScreen.build(sections)` (Appearance, Haptics, Support/Rate/Restore, Help/tips,
  About, Licences, Privacy, Diagnostics), `AboutInfo` (version from `--dart-define=SERENITY_VERSION`).
- Supporter: `SupporterStore` + `InAppPurchaseSupporterStore`, `SupportPromptPolicy` (§7.5), `SupportCard` UI.
- Links: `SafeLauncher.open(Uri u, {bool untrusted = false, Set<String> allowedSchemes = defaultSchemes, bool
  confirmed = false})`, policy in §7.7; `StoreLinks`.
- Device: `ScreenAwake` (wakelock_plus; `keepOnWhile(Listenable)`), `Haptics` (`selection()`, `success()`,
  `warning()`, `error()`, `tick()`).
- l10n: `CoreLocalizations` (shared strings in every shipped locale).

**`serenity_permissions`**. Users: compass(○), magnifier, qr, sound-meter, focus-timer, tuner, voice-recorder,
habits, steps, water, bill-split, meds, doc-scanner.
```dart
enum SerenityPermission { camera, microphone, notifications, exactAlarm, activityRecognition,
                          locationApproximate /* compiled in only if compass Q1 = yes */ }
enum PermissionState { granted, denied, permanentlyDenied, restricted, notNeeded }
abstract interface class PermissionService {
  Future<PermissionState> status(SerenityPermission p);   // never prompts
  Future<PermissionState> request(SerenityPermission p);  // prompts (exactAlarm opens the system page)
  Future<void> openAppSettings();
  Stream<void> get resumed;
}
class PermissionGate extends StatefulWidget { /* permission, rationale, child, degradedBuilder */ }  // uses PermissionCard (W3)
```

**`serenity_sensors`** (native, no plugin). Users: compass, level.
```dart
abstract interface class OrientationSource {
  Stream<Orientation> get orientation;   // pitch, roll (deg), smoothed gravity; relative to the screen's current top
  Stream<Vector3> get rawGravity;        // unsmoothed gravity (level Hold averages it once)
  Stream<Heading> get heading;           // errors: SensorUnavailable (typed), never a silent stop
  Future<SensorAvailability> availability();
  void setRate(SensorRate rate);         // ui (≈60 Hz) | economy
}
class Heading { final double magneticDegrees; final HeadingAccuracy accuracy;   // high | medium | low | unreliable
  final double fieldMicroTesla; final PointingAxis axis; }                     // screenTop | backCamera (auto with hysteresis)
class CircularSmoother { /* angle low-pass with unwrapping */ }   class Hysteresis { /* enter/exit thresholds */ }   // pure Dart
```
Native (~250 lines Kotlin, ~150 Swift, in `serenity_sensors/android` and `/ios`): Android `TYPE_ROTATION_VECTOR` with
`onAccuracyChanged`, `TYPE_GRAVITY` when present (else accelerometer low-pass), fallback `getRotationMatrix` from
accelerometer + (calibrated) magnetometer when no rotation vector exists; remap by `Display.getRotation`. iOS
`CMMotionManager` device motion with `.xMagneticNorthZVertical` (heading, gravity, `magneticField.accuracy`, field
magnitude), remapped by interface orientation. Display-rotation handling lives here so no consumer gets landscape
wrong. True north (WMM, declination) is compass logic and stays in compass; the tuner keeps its own needle smoothing.

**`serenity_camera`**. Users: magnifier, qr, bill-split, doc-scanner.
```dart
abstract interface class CameraSession {
  static Future<Result<CameraSession>> open({Lens lens = Lens.back, CaptureQuality quality = CaptureQuality.high,
      FrameOptions? frames});                       // FrameOptions(analysisSize: s640x480 | s1280x720 | s1920x1080, maxFps)
  Widget preview({BoxFit fit, Widget? overlay});
  Future<Result<void>> setTorch(bool on);  bool get hasTorch;  Stream<bool> get torchState;   // system may switch it off
  ZoomRange get zoomRange;                 Future<Result<void>> setZoom(double level);
  ExposureRange get exposureRange;         Future<Result<void>> setExposureOffset(double ev);
  Future<Result<void>> freeze();           Future<Result<void>> unfreeze();
  Future<Result<void>> focusAt(Offset normalized, {bool lock = false});
  Future<Result<void>> lockExposure(bool lock);
  Future<Result<CapturedImage>> capture();  // full-res, orientation-corrected JPEG (orientation tag 1) + orientation reported
  Stream<LumaFrame> get frames;             // only when opened with FrameOptions; throttled; rotation-aware
  FrameGeometry get frameGeometry;          // frame ↔ preview mapping (rotation, crop, mirroring) for overlays and corners
  Future<void> dispose();                   // auto-pauses on background through LiveSourceLifecycle
}
// testing.dart: FakeCameraSession(fixture: ImageProvider, frames: [...], script: busy | noTorch | noZoom | fails)
```
Wraps `camera` with audio disabled. Captures carry no location EXIF: camera apps hold no location permission, so the
platform writes none (checked on both reference phones when PLT-22 lands; doc-scanner and image-resizer also run
`stripMetadata` on export). Magnifier filters stay in magnifier; overlays are in `serenity_ui`.

**`serenity_barcode`** (new, round 2). Users: qr, bill-split.
```dart
abstract interface class BarcodeReader {    // zxing-cpp via flutter_zxing, decoding off the UI isolate
  Future<Result<List<Barcode>>> decodeFrame(LumaFrame f, {Set<BarcodeFormat>? formats, bool tryHarder = true, bool tryInvert = true});
  Future<Result<List<Barcode>>> decodeImage(Uint8List encoded, {Set<BarcodeFormat>? formats});
}
class Barcode { final String? text; final Uint8List? bytes; final BarcodeFormat format;
  final List<Offset>? corners;              // frame coordinates; map with CameraSession.frameGeometry
  final BarcodeContent content; }           // our sealed types (Wifi, Contact, Event, Geo, Phone, Sms, Email, Url, Text, Binary)
                                            // mapped from flutter_zxing's parsers, so apps never import flutter_zxing types
abstract interface class BarcodeWriter {
  Result<BitMatrix> encode(String text, {BarcodeFormat format = BarcodeFormat.qr, QrEcc ecc = QrEcc.low});
  Uint8List toPng(BitMatrix m, {int scale = 8, int quietZone = 4});  String toSvg(BitMatrix m, {int quietZone = 4});
}
class BitMatrix { final int width, height; bool isSet(int x, int y); }   // shown with serenity_ui CodePreview
```
Payment payloads specific to one app (qr's Pix EMV parser) stay in that app.

**`serenity_mic`**. Users: sound-meter, tuner, voice-recorder.
```dart
abstract interface class MicInput {
  Future<Result<MicSession>> start(MicConfig config);  // MicConfig(preferredSampleRate, measurement)
  Future<void> stop();
  Stream<MicInterruption> get interruptions;           // call, route change, other app took the mic
}
class MicSession { final Stream<PcmFrame> frames; final MicSource source; final int sampleRate; }  // actual rate delivered
// measurement: Android UNPROCESSED only when AudioManager PROPERTY_SUPPORT_AUDIO_SOURCE_UNPROCESSED == "true", else
// VOICE_RECOGNITION (CDD: AGC and noise suppression off by default); iOS AVAudioSession mode .measurement set by
// ~40 lines of Swift in the package before recording starts (the plan, not a fallback).
class PcmFrame { final Int16List samples; final int sampleRate; double get clippedRatio; Float32List toFloat(); }
class PcmWindow { PcmWindow({required int size, required int hop}); Iterable<Float32List> add(PcmFrame f); void reset(); }
class LevelMeter { /* pure Dart; feed PcmFrame or Float32List blocks (post-filter); meanSquare per block, dBFS, peak,
                      fast/slow time weighting */ }
abstract interface class Recorder {
  Future<Result<void>> start(String path, RecordFormat format, {bool crashSafe = true, RecordQuality quality});
  Future<Result<void>> pause();  Future<Result<void>> resume();
  Future<Result<Recording>> stop();                     // path, duration, bytes
  Future<Result<Recording>> recover(String partPath);   // interrupted recording → playable file
  Future<Result<void>> trim(String src, String dst, Duration start, Duration end);
  Stream<double> get amplitude;                         // dBFS, ~20 Hz
}
```
Wraps `record`. Crash-safe AAC (voice-recorder's need, kept here because it's the same plugin and the only native
audio-file code): `record.startStream(aacLc)` appends ADTS bytes to `<name>.part.aac` with an fsync every 2 s;
`stop()`/`recover()` remux ADTS → `.m4a` losslessly (Android `MediaExtractor` + `MediaMuxer` ~80 Kotlin, iOS
`AVAssetExportSession` passthrough ~50 Swift; the same code does `trim`); WAV headers are repaired in pure Dart.
Gated by voice-recorder's VR-0 spike; its ADR records the fallback (WAV via PCM + encode on stop) if streaming fails.
A-weighting, pitch detection and FFT stay in sound-meter and tuner.

**`serenity_audio`**. Users: interval-timer, focus-timer, metronome, tuner, white-noise, voice-recorder.
```dart
abstract interface class AudioEngine {
  static Future<Result<AudioEngine>> init(AudioProfile profile);   // cues | playback | mixWithOthers; max active voices 64
  Future<Result<Sound>> loadAsset(String path);                     // WAV/MP3/FLAC; Ogg/Opus unavailable (no_xiph_libs)
  Future<Result<Sound>> loadBytes(Uint8List wav);                    // generated audio (SoLoud loadMem)
  Voice play(Sound s, {double volume = 1, bool loop = false, (int, int)? loopFrames, Duration fadeIn = Duration.zero,
      bool protect = false});                                       // protect: never stolen (setProtectVoice)
  Voice playAt(Sound s, Duration engineTime, {double volume = 1}); // sample-accurate (playScheduled)
  Duration get engineTime;   Duration get outputLatency;            // Duration.zero if unknown
  void keepAlive(bool on);                                          // engine keeps rendering only while a session with
                                                                    // audible output runs (§7.2)
  Future<void> duckOthersDuring(Duration d);                        // Android transient MAY_DUCK; iOS per INT-0 (may no-op)
  PcmSink openPcmSink({int sampleRate, int channels});
  Voice tone(double hz, {double volume = 1, ToneWaveform waveform = ToneWaveform.sine});   // sine | triangle | saw
  void setVolume(Voice v, double volume, {Duration fade});  void stop(Voice v, {Duration fade});
  Stream<AudioInterruption> get interruptions;                      // with shouldResume
}
class CueScheduler {                // look-ahead on playAt; offsets always computed from the anchor (no drift)
  CueScheduler(AudioEngine e, {Duration horizon = const Duration(seconds: 2), int maxPending = 24,
      Duration refill = const Duration(milliseconds: 500)});
  void start(Duration engineAnchor, CueSource source); void cancelPending(); void replace(CueSource s, {Duration? fromOffset});
}
abstract final class SerenitySounds { /* click, accent, sub, woodblock, beepShort, beepLong, workStart, restStart,
                                         finish, chime: tiny WAVs generated by a deterministic kit script, Apache-2.0 */ }
abstract interface class SpeechRenderer {   // native TTS to files, no plugin: Android TextToSpeech.synthesizeToFile,
  Future<SpeechAvailability> availability(Locale l);   // iOS AVSpeechSynthesizer.write; leading/trailing silence trimmed;
  Future<Result<Map<String, Sound>>> render(Map<String, String> phrases, Locale l);  // cached by text + voice hash
}
abstract interface class FilePlayer {       // user files (voice-recorder); kit ships SoloudFilePlayer
  Future<Result<Duration>> open(String path); Future<void> play(); Future<void> pause(); Future<void> seek(Duration d);
  Future<void> setSpeed(double s);          // pitch preserved
  Stream<Duration> get position; Stream<void> get completed; Future<void> dispose();
}
abstract interface class BackgroundPlayback {   // audio_service; serenity.yaml audio.background
  Future<Result<void>> start(MediaInfo info, {required Set<MediaControl> controls});
  Future<void> update(MediaInfo info);  Future<void> stop();  Stream<MediaControl> get controlEvents;
}
```
One engine (SoLoud via FFI) for cues, clicks, loops, generated noise, tones and speech. If VR-0 shows
`SoloudFilePlayer` decodes long M4A files fully into memory or shifts pitch with speed, voice-recorder implements
`FilePlayer` with `just_audio` in the app (one user, conditional allowlist entry); it moves into kit only if a second
app needs it. Background: iOS `UIBackgroundModes: audio` + playback session; Android `mediaPlayback` FGS through
audio_service. Look-ahead planners (metronome clicks, interval cues) are app logic on top of `CueScheduler`.

**`serenity_notify`**. Users: focus-timer, habits, water, meds.
```dart
abstract interface class Notifier {
  Future<Result<void>> init(List<NotifyChannel> channels);
  Future<PermissionState> ensurePermission();
  Future<Result<void>> showNow(int id, NotifyContent c);
  Future<Result<void>> scheduleAt(int id, DateTime local, NotifyContent c, {Precision precision = Precision.inexact});
  Future<Result<void>> cancel(int id);   Future<Result<void>> cancelAll();
  Future<List<PendingNotify>> pending();
  Stream<NotifyResponse> get responses;                    // tap or action id while the app runs
  Future<ExactAlarmState> exactAlarmState();               // granted | denied | notNeeded
  Future<ChannelState> channelState(String channelId);     // Android channel importance / iOS authorization
  Future<BatteryOptimizationState> batteryOptimizationState();   // read-only (isIgnoringBatteryOptimizations)
  Future<void> openBatterySettings();                      // the system list page; never an exemption request (§7.2)
}
class NotifyContent { /* title, body, channelId, payload, actions: [NotifyAction(id, label, foreground,
  authenticationRequired)], publicVersion, groupKey, category, interruptionLevel (passive|active|timeSensitive),
  visibility (public|private|secret), ongoing, chronometer (when, countDown) */ }
void registerBackgroundHandler(NotifyBackgroundEntrypoint e);   // actions with the app closed (separate engine)
void registerSystemChangeHandler(SystemChangeEntrypoint e);      // BOOT_COMPLETED, MY_PACKAGE_REPLACED, TIMEZONE_CHANGED,
   // TIME_SET, SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED → headless engine → app's reconcile.
   // iOS: called on launch, resume and NSSystemTimeZoneDidChange while running.
class Occurrence { final int id; final DateTime at; final NotifyContent content; final int priority; }
class RollingScheduler {
  RollingScheduler(Notifier n, {int budget});          // iOS 60 (limit 64), Android 50; lowest priority dropped first
  Future<Result<int>> reconcile(Iterable<Occurrence> next);   // idempotent by id
}
class ReminderStatusCard extends StatelessWidget { /* permission, channel enabled, exact-alarm state, next reminder
  read from pending(), battery-settings link, "Send a test reminder" (fires in 10 s through the same path) */ }
```
Wraps `flutter_local_notifications` + `timezone` + `flutter_timezone`; occurrences come from `serenity_time`
`Recurrence` (or an app planner). Native: system-change receivers and a headless-engine starter (~150 lines Kotlin).
The plugin's own boot receiver stays as a native safety net (it restores what was pending before Dart runs); our
handler then reconciles, and ids are stable, so both together are idempotent. Precision mapping and per-app policy
in §7.1. Timeline alert planning (focus-timer) stays in the app until a second user appears.

**`serenity_db`**. Users: qr, interval-timer, focus-timer, metronome, voice-recorder, habits, steps, water, bill-split, meds.
```dart
class Migration { const Migration(this.toVersion, this.up); final int toVersion; final Future<void> Function(DbTx) up; }
abstract interface class SerenityDatabase {
  static Future<Result<SerenityDatabase>> open(String name, {required int version, required List<Migration> migrations,
      bool background = false});                    // background: opened from a notification/widget isolate
  Future<Result<T>> transaction<T>(Future<T> Function(DbTx tx) body);   // bumps the serenity_changes counter on write
  Future<int> changeCount();                         // foreground re-reads on resume; moved → view models reload
  Future<Result<Map<String, Object?>>> exportTables(List<String> tables);
  Future<Result<void>> replaceTables(Map<String, Object?> data, {required int fromSchema});
  int get schemaVersion;   Future<void> close();
}
// testing.dart: openInMemory() on sqflite_common_ffi; MigrationHarness.verify(fixturesDir) (D23, forever in CI).
```
Always: foreign keys on, WAL, `PRAGMA busy_timeout=3000`, `PRAGMA user_version` as `schema_version`, migrations
forward-only and append-only.

**Background write path** (habits, water, meds). Notification actions (`registerBackgroundHandler`) and interactive
widget taps (`HomeWidgetBridge.registerActionHandler`) run in a second Flutter engine. Each calls the app's single
write use case (e.g. habits' `ToggleToday`), which opens the DB with `background: true`, writes in a transaction,
reconciles notifications and refreshes widgets. Two connections to one file are serialized by WAL + busy_timeout;
staleness is handled by the change counter. PLT-44 is the spike that proves it on the emulator before any app relies
on it; fallback: actions with `showsUserInterface: true` (open the app).

**`serenity_files`**. Users: magnifier, qr, voice-recorder, image-resizer, bill-split, pdf-tools, doc-scanner.
```dart
abstract interface class PhotoPicker { Future<Result<List<PickedFile>>> pick({bool multiple = false}); }   // no permission
abstract interface class IncomingShare {               // share target / "open with": files and text
  Future<SharedItems> initial();  Stream<SharedItems> get stream; }     // SharedItems(files: [PickedFile], text: String?)
abstract interface class FileSaver {                   // Android ACTION_CREATE_DOCUMENT (SAF, no permission, all APIs);
  Future<Result<SaveOutcome>> saveAs(ShareFile f); }    // iOS UIDocumentPickerViewController(forExporting:); ~120 lines native
abstract interface class GallerySaver {               // gal; asks iOS add-only Photos access itself on first save
  Future<Result<void>> saveImage(Uint8List bytes, {required String name}); }   // denied → Error(GalleryAccessDenied)
class WorkDir { Directory session(); Future<void> cleanSession(); Future<void> cleanAllOnLaunch(); }   // per-session cache dir
abstract final class Storage { static Future<int?> freeBytes(Directory d); }   // StatFs / volumeAvailableCapacityForImportantUsage
```
`receive_sharing_intent`: Android intent filters from `serenity.yaml files.incoming`; Android `VIEW` filters and iOS
`CFBundleDocumentTypes` from `files.open_with`, with `application(_:open:)` forwarded to `IncomingShare` (~30 lines
Swift, **(verify whether receive_sharing_intent already forwards it)**) — iOS "Open in" works without an App Group.
The iOS Share Extension still needs an App Group (Q4). `GallerySaver` needs `WRITE_EXTERNAL_STORAGE` with
`max_sdk: 28` on Android ≤9 and `NSPhotoLibraryAddUsageDescription` on iOS; add-only access is requested by `gal`
at the first save (the user's tap), so apps that only save to Photos don't need `serenity_permissions`.

**`serenity_image`**. Users: image-resizer, pdf-tools, doc-scanner.
```dart
abstract interface class ImageOps {          // heavy work in isolates; decode downsampled to cap memory
  Future<Result<MetadataReport>> inspect(PickedFile f);   // groups: location, dateTime, device, software, people,
      // thumbnail, trailingData, other; EXIF/GPS (image), XMP packet (string scan), IPTC (APP13), bytes after EOI,
      // PNG text chunks, WebP EXIF/XMP chunks
  Future<Result<EncodedImage>> resize(PickedFile f, ResizeSpec spec, {OutputFormat format, int quality,
      StripPolicy strip = StripPolicy.all, int? targetBytes});
  Future<Result<SizeEstimate>> estimateSize(PickedFile f, ResizeSpec spec, {int sample = 512});
  Future<Result<EncodedImage>> stripMetadata(PickedFile f, StripPolicy policy);   // lossless JPEG/PNG/WebP segment and
      // chunk removal (StripPolicy: keepOrientationTag, keepIcc, keepDateTaken); HEIC → JPEG re-encode (UI says so)
  Future<Result<EncodedImage>> perspective(EncodedImage src, Quad q, {Size? out, int maxPixels});
  Future<Result<EncodedImage>> filter(EncodedImage src, DocFilter f);   // enhanced, grayscale, blackAndWhite (adaptive)
}
class TargetSizeSearch { /* quality binary search then scale ×0.85, ≤8 encodes; takes an Encoder */ }
abstract final class ImagePrimitives { /* downscale, gaussianBlur, sobel, integralImage, adaptiveThreshold,
                                          histogramStretch, grayWorld on Uint8List planes / LumaFrame */ }
```
`flutter_image_compress` for native resize/encode (HEIC input) and `image` for pure-Dart work; our own strip pass
always runs on encoder output. Quad (document edge) detection stays in doc-scanner.

**`serenity_pdf`**. Users: pdf-tools, doc-scanner.
```dart
abstract interface class PdfEngine {
  Future<Result<PdfDoc>> open(PickedFile f, {String? password});
  Future<Result<void>> composeToFile(List<PageRef> pages, File out, {bool stripInfo = true});  // merge/split/reorder/
      // delete/rotate; streamed to disk (FPDF_SaveAsCopy writer; add one in kit if pdfrx_engine lacks it)
  Future<Result<void>> imagesToPdf(List<EncodedImage> jpegs, PageLayout layout, File out);    // createFromJpegData
  Future<Result<void>> stampStrokes(PdfDoc d, int page, SignatureStrokes s, Rect rectPt, Color c);   // vector paths
      // via PDFium path objects; fallback: raster stamp of that page only
  Future<Result<void>> rasterCompress(PdfDoc d, File out, {int dpi, int quality});   // lossy, text becomes image
  Future<Result<SizeEstimate>> estimateRasterCompress(PdfDoc d, {int dpi, int quality, int samplePages = 3});
}
abstract interface class PdfDoc { int get pageCount; Size pageSize(int i); bool get isEncrypted;
  bool get hasDigitalSignature; PdfInfo get info; Future<Result<ui.Image>> render(int page, {double width}); Future<void> close(); }
class PageLayout { /* size: auto | a4 | letter | fit; margins; orientation auto */ }
abstract final class PageSizeDefaults { static PageSizeChoice forRegion(String? countryCode); }   // US, CA, MX, PH… → Letter
```
Round 1's bytes-returning `compose` and `fromJpegs` are replaced by the file-based calls (150 MB PDFs on low-RAM phones).
meds' text report uses the app-direct `pdf` package (pdfrx can't lay out text).

**`serenity_homewidget`**. Users: habits, steps, water.
```dart
abstract interface class HomeWidgetBridge {
  Future<Result<void>> publish(String key, Object value);   // primitives/JSON only
  Future<Result<void>> refresh();
  Stream<Uri> get launches;                                  // app opened from a widget tap
  static void registerActionHandler(WidgetActionEntrypoint e);   // interactive taps in the background (Android;
}                                                                // iOS 17+ AppIntents **(verify in PLT-43)**)
```
Widget UIs are native per app, generated from templates in `serenity_tool` and themed from `serenity_ui` tokens.
iOS widgets need an App Group (Q4).

**`serenity_test`** (dev). `goldenVariants()` (light, dark, high-contrast light/dark × 1.0/2.0 text + tablet),
`expectAccessible(tester)`, `pumpSerenity(widget, locale:)`, fakes for core (`FakeKeyValueStore`,
`FakeSupporterStore`, `FakeShareService`, `FakeClipboardService`). `FakeClock` comes from `serenity_time`'s
`testing.dart`; capability fakes live in each package's `testing.dart`.

**`serenity_tool`** (dev CLI, pure Dart). Commands: `check` (platform + policy + l10n + store metadata; one entry
point for CI), `sync --kit <sha>` (§3.3, §6), `policy` (ENGINEERING §13.4, incl. the layer rules of §1), `store`
(§7.6), `icons`, `each <cmd>` (kit only), `new-app <id>` (§6).

---

## 3. One set of library versions

### 3.1 Where versions live

| What | Source of truth |
| --- | --- |
| Flutter and Dart | `kit/platform.yaml` (`flutter: 3.50.4`, `dart_sdk: ^3.14.0`), copied into every pubspec's `environment` by sync; CI installs from the pubspec (`subosito/flutter-action` `flutter-version-file: pubspec.yaml`, which needs an exact version, [docs](https://github.com/subosito/flutter-action)) |
| Shared packages | the kit SHA in each app's pubspec (all `serenity_*` refs equal) |
| Every third-party package, direct or transitive | `kit/pubspec.lock` at that SHA (workspace resolution of all kit packages **plus** `serenity_versions`, which lists app-only plugins such as local_auth and pdf, so they're resolved together too) |
| Android build versions | `platform.yaml` `android:` — compileSdk 36, targetSdk 36, minSdk 24, NDK 28.2.13676358 (Flutter 3.50.4's `FlutterExtension.kt` defaults), AGP 9.3.1, Kotlin plugin 2.4.20, Gradle 9.5.0 (today's units values) |
| iOS deployment target | `platform.yaml` `ios.deployment_target: "15.0"` (Flutter 3.50.4 template default; all chosen plugins need ≤13.0) |
| Reusable workflows | `platform.yaml` `workflows_sha` |

```yaml
# kit/platform.yaml
platform: 0.3.0                 # = version of every kit package
flutter: 3.50.4
dart_sdk: ^3.14.0
workflows_sha: <40-char sha>    # workflows v?
android: {compile_sdk: 36, target_sdk: 36, min_sdk: 24, ndk: 28.2.13676358, agp: 9.3.1, kotlin: 2.4.20, gradle: 9.5.0}
ios: {deployment_target: "15.0"}
app_direct_dependencies:        # third-party packages an app may list itself; version still from kit/pubspec.lock
  intl: all
  flutter_foreground_task: [voice-recorder]
  local_auth: [meds]
  pdf: [meds]
  # just_audio: [voice-recorder]  # added only by the VR-0 ADR PR if SoLoud fails as the file player (§2.3)
foundation_allowlist: [intl, timezone, meta]   # the only packages serenity_time/serenity_text may depend on
override_exceptions: []         # {app, package, reason, issue, expires: 2027-02-01}; empty by default
```

Dart has no BOM. Three mechanisms replace it:
1. **Apps don't depend on plugins directly.** They get them through capability packages; the allowlist above is
   the only exception, and `serenity_tool check` fails on any other direct third-party dependency.
2. **The kit lock is the version set.** Kit packages use caret constraints (ENGINEERING §13.2 unchanged); the one
   workspace resolution picks one version of everything.
3. **Apps copy that resolution.** `serenity_tool sync` seeds the app's `pubspec.lock` with the kit lock's entries,
   runs `flutter pub get` (which keeps locked versions when it can, [docs](https://dart.dev/tools/pub/cmd/pub-get)),
   then CI runs `flutter pub get --enforce-lockfile` and `serenity_tool check`.

### 3.2 The CI check (`serenity_tool check`, platform part), offline

It finds the kit checkout through `.dart_tool/package_config.json` (pub has already fetched it at the pinned SHA)
and reads `platform.yaml` and `pubspec.lock` from there. It fails when:
- `environment.flutter` ≠ `platform.flutter` or `sdk` ≠ `platform.dart_sdk`;
- `serenity_*` refs differ from each other or don't point at `github.com/serenityapps/kit`;
- a package in the app lock has a different version or source than in the kit lock;
- the app lock contains a third-party package absent from the kit lock ("add it to `serenity_versions` first");
- a direct dependency is not Flutter SDK, `serenity_*` or allowlisted for this app;
- any `uses: serenityapps/workflows/...@<ref>` differs from `workflows_sha`;
- managed files differ from what `sync` would write (§6);
- `dependency_overrides` exist without a live `override_exceptions` entry (expired → red).

### 3.3 Rolling out an update

```
change merged in kit (or a workflows change → bot PR to kit bumping workflows_sha → merged)
  └─ kit CI on main: tests green AND platform.yaml version changed
       └─ job "release": create tag vX.Y.Z + GitHub release from CHANGELOG (GITHUB_TOKEN, contents: write)
       └─ job "fan-out" (needs: release, same workflow; a release made with GITHUB_TOKEN doesn't trigger other workflows):
            for repo in apps.yaml + app-template:
              clone with the bot token; dart pub global activate serenity_tool from kit@<new sha>;
              serenity_tool sync --kit <new sha>; commit "chore(platform): kit X.Y.Z";
              open or update PR "platform/kit-X.Y.Z" with the CHANGELOG section and migration notes
  └─ app CI runs on each PR (bot-token PRs trigger workflows)
  └─ green → nightly session merges (already allowed: "Yes, auto-merge"); red → first item of the night
```

- **Breaking changes:** pre-1.0 SemVer, so a breaking kit change bumps the minor. The CHANGELOG has a "Migration"
  block; mechanical renames ship as `serenity_tool migrate --from X.Y` codemods that `sync` runs; APIs are
  deprecated for one kit release before removal. Cost scales with *built* apps, which grow one at a time.
- **Order** (ENGINEERING §1 amended): workflows → kit → template → apps; template is just another fan-out target.
- **Flutter upgrades:** monthly PLT-style item: bump `platform.yaml` flutter + `flutter pub upgrade --major-versions`
  in kit, fix, release; fan-out does the rest.
- **Rollback:** revert in kit and release again (never hand-pin an app to an old SHA).
- **Emergency one-app fix:** `dependency_overrides` only with an `override_exceptions` entry that expires; tradeoff:
  overrides switch off pub's constraint checking for that package and hide incompatibilities, which is why CI fails
  them once expired.
- **Dependabot:** on in `kit` (pub, weekly, grouped) and `workflows` (github-actions); **off in apps** (it would fight
  the kit lock and the pinned workflow SHA). If Dependabot can't update a pub workspace **(verify)**, a scheduled kit
  workflow runs `dart pub outdated --json` and opens one grouped PR with the bot token.

### 3.4 Why not `dependency_overrides` everywhere or exact pins in kit
Overrides in every app would force versions but disable resolution checks and need editing 20 files per bump.
Exact pins in kit packages would fix direct plugins only (transitive packages still float) and fight §13.2. The
lock-copy + check gives identical versions for the whole graph with no overrides.

### 3.5 What the maintainer must create (once)

A GitHub App (not a personal token: no expiry tied to a person, scoped to the org, its PRs trigger CI). Steps:
1. Open https://github.com/organizations/serenityapps/settings/apps/new
2. Name `serenityapps-platform-bot`, Homepage `https://github.com/serenityapps`, untick **Webhook → Active**.
3. Repository permissions: **Contents: Read and write**, **Pull requests: Read and write**, **Workflows: Read and
   write** (sync edits `.github/workflows/app.yml`), Metadata: Read (automatic). Nothing else.
4. "Where can this GitHub App be installed?" → Only on this account. Create. Copy the **Client ID**.
5. On the app page → **Generate a private key** (downloads a `.pem`).
6. **Install App** → serenityapps → All repositories.
7. https://github.com/organizations/serenityapps/settings/variables/actions → New variable `PLATFORM_BOT_CLIENT_ID` = Client ID.
8. https://github.com/organizations/serenityapps/settings/secrets/actions → New secret `PLATFORM_BOT_KEY` = the `.pem` contents,
   Repository access: **Selected repositories → kit, workflows**. Delete the downloaded `.pem`.

Workflows use [`actions/create-github-app-token@v3`](https://raw.githubusercontent.com/actions/create-github-app-token/v3/README.md)
(pinned by SHA) with `client-id: ${{ vars.PLATFORM_BOT_CLIENT_ID }}`, `private-key: ${{ secrets.PLATFORM_BOT_KEY }}`,
`owner: serenityapps` and explicit `permission-contents: write`, `permission-pull-requests: write`,
`permission-workflows: write`. Tokens expire after an hour.

---

## 4. Reusable workflows (`serenityapps/workflows`)

Facts that shape the design ([GitHub docs](https://docs.github.com/en/actions/reference/workflows-and-actions/reusing-workflow-configurations)):
up to 10 nesting levels and 50 unique reusable workflows per caller file; caller workflow-level `env` isn't passed;
a called workflow can only downgrade the caller's `GITHUB_TOKEN` permissions, so **callers set per-job
`permissions`**; public reusable workflows can be called from other repos and referenced by SHA.

Every reusable workflow: `on: workflow_call`, actions pinned by SHA, `persist-credentials: false`,
`timeout-minutes`, Flutter from `flutter-version-file: pubspec.yaml`, `pub get --enforce-lockfile`, no
`pull_request_target`, actionlint + zizmor clean.

| File | Inputs | Secrets | Outputs / artifacts | Does |
| --- | --- | --- | --- | --- |
| `ci.yml` | `kind` (app\|kit), `coverage-min` (default from serenity.yaml: 95 app / 100 package), `run-goldens` (true) | — | `coverage` | format (tracked files), analyze, `flutter test --coverage` (kit: per member via `serenity_tool each`), coverage gate excluding l10n/generated/main.dart and never below base branch, goldens (Linux), `serenity_tool check`, licence check (Very Good CLI, pinned), conventional PR title |
| `update-goldens.yml` | `paths` | — | `goldens` artifact | `--update-goldens --tags golden`, uploads images; the agent commits them with a listed reason |
| `build-android.yml` | `build-type` (release), `split-per-abi` (true), `sign` (throwaway\|none\|upload) | `UPLOAD_KEYSTORE*` when sign=upload | APKs per ABI + AAB artifacts, `apk-arm64-kb` | build with `--split-debug-info`, `--dart-define=SERENITY_VERSION`; aapt2 permission diff vs serenity.yaml; size budget (§15) |
| `build-ios.yml` | `build-type` | — | `Runner.app` (unsigned) artifact | macOS runner, `--no-codesign`; Info.plist usage strings and background modes vs serenity.yaml; `PrivacyInfo.xcprivacy` present |
| `integration-test.yml` | `api-level` (34), `locales` (from serenity.yaml) | — | screenshots per locale | Android emulator runs `integration_test/`; `patrol` only in apps with an ADR |
| `test-release.yml` | — | — | APK on the `test-build` pre-release | on push to main: throwaway key generated in the job, `gh release upload --clobber` (needs `contents: write` from caller) |
| `release.yml` | — | — | tag + release `vX.Y.Z` | on push to main when pubspec `version:` changed; notes = CHANGELOG section |
| `publish-play.yml` | `track` (internal default) | `PLAY_SERVICE_ACCOUNT_JSON`, `UPLOAD_KEYSTORE`, `UPLOAD_KEYSTORE_PASSWORD`, `UPLOAD_KEY_ALIAS`, `UPLOAD_KEY_PASSWORD` | — | fastlane supply; skipped green when secrets are absent; `production` track only through a GitHub environment `production` with the maintainer as required reviewer |
| `publish-appstore.yml` | `lane` (testflight default) | `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`, signing material | — | fastlane pilot/deliver; same skip and environment rules |
| `lint-workflows.yml` | — | — | — | actionlint + zizmor on `.github/workflows/**` |

Non-reusable workflows: `workflows/.github/workflows/platform-pr.yml` (push to main → bot PR to kit updating
`workflows_sha`); `kit/.github/workflows/kit.yml` (calls `ci.yml` with `kind: kit`, then `release` + `fan-out`
jobs, §3.3); kit and workflows both call `lint-workflows.yml`.

**The one caller file every app has**, `.github/workflows/app.yml` (managed by sync, so identical everywhere):

```yaml
name: app
on:
  pull_request:
  push: {branches: [main]}
  workflow_dispatch:
    inputs: {publish: {type: choice, options: [none, play-internal, testflight], default: none}}
permissions: {}
concurrency: {group: app-${{ github.ref }}, cancel-in-progress: true}
jobs:
  ci:            {uses: serenityapps/workflows/.github/workflows/ci.yml@<workflows_sha>, permissions: {contents: read}, with: {kind: app}}
  android:       {needs: ci, uses: serenityapps/workflows/.github/workflows/build-android.yml@<workflows_sha>, permissions: {contents: read}, with: {sign: throwaway}}
  ios:           {needs: ci, uses: serenityapps/workflows/.github/workflows/build-ios.yml@<workflows_sha>, permissions: {contents: read}}
  integration:   {needs: ci, uses: serenityapps/workflows/.github/workflows/integration-test.yml@<workflows_sha>, permissions: {contents: read}}
  test-release:  {needs: [android, integration], if: github.event_name == 'push', uses: serenityapps/workflows/.github/workflows/test-release.yml@<workflows_sha>, permissions: {contents: write}}
  release:       {needs: [android, ios, integration], if: github.event_name == 'push', uses: serenityapps/workflows/.github/workflows/release.yml@<workflows_sha>, permissions: {contents: write}}
  publish-play:  {if: inputs.publish == 'play-internal', uses: serenityapps/workflows/.github/workflows/publish-play.yml@<workflows_sha>, permissions: {contents: read}, secrets: inherit}
  publish-ios:   {if: inputs.publish == 'testflight', uses: serenityapps/workflows/.github/workflows/publish-appstore.yml@<workflows_sha>, permissions: {contents: read}, secrets: inherit}
```

App-specific differences are inputs or `serenity.yaml` data (permissions, background modes, locales, size budget),
never extra steps. Public repos get standard and macOS runners free, so iOS builds run on every PR.

---

## 5. Design system inventory (`serenity_ui`)

**Tokens** (existing: colours ×4 schemes, spacing, radius, typography) plus, added in PLT-12:
`SerenityMotion` (100/200/300 ms, standard curve; zero when reduce-motion), `SerenityIconSize` (20/24/32),
`SerenityStroke` (hairline, regular, bold for gauges), `SerenityTypography.numeric` (display sizes 48/72/96 with
`FontFeature.tabularFigures()` so readouts don't jitter; system font, no bundled font), colour roles added for
`success`, `warning`, `danger`, `scrim`, `gaugeTrack`, `gaugeNeedle`, `chartSeries1..4` (each contrast-tested
in all four schemes), `SerenityElevation` (flat + one sheet level). Theme objects implement `==` (G13).

**Icons:** [Lucide](https://lucide.dev) (ISC licence **(verify licence file at import; credit in NOTICE)**), vendored
as `assets/fonts/lucide.ttf` in serenity_ui with a generated `SerenityIcons` class of `const IconData`. Flutter's
release-build icon tree shaking keeps only glyphs used. No network, no Material icon font. Every icon-only control
requires a semantic label and tooltip (D13).

`serenity_ui` imports only the foundation packages (§1): `HistoryView` takes a `serenity_time` `DailySeries<num>`,
`ScheduleEditor` edits a `Recurrence`. It never imports a capability package; e.g. `CodePreview` takes a module
grid (`width`, `height`, `isDark(x, y)`) that an app fills from `serenity_barcode`'s `BitMatrix`.

Components, grouped by the first app that needs them (each lands in kit before that app's first UI item, with
goldens ×8 + tablet, a11y test, 2× text, RTL). Round 2 moved a component earlier wherever an earlier app uses it.

| Wave (lands before) | Components |
| --- | --- |
| **W1 — units 1.0** (PLT-12) | `SerenityScaffold` (exists), `SerenityButton` (exists, fix `Opacity` G14), `SerenityIconButton`, `SerenityListTile` (exists), `SettingsRow` (switch/choice/link/value variants), `SectionHeader`, `NumberField` (exists), `SerenitySearchField`, `SegmentedControl`, `SerenitySheet` (bottom sheet), `SerenityDialog` (outcome-named buttons, scrim/back/× close), `SerenityToast` (snackbar with Undo ≥5 s), `EmptyState`, `ErrorState` (cause + next step), `SupportCard` (equal buttons), `InlineTip` (D04), `CopyableValue` (one-tap copy + confirm), **`SerenityChip`** (selectable/removable; menu on long-press with a tap alternative), **`BigReadout`** (value + unit, tabular, live-region announce on request; moved from W2), focus ring + `PressableFeedback` |
| **W2 — compass/level** (PLT-19) | `Dial` (rotating card with ticks/labels; compass, tuner face), `ArcGauge` (needle or fill; sound meter, tuner, level degrees), `HoldButton`, `CalibrationHint`, **`SerenityNavigationBar`** (2–5 destinations, label + icon, ≥48 dp, selected state not colour-only, safe areas; level, focus-timer, voice-recorder, habits, bill-split, pdf-tools) |
| **W3 — magnifier/qr** (PLT-21, PLT-22, PLT-27) | PLT-21: `PermissionCard` (rationale / denied / open settings; used by `PermissionGate`). PLT-22: `CameraOverlayFrame`, `ZoomSlider` (with +/- tap alternative), `TorchToggle`, `ResultSheet`. PLT-27: **`WarningLine`** (icon + text + severity caution/danger, never colour-only), **`CodePreview`** (crisp module grid at any size, quiet zone, high contrast in every scheme, semantics label) |
| **W4 — sound-meter** (PLT-28) | `LiveLineChart` (rolling series, min/avg/max markers, CustomPainter, no chart dependency), `LevelBars` (scrolling amplitude bars; also voice-recorder's live waveform), `StatTriplet` (min/avg/max) |
| **W5 — interval/focus timers** (PLT-32, PLT-35) | PLT-32: `TimerRing` (phase colour + label), `PhaseList`, `Stepper` (+/- with long-press repeat), `DurationPicker` (segmented fields, no wheel), `TransportControls`, **`TimerReadout`** (giant tabular m:ss / h:mm:ss, auto-fit, semantics "12 seconds left"), **`ReorderList`** (drag handle **and** move up/down buttons, D30), **`SwatchPicker`** (chartSeries1..4 + neutral, always with a text label), `VolumeSlider` (+ step buttons; moved from W6: interval-timer uses it first). PLT-35: `BarChart` (daily totals; focus-timer, habits, water, steps, meds) |
| **W6 — metronome/tuner/white-noise** (PLT-36) | `BeatIndicator` (accent/beat dots + optional flash respecting reduce-motion, hard-capped rate), `TapTempoButton`, `MixerTile` (sound toggle + volume), `CentsMeter` (on ArcGauge) |
| **W7 — voice-recorder** (PLT-39) | `WaveformView` (peaks `Uint8List`, position, bookmark ticks, optional trim handles with nudge buttons; slider semantics "12 minutes 31 seconds of 45 minutes"), `RecordButton` (record/stop morph, ≥64 dp, label changes, not colour-only), **`DraggableHandle`** + **`NudgePad`** (moved earlier: first used by the trim handles; reused by pdf-tools placement and `QuadEditor`), `ProgressPanel` (determinate, cancellable, D10; moved from W8: voice-recorder uses it first) |
| **W8 — image-resizer/pdf-tools/doc-scanner** (PLT-40, PLT-41, PLT-49, PLT-53) | PLT-40: `BeforeAfterCompare`, `MetadataList` (facts with "will be removed" marks). PLT-41: **`OutputPanel`** (before/after size, file list, primary Share, Save menu: Photos / file(s); saving/saved/failed states). PLT-49: `ThumbnailGrid` (reorderable with move-up/down buttons). PLT-53: `QuadEditor` (on `DraggableHandle`/`NudgePad`, + loupe) |
| **W9 — habits/steps/water/bill-split/meds** (PLT-43, PLT-46, PLT-48) | PLT-43: `CalendarHeatmap`, `StreakBadge` (no guilt copy), `ProgressBarGoal`, `ScheduleEditor` (times mode with weekdays and an optional per-time quantity: meds, habits; **window mode** start/end/every/weekdays: water), `TimeField` (12/24 h from device). PLT-46: **`HistoryView`** (Week · Month · Year `SegmentedControl`, previous/next, `BarChart` or `CalendarHeatmap` body, `StatTriplet`, optional goal line, day tap, "Show as list" text table for screen readers). PLT-48: `MoneyField` (locale currency via intl), `PersonChip`, `QuickAddChips` (both on `SerenityChip`) |

`ReminderStatusCard` is built from these components but lives in `serenity_notify` (it reads notification state).
Single-app visuals stay in the app (bubble vial, ruler, protractor, magnifier filters, signature pad, quad overlay
painter, metronome flash layer). A `catalog/` app in kit renders every component in every scheme; it doubles as the
source for mock screenshots and as a manual a11y test bed.

---

## 6. App template changes (`app-template`, rebuilt in PLT-14 = G9)

A new app = `gh repo create … --template serenityapps/app-template` (§10) + one PR running
`dart run serenity_tool new-app <id> --name-en … --name-pt … --name-es …`, which renames ids and fills placeholders.
The template ships:

- **Layout per ENGINEERING §3**: `main.dart` composition root only, `app.dart`, `routing/routes.dart` (typed
  Navigator 1.0 routes), `ui/home/` sample screen + view model, `domain/`, `data/`, `testing/fakes/`, `integration_test/app_test.dart`.
- **Shell**: `SerenityShell` from core with Settings (standard sections pre-wired), About (version, Apache-2.0,
  source link, licences, "This app collects no data"), Help/tips, Diagnostics, supporter (`SupportCard` +
  Settings rows: Support, Rate, Restore purchase).
- **l10n**: `l10n.yaml` per §10, `l10n/app_{en,pt,es}.arb` with `@` descriptions, app name strings; Android
  `values-*/strings.xml` and iOS `InfoPlist.strings` for the localized app name generated by sync.
- **`serenity.yaml`** (extended in round 2; the single contract that sync and policy read):
  ```yaml
  kind: app
  id: org.serenityapps.example
  network: false
  locales: [en, pt, es]
  size_budget_kb: {apk_arm64: 9000}
  permissions:
    android: []             # names, or {name: WRITE_EXTERNAL_STORAGE, max_sdk: 28} to keep a plugin permission capped
    ios: []                 # usage-string keys, e.g. [NSCameraUsageDescription, NSPhotoLibraryAddUsageDescription]
  capabilities: []          # kit packages added on sync, e.g. [camera, barcode, permissions, time, text]
  android:
    foreground_services: [] # mediaPlayback | microphone | health
    exact_alarm: none       # none | schedule (SCHEDULE_EXACT_ALARM) | use (USE_EXACT_ALARM + SCHEDULE_EXACT_ALARM max_sdk 32)
    tiles: []               # Quick Settings tiles, e.g. [{class: .MagnifierTileService, label: tile_label, icon: ic_tile}]
    components: []          # app-owned services/receivers, e.g. [{kind: service, class: .StepCounterService, fgs_type: health},
                            #   {kind: receiver, class: .StepBootReceiver, actions: [BOOT_COMPLETED]}]
  ios:
    background_modes: []    # e.g. [audio]
    app_group: null         # e.g. group.org.serenityapps.habits (needs the Apple account, Q4)
    time_sensitive: false   # com.apple.developer.usernotifications.time-sensitive entitlement (Apple account, Q4)
  audio: {background: false, speech: false}   # background → audio_service blocks; speech → TTS <queries> intent
  notify: {system_changes: false}             # true → kit receivers: boot, package replaced, time/time zone, exact-alarm permission
  files:
    incoming: []            # share targets, e.g. [image/*, application/pdf, text/plain, application/json]
    open_with: []           # Android VIEW filters + iOS CFBundleDocumentTypes, e.g. [application/pdf]
  backup:
    exclude: []             # app-relative paths kept out of Android Auto Backup, e.g. [files/recordings, files/scans/*/orig]
                            # (KeyValueStore.deviceLocal is always excluded, on both platforms)
  homewidget: {android: [], ios: []}
  ```
  Round 1's `android.boot` is gone: notification apps use `notify.system_changes`, and steps declares its own boot
  receiver under `android.components`. **MainActivity base class** is chosen by sync: `FlutterActivity` by default,
  `AudioServiceActivity` when `audio.background`, `FlutterFragmentActivity` when `local_auth` is allowlisted for the
  app (meds), `AudioServiceFragmentActivity` if both ever apply **(verify the class name in audio_service 0.18.19)**.
- **Managed files** (written by `serenity_tool sync`, checked by CI; edits go to the kit templates instead):
  `.github/workflows/app.yml`, `.github/PULL_REQUEST_TEMPLATE.md` (§18 checklist), `analysis_options.yaml`,
  `l10n.yaml`, `.gitignore`, `android/settings.gradle.kts` plugin versions, `android/gradle/wrapper/gradle-wrapper.properties`,
  `android/app/build.gradle.kts` SDK block, a delimited block in `AndroidManifest.xml` (permissions incl.
  `maxSdkVersion`, `tools:node="remove"` lines, kit and app-owned services, receivers, tiles, intent filters,
  `<queries>`), MainActivity's base class, Info.plist usage strings/background modes/document types, entitlements,
  `ios/Podfile` / deployment target, `android/app/src/main/res/xml/backup_rules.xml` + `data_extraction_rules.xml`,
  `PrivacyInfo.xcprivacy`, the shared part of `AGENTS.md` (CLAUDE.md = `@AGENTS.md`). Dependabot config is absent
  in apps on purpose (§3.3).
- **Docs**: README, NOTICE, CHANGELOG (Keep a Changelog), `docs/PRODUCT.md` (acceptance criteria), `docs/STATUS.md`,
  `docs/decisions/0001-record-architecture-decisions.md`, `docs/plans/`, PRIVACY.md, `docs/perf.md`, `docs/a11y.md`,
  `docs/store-answers.md` skeleton (data safety, privacy labels, content rating).
- **Store metadata skeleton**: `store/listing.yaml` (title, short, full description per locale) and
  `store/screenshots/` filled by integration-test screenshots; `fastlane/` generated by `serenity_tool store`.
- **Icon pipeline**: `assets/icon/icon.svg` + `monochrome.svg` → adaptive/themed Android and iOS light/dark/tinted
  sets via a `serenity_tool icons` command (uses the SVG rasterizer in the `image`/`vector_graphics` stack
  **(verify which; else a committed PNG export step)**).

Template drift is controlled by keeping apps thin: logic in kit, CI in workflows, boilerplate in managed files;
template improvements reach existing apps through the next fan-out sync, not by hand.

---

## 7. Shared policies

### 7.1 Notifications and exact alarms

Facts: on Android 14+ `SCHEDULE_EXACT_ALARM` is no longer pre-granted to new installs targeting 13+;
`setExact*`/`setAlarmClock` throw without it; apps check `canScheduleExactAlarms()` and send users to
`ACTION_REQUEST_SCHEDULE_EXACT_ALARM`, falling back to inexact alarms ([Android](https://developer.android.com/about/versions/14/changes/schedule-exact-alarms)).
Play allows `USE_EXACT_ALARM` (auto-granted, API 33+) only when the core function needs precise timing, naming
"alarm or timer app" and calendar apps as examples ([Play policy](https://support.google.com/googleplay/android-developer/answer/16558241?hl=en)).
iOS keeps only the 64 soonest pending local notifications per app and drops the rest silently ([Apple forums, staff](https://developer.apple.com/forums/thread/811171)).
Android 13+ needs the `POST_NOTIFICATIONS` runtime permission; notifications tied to a media session are exempt
([Android](https://developer.android.com/develop/ui/views/notifications/notification-permission) **(verify the exemption wording once more in PLT-31)**).

| App | What fires | Precision | Android permission | iOS |
| --- | --- | --- | --- | --- |
| focus-timer | each block boundary while backgrounded (≤16 pending) + ongoing chronometer | exact | `USE_EXACT_ALARM` + `SCHEDULE_EXACT_ALARM` `max_sdk: 32` (API 31–32), Play declaration **(Q5)**; `POST_NOTIFICATIONS` | time-sensitive (entitlement after the Apple account), ≤16 pending |
| interval-timer, metronome, white-noise | nothing scheduled; media-session notification only | — | none (media-session exemption), so no `serenity_permissions` | background audio |
| meds | one notification per dose slot (grouped meds), follow-ups, refills | `exactAllowWhileIdle` when granted, else inexact allow-while-idle | `SCHEDULE_EXACT_ALARM` asked in context at the first schedule; denied → persistent "Reminders may be a few minutes late" note; `notify.system_changes` | RollingScheduler budget 60 with priorities doses > follow-ups > refills; time-sensitive; Taken action `authenticationRequired` when the app lock is on |
| habits, water | reminders (+ "Done"/"+250 ml" actions) | inexact | `POST_NOTIFICATIONS`; `notify.system_changes` | RollingScheduler |
| voice-recorder | recording FGS notification (flutter_foreground_task) | — | `POST_NOTIFICATIONS` optional: the FGS runs without it, only its shade entry is hidden | — |
| steps | counting FGS notification (native) | — | `POST_NOTIFICATIONS` asked with the counting switch | — |

Rules: notifications only for what the user set up (ANTI-FEATURES 24); channels per purpose with localized names;
every notification text is user content or a plain fact; pending notifications are derived state, never the source
of truth (the DB is). Reconcile via `RollingScheduler.reconcile` on launch, resume, every write, every notification
response, and every system change the kit handler reports (boot, package update, time or time-zone change,
exact-alarm permission change), plus after import. Action handlers run in the background engine and call the app's
single write use case. Anything that names a medicine or habit uses private lock-screen visibility with a generic
public version when the user hides names. Battery optimisation: apps may read the state and open the system list page
from `ReminderStatusCard`; never `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`. No `USE_FULL_SCREEN_INTENT`, no `alarmClock`
mode (it exposes the next alarm to other apps; revisit only if meds' device tests show late exact alarms). iOS 26
AlarmKit (per [Apple docs](https://developer.apple.com/documentation/alarmkit.md)) is a later option for
meds/focus-timer via a small native module; not in v1.

### 7.2 Background execution

| App | Mechanism |
| --- | --- |
| interval-timer, metronome, white-noise | `BackgroundPlayback` (audio_service): Android `mediaPlayback` FGS (`FOREGROUND_SERVICE_MEDIA_PLAYBACK`), iOS `audio` background mode. **The audio device keeps rendering only while a session with audible output is running** (a workout with at least one sound cue, a playing metronome including its muted trainer bars, a playing sound). Between cues the engine may render silence (`keepAlive`) for that session only; never silent audio to keep an app alive otherwise. App Review notes for interval-timer say "audible workout cues while the phone is locked" |
| voice-recorder | Android `microphone` FGS via flutter_foreground_task, started only while the app is visible (Android forbids starting it from the background) ([types](https://developer.android.com/develop/background-work/services/fgs/service-types)); iOS `audio` background mode |
| focus-timer | no background work: wall-clock `SegmentClock` + scheduled notifications per boundary |
| steps | **Exception (round 2, conditional on steps Q1):** Android `health` FGS (`FOREGROUND_SERVICE_HEALTH`) registering `TYPE_STEP_COUNTER` with batching, plus the app's own boot receiver to restart counting, both only while the user's "Count steps" switch is on; Android 9+ delivers no step events to background apps without an FGS. iOS reads CoreMotion history on open (no background mode) |
| habits, water, meds | no running work: notification action and widget handlers (background engine) and the kit system-change receivers (`notify.system_changes`) |
| all others | none; camera/mic/sensors stop on `paused` through `LiveSourceLifecycle` |

No `specialUse` FGS, no `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`. Boot receivers only from `notify.system_changes`
(kit) and steps' own (`android.components`). Each FGS type needs Play Console's foreground-service declaration
(maintainer, at store setup).

### 7.3 Permission flow (one pattern, `PermissionGate` + `PermissionCard`)
1. Nothing is asked at launch. The feature's UI shows; the first tap on it triggers the system dialog (with
   a one-line rationale on the card if the platform says one is advisable).
2. Granted → feature runs. Denied → degraded mode inline (e.g. QR: "Scan from a photo instead"), no dialog.
3. Permanently denied → the next tap on that feature shows the card with "Open settings"; on return, re-check.
4. Every permission and its degraded mode is listed in the app spec, `serenity.yaml`, and `docs/store-answers.md`.

### 7.4 Export format and backups
```json
{ "format": "serenity-export", "formatVersion": 1,
  "app": "org.serenityapps.habits", "appVersion": "1.2.0", "schemaVersion": 3,
  "exportedAt": "2026-12-25T10:00:00Z", "data": { "…": "app-defined, ids not objects" } }
```
- File name `<repo>-YYYYMMDD-HHMM.json`, shared through the share sheet (≤3 taps, D24). CSV alongside where data is a
  table (sound-meter sessions, steps, water, focus sessions, bill-split, meds report), always through `CsvWriter`
  (§7.8).
- Import: wrong `format`/`app` → specific error; `schemaVersion` newer than the app → "Update the app to import
  this file"; older → `EnvelopeMigrator`; preview counts; replace atomically (merge only where the app spec says).
  Imported files and codes are untrusted input (§7.7).
- Backups: Android Auto Backup on, with managed `backup_rules.xml`/`data_extraction_rules.xml` including
  shared_prefs, databases and the app files dir, excluding caches, `KeyValueStore.deviceLocal` and
  `serenity.yaml backup.exclude`; iOS documents/app-support are backed up by default, caches and the device-local
  store excluded. The supporter-prompt "answered" flag lives in backed-up prefs. A restore test per app with user data
  (D24).
- **D24 exception (round 2), large media:** voice recordings and scan page images are excluded from Android Auto
  Backup, because Auto Backup's quota is 25 MB per app and an app over it gets no cloud backup at all. Names,
  bookmarks, manifests and other metadata stay in; iOS backs everything up. Each such app's Help says so and points
  to Share / Save as file. PLT-6 records this in DELIGHT D24 and DECISIONS.
- **Per-device values** (level calibration and ruler scale, sound-meter offset) live in `KeyValueStore.deviceLocal`
  and are excluded on both platforms: restoring them onto another phone would give wrong readings.

### 7.5 Supporter purchase
- Product id `org.serenityapps.<id>.supporter`, non-consumable, one price tier chosen by the maintainer per store.
- `in_app_purchase`: query product (local price string), buy, listen to `purchaseStream`, `completePurchase`
  (acknowledges on Play), restore (Settings row on both platforms; Apple requires Restore for non-consumables
  **(verify guideline number)**). No receipt server (no network, and the purchase unlocks nothing).
- Prompt rules (ANTI-FEATURES "Our supporter prompt" fixes 1–6, pending maintainer approval): ≥10 min total, ≥3rd
  session, ≥2 distinct days, not install day, only at an idle moment the app declares through
  `SupportPromptPolicy.isIdle`, shown as a non-blocking `SupportCard`; buttons "Support · <price> once" /
  "Rate on <store>" / "No thanks", equal style, no default focus; offline → card waits; never after a purchase.

### 7.6 Store-listing text
`store/listing.yaml` per locale holds the app's own title, short and full text; `serenity_tool store` appends the
org-required block from kit (localized: open source, no data tracking, ad free, purchases optional), writes
`fastlane/metadata/android/<locale>/` and `fastlane/metadata/ios/<locale>/`, and fails on length limits (Play title
30, short 80, full 4000; App Store name 30, subtitle 30, keywords 100 **(verify limits in PLT-16)**).

### 7.7 Links and untrusted input (round 2)
- `SafeLauncher` default schemes `https`, `market`, `mailto` (ENGINEERING §14). A call may add only `http`, `tel`,
  `sms`, `geo` through `allowedSchemes`; `intent:`, `javascript:`, `file:`, `content:`, `data:` and anything else are
  refused whatever the caller passes (unit-tested in kit). `untrusted: true` shows a confirm sheet with
  `UrlInspector` warnings and the full decoded host; an app that showed its own equivalent sheet (qr) passes
  `confirmed: true` so the user isn't asked twice. Never a "safe" badge: copy says "check".
- Every decoder of outside data (scanned payloads, bill-split group codes, imported envelopes, shared files) caps
  input size, decompressed size and nesting depth, validates before writing, writes in one transaction after the
  user's preview, and has fuzz tests (random, truncated and mutated inputs: no crash, no partial write).

### 7.8 CSV
All CSV goes through `serenity_text` `CsvWriter`: RFC 4180 quoting, locale-free numbers, and formula-injection
escaping (cells starting with `=`, `+`, `-`, `@`, tab or CR are prefixed with `'`), so an exported file opened in a
spreadsheet never runs a formula.

---

## 8. Plan items (platform), interleaved with the app build order

Each is one PR (≤ ~400 lines of hand-written code) unless marked *maintainer*. Round 2 renumbered everything so each
capability lands right before its first app; "Was" maps round-1 ids, the app specs' proposed ids (PLT-A1…A5,
PLT-34…39) and their kit sub-items (QR-K…, VR-K…, IR-K…, PDF-K…, DS-K…, HAB-0, UNT-4/8 kit parts, SND-8 kit part,
LVL-3, MAG-9 sync part). "Replaces" maps old backlog ids.

| Id | Repo | Item | Done when | Lands before | Was |
| --- | --- | --- | --- | --- | --- |
| **Platform + units** | | | | | |
| PLT-1 | — | *maintainer*: create `kit` repo; create platform bot (§3.5) | repo exists; `PLATFORM_BOT_CLIENT_ID` variable and `PLATFORM_BOT_KEY` secret exist | everything below | PLT-1 |
| PLT-2 | kit | Workspace skeleton: subtree-import design-system and app-core with history, path deps, lockstep 0.3.0, Flutter 3.50.4 / `^3.14.0`, `platform.yaml` v1, `apps.yaml`, `serenity_versions`, empty `serenity_time`/`serenity_text` members, root CHANGELOG | `dart pub get` at root resolves; all imported tests pass locally | units B-items | PLT-2 |
| PLT-3 | wf | Reusable `ci.yml` supporting `kind: kit` and `kind: app`; kit and units callers (replaces A1, G1 CI part, G10) | kit CI green through workflows; logs show 3.50.4; deleting a test turns it red | | PLT-3 |
| PLT-4 | kit | `serenity_tool` v1: `check` (platform §3.2 + policy §13.4 + layer rules §1, fixture tests) and `each` (replaces G11) | a fixture app with skewed lock, direct plugin, wrong workflow SHA, Material import or a capability→capability import each fails | | PLT-4 |
| PLT-5 | units, tpl | Move units and template to kit deps at one SHA; "moved" notes in old repos' READMEs (replaces G2) | both green; `serenity_tool check` green | UNT-1 | PLT-5 |
| PLT-6 | roadmap | Amend ENGINEERING §1/§3/§13.2/§13.4, DECISIONS (kit monorepo, lock-copy versioning, Dependabot off in apps, testing.dart, foundation packages, sensors_plus dropped), DELIGHT D24 large-media exception, BACKLOG ids → kit | merged | | PLT-6 |
| PLT-7 | — | *maintainer*: archive design-system and app-core (§10) | archived | | PLT-7 |
| PLT-8 | kit | core 0.3: Result, Command0/1, ViewModelHost, AppScope, Log, installErrorHandlers (replaces G6); fix dropped future (G4); `serenity_time` `Clock`/`SystemClock`/`FakeClock` | 100% coverage; NOTICE credits flutter/samples | UNT-2 | PLT-8 |
| PLT-9 | kit | core: KeyValueStore (Result setters), `PickedFile`, ExportEnvelope + ExportService/ImportService, `DocumentPicker`, `ShareService` (text/file/files), `ClipboardService`, `SafeLauncher` (schemes policy §7.7, no punycode yet), `ScreenAwake`, `Haptics`, `LiveSourceLifecycle` (replaces B1) | tests incl. corrupt values, write failure, refused schemes | UNT-3 | PLT-9 |
| PLT-10 | kit | `serenity_text` v1: `LocaleNumberParser`, `SignificantFormatter`, `foldForSearch` | parser table ≥40 cases en/pt/es ("1,000" bug fixed); formatter and folding tests; 100% | UNT-4, UNT-8 | UNT-4/UNT-8 kit parts |
| PLT-11 | kit | serenity_test: golden variants, a11y suite, pump helpers, core fakes; ds goldens for existing components (replaces B10) | ds goldens committed; CI compares | UNT-16 | PLT-10 |
| PLT-12 | kit | ds W1 tokens + Lucide icons + W1 components (incl. `SerenityChip`, `BigReadout`), split into 3 PRs | each with goldens + a11y | UNT-9 | PLT-11 |
| PLT-13 | kit | core: Settings shell, About, Diagnostics, `SupporterStore` (in_app_purchase + fake), `SupportPromptPolicy`, shared strings en/pt/es (replaces B2, B3, B4) | widget + a11y tests; real store untested until accounts | UNT-14 | PLT-12 |
| PLT-14 | tpl | Rebuild template per §6 on kit; `serenity_tool new-app` and `sync` v1 (managed files) (replaces G9) | `gh repo create` + `new-app` in a scratch repo yields a green app | first app repo creation | PLT-13 |
| PLT-15 | kit, wf | `release` + `fan-out` jobs in kit; `platform-pr.yml` in workflows | a kit version bump opens green bump PRs in units and template | | PLT-14 |
| PLT-16 | wf | `build-android` (size budget, aapt2 permission diff), `build-ios`, `integration-test`, `test-release`, `release`, publish skeletons, `lint-workflows`; `serenity_tool store` + length checks (replaces A2–A5, A7, G18–G20) | units has a `test-build` APK; publish jobs skip green without secrets | units 1.0 | PLT-15 |
| **compass, level** | | | | | |
| PLT-17 | kit | `serenity_sensors` API, fakes, `CircularSmoother`/`Hysteresis`, Android native (rotation vector + accuracy, gravity, accel+mag fallback, display-rotation remap) | fixture tests (flat, tilted, upright, landscape, 359°→0°); Android device heading check logged | CMP-2 | PLT-16 |
| PLT-18 | kit | `serenity_sensors` iOS native (`CMDeviceMotion` `.xMagneticNorthZVertical`: heading, gravity, accuracy, field magnitude; interface-orientation remap) | iPhone heading check vs a known landmark bearing logged | CMP-2 (iOS) | PLT-16 |
| PLT-19 | kit | ds W2 incl. `SerenityNavigationBar` | goldens + a11y | CMP-3, LVL-3 | PLT-16 (W2), LVL-3 |
| PLT-20 | kit | `sync` v2: `KeyValueStore.deviceLocal` (Android prefs file + iOS backup-excluded file), managed backup rules with `backup.exclude`, permissions with `max_sdk`, `android.tiles`, `files.open_with` | restore test on emulator: deviceLocal back to defaults, settings kept; fixture manifests for tiles/max_sdk/open_with | LVL-11, MAG-9 | MAG-9 sync part, new |
| **magnifier** | | | | | |
| PLT-21 | kit | `serenity_permissions` + `PermissionGate` + ds `PermissionCard` (`locationApproximate` only if compass Q1) | tests for each state incl. permanently denied + resume | MAG-1 (and CMP-9 if compass Q1 = yes) | PLT-17 |
| PLT-22 | kit | `serenity_camera` session: preview, torch + `torchState`, zoom, exposure range/offset, freeze, focus/lock, capture (orientation-corrected, no location), `FakeCameraSession`, lifecycle; managed removal of RECORD_AUDIO/WRITE_EXTERNAL_STORAGE; ds W3 camera components | catalog example; release APK of a camera app lists only CAMERA (+ billing); no GPS tags in captures on both reference phones | MAG-0 | PLT-18 + magnifier §8.4 |
| PLT-23 | kit | `serenity_files` part 1: `PhotoPicker`, `IncomingShare` (files + text, Android), `WorkDir` | fake tests; intent filters generated from serenity.yaml | MAG-6 | PLT-19 |
| **qr** | | | | | |
| PLT-24 | kit | `serenity_camera` frames: `LumaFrame` (core) stream, `FrameOptions.analysisSize`, `FrameGeometry`, orientation on capture | tests on fakes; corner-mapping fixtures in portrait/landscape | QR-3 | DS-K2 |
| PLT-25 | kit | `serenity_text` `Punycode` + `UrlInspector`; `SafeLauncher` warnings + `confirmed` | RFC 3492 vectors; one fixture per rule (qr §8.4); 100% | QR-4 | QR-K1 |
| PLT-26 | kit | `serenity_files` part 2: `FileSaver.saveAs` (native SAF / UIDocumentPicker), `GallerySaver` (gal) | fake tests; manual check Android 9 and 14 + iOS simulator logged | QR-7 | QR-K2 |
| PLT-27 | kit | `serenity_barcode` (flutter_zxing moved from qr-only: reader, writer, `BarcodeContent`, PNG/SVG) + ds `WarningLine`, `CodePreview` | decode fixtures (QR, DataMatrix, EAN-13…), encode round trip, fakes; goldens | QR-1 | QR-K3, bill-split's PLT-38 |
| **sound-meter** | | | | | |
| PLT-28 | kit | `serenity_mic`: `MicInput` + `MicSession` (source selection, actual rate), iOS measurement Swift, `PcmFrame.clippedRatio`, `PcmWindow`, `LevelMeter` (float, mean-square); ds W4 | LevelMeter/PcmWindow math tests; device check on two phones in `docs/perf.md` | SND-0 | PLT-20 + PLT-A5 |
| PLT-29 | kit | `serenity_text` `CsvWriter` (formula-injection escaping) | RFC 4180 + escaping table tests | SND-8 | SND-8 kit part, habits' PLT-35 (CSV) |
| **interval-timer** | | | | | |
| PLT-30 | kit | `serenity_audio` engine: profiles, loadAsset/loadBytes, play (loopFrames, protect), playAt, tone waveform, PcmSink, outputLatency, interruptions (`shouldResume`), 64 voices, `no_xiph_libs`; SoLoud licence audit | latency/jitter measured on the reference Android phone and logged | INT-1 | PLT-21 + white-noise additions |
| PLT-31 | kit | `serenity_audio` `CueScheduler` (maxPending), `keepAlive`, `duckOthersDuring`, `SerenitySounds`, `BackgroundPlayback` + sync `audio.background` (MainActivity) | 400 BPM × 4 cap test; survives screen-off 30 min on device (manual) | INT-3, INT-6 | PLT-22 (BackgroundPlayback) + PLT-A2 |
| PLT-32 | kit | `serenity_time` `SegmentClock` + ds W5 part 1 (incl. `TimerReadout`, `ReorderList`, `SwatchPicker`, `VolumeSlider`) | every transition, skip/back, extend, restore across boundaries on FakeClock; goldens | INT-3, INT-4 | PLT-22 (W5) + PLT-A1 + PLT-A4 |
| PLT-33 | kit | `serenity_db` (open/migrate/transaction/export/replace, WAL, busy_timeout, change counter, MigrationHarness) | harness test with two fixture schemas | INT-7 | PLT-23 |
| PLT-34 | kit | `serenity_audio` `SpeechRenderer` (native TTS to file, silence trim, cache) + sync `audio.speech` | fake tests; device check en/pt/es | INT-10 | PLT-A3 |
| **focus-timer** | | | | | |
| PLT-35 | kit | `serenity_notify` v1: Notifier (full `NotifyContent`), channels, `exactAlarmState`, RollingScheduler with priorities, sync `exact_alarm` (none/schedule/use) + `ios.time_sensitive`; ds `BarChart` | reconcile tests (budget, priorities, tz change, past occurrences); manifest fixtures | FOC-4 | PLT-24 + focus-timer R2 |
| **metronome** | | | | | |
| PLT-36 | kit | ds W6 | goldens | MET-4 | PLT-25 |
| **tuner, white-noise**: no new platform items (PLT-28, PLT-30, PLT-32, PLT-36 cover them) | | | | | |
| **voice-recorder** | | | | | |
| PLT-37 | kit | `serenity_mic` `Recorder`: crash-safe ADTS, `recover`, native remux/trim, WAV header repair (after VR-0) | fixture partial ADTS file remuxes in an Android emulator test | VR-4 | VR-K1 |
| PLT-38 | kit | `serenity_audio` `FilePlayer` (`SoloudFilePlayer`) + `serenity_files` `Storage.freeBytes` | fakes; device check logged; if VR-0 picks just_audio, this PR ships the interface only and adds the conditional allowlist line | VR-6 | VR-K2 |
| PLT-39 | kit | ds W7 (`WaveformView`, `RecordButton`, `DraggableHandle`, `NudgePad`, `ProgressPanel`) | goldens + a11y (slider semantics) | VR-4 | PLT-26 |
| **image-resizer** | | | | | |
| PLT-40 | kit | `serenity_image`: `MetadataReport`, `stripMetadata(StripPolicy)`, resize, isolates, memory cap; ds `BeforeAfterCompare`, `MetadataList` | pixel-equality tests for lossless strip; exiftool oracle test in kit CI | IR-3 | PLT-28 + IR-K1 |
| PLT-41 | kit | core `JobRunner`; `serenity_image` `estimateSize` + `TargetSizeSearch`; ds `OutputPanel` | tests incl. cancel mid-batch; goldens | IR-4 | IR-K2 |
| **habits** | | | | | |
| PLT-42 | kit | `serenity_time` `DayKey`, `DailySeries`, `SeriesStats`, `PeriodWindow`, `Recurrence` | DST gap/overlap, week-start and tz fixtures; 100% | HAB-3 | habits' PLT-35 (time series) + PLT-37 (Recurrence) |
| PLT-43 | kit | `serenity_homewidget` (+ `registerActionHandler`) + sync widget templates; ds W9 part 1 (heatmap, streak, goal bar, `ScheduleEditor` times/quantity/window modes, time field) | Android widget in a sample app updates from Dart | HAB-5 | PLT-27 |
| PLT-44 | kit | Background write path: `registerBackgroundHandler`, `registerActionHandler` wiring, `open(background: true)`, change counter + resume reload helper; spike note | emulator test: a background-isolate write is visible in the foreground app after resume | HAB-9 (first background action) | habits' PLT-34 / HAB-0 |
| PLT-45 | kit | `serenity_notify` `registerSystemChangeHandler` (receivers + headless engine), `channelState`, battery state/settings, `ReminderStatusCard`; sync `notify.system_changes` | emulator test: tz change and reboot with the app killed trigger reconcile | HAB-8 | habits' PLT-37 (status card), meds §8.3 item 1–2 |
| PLT-46 | kit | ds `HistoryView` | goldens; screen-reader list alternative test | HAB-7 | habits' PLT-36 |
| **steps** | | | | | |
| PLT-47 | kit | `sync`: `android.components` (app-owned services/receivers) + `health` FGS type | fixture manifest for steps' service and receiver | STP-4 | steps' PLT-39 |
| **water**: no new platform items | | | | | |
| **bill-split** | | | | | |
| PLT-48 | kit | ds W9 part 2 (`MoneyField`, `PersonChip`, `QuickAddChips`) | goldens | BSP-3 | PLT-32 |
| **pdf-tools** | | | | | |
| PLT-49 | kit | `serenity_pdf`: open, render, flags, `composeToFile`, `imagesToPdf` + `PageLayout` + `PageSizeDefaults`; signature-stamp spike; ds `ThumbnailGrid` | round-trip tests (order, rotation, 300 pages); spike note | PDF-1 | PLT-29 + PDF-K1 |
| PLT-50 | kit | core `UndoableList`; `serenity_files` iOS "Open in" forwarding | tests; iOS simulator open-in check | PDF-3 | PDF-K2 (DocumentPicker is in core since PLT-9; handles/nudge since PLT-39) |
| PLT-51 | kit | `serenity_pdf` `stampStrokes` (per PLT-49 spike) + `rasterCompress` to file + estimate | render-compare tests | PDF-10 | PDF-K3 |
| **meds** | | | | | |
| PLT-52 | kit | `serenity_notify` hardening for meds: exact-alarm grant flow UI, late-delivery note, budget priority tests with follow-ups/refills, Doze integration test | integration test toggling Alarms & reminders off; forced-idle test | MED-6 | PLT-31 |
| **doc-scanner** | | | | | |
| PLT-53 | kit | `serenity_image` `ImagePrimitives`, `perspective` (out size, maxPixels), `filter`; ds `QuadEditor` | rectify and filter golden-image tests; 100% | DS-1 | PLT-30 + DS-K1 |
| **Recurring** | | | | | |
| PLT-54 | kit | Monthly: Flutter + plugin upgrade release (first in Feb 2027) | fan-out PRs green | recurring | PLT-33 |

Order of play: PLT-1…16 interleave with units B-items (units 1.0 = PLT-16 done + its release item). Then each app's
own items start after the PLT items listed under it. Apps reuse everything above them: tuner needs PLT-21/28/30/36;
white-noise PLT-30/31/32/36; water PLT-33/35/42–46; bill-split PLT-21–24/27/29/33; meds PLT-33/35/42–46.

---

## 9. Questions for the maintainer

1. **Create one `kit` repo for all shared packages and archive `design-system` and `app-core` after the move?**
   Recommended: yes. One SHA per app, skew becomes impossible, one CI. History is kept (subtree import).
2. **Create the `serenityapps-platform-bot` GitHub App (§3.5) so platform updates open PRs in every app?**
   Recommended: yes. A personal token expires with you and its PRs come from your account; an App is scoped to the org.
3. **Let the nightly session merge green platform-bump PRs like its own PRs?** Recommended: yes (extends your
   Dec 24 "Yes, auto-merge"; production releases still wait for your click).
4. **iOS home-screen widgets and share extensions need App Group IDs, and focus-timer/meds' time-sensitive
   notifications need an entitlement, all in the Apple Developer account; ship those on Android first and add iOS
   once the Apple account exists?** Recommended: yes; nothing else waits on it (iOS "Open in" for PDFs and images
   works without an App Group, PLT-50).
5. **focus-timer declares `USE_EXACT_ALARM` as a timer app (Play's policy names timer apps; needs a Play Console
   declaration), and meds asks the user for `SCHEDULE_EXACT_ALARM`, falling back to slightly-late reminders?**
   Recommended: yes. Meds isn't an alarm/timer/calendar app, so `USE_EXACT_ALARM` would risk rejection there.
6. **Use Lucide (ISC) as the one bundled icon set?** Recommended: yes: open licence, consistent line style, works
   with Flutter's icon tree shaking.
7. **Skip F-Droid for now?** `in_app_purchase` pulls the Play Billing Library, which F-Droid doesn't accept.
   Recommended: yes, skip; revisit with a no-purchase flavour if people ask.
8. **One Play upload key for all apps (org secret), with Play App Signing holding each app's signing key?**
   Recommended: yes, decide when you buy the Play account; fewer secrets to rotate.

---

## 10. gh commands (for the maintainer)

Round 2 adds no repositories: `serenity_time`, `serenity_text` and `serenity_barcode` are packages inside `kit`.

`app-template` is already marked as a template repository (GitHub API `is_template: true`, checked Dec 25). If it
ever isn't: `gh repo edit serenityapps/app-template --template`.

**Now** (before PLT-2):
```sh
gh repo create serenityapps/kit --public --description "Shared Flutter packages for serenityapps: design system, app core and device capabilities, one version for every app"
```

**After PLT-5 is merged** (PLT-7; archived repos stay readable, so old pins keep working):
```sh
gh repo archive serenityapps/design-system --yes
gh repo archive serenityapps/app-core --yes
```

**App repos.** Best run after PLT-14 (rebuilt template), so new repos start from it; repos created earlier get
their first PR from `serenity_tool new-app` + `sync`, so it's also safe to run them now.
```sh
gh repo create serenityapps/compass --public --template serenityapps/app-template --description "Private, ad-free compass. Open source, no data collected."
gh repo create serenityapps/level --public --template serenityapps/app-template --description "Bubble level, ruler and protractor kit. Open source, ad-free, no data collected."
gh repo create serenityapps/magnifier --public --template serenityapps/app-template --description "Magnifier with torch, freeze and contrast filters. Open source, ad-free, no data collected."
gh repo create serenityapps/qr --public --template serenityapps/app-template --description "QR and barcode scanner and generator with safe link preview. Open source, ad-free, no data collected."
gh repo create serenityapps/sound-meter --public --template serenityapps/app-template --description "Sound level meter (dB). Open source, ad-free, no data collected."
gh repo create serenityapps/interval-timer --public --template serenityapps/app-template --description "Interval, HIIT and Tabata timer. Open source, ad-free, no data collected."
gh repo create serenityapps/focus-timer --public --template serenityapps/app-template --description "Focus (pomodoro) timer. Open source, ad-free, no data collected."
gh repo create serenityapps/metronome --public --template serenityapps/app-template --description "Precise metronome. Open source, ad-free, no data collected."
gh repo create serenityapps/tuner --public --template serenityapps/app-template --description "Chromatic instrument tuner. Open source, ad-free, no data collected."
gh repo create serenityapps/white-noise --public --template serenityapps/app-template --description "White noise and sleep sounds mixer. Open source, ad-free, no data collected."
gh repo create serenityapps/voice-recorder --public --template serenityapps/app-template --description "Simple voice recorder. Open source, ad-free, no data collected."
gh repo create serenityapps/image-resizer --public --template serenityapps/app-template --description "Image resizer and photo info (EXIF/GPS) remover. Open source, ad-free, no data collected."
gh repo create serenityapps/habits --public --template serenityapps/app-template --description "Habit tracker. Open source, ad-free, no data collected."
gh repo create serenityapps/steps --public --template serenityapps/app-template --description "Step counter. Open source, ad-free, no data collected."
gh repo create serenityapps/water --public --template serenityapps/app-template --description "Water reminder and tracker. Open source, ad-free, no data collected."
gh repo create serenityapps/bill-split --public --template serenityapps/app-template --description "Bill splitter with tip helper. Open source, ad-free, no data collected."
gh repo create serenityapps/pdf-tools --public --template serenityapps/app-template --description "PDF merge, split, reorder, compress and sign, on device. Open source, ad-free, no data collected."
gh repo create serenityapps/meds --public --template serenityapps/app-template --description "Medication reminder. Open source, ad-free, no data collected."
gh repo create serenityapps/doc-scanner --public --template serenityapps/app-template --description "Document scanner to PDF, on device. Open source, ad-free, no data collected."
```
Flags checked against the [gh manual](https://cli.github.com/manual/gh_repo_create) and local `gh 2.89.0 --help`
(`--public`, `--template/-p`, `--description/-d`; non-interactive creation needs a name and a visibility flag).

---

## Not verified (carry into the named PLT item)
- iOS `CMDeviceMotion` heading accuracy mapping to our 4 levels; Android devices without a rotation-vector sensor (PLT-17/18).
- Android media-session exemption from `POST_NOTIFICATIONS` wording (PLT-31); `AudioServiceFragmentActivity` class name (PLT-31/§6).
- iOS AGC/measurement mode with `record` and our Swift session setup (PLT-28); `record` AAC stream + pause + amplitude (VR-0 → PLT-37).
- Licences of SoLoud's bundled third-party sources with `no_xiph_libs` (PLT-30); PDFium licence text (PLT-49).
- Placing vector strokes on an existing PDF page with raw PDFium bindings, and a file writer for `composeToFile` in `pdfrx_engine` (PLT-49/51).
- Dependabot support for pub workspaces (PLT-15).
- `com.android.vending.BILLING` added by the Billing Library; Apple guideline number for Restore; store text
  length limits (PLT-13/16).
- Lucide licence file contents and the SVG→PNG icon pipeline tool (PLT-12, PLT-14).
- `receive_sharing_intent` iOS share-extension setup effort (after the Apple account) and whether it forwards
  `application(_:open:)` for "Open in" (PLT-50).
- `home_widget` interactive callbacks on iOS 17 AppIntents (PLT-43); two-engine SQLite writes (PLT-44 spike).
- `pdf` 3.14.0 and `flutter_zxing` 4.2.0 resolving together with `image` 4.14.0 and `camera` 0.12.2 in the kit lock
  (PLT-27 for zxing; the meds allowlist PR for `pdf`).
- Camera captures carry no GPS EXIF on both reference phones (PLT-22).

---

## Change log, round 2 (2026-12-25)

Reconciles the change requests in the 20 app specs (§8–§9 of each). Decision: **Accepted**, **Adjusted** (accepted
with a different home or shape) or **Rejected**, each with a one-line reason.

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
