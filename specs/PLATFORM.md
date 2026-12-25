# PLATFORM.md: the shared platform for all 20 serenityapps

Status: draft v3b (round 3b, app requests), 2026-12-25, by the software-architect role. Final word on shared code,
versions and CI (supersedes the "tentative" platform notes in `_BRIEF.md`). App specs name the shared APIs they use
from here; where an app spec needs something this file doesn't have, the app spec says so and this file gets a PLT item.
Round 2 reconciled the 20 app specs' requests ("Change log, round 2"). Round 3 resolves the round-1 expert reviews
(`reviews/round1/`) and applies `reviews/round1/DECISIONS-round1.md`; every change is in "Change log, round 3" at the
end and, per finding, in `reviews/round1/resolution-PLATFORM.md`. Round 3b answers the four app groups' "Requests
for PLATFORM" from the same round ("Change log, round 3b" at the end; per request in
`reviews/round1/resolution-PLATFORM-3b.md`). **PLT ids are never renumbered**: items split in
round 3 keep their id with a letter suffix (PLT-9a…9d), so app specs' references stay valid.

Facts checked on 2026-12-25 are linked. Package versions, publishers and licences come from the pub.dev API
(`/api/packages/<name>`, `/publisher`, `/score`) on that date; plugin manifest permissions come from reading each
plugin's `android/src/main/AndroidManifest.xml` in its pub.dev archive. Things not verified are marked **(verify)**.

Contents: 1 repo map · 2 capability packages · 3 one version set · 4 workflows · 5 design system ·
6 app template · 7 shared policies · 8 plan items · 9 questions · 10 gh commands · not verified · change log, round 2 ·
change log, round 3 · change log, round 3b.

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
    apps.yaml                  # app repos that receive platform bump PRs: {repo, state: building | released}, no SHA (ARC-72)
    CHANGELOG.md               # one changelog, sections per package, "Migration" and "Format changes" notes
    .github/CODEOWNERS         # maintainer owns the gate paths (§7.11)
    docs/decisions/            # kit ADRs 0001–0007 (§8 PLT-2)
    docs/device-checks.md      # what stays manual, run once per kit minor (PLT-55)
    packages/
      serenity_time/           # foundation, pure Dart: Clock, SegmentClock, DayKey/DailySeries, Recurrence
      serenity_text/           # foundation, pure Dart: number parse/format, search folding, CSV, URL inspection
      serenity_ui/             # design system (from design-system repo, history kept)
      serenity_core/           # app shell + plumbing (from app-core repo, history kept)
      serenity_test/           # golden + a11y harness, shared fakes (dev dependency)
      serenity_tool/           # CLI: platform check, sync, policy, store metadata (dev dependency)
      serenity_permissions/    # platform service layer (§1 layer 3.5): runtime permissions + PermissionGate UI
      serenity_sensors/        # orientation, gravity, heading (native on both platforms, no plugin)
      serenity_camera/         # preview, torch, zoom, exposure, freeze, capture, frame stream
      serenity_barcode/        # barcode decode/encode (zxing-cpp via flutter_zxing)
      serenity_mic/            # mic PCM/level streams, crash-safe recording to file
      serenity_audio/          # low-latency playback, cue scheduling, generated audio, TTS, background playback
      serenity_notify/         # local notifications, scheduling, exact alarms, system-change handling
      serenity_db/             # sqflite + migrations + export/import of tables + background open
      serenity_files/          # photo picker, incoming share/open-with, save as / save to folder, gallery, free space
      serenity_image/          # inspect/resize/strip metadata/perspective/filters
      serenity_pdf/            # PDF writer on pure-Dart `pdf`: images → PDF, text reports (round 3; PDFium is pdf-tools-only)
      serenity_homewidget/     # home-screen widget data bridge
      serenity_versions/       # resolution probe: lists app-only third-party deps (no code)
    catalog/                   # component catalog app (workspace member, never shipped); also the kit's
                               # integration-test host for native code (PLT-55)
    native-probe/              # build-only app (never run or shipped), a workspace member resolving from the kit lock;
                               # generated pubspec lists every packages/* member and every app_direct_dependencies
                               # plugin; android/ and ios/ written by sync; native-deps builds it (§3.3, round 4)
    native-deps.lock           # committed resolved native list of native-probe (§3.3, round-3 review SE-118)
    tree-shake-baseline.json   # {flutter, retained}: what the unmodified template keeps of dart:_http/socket code,
                               # regenerated in the PR that bumps platform.flutter (§3.3, §4, round 4)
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
3.5. **Platform services** `serenity_permissions` (round 3): imports core, ui, foundation only; capability packages
   may import it; it imports no capability package.
4. **Capability packages**: import core, ui, foundation and `serenity_permissions`; never each other.
   A type two capability packages must share (e.g. `LumaFrame` from camera to barcode, `PickedFile` from files to
   image/pdf) lives in core.
5. **Apps** import anything above; nothing imports an app. `serenity_test` and `serenity_tool` are dev-only.

`serenity_tool policy` also fails when a kit public type name equals one exported by `package:flutter/widgets.dart`
or by another kit library (round 3; the clashes `Orientation` and `Precision` are renamed in §2.3), and kit has one
test file that imports every `serenity_*` library plus `package:flutter/widgets.dart` and must compile.

### Migration plan from today's repos

0. **PLT-3a (round 3, before anything else):** the converter test APK ships from today's repos on their current pins
   (`build-android.yml` + `test-release.yml` called from units), as asked on Dec 24. The migration reuses both files.
1. **Maintainer:** create `kit` (PLT-1a, command in §10), ~2 minutes. The platform bot (PLT-1b, §3.5) is needed only
   by PLT-15's fan-out; the repo rules and environments (PLT-1c, §3.6) before the policy tool lands (PLT-4a).
2. **PLT-2:** import history: `git subtree add --prefix=packages/serenity_ui https://github.com/serenityapps/design-system main`,
   same for `app-core` → `packages/serenity_core`. Add the workspace root, switch `serenity_core`'s
   `serenity_ui` dependency to `path: ../serenity_ui`, set every package to `version: 0.3.0`,
   `environment: {sdk: ^3.14.0, flutter: 3.50.4}`, `resolution: workspace`. Commit `platform.yaml` v1.
3. **PLT-3/4:** kit CI through `workflows`; `serenity_tool check` exists.
4. **PLT-5:** units and app-template switch to kit git dependencies at one SHA (fixes G2 for good).
   Backlog items that targeted `ds`/`core` (G2, G6, G4, B1–B4, B10) now target `kit`.
5. **Maintainer:** archive the old repos (§10). Archived repos stay readable, so any old SHA still resolves.
   Before archiving, PLT-5 adds a README line "Moved to serenityapps/kit/packages/…".
6. Remove `SHARED_PINS.md` from ENGINEERING §13.2 in favour of "the kit SHA is the `ref` of the `serenity_*`
   dependencies in the app's own `pubspec.yaml` (the single record): the latest kit release for released apps, any
   green kit `main` SHA (never a commit off `main`, SEC-31) that isn't older than its current `ref` for the app under
   construction" (§3.3, ARC-72;
   PLT-6 edits ENGINEERING/DECISIONS). `apps.yaml` records membership and state only.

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

**Testability rules (round 3; DECISIONS-round1 #7):**
- No static factories on interfaces. Anything that opens a resource is an injectable interface held in
  `AppDependencies`: `CameraService.open`, `AudioEngineFactory.init`, `DatabaseOpener.open` (each with a fake in
  `testing.dart`). Only entrypoint registration (`registerBackgroundHandler`, `registerSystemChangeHandler`,
  `registerActionHandler`) stays static: it registers a callback, there's nothing to fake.
- Every plugin is reached through one **adapter** class that takes the plugin object through its constructor and holds
  no logic; adapter tests mock the plugin type with `mocktail`. Static/top-level plugin entry points
  (`PdfDocument.openFile`, `FlutterImageCompress.compressWithFile`, `SoLoud.instance`, `zx`, platform channels) sit
  behind a one-method **port** in `lib/src/native/` (≤20 lines per file, no branches). `lib/src/native/**` is the only
  path excluded from the 100% unit gate, and only for a package whose native paths are exercised by the kit
  integration job (PLT-55); `serenity_tool check` verifies the exclusion list equals `lib/src/native/**` and the cap
  (Q12).
- Before a done-when relies on a native engine running in host `flutter test` (zxing-cpp, SoLoud, PDFium,
  `flutter_image_compress`), the item's spike verifies it on `ubuntu-latest`; a host binary is pinned by checksum and
  cached, never downloaded at test time. If it doesn't run on the host, the test moves to PLT-55 and the done-when
  says so.

**Keeping `serenity_core` from becoming a dumping ground (round 2).** Pure logic that several apps share but that has
nothing to do with the app shell goes into two small *foundation* packages instead of core:
- `serenity_time` (pure Dart): `Clock`, `SegmentClock`, calendar days (`DayKey`, `DailySeries`, `SeriesStats`,
  `PeriodWindow`), schedules (`Recurrence`) and `TrashRetention` (ARC-73). 7 apps.
- `serenity_text` (pure Dart): `LocaleNumberParser`, `SignificantFormatter`, `foldForSearch`, `CsvWriter`,
  `UrlInspector` + `Punycode`. 12 apps (and core itself, for `SafeLauncher`).

Foundation packages import no Flutter and only pure-Dart allowlisted packages (`intl`, `timezone`, `meta`), so they
test with `dart test` and can be imported by every layer (§1). Core keeps only app plumbing: architecture, storage
(incl. `PrefKey`), shell, supporter, links, sharing/clipboard, lifecycle, jobs, and the few data types capability
packages must share (`PickedFile`, `LumaFrame`). Round 3 adds plumbing that wraps no plugin: `StreamWorker`,
`BackgroundTask`, `AppLockGate`, `AudioSessionPolicy` (data only); round 3b adds `WorkDir` (dart:io + path_provider,
which core already has, so meds doesn't pull `serenity_files`' plugins) and `IdGenerator`. (`TrashRetention`, added in
round 3b, lives in `serenity_time` since round-2 review ARC-73: it is date arithmetic, and ds must be able to use it.)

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
| pdf-tools | | | | | | | | | | | ● | ● | ● | | PDFium engine (`pdfrx_engine` + `pdfium_flutter`/`pdfium_dart`, round 3, ARC-10); 3 OFL handwriting fonts |
| meds | ● | ● | ● | | | | | | ● | ● | | | ● | | local_auth; Noto Sans (OFL); recents-preview hiding; `AppLockGate` and `WorkDir` from core (no `files`, round 3b) |
| doc-scanner | | | ● | | ● | | | | | | ● | ● | ● | | |

● uses · ○ optional (the app spec decides; the package exists anyway). Every app uses `serenity_core`, `serenity_ui`,
`serenity_test`, `serenity_tool`. Users per package: time 7, text 12, permissions 13, sensors 2, camera 4, barcode 2,
mic 3, audio 6, notify 4, db 10, files 7, image 3, pdf 3 (writer only), homewidget 3. interval-timer, metronome and white-noise need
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
| [pdf](https://pub.dev/packages/pdf) | 3.14.0 | nfet.net | Apache-2.0 | 2026-12-18 | no | no | — (pure Dart) | pdf (round 3: moved from meds-only; writer for meds, doc-scanner, pdf-tools). Must resolve with `image` 4.14.0 in the kit lock **(verify in PLT-49)** |
| [home_widget](https://pub.dev/packages/home_widget) | 0.11.0 | antonborri.es | BSD-3 | 2026-12-14 | no | no | none | homewidget |
| [wakelock_plus](https://pub.dev/packages/wakelock_plus) | 1.8.2 | fluttercommunity.dev | BSD-3 | 2026-10-22 | no | no | none | core (`ScreenAwake`) |
| [share_plus](https://pub.dev/packages/share_plus) | 13.3.1 | fluttercommunity.dev | BSD-3 | 2026-10-01 | no | no | none | core (`ShareService`) |
| [file_selector](https://pub.dev/packages/file_selector) | 1.1.0 (impl. `file_selector_android` 0.5.2+13, 2026-12-21; `file_selector_ios` 0.5.3+7, 2026-10-17) | flutter.dev | BSD-3 | 2025-11-21 (app-facing package) | no | no | none | core (`DocumentPicker`, import). **Fails §13.1's 12-month rule on the app-facing package**; passes if the implementation packages count (Q17). If Q17 is no: `DocumentPicker` goes native next to `FileSaver` (~80 lines, same SAF / UIDocumentPicker APIs) in PLT-26 |
| [in_app_purchase](https://pub.dev/packages/in_app_purchase) | 3.3.2 | flutter.dev | BSD-3 | 2026-12-10 | Play Billing Library (not GMS; pre-approved) | store only | Billing lib adds `com.android.vending.BILLING` **(verify with aapt2 in PLT-16)** | core (supporter) |
| shared_preferences, path_provider, url_launcher, intl | 2.5.6, 2.1.7, 6.3.3, 0.20.3 | flutter.dev / dart.dev | BSD-3 | 2026 | no | no | none | core (`intl` also text) |

**`serenity_sensors` wraps no plugin** (round 2): it is native on both platforms (§2.3). `sensors_plus` is dropped.

App-only plugins (in `serenity_versions`, not wrapped):

| Plugin | Version | Publisher | Licence | Notes | App |
| --- | --- | --- | --- | --- | --- |
| [flutter_foreground_task](https://pub.dev/packages/flutter_foreground_task) | 11.0.3 (2026-09-07) | pravera.me | MIT | Supports Android 14 `microphone` type. Its manifest adds FOREGROUND_SERVICE, WAKE_LOCK, **RECEIVE_BOOT_COMPLETED**, POST_NOTIFICATIONS and an exported `RebootReceiver` plus a `RestartReceiver` → voice-recorder removes RECEIVE_BOOT_COMPLETED and both receivers with `serenity.yaml android.remove` (round 3b, §6). | voice-recorder |
| [local_auth](https://pub.dev/packages/local_auth) (+ local_auth_android 2.4.0) | 3.0.4 (2026-12-15) | flutter.dev | BSD-3 | system biometrics/PIN for the app lock; adds `USE_BIOMETRIC`; needs `MainActivity : FlutterFragmentActivity` (sync, §6) | meds |
| [pdfrx_engine](https://pub.dev/packages/pdfrx_engine) + [pdfium_flutter](https://pub.dev/packages/pdfium_flutter) / [pdfium_dart](https://pub.dev/packages/pdfium_dart) | 0.11.0 (2026-12-25) / 0.4.4 (2026-11-17) / 0.4.5 (2026-12-21) | espresso3389.jp | MIT; PDFium BSD-3 **(verify)** | **Round 3: moved out of kit (one user).** PDFium engine behind pdf-tools' own `PdfEngine` (open, render, page text, compose to file, stamp, raster compress). `pdfrx_engine` depends on `http` for `openUri` only; never referenced by our code (policy-checked) and tree-shaken out of release builds (CI-checked, PLT-49c, round-2 review SEC-29); Android release builds also have no INTERNET permission; `openUri` is a banned entry point (§3.2). **Round 3b: pdf-tools chose option A** (documented exception, not a fork; pdf-tools §8.7): `http` arrives through `pdfrx_engine` (runtime, 2 files, unused paths) and `pdfium_dart` (build hook only) and is allowed for pdf-tools alone by the `network_dependency_exceptions` entry in §3.1, with the upstream importer-set check (PLT-49c, PLT-54). PDFium binaries are downloaded at build time (Android: bblanchon/pdfium-binaries, checked by `verifyPdfiumArchive`; iOS: XCFramework via SwiftPM with a pinned checksum); pinned to `chromium/8125` non-V8 archives | pdf-tools |
| [just_audio](https://pub.dev/packages/just_audio) | 0.10.6 (2026-06-29) | ryanheise.com | Apache-2.0/MIT | **Conditional:** added to the allowlist only by the VR-0 ADR PR if SoLoud fails as a long-file player (memory or pitch). It then implements kit's `FilePlayer` inside voice-recorder. 12-month rule turns in June 2027: watch | voice-recorder |

Rejected: `mobile_scanner` (ML Kit on Android), `zxing2` (last release 2025-06-06, fails the 12-month rule),
`flutter_compass` (last release 2024-11-17, stale), `sensors_plus` (round 2: its iOS magnetometer is the raw,
uncalibrated `CMMotionManager.startMagnetometerUpdates` stream, read in its `FPPStreamHandlerPlus.swift`; heading must
come from native fusion on both platforms anyway, so the plugin adds nothing), `geolocator` (Android implementation
depends on Play services location **(verify at compass Q1)**), `syncfusion_flutter_pdf` (commercial licence), `pdfrx`
widgets package (pulls `material_ui`; pdf-tools uses `pdfrx_engine` directly), `patrol` (round 3: not adopted; the
`BackgroundHarness`, host-side `adb` phases and pre-granted permissions cover the planned tests, kit ADR 0007; the
`integration-test.yml` `runner` input exists so a later ADR can switch it on without a workflow change), `pedometer` (steps writes its own native
code, so no CoreMotion pedometer symbols or ACTIVITY_RECOGNITION leak into other apps), `just_audio` as the kit
engine (`flutter_soloud` covers playback, sample-accurate scheduling and generated PCM in one engine; just_audio is
only a conditional single-app file player, above), `flutter_tts` (one call, native `SpeechRenderer` is under 200
lines per platform, and its last release turns 12 months old in Jan 2027), `punycode` (last release 2021-02-25, no
verified publisher; RFC 3492 decoding is ~80 lines in `serenity_text`), `fftea` (unverified publisher, stale; tuner
writes its FFT), `opencv_dart` (deferred: size; doc-scanner's fallback with an ADR), `melos` (not needed with pub
workspaces).

### 2.2.1 Plugin risk register (round 3)

"12-month" = the date §13.1's rule fails if no new release appears. `serenity_tool deps-health` (scheduled kit job,
PLT-15c) reads pub.dev metadata weekly, warns at 10 months and opens an issue at 11 months, so a replacement is planned
before a plugin ages out of every app at once.

| Plugin | Apps | Owner | 12-month | Exit plan |
| --- | --- | --- | --- | --- |
| flutter_soloud | 6 | one person | 2027-12-19 | fork into the org (SoLoud core zlib); FFI bindings are ours to keep building |
| audio_session | 6 (via audio) + mic apps | one person | **2027-06-29** | native session config, ~150 lines (the iOS measurement Swift already exists) |
| audio_service | 3 | one person | **2027-06-29** | native media-session FGS ~400 Kotlin + `MPNowPlayingInfoCenter` ~100 Swift, or fork |
| receive_sharing_intent | 7 (via files) | one person | **2027-06-24** | native intake ~150 Kotlin (PLT-23 may already replace the Android side, SEC-05) + iOS `application(_:open:)` |
| flutter_image_compress | 3 | org (fluttercandies) | 2027-07-25 | native `Bitmap`/`ImageIO` encode, ~150 lines |
| record | 3 | one person | 2027-11-11 | fork, or native `AudioRecord`/`AVAudioEngine` ~400 lines |
| flutter_zxing | 2 | one person | 2027-12-09 | fork into the org (zxing-cpp upstream is maintained) |
| flutter_local_notifications | 4 | one person, widely used | 2027-12-15 | fork |
| home_widget | 3 | one person | 2027-12-14 | fork |
| gal | 7 (via files) | one person | 2027-12-15 | native MediaStore + `PHPhotoLibrary` save, ~80 lines |
| flutter_timezone | 4 | one person | 2027-10-03 | native zone name, ~20 lines per platform |
| sqflite | 10 | one person (tekartik) | 2027-12-18 | fork, or `sqlite3` package with our own thin layer |
| pdf | 3 | one person | 2027-12-18 | fork (pure Dart) |
| file_selector | all (core) | flutter.dev | **expired 2026-11-21** (app-facing) | Q17; else native `DocumentPicker` (PLT-26) |
| permission_handler | 13 | org (Baseflow) | 2027-12-07 | native status/request, ~200 lines |
| camera, image_picker, in_app_purchase, shared_preferences, path_provider, url_launcher | many | flutter.dev | rolling | first-party; no plan needed |
| pdfrx_engine, pdfium_flutter, pdfium_dart (app-direct, round 3b dates) | pdf-tools | one person | 2027-11-17 (pdfium_flutter; pdfrx_engine 2027-12-25, pdfium_dart 2027-12-21) | fork, or our own FFI over `pdfium_dart`'s bindings; PDFium pin watched by PLT-54 (SEC-10) |
| flutter_foreground_task (app-direct, round 3b) | voice-recorder | one person | **2027-09-07** | native `microphone` FGS, ~150 Kotlin (start/stop, notification with controls) |
| local_auth (app-direct, round 3b) | meds | flutter.dev | 2027-12-15 | first-party; else `BiometricPrompt` / `LAContext` behind the same `DeviceAuthenticator`, ~150 lines |
| just_audio (conditional, round 3b) | voice-recorder only if VR-0 picks it | one person | **2027-06-29** | `SoloudFilePlayer` with chunked decode, or native `MediaPlayer`/`AVAudioPlayer` behind `FilePlayer` |

### 2.3 Package APIs

Signatures are the target interface; names may change in review, shapes shouldn't.

**`serenity_time`** (foundation, pure Dart; deps `timezone`, `meta`). Users: interval-timer, focus-timer, white-noise
(`SegmentClock`); focus-timer, habits, steps, water, meds (days; round 3: focus-timer uses them, PLT-42a lands before
it); habits, water, meds (`Recurrence`); every package and view model that needs time (`Clock`).
```dart
abstract interface class Clock {            // SystemClock; FakeClock in testing.dart
  DateTime now(); Stopwatch stopwatch();
  Timer timer(Duration d, void Function() cb);                 // round 3 (SE-03): timers come from the clock too
  Timer periodic(Duration d, void Function(Timer t) cb);
}
// FakeClock.elapse(Duration) advances wall time, every stopwatch and pending timers together (on dev-only
// `fake_async`, dart.dev). Policy (ENGINEERING §12, PLT-6): no `Timer(`, `Timer.periodic(`, `DateTime.now()` or
// `Stopwatch()` in any `lib/` outside `SystemClock`; every view model or use case with time behaviour takes a `Clock`.

// Trash retention (round 3b, camera 11 / data 13; moved here from core in round-2 review ARC-73: pure date
// arithmetic, so ds, core, serenity_db and doc-scanner can all import it). Purge runs at launch on the injected Clock (§7.9).
abstract final class TrashRetention {
  static const Duration keep = Duration(days: 30);
  static bool isExpired(DateTime deletedAt, DateTime now);
  static int daysAgo(DateTime deletedAt, DateTime now);   // "Deleted 3 days ago"
}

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
  ClockSnapshot snapshot();                 // JSON {"v": 1, …}; wall anchor used only after process death
  static Result<SegmentClock> restore(ClockSnapshot s, {required Clock clock, required List<Segment> segments});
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
                            // | IntervalWindow(start, end, every, weekdays); times optional (habits store day rules only)
  Map<String, Object?> toJson();                                    // {"v": 1, "type": …}
  static Result<Recurrence> fromJson(Map<String, Object?> j);       // accepts every earlier "v"; validates (SEC-07):
      // n 1–365, every 1 min–24 h, ≤24 times/day, minutes 0–1439, weekdays non-empty ⊆ 1–7, anchor within ±100 years
  bool isDue(DayKey d);                                             // round 3 (ARC-58): "is due on day d"
  Iterable<DateTime> occurrences(DateTime from, DateTime to, tz.Location loc, {int max = 500});
      // DST gap → shifted forward (02:30 → 03:00); overlap → fires once; never yields more than `max` per call
}
```
**Versioned formats (round 3, DECISIONS-round1 #13).** Every kit type with `toJson` (`ClockSnapshot`, `Recurrence`,
`ExportEnvelope`, `SessionManifest`) writes `"v"`; `fromJson` returns `Result<T>` and accepts every earlier `v`; a
reader is never removed. Frozen fixtures live in `packages/<pkg>/test/fixtures/formats/<Type>/v<N>.json` and are
decoded by a test forever (D23); CHANGELOG has a "Format changes" heading. Apps that persist a kit format wrap it in
their own v-tagged record and add it to their `MigrationHarness` fixtures.

**`serenity_text`** (foundation, pure Dart; deps `intl`, `meta`). Users: units, compass, level(○), qr, sound-meter,
focus-timer, voice-recorder, habits, steps, water, bill-split, meds; core (`SafeLauncher`); `serenity_pdf` (`RegionDefaults`).
```dart
class LocaleNumberParser {                  // forgiving: grouping/decimal per locale, spaces, unicode minus, "1/2", "1 1/2"
  LocaleNumberParser(String locale);
  NumberParse parse(String input);          // Ok(value, {readAs, ignoredSuffix}) | Invalid(reason); readAs set when a
}                                           // separator was read as grouping; "5 km" → Ok(5, ignoredSuffix: "km")
class SignificantFormatter { SignificantFormatter(String locale);
  String format(double v, {DigitPrecision p = const DigitPrecision.auto()}); }   // round 3: was `Precision` (clash)
String stableHash(String s);                // round 3 (SE-12): lowercase hex FNV-1a-64 over utf8; fixed test vectors.
                                            // The only hash allowed in anything persisted (never hashCode/Object.hash)
class RegionDefaults {                      // round 3 (SE X9): one table instead of per-app guesses
  static RegionDefaults of(Locale l);       // firstWeekday (intl DateSymbols.FIRSTDAYOFWEEK), measurement (metric |
}                                           // us | uk), paper (a4 | letter), from the locale's country code; round 3b:
                                            // distance (km | mi: US, GB, LR, MM → mi) and volume (ml | usFlOz: US → usFlOz)
                                            // so units, steps, water and pdf-tools read one table
String foldForSearch(String s);             // lowercase + diacritics removed (table-driven) + whitespace collapsed
class CsvWriter {                           // RFC 4180 quoting; String cells starting with = + - @ TAB CR get a ' prefix
  CsvWriter(List<String> header); void row(List<Object?> cells); String build();
}   // round 3b (sensors R4): `num` cells are written locale-free ('.' decimal, no grouping) and never prefixed, so
    // -2.5 stays a number; only String cells are escaped. Strictly tabular: no comment or preamble lines (§7.8)
abstract final class Punycode { static String? decodeLabel(String xnLabel); }      // RFC 3492, tested with its vectors
class UrlInspector {                        // pure; never resolves or fetches anything
  UrlReport inspect(Uri u);                 // host (decoded), warnings: punycode(+mixed script), userinfo, ipHost, http,
}                                           // shortener (list passed in by the app), port, overlong/bidi/control, blockedScheme
```

**`serenity_core`** (existing, grows). Used by all apps. Imports `serenity_ui`, `serenity_text`, `serenity_time`.
- Architecture: `Result<T>` (`Ok`/`Error`), `Command0<T>`, `Command1<T, A>`, `ViewModelHost<T>`, `AppScope`,
  `Log`, `installErrorHandlers()` (G6). Re-exports `Clock` from `serenity_time`.
- Ids (round 3b, audio request 3): `abstract interface class IdGenerator { String uuidV4(); }`, `SecureIdGenerator`
  (`Random.secure()`, RFC 4122 v4, ~15 lines, no `uuid` package) held in `AppDependencies`; `SeededIdGenerator` in
  `serenity_test` (core's fakes live there). Every new row id, intake file name (§2.3 `serenity_files`) and session id uses it.
- Storage: `KeyValueStore` on `SharedPreferencesWithCache`, setters return `Future<Result<void>>` (G29). Three stores:
  `KeyValueStore.backedUp()` (default), `KeyValueStore.deviceLocal()` **excluded from backups on both platforms** for
  per-device values (level calibration and ruler scale, sound-meter offset), and `KeyValueStore.session()` (round 3,
  SEC-12) for restore-after-process-death state (qr's open result, pdf-tools' workspace pointer): backup-excluded like
  deviceLocal and cleared at cold start when older than 1 hour. Android: separate prefs files excluded by the managed
  backup rules; iOS: JSON files in Application Support marked `isExcludedFromBackup` (~15 lines of Swift in core).
  Backup rules exclude whole files, so per-key exclusion isn't possible; separate stores are the mechanism.
- **Typed keys** (round 3, DECISIONS-round1 #12): `PrefKey<T>(String name, {required int version, required T fallback,
  required PrefCodec<T> codec, PrefStore store = PrefStore.backedUp})` resolves to `<appKey>.v<version>.<name>`
  (`appKey` = last segment of `serenity.yaml` `id`, e.g. `units.v1.precision`). `enum PrefStore { backedUp,
  deviceLocal, session }` maps one-to-one to the three stores above (round 3b, audio request 8). `name` is a
  const lowerCamelCase identifier (`[a-z][A-Za-z0-9]*`, e.g. `lastWorkoutId`); a family of values (one per workout
  kind) is one JSON-map key, never a computed name; policy checks both. `T read(PrefKey<T>)` (missing or corrupt
  → fallback + `Log.warn`), `Future<Result<void>> write(PrefKey<T>, T)`; codecs `bool/int/double/string/enumByName/
  json(fromJson, toJson)`. `serenity_test` `expectPrefKeyContract(key, samples, corrupt: […])` replaces per-key tests;
  `serenity_tool policy` fails on string-literal keys passed to `KeyValueStore` in app `lib/`.
- Shared data types: `PickedFile` (path, name, mime, length; produced by files/core pickers, consumed by image/pdf),
  `LumaFrame` (Y plane bytes, width, height, rowStride, rotation, timestamp; produced by camera, consumed by barcode
  and app detectors). They live here because capability packages don't import each other.
- Export/import: `ExportEnvelope` (§7.4), `ExportService.share(envelope, {CsvWriter? csv})`,
  `ImportService.pick() → Result<ExportEnvelope>`, `EnvelopeMigrator` interface the app implements; it validates value
  ranges for every model before the preview (§7.7, SEC-07).
- `DocumentPicker.pick(List<String> mimes, {bool multiple}) → Result<List<PickedFile>>` (file_selector; the one
  document picker; `ImportService` uses it).
- `ShareService`: `shareText(String)`, `shareFile(ShareFile)`, `shareFiles(List<ShareFile>)` (`ShareFile` = bytes or
  path, mime, suggested name) on share_plus.
- **Work sessions** (round 3, UX-09; moved from `serenity_files` to core in round 3b, data request 12, so meds gets
  them without `gal`/`receive_sharing_intent`/`image_picker`; reshaped per camera request 3):
  ```dart
  abstract interface class WorkDir {                    // <app support>/work/<sessionId>/, backup-excluded (§7.4)
    Future<WorkSession> start(String kind, {bool restorable = false});   // kind: 'resize', 'workspace', 'report', 'trim'…
    Future<List<WorkSession>> pendingSessions({String? kind});  // restorable, never discarded, last change < 24 h; newest first
    Future<void> cleanOnLaunch();   // deletes discarded sessions, non-restorable ones from earlier launches and any whose
  }                                 // last change is > 24 h old; never a pending one before the user answers
  abstract interface class WorkSession { String get id; String get kind; Directory get dir;
    SessionManifest? get manifest;
    Future<void> writeManifest(SessionManifest m);     // also records the last-change time (in the session's own
                                                       // `session.json`, on the injected Clock; file dates aren't read)
    Future<void> discard(); }                          // Save-and-leave, Discard, Start over: deletes the folder
  ```
  `SessionManifest` is app JSON with `"v"` (§2.3 versioned formats). The manifest is the restore store for
  image-resizer and pdf-tools (never `KeyValueStore`, SEC-12/SEC-26). Users: qr (photo decode copies, PNG/SVG for
  share), voice-recorder (trim/remux temp), image-resizer, pdf-tools, doc-scanner (exports), meds (report files,
  non-restorable, removed at the next launch); `serenity_files`' intake copies into the current session. A cold start
  that finds a pending session shows the inline line "Continue where you left off?" with Continue / Discard
  (`CoreLocalizations`). `FakeWorkDir` (temp dir + `FakeClock`) in `serenity_test`.
- `ClipboardService.copy(String text, {bool sensitive = false}) → Result<void>` (never reads the clipboard; ENGINEERING
  §18). `sensitive` (round 3, SEC-11): Android 13+ sets `ClipDescription.EXTRA_IS_SENSITIVE` (no preview, no keyboard
  suggestion); iOS writes local-only with a 2-minute expiry. Used for Wi-Fi passwords and similar.
- `LiveSourceLifecycle`: stops a live source (camera, mic, sensors) on `paused`/`hidden`, restarts on `resumed`,
  debounces rapid toggles.
- `JobRunner<I, O>`: runs items through an async step; progress stream, cancellation token, per-item `Result`,
  concurrency 1–2, `ScreenAwake` while running. `UndoableList<T>`: move/insert/remove/replace with bounded undo/redo
  and a change stream.
- `TrashRetention` moved to `serenity_time` (round-2 review ARC-73; see there). Core supplies the "Recently
  deleted" strings as data: it **builds** the `serenity_ui`-defined `RecentlyDeletedLabels` and `MissingMediaLabels`
  (`CoreLocalizations.recentlyDeletedLabels`, `CoreLocalizations.missingMediaLabels`; core defines neither type,
  round-3 review architect note), with ICU-plural count labels, plus a thin `RecentlyDeletedSection` that binds those
  labels and `TrashRetention.daysAgo` on the injected `Clock` to the ds `RecentlyDeletedList`. Apps use either.
- `StreamWorker<I, O>` (round 3, DECISIONS-round1 #12; pure Dart, `dart:isolate`): one long-lived worker isolate
  over a stream, for sound-meter, tuner and doc-scanner.
  ```dart
  abstract interface class WorkerStep<I, O> { O? process(I input); void reset(); }
  abstract interface class StreamWorkerFactory {   // round 3b (audio request 9): no static factory on an interface (#7)
    Future<Result<StreamWorker<I, O>>> spawn<I, O>(WorkerStep<I, O> Function() createStep,
        {Backpressure policy = Backpressure.dropWhileBusy});   // createStep is a top-level/static function
  }                                                // IsolateStreamWorkerFactory in AppDependencies
  abstract interface class StreamWorker<I, O> {
    void push(I input);                       // TypedData moved with TransferableTypedData
    Stream<O> get results; Stream<WorkerError> get errors; void reset(); Future<void> dispose();
  }
  // serenity_test: InlineStreamWorker runs the step synchronously for VM tests; InlineStreamWorkerFactory spawns it.
  ```
- `BackgroundTask.run<D>({required Future<D> Function() buildDeps, required Future<void> Function(D deps) body,
  Duration timeout = const Duration(seconds: 20)})` (round 3, #12): the one headless-engine bootstrap
  (`DartPluginRegistrant.ensureInitialized()`, error handlers, `Log`, timeout, disposal). `serenity_notify`'s
  background/system-change handlers and `HomeWidgetBridge.registerActionHandler` run their callback inside it; sync
  generates `lib/background_entrypoints.dart` (§6), so an app supplies only `buildDeps` and its write use case.
- `AppLockGate` (round 3, DECISIONS-round1 #15; reverses round 2's "stays in meds"): sits **above the Navigator**;
  every route from a notification payload, widget launch, deep link, catch-up banner or process-death restore is
  queued and pushed only after unlock; Back from the lock screen leaves the app. Timeout uses a monotonic clock
  (Android `SystemClock.elapsedRealtime`, iOS `ProcessInfo.systemUptime`, via `Clock.stopwatch()` while alive and a
  native uptime read across backgrounding), never wall time. Takes an injected `DeviceAuthenticator` interface (meds
  implements it with app-direct `local_auth`) whose `authenticate(String reason)` returns `AuthOutcome { success,
  cancelled, lockout, permanentLockout, notAvailable, noCredentials, error }` (round 3b, data request 5): cancelled,
  lockout, permanentLockout and error keep it locked with an Unlock button; only notAvailable / noCredentials unlock,
  turn the lock off and say why. Wired only when `serenity.yaml app_lock: true` (§6). Tests per
  outcome with `FakeDeviceAuthenticator`; one user today (meds), in core because it must wrap the Navigator and the
  notification routing that core owns.
- `AudioSessionPolicy` (round 3, SE-10; data only: `playback`, `mixWithOthers`, `measure`, `record`): the one
  owner of the iOS `AVAudioSession` / Android focus configuration. `serenity_audio` applies it through
  `audio_session`; `serenity_mic`'s `MicInput` and `Recorder` start `record` with its option to leave the session
  alone **(verify the option name in record 7.2.0 `IosRecordConfig`)** and request `measure` (sound-meter, tuner:
  `.playAndRecord`/`.measurement`, no processing) or `record` (round 3b, camera request 14: voice-recorder;
  `.playAndRecord`, default mode, Bluetooth input allowed, playback through the speaker after stop). Round 3b drops
  `measureAndPlay`: tuner stops the mic while its reference tone plays (audio request 6), so no app listens and plays
  at once. Catalog iOS-simulator test: `measure` → `playback` → `record` switches leave mic and output working.
- Shell: `SerenityShell`, `SettingsScreen.build(appRows)`, `AboutInfo` (version from
  `--dart-define=SERENITY_VERSION`). **Core contributes at most 4 rows (round 3, DECISIONS-round1 #1):**
  **Appearance** (System/Light/Dark); **Haptics** (only when `serenity.yaml` `haptics: true`); **Support and rate**
  (sub-screen: "Support · <price> once", "Rate on Google Play / the App Store", "Restore purchase"); **Help and
  about** (sub-screen: Help and tips, About with version, Apache-2.0, source link and "This app collects no data",
  Open-source licences, Privacy, Diagnostics). The Open-source licences page also lists the app's third-party assets
  (title, author, licence, source) from `assets/third_party_assets.json`, which sync generates from `ASSETS.yaml`
  (round 3b, audio request 4): white-noise's sound credits live there, with no app row or extra screen. An app adds **at most 8 rows**, so D15 (≤12) holds everywhere;
  Backup (Export/Import) is one app row opening a sheet (D24 stays ≤3 taps). `SettingsScreen` asserts ≤8 app rows in
  debug and in a widget test.
- Supporter: `SupporterStore` + `InAppPurchaseSupporterStore`, `SupportPromptPolicy` (§7.5), and `SupportPromptSlot`
  (round 3, ARC-18): the widget that decides when the card shows, in the app's declared slot. The presentational
  `SupportCard({required String price, onSupport, onRate, onDismiss})` is owned by `serenity_ui`.
- Links: `SafeLauncher.open(Uri u, {bool untrusted = false, Set<String> allowedSchemes = defaultSchemes, bool
  confirmed = false})`, policy in §7.7; `StoreLinks`.
- Device: `ScreenAwake` (wakelock_plus; `keepOnWhile(Listenable)`), `Haptics` (`selection()`, `success()`,
  `warning()`, `error()`, `tick()`). **Core Haptics is the only switch for in-app haptic feedback** (round 3, UX-04);
  apps don't add their own "Vibrate" rows. A separate row is allowed only for a feature that *is* vibration and is
  named for it (metronome "Vibrate on each beat", focus-timer "Vibrate with block alerts" on its notification channel).
- l10n: `CoreLocalizations` (shared strings in every shipped locale, incl. the §7.4 "Not on this phone" and §7.9
  "Recently deleted" texts).

**`serenity_permissions`** (layer 3.5, §1). Users: compass(○), magnifier, qr, sound-meter, focus-timer, tuner, voice-recorder,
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
  Stream<TiltReading> get tilt;          // pitch, roll (deg), smoothed gravity, timestamp; relative to the screen's
                                         // current top (round 3: was `Orientation`, clashed with Flutter's widgets enum)
  Stream<GravitySample> get rawGravity;  // round 3b (sensors R1): unsmoothed `Vector3 g` + `Duration timestamp` from the
                                         // sensor event, so level's Hold averages by time, not sample count
  Stream<Heading> get heading;           // errors: SensorUnavailable (typed), never a silent stop
  Future<SensorAvailability> availability();
  void setRate(SensorRate rate);         // ui (≈60 Hz) | economy
}
class Heading {                          // round 3b (sensors R2): native emits both axes; Dart picks one
  final double headingScreenTop, headingBackCamera;   // magnetic degrees for each pointing axis
  final double pitch, roll; final HeadingAccuracy accuracy;   // high | medium | low | unreliable
  final double fieldMicroTesla; final Duration timestamp; }   // sensor event time (interference windows use it)
class PointingAxisSelector {             // pure Dart on Hysteresis: backCamera when |pitch| > 65°, back to screenTop < 55°
  PointingAxis select(Heading h); }      // screenTop | backCamera; fixture-tested (flat, upright, the 55–65° band)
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
abstract interface class CameraService {          // round 3 (SE-01): injectable; FakeCameraService in testing.dart
  Future<Result<CameraSession>> open({Lens lens = Lens.back, CaptureQuality quality = CaptureQuality.high,  // standard |
                                                                                   // high | max (round 3b, sensors R11)
      PreviewQuality preview = PreviewQuality.high1080,   // standard720 | high1080 | max (SE-16)
      FrameOptions? frames});                       // FrameOptions(analysisSize: s640x480 | s1280x720 | s1920x1080, maxFps)
}
abstract interface class CameraSession {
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
// testing.dart: FakeCameraService / FakeCameraSession(fixture: ImageProvider, frames: [...], script: busy | noTorch | noZoom | fails)
```
Wraps `camera` with audio disabled. Captures carry no location EXIF: camera apps hold no location permission, so the
platform writes none (checked on both reference phones when PLT-22 lands; doc-scanner and image-resizer also run
`stripMetadata` on export). Magnifier filters stay in magnifier; overlays are in `serenity_ui`.

**`serenity_barcode`** (new, round 2). Users: qr, bill-split.
```dart
abstract interface class BarcodeReader {    // zxing-cpp via flutter_zxing, decoding off the UI isolate
  Future<Result<List<Barcode>>> decodeFrame(LumaFrame f, {Set<BarcodeFormat>? formats, bool tryHarder = true, bool tryInvert = true});
  Future<Result<List<Barcode>>> decodeImage(Uint8List encoded, {Set<BarcodeFormat>? formats});
}   // decodeImage reads dimensions from the header first: >100 MP → Error(ImageTooLarge); downsampled to ≤4,096 px
    // long edge before decoding (round 3, SEC-14)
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
Payment payloads specific to one app (qr's Pix EMV parser) stay in that app. PLT-27's round-trip tests include a
4,200-char base45 string that must encode at version 40-L in alphanumeric mode (bill-split's group codes); if zxing-cpp
picks byte mode, `encode` gains a mode hint.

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
// ~40 lines of Swift in the package before recording starts (the plan, not a fallback), through core's
// `AudioSessionPolicy.measure` (round 3, SE-10); `Recorder` requests `AudioSessionPolicy.record` (round 3b).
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
abstract interface class AudioEngineFactory {   // round 3 (SE-01): injectable; FakeAudioEngineFactory in testing.dart
  Future<Result<AudioEngine>> init(AudioProfile profile);          // cues | playback | mixWithOthers; max active voices 64
}
abstract interface class AudioEngine {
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
  Future<Result<Map<String, Sound>>> render(Map<String, String> phrases, Locale l);  // cache file = stableHash(locale + voiceId + text)
}
abstract interface class FilePlayer {       // user files (voice-recorder); kit ships SoloudFilePlayer
  Future<Result<Duration>> open(String path); Future<void> play(); Future<void> pause(); Future<void> seek(Duration d);
  Future<void> setSpeed(double s);          // pitch preserved
  Stream<Duration> get position; Stream<void> get completed; Future<void> dispose();
}
abstract interface class BackgroundPlayback {   // audio_service; serenity.yaml audio.background; used only by AudibleSession
  Future<Result<void>> start(MediaInfo info, {required Set<MediaControl> controls});
  Future<void> update(MediaInfo info);  Future<void> stop();  Stream<MediaControl> get controlEvents;
}
abstract interface class AudibleSession {       // round 3 (DECISIONS-round1 #12, ARC-08): interval-timer, metronome, white-noise
  Future<Result<void>> start(MediaInfo info, {required Set<MediaControl> controls, bool keepAlive = false,
      Listenable? keepScreenOnWhile});
  Future<void> update(MediaInfo info);
  Stream<SessionEvent> get events;               // play, pause, next, previous, stop, interrupted, resumable,
                                                 // becomingNoisy (round 3b, audio request 1: audio_session's
                                                 // becoming-noisy stream; each app decides: ignore, pause or stop)
  Future<void> stop({Duration fade = Duration.zero});
}   // the only caller of keepAlive and BackgroundPlayback, so §7.2's "audible output only" rule lives in one place
// testing.dart: FakeAudioEngine.engineTime = the FakeClock stopwatch since init (one time source, SE-54);
// FakeAudibleSession (scripts every SessionEvent, incl. becomingNoisy).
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
  Future<Result<void>> scheduleAt(int id, DateTime local, NotifyContent c, {DeliveryTiming timing = DeliveryTiming.inexact});
                                                           // round 3: was `Precision` (clashed with serenity_text)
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
  visibility (public|private|secret), ongoing, chronometer (when, countDown), timeoutAfter (Duration?; Android only,
  round 3b audio request 2: the ongoing chronometer removes itself at the segment end even after a kill; iOS ignores it) */ }
  // authenticationRequired maps to iOS `.authenticationRequired` and Android 12+ `setAuthenticationRequired(true)`
  // (round 3, SEC-20; **verify the plugin exposes the Android flag**, else ~30 lines in the kit receiver)
void registerBackgroundHandler(NotifyBackgroundEntrypoint e);   // actions with the app closed (separate engine,
                                                                // body runs inside core BackgroundTask.run)
void registerSystemChangeHandler(SystemChangeEntrypoint e);      // BOOT_COMPLETED, MY_PACKAGE_REPLACED, TIMEZONE_CHANGED,
   // TIME_SET, SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED → headless engine → app's reconcile.
   // iOS: called on launch, resume and NSSystemTimeZoneDidChange while running.
class Occurrence { final int id; final DateTime at; final NotifyContent content; final int priority; }
class RollingScheduler {
  RollingScheduler(Notifier n, {int budget});          // iOS 60 (limit 64), Android 50; lowest priority dropped first
  Future<Result<ReconcileResult>> reconcile(Iterable<Occurrence> next, {String? lastKeptNote});   // idempotent by id
}   // round 3b (data request 2): ReconcileResult {int kept; DateTime? scheduledUntil; bool truncated}; when the budget
    // truncated the window, `lastKeptNote` (localized, e.g. "Open Habits to keep reminders coming") is appended to the
    // body of the last kept occurrence
class ReminderStatusCard extends StatelessWidget { /* permission, channel enabled, exact-alarm state, next reminder
  read from pending(), "Scheduled until <time>" on iOS when truncated (round 3b), battery-settings link, "Send a test
  reminder" (fires in 10 s through the same path) */ }
// testing.dart (round 3, SE-09): BackgroundHarness.fireNotificationAction(id, actionId) and fireWidgetAction(uri)
// start the registered entrypoint in a second engine exactly as the plugin does; the integration test then resumes
// the app and asserts. System broadcasts run host-side (integration-test.yml `system-events`, §4).
```
Wraps `flutter_local_notifications` + `timezone` + `flutter_timezone`; occurrences come from `serenity_time`
`Recurrence` (or an app planner). Native: system-change receivers and a headless-engine starter (~150 lines Kotlin).
The plugin's own boot receiver stays as a native safety net (it restores what was pending before Dart runs); our
handler then reconciles, and ids are stable, so both together are idempotent. Timing (`DeliveryTiming`) mapping and per-app policy
in §7.1. Timeline alert planning (focus-timer) stays in the app until a second user appears.

**`serenity_db`**. Users: qr, interval-timer, focus-timer, metronome, voice-recorder, habits, steps, water, bill-split, meds.
```dart
class Migration { const Migration(this.toVersion, this.up); final int toVersion; final Future<void> Function(DbTx) up; }
abstract interface class DatabaseOpener {        // round 3 (SE-01): injectable; InMemoryDatabaseOpener in testing.dart
  Future<Result<SerenityDatabase>> open(String name, {required int version, required List<Migration> migrations,
      bool background = false});                    // background: opened from a notification/widget isolate
}
abstract interface class SerenityDatabase {
  Future<Result<T>> transaction<T>(Future<T> Function(DbTx tx) body);   // bumps the serenity_changes counter on write
  Future<int> changeCount();                         // foreground re-reads on resume; moved → view models reload
  Future<Result<Map<String, Object?>>> exportTables(List<String> tables);
  Future<Result<void>> replaceTables(Map<String, Object?> data, {required int fromSchema});
  int get schemaVersion;   Future<void> close();
}
// testing.dart: InMemoryDatabaseOpener (sqflite_common_ffi; also file-backed for relaunch tests);
// MigrationHarness.verify(fixturesDir) (D23, forever in CI).
class SoftDelete {                                   // round 3 (DECISIONS-round1 #4, §7.9)
  SoftDelete(String table, {Duration keep = const Duration(days: 30)});   // table has `deleted_at INTEGER NULL`
  Future<Result<void>> trash(DbTx tx, String id); Future<Result<void>> restore(DbTx tx, String id);
  Future<Result<List<String>>> purge(DbTx tx, DateTime now);   // returns purged ids so the app deletes their files
}
```
Always: foreign keys on, WAL, `PRAGMA busy_timeout=3000`, `PRAGMA user_version` as `schema_version`, migrations
forward-only and append-only.

**Background write path** (habits, water, meds). Notification actions (`registerBackgroundHandler`) and interactive
widget taps (`HomeWidgetBridge.registerActionHandler`) run in a second Flutter engine. Each calls the app's single
write use case (e.g. habits' `ToggleToday`) inside core `BackgroundTask.run`, which opens the DB with `background: true`,
writes in a transaction,
reconciles notifications and refreshes widgets. Two connections to one file are serialized by WAL + busy_timeout;
staleness is handled by the change counter. PLT-44 is the spike that proves it on the emulator before any app relies
on it; fallback: actions with `showsUserInterface: true` (open the app).

**`serenity_files`**. Users: magnifier, qr, voice-recorder, image-resizer, bill-split, pdf-tools, doc-scanner.
```dart
abstract interface class PhotoPicker { Future<Result<List<PickedFile>>> pick({bool multiple = false}); }   // no permission
abstract interface class IncomingShare {               // share target / "open with": files and text
  Future<SharedItems> initial();  Stream<SharedItems> get stream; }     // SharedItems(files: [PickedFile], text: String?)
abstract interface class FileSaver {                   // Android ACTION_CREATE_DOCUMENT (SAF, no permission, all APIs);
  Future<Result<SaveOutcome>> saveAs(ShareFile f);      // iOS UIDocumentPickerViewController(forExporting:); ~120 lines native
  Future<Result<SaveOutcome>> saveAllTo(List<ShareFile> fs, {void Function(int done)? progress});
}   // round 3 (UX-43): one folder picker (Android ACTION_OPEN_DOCUMENT_TREE, iOS folder picker), all files written there;
    // a name that already exists gets " (2)", " (3)"… (round 3b, camera request 4)
abstract interface class GallerySaver {               // gal; asks iOS add-only Photos access itself on first save
  Future<Result<void>> saveImage(Uint8List bytes, {required String name}); }   // denied → Error(GalleryAccessDenied)
// WorkDir / WorkSession moved to serenity_core in round 3b (§2.3 core, "Work sessions"); intake copies into them.
abstract interface class FreeSpace { Future<int?> bytesAvailable(Directory d); }   // round 3 (SE-15): was static
    // Storage.freeBytes; StatFs / volumeAvailableCapacityForImportantUsage; FakeFreeSpace in testing.dart
```
Work sessions (core `WorkDir`) live in `<app support>/work/` (excluded from Android Auto Backup by the managed rules
and marked `isExcludedFromBackup` on iOS), not in the OS cache dir, which the OS may purge mid-session; app specs that
say "cache" mean this folder. `SessionManifest` (`{"v":1, …}`) holds source copies, page order or batch settings and
outputs.

**Intake hardening (round 3, SEC-05; MASVS-PLATFORM-1, CODE-4).** `IncomingShare` accepts only `content:` URIs (Android;
`file:` and every other scheme are refused) and security-scoped file URLs on iOS; reads through `ContentResolver`;
copies into the current `WorkSession` under a generated name (core `IdGenerator.uuidV4()` + extension from the
**sniffed** type, by magic bytes, never the intent's MIME); `DISPLAY_NAME` is a label only, after stripping `/`, `\`, control and bidi
characters and cutting to 100 characters; a per-type size cap from `serenity.yaml files.incoming` (e.g. pdf 500 MB,
image 100 MB, json 1 MB) is checked before copying. The same naming rule applies to `DocumentPicker`,
`PhotoPicker` and every output namer. Fixture-intent tests per case; if `receive_sharing_intent` can't meet this,
PLT-23 replaces its Android side (~100 lines Kotlin).
`receive_sharing_intent`: Android intent filters from `serenity.yaml files.incoming`; Android `VIEW` filters and iOS
`CFBundleDocumentTypes` from `files.open_with`, with `application(_:open:)` forwarded to `IncomingShare` (~30 lines
Swift, **(verify whether receive_sharing_intent already forwards it)**) — iOS "Open in" works without an App Group.
The iOS Share Extension still needs an App Group (Q4). `GallerySaver` needs `WRITE_EXTERNAL_STORAGE` with
`max_sdk: 28` on Android ≤9 and `NSPhotoLibraryAddUsageDescription` on iOS; add-only access is requested by `gal`
at the first save (the user's tap), so apps that only save to Photos don't need `serenity_permissions`. Apps that
don't save to Photos (magnifier) get `gal` compiled out on iOS by sync (§6, ARC-13).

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
always runs on encoder output. **Decode rule (round 3, SE-78, SEC-14):** every entry point reads dimensions from the
header first and refuses inputs over 100 MP (`Error(ImageTooLarge)`); resize always decodes natively and downsampled
(`minWidth`/`minHeight`); `image` reads headers and metadata (`JpegDecoder.startDecode`) and decodes full pixels only
for inputs ≤12 MP or already-downscaled buffers. Quad (document edge) detection stays in doc-scanner.

**`serenity_pdf`** (round 3 reshape, DECISIONS-round1 #8 / ARC-10). Users: pdf-tools (images → PDF), meds (text
report), doc-scanner. A **writer** on the pure-Dart `pdf` package (nfet.net, Apache-2.0); no native code, no build-time
download, nothing to tree-shake out of apps that only write.
```dart
abstract interface class PdfWriter {
  Future<Result<void>> imagesToPdf(List<EncodedImage> jpegs, PageLayout layout, File out);
      // JPEG bytes embedded as-is, no re-encode (verify in PLT-49a); info dictionary empty. Round 3b (camera request 1):
      // `pdf` builds the whole document in memory before writing, so callers cap pages (pdf-tools 100, doc-scanner
      // its session limit) and PLT-49a logs peak memory for 100 × 12 MP pages
}
class PageLayout { /* size: auto | a4 | letter | fit; margins; orientation auto */ }
abstract final class PageSizeDefaults { static PageSizeChoice forLocale(Locale l); }   // from serenity_text RegionDefaults.paper
class PdfReportBuilder {                    // text reports (meds' doctor report): title, table with repeated header,
  PdfReportBuilder({required List<Font> fonts});   // page numbers, right-to-left via bidi; app supplies Noto Sans (OFL)
  Future<Result<PdfReport>> build(ReportSpec spec);
}
class PdfReport { final Uint8List bytes; final List<PageTextRuns> pages; }   // pages = the text the builder placed,
                                                                             // per page (layout assertions)
// testing.dart (round 3b, data request 4): PdfTextOracle.extract(Uint8List pdf) → List<String> per page. Reads only
// PDFs our writer produced: inflates content streams (dart:io ZLibDecoder) and maps glyph ids through the ToUnicode
// CMap that `pdf` embeds for TTF fonts (~150 lines, runs under `flutter test`). Kit CI cross-checks it once per change
// against `pdftotext` (poppler-utils from `ci.yml` `apt-packages`, a host tool, never linked or shipped).
```
The PDFium engine (open, render, page text, `composeToFile`, `stampStrokes`, `rasterCompress`, estimates) has one
user, so by §2's rule it lives in **pdf-tools** behind pdf-tools' own `PdfEngine` interface, with `pdfrx_engine` +
`pdfium_flutter` app-direct (§2.2); it moves into a `serenity_pdfium` package only when a second reader appears.
doc-scanner reorders pages by rebuilding from its page JPEGs. meds tests its report by extracting the text with
`PdfTextOracle` (every log row's date, time and status, on the right page) and layout with `PdfReport.pages`; the
oracle passing proves real readers can select and search the text (PLT-49b). pdf-tools' F16 text check uses its own
engine's `pageText`.

**`serenity_homewidget`**. Users: habits, steps, water.
```dart
abstract interface class HomeWidgetBridge {
  Future<Result<void>> publish(String key, Object value);   // primitives/JSON only
  Future<Result<void>> refresh();
  Stream<Uri> get launches;                                  // app opened from a widget tap
  static void registerActionHandler(WidgetActionEntrypoint e);   // interactive taps in the background (Android;
}                                                                // iOS 17+ AppIntents **(verify in PLT-43)**); body runs
                                                                 // in core BackgroundTask.run
```
Widget UIs are native per app, generated from templates in `serenity_tool` and themed from `serenity_ui` tokens.
iOS widgets need an App Group (Q4).

**`serenity_test`** (dev). `goldenVariants()` (light, dark, high-contrast light/dark × 1.0/2.0 text + tablet),
`expectAccessible(tester)`, `pumpSerenity(widget, locale:)`, fakes for core (`FakeKeyValueStore`,
`FakeSupporterStore`, `FakeShareService`, `FakeClipboardService`, `FakeDeviceAuthenticator`; round 3b: `FakeWorkDir`,
`SeededIdGenerator`, `InlineStreamWorkerFactory`),
`expectPrefKeyContract`. **`relaunch(WidgetTester t, {Duration advance = Duration.zero})`** (round 3, SE-08): unmounts
the app, disposes `AppDependencies`, re-opens the key-value stores and the database from the same on-disk test
directory (real `SharedPreferencesWithCache` over the platform-interface fake on a temp dir; file-backed
`InMemoryDatabaseOpener`), advances `FakeClock`, and pumps the composition root again. App ACs that say "kill and
relaunch" are written as "relaunch (serenity_test `relaunch`)"; real process death stays one manual "Don't keep
activities" row in the release checklist (D22). `serenity_test` depends on the SDK's `integration_test`, so its hosted
transitives (`flutter_driver`'s `webdriver`, `sync_http`…) are in the kit lock (ARC-04). `FakeClock` comes from
`serenity_time`'s `testing.dart`; capability fakes live in each package's `testing.dart`.

**`serenity_tool`** (dev CLI, pure Dart). Commands: `check` (platform + policy + l10n + store metadata + assets; one
entry point for CI), `sync --kit <sha>` (§3.3, §6), `policy` (ENGINEERING §13.4, incl. the layer rules and name-clash
rule of §1, the network-API scan of §3.2, the time-source and pref-key rules), `store` (§7.6), `icons`,
`each <cmd> [--changed]` (kit only), `new-app <id>` (§6). Round 3 adds: `assets` (§6 `ASSETS.yaml`, ARC-14),
`affected --from <sha> --to <sha>` (ARC-02), `lockdiff` (SEC-04), `outdated --min-age 7d` (scheduled bump PR,
SEC-04/ARC-24), `deps-health` (§2.2.1), `migrate --from X.Y` (codemods, §3.3).

---

## 3. One set of library versions

### 3.1 Where versions live

| What | Source of truth |
| --- | --- |
| Flutter and Dart | `kit/platform.yaml` (`flutter: 3.50.4`, `dart_sdk: ^3.14.0`), copied into every pubspec's `environment` by sync; CI installs from the pubspec (`subosito/flutter-action` `flutter-version-file: pubspec.yaml`, which needs an exact version, [docs](https://github.com/subosito/flutter-action)) |
| Shared packages | the kit SHA in each app's pubspec (all `serenity_*` refs equal) |
| Every third-party package, direct or transitive | `kit/pubspec.lock` at that SHA (workspace resolution of all kit packages **plus** `serenity_versions`, which lists app-only plugins such as local_auth and pdfrx_engine, so they're resolved together too) |
| Dev tooling (round 3, ARC-04) | `very_good_analysis` (in `serenity_versions`) and `integration_test` (SDK, via `serenity_test`), so their transitives are in the kit lock too; apps may list them under `app_direct_dev_dependencies` |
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
  pdfrx_engine: [pdf-tools]     # round 3 (ARC-10): PDFium engine moved out of kit; `pdf` is now in serenity_pdf
  pdfium_flutter: [pdf-tools]
  pdfium_dart: [pdf-tools]      # round 3b: raw bindings for stroke stamping if PDF-E0 needs them
  # just_audio: [voice-recorder]  # added only by the VR-0 ADR PR if SoLoud fails as the file player (§2.3)
app_direct_dev_dependencies:    # round 3 (ARC-04)
  very_good_analysis: all
  integration_test: all         # SDK package
foundation_allowlist: [intl, timezone, meta]   # the only packages serenity_time/serenity_text may depend on
override_exceptions: []         # {app, package, reason, issue, expires: 2027-02-01}; empty by default
network_dependency_exceptions:  # round 3 (SEC-09, ANTI 19); round 3b: pdf-tools chose option A (its §8.7). Empty
                                #   until PDF-1 adds this entry (gate path, code-owner review):
#  - package: http
#    via: [pdfrx_engine, pdfium_dart]   # the only packages through which `http` may enter the lock
#    apps: [pdf-tools]                  # any other app whose resolved graph contains `http` fails `check`
#    importers:                         # PLT-49c/PLT-54: the resolved sources' `package:http` importers must equal this;
#                                       #   `dart:io` HttpClient/Socket/RawSocket/SecureSocket/WebSocket uses in `via` sources
#                                       #   must stay empty outside the build hook (round-2 review SEC-29)
#      - pdfrx_engine/lib/src/pdfrx.dart
#      - pdfrx_engine/lib/src/native/pdf_file_cache.dart
#      - pdfium_dart/lib/src/proxy_http_client.dart   # build hook only
#    reason: "openUri download path and build-time PDFium download; tree-shaken out of release builds (CI-checked, PLT-49c)"
#    adr: <pdf-tools ADR written in PDF-1>
#    review_by: 2027-12-25              # 12 months, or the next pdfrx_engine minor, whichever is first
banned_entry_points:            # round 3 (SEC-09): never called anywhere; policy greps Dart for them
  pdfrx_engine: [openUri, PdfDocument.openUri, pdfDocumentFromUri, Pdfrx.createHttpClient]   # round 3b: +2 (camera 2)
  flutter_zxing: [readBarcodeImageUrl]
  flutter_soloud: [loadUrl]
bump_min_age_days: 7            # round 3 (SEC-04): a new upstream version is picked up only after 7 days
android_app_dependencies:       # round-2 review SEC-30: the only entries sync writes into an app's
                                #   android/app/build.gradle.kts dependencies {} block (the block is otherwise empty).
                                # Round-3 review ARC-74/SE-116: every entry has a required `when:` that sync evaluates
                                #   from data, one of {plugin: <pub package in the app's resolved dependency closure>},
                                #   {serenity_yaml: <boolean key path>} or {apps: [<app ids>]}; `check` fails on an entry
                                #   without one. `compile_options` (optional) is written into the managed SDK block's
                                #   compileOptions under the same `when`.
  - dep: 'coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:<pinned>")'
    when: {plugin: flutter_local_notifications}   # derived: brought only by serenity_notify, so = apps whose
                                                  #   `capabilities` contain `notify` (focus-timer, habits, water, meds)
    compile_options: {isCoreLibraryDesugaringEnabled: true}
  - dep: 'testImplementation("junit:junit:<pinned>")'
    when: {serenity_yaml: tests.android_unit}     # derived: apps with tests.android_unit: true
# - dep: 'implementation("androidx.<lib>:<artifact>:<pinned>")'   # shape for app-owned Kotlin/Swift native deps
#   when: {apps: [steps]}                         #   (none today: steps uses only androidx.core from the embedding)
forbidden_native_groups:        # SEC-30, ENGINEERING §13.1/§13.4: build-android fails if releaseRuntimeClasspath has any
  android: [com.google.android.gms, com.google.firebase, com.google.mlkit, "com.google.android.play:core*",
            "com.crashlytics*", com.google.android.datatransport, com.appsflyer, com.adjust, com.amplitude,
            com.mixpanel, io.sentry, com.facebook]   # play billing (com.android.billingclient) stays allowed
  ios: [Firebase*, GoogleMLKit*, MLKit*, GoogleUtilities, GoogleAppMeasurement, GoogleDataTransport, FBSDK*,
        AppsFlyer*, Adjust*, Amplitude*, Mixpanel*, Sentry*]   # matched over Podfile.lock and Package.resolved
forbidden_native_exceptions: [] # round-3 review hand-off: {artifact: group:name, via: <the allowed artifact that pulls it>,
                                #   action: exclude | allow, apps, reason, review_by}; empty; added only if PLT-13b finds
                                #   the Play Billing Library pulling a forbidden artifact (§3.3 "Play Billing"). exclude →
                                #   sync writes configurations.all { exclude(...) } into the managed Gradle block (apps and
                                #   native-probe); allow → the forbidden check lets that one artifact through for `apps`
                                #   only where every path to it in the resolved graph goes through `via` (round 4);
                                #   past review_by → red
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
- `serenity_*` refs differ from each other, don't point at `github.com/serenityapps/kit`, or aren't a full 40-char SHA
  (whether that SHA is on kit `main` is the online ancestry step below, round-3 review SEC-31);
- a package in the app lock has a different version or source than in the kit lock;
- the app lock contains a third-party package absent from the kit lock ("add it to `serenity_versions` first");
- a direct dependency is not Flutter SDK, `serenity_*` or allowlisted for this app;
- any `uses: serenityapps/workflows/...@<ref>` differs from `workflows_sha`;
- managed files differ from what `sync` would write (§6);
- `dependency_overrides` exist without a live `override_exceptions` entry (expired → red);
- (round 3) a direct dev dependency is not SDK, `serenity_*` or in `app_direct_dev_dependencies` for this app;
- (round 3) the forbidden-package and licence checks fail on **any** package in the app lock, transitives included
  (only `network_dependency_exceptions` entries, per app, are allowed through);
- (round 3b) a `network_dependency_exceptions` package reaches the app's lock through a package not in `via`, or is
  in the lock of an app not in `apps`, or its entry is past `review_by` (red, like an expired override);
- (round-2 review SEC-29) for an app with a `network_dependency_exceptions` entry, the upstream surface check (run in
  PLT-54 and on any kit bump that moves a `via` package) finds a `package:http` importer outside `importers`, or a
  `dart:io` `HttpClient`, `HttpClient(`, `Socket`, `RawSocket`, `SecureSocket` or `WebSocket` use in a `via` package
  outside its build hook. Whether that code ships is proven separately by the release-build tree-shaking step in
  `build-android.yml` (§4);
- (round 3, SEC-09) Dart in kit or app `lib/` references `dart:io` `HttpClient`/`Socket`/`WebSocket`,
  `package:http`, or a `banned_entry_points` name, unless `serenity.yaml network: true`;
- (round 3, ARC-12) a permission in `serenity.yaml permissions` is one that another key already derives (§6), or
  `ios.background_modes` repeats `audio.background`;
- (round 3, ARC-14) a file under `assets/` or `testing/fixtures/` has no `ASSETS.yaml` entry, a hash differs, a
  licence is outside §13.3, or the NOTICE assets block differs from the generated one;
- (round 3, SEC-06) `PrivacyInfo.xcprivacy` differs from what the capability table generates (§6);
- (round-2 review SEC-30) the app's `android/app/build.gradle.kts` `dependencies {}` block or its SDK block's
  `compileOptions` differ from what `sync` writes (§6: the `android_app_dependencies` entries whose `when` matches this
  app, round-3 review ARC-74);
- (round-3 review SE-117, iOS side is check-only) `ios/Runner.xcodeproj/project.pbxproj` has any
  `XCRemoteSwiftPackageReference`, or any `XCLocalSwiftPackageReference` whose path isn't Flutter's generated
  `FlutterGeneratedPluginSwiftPackage`. `sync` never writes the pbxproj; a red check is fixed by reverting the edit by
  hand (Xcode or `git checkout`);
- (round-3 review ARC-74) a `platform.yaml` `android_app_dependencies` entry has no `when`, or a `when` other than
  `plugin`, `serenity_yaml` or `apps` (run in kit and in every app, since both read `platform.yaml`).

**Kit ancestry step (round-3 review SEC-31; round 4: runs no kit code), the one online check.** It is an inline
step of the workflows repo's `ci.yml` (`kind: app`), required in every app and in app-template, and it runs **before
`flutter pub get`**, using bash, git and the runner's `yq` only: no Dart, no `serenity_tool`, no kit checkout. A step
that ran the pinned kit's own tool would let a never-merged kit commit approve itself by patching that tool, and the
workflows repo is wholly a gate path that apps pin by SHA under `.github/**`, so neither an app PR nor a kit PR can
change this step. Under `set -euo pipefail` it:
1. reads every `serenity_*` dependency's git `ref` from `pubspec.yaml` and every `serenity_*` `resolved-ref` from
   `pubspec.lock`, and fails unless there is at least one of each and all of them are one identical 40-char lowercase
   hex SHA that points at `github.com/serenityapps/kit`;
2. does an anonymous blobless clone of the public kit repo (`git clone --filter=blob:none --no-checkout`, no token);
3. runs `git merge-base --is-ancestor <sha> origin/main` and fails on **any** non-zero exit: 1 (not an ancestor) and
   128 (unknown commit, e.g. reachable only from `refs/pull/N/head`) alike, so a SHA the clone doesn't know fails
   closed.

It fails unless the SHA is kit `main` or an ancestor of it, so a commit that is only reachable as an open or closed PR
head (fork PRs included) can never be pinned, however the PR that pins it reached the app. The dual-SHA run below
can't catch that on its own, because both of its runs read rules from kit checkouts the PR chose.
`serenity_tool kit-ancestry` keeps the same logic as a local convenience for developers and `sync` (rule 1a); CI
never runs it. The kit `downstream` job doesn't run this step: its synced trees are read-only clones that are never
pushed (§3.3).

**Dual-SHA rule (round 3, SEC-01):** PR CI in kit and in apps runs `serenity_tool check` twice: with the tool and
`platform.yaml` from the **base** branch's kit SHA and from the **head**'s. Both must pass, so a PR can't relax the
rules that judge it; a PR that changes the rules themselves goes through code-owner review (§7.11).

### 3.3 Rolling out an update

```
kit PR
  └─ required job "downstream" (round 3, ARC-01): for each repo in apps.yaml + app-template, read-only clone,
       serenity_tool sync --candidate --kit <merge SHA of refs/pull/N/merge>, flutter pub get, analyze, test
       (ubuntu, no iOS/emulator, ~3–5 min each). The merge ref, not the PR head, so an app synced to a newer `main`
       is tested against a kit that contains its components (round-3 review, architect note). `--candidate` lifts only
       the "on main" rule of 1a below and is used only here; the clone is never pushed.
       A PR labelled `breaking` ships the `serenity_tool migrate` codemod that turns this job green.
  └─ dual-SHA check; code-owner review if it touches a gate path (§7.11)
change merged in kit (or a workflows change → bot PR to kit bumping workflows_sha → reviewed → merged)
  └─ kit CI on main: tests green AND platform.yaml version changed (releases are batched, below)
       └─ job "release": tag vX.Y.Z + GitHub release from CHANGELOG (GITHUB_TOKEN, contents: write); builds nothing
       └─ job "fan-out-sync" (needs: release; permissions: {}; NO token, round 3 SEC-03):
            for repo in apps.yaml + app-template: anonymous clone (public repos);
              serenity_tool sync --kit <new sha>; serenity_tool affected --from <old> --to <new>;
              upload the patch + PR body (CHANGELOG section, migration notes, lockdiff, `platform-noop` flag) as artifacts
       └─ job "fan-out-push" (needs: fan-out-sync; environment: platform-bot; runs no project code):
            per repo: mint a token scoped to that one repo (create-github-app-token `repositories: <repo>`),
              git apply + commit "chore(platform): kit X.Y.Z", push branch "platform/kit-X.Y.Z", open or update the PR
  └─ app CI runs on each PR (bot-token PRs trigger workflows); `platform-noop` PRs skip ios + integration
  └─ green and no gate path touched → nightly session merges ("Yes, auto-merge"); red → first item of the night;
     a PR touching a gate path (e.g. `.github/workflows/app.yml` after a workflows bump) waits for the maintainer (Q13)
```

**Cadence and the app under construction (round 3, DECISIONS-round1 #10, ARC-02):**
1. The app being built may `sync` to any green kit `main` SHA; it needs no release. Its pubspec `ref` is the only
   record of that SHA (round-2 review ARC-72). `apps.yaml` entries carry membership and state only,
   `{repo, state: building | released}`, so syncing never touches a gate path. `state` changes twice in an app's
   life, each a gate-path PR in kit that the maintainer expects: `new-app` adds `building` (PLT-14c), and a kit PR
   opened alongside the app's RC release sets `released` (`apps.yaml` lives in kit, so no app PR can set it; round-3
   review, architect note). `state` is documentation-grade: nothing gates on it, and fan-out and `downstream` treat
   both states alike.
1a. **No downgrades (ARC-72), main only (round-3 review SEC-31):** `serenity_tool sync --kit X` refuses any X that
   is not kit `main` or an ancestor of it (exit code and message "kit X is not on main"; checked with the same blobless
   clone as the ancestry step in §3.2), and refuses to move a repo to a SHA that is an ancestor of
   its current `ref` (exit code and message "kit X is older than this app's ref Y"). `serenity_tool affected` reports
   `ahead` for such a repo, and `fan-out-sync` skips it with a line in the job summary, so a weekly release cut from an
   older SHA never opens a PR that would move the building app backwards. `downstream` still tests every entry
   (building apps keep protecting kit PRs); if an app's `ref` is newer than the PR's merge SHA, the job fails with
   "rebase this PR on main" instead of testing an older kit against the app.
2. Kit releases (and so fan-out) are batched: at most weekly, or when an app reaches its release candidate, or for a
   fix a released app needs (Q15).
3. `serenity_tool affected` labels a fan-out PR `platform-noop` when the app's resolved lock entries, its dependency
   closure's `packages/*` paths and its managed files are unchanged; `app.yml` then skips `ios` and `integration`.

**Supply-chain soak (round 3, SEC-04):** new upstream versions enter kit only through the scheduled
`serenity_tool outdated --min-age 7d` job (one grouped PR with the bot token, gated by `downstream`). Every kit PR
that changes the lock carries a `serenity_tool lockdiff` table in its body: added, removed and changed packages with
publisher, licence and whether the package has `android/`, `ios/`, `darwin/` or `hook/` code. A **new** package, or an
existing one that gains native or hook code, fails the required `lockdiff` check until the maintainer approves
(§7.11); a version-only bump with no new native/hook code stays auto-mergeable. **Native artifacts (round-2 review
SEC-30; committed lock and probe per round-3 review SE-118 and the architect's hand-off):** pub names alone miss a
plugin patch that adds a Maven or CocoaPods/SwiftPM dependency to its existing `android/` or `ios/` directory. So kit
commits `native-deps.lock`, a sorted text file like a lockfile: Android `group:name:version` from
`releaseRuntimeClasspath`, iOS pod names with versions from `Podfile.lock` and SwiftPM package identities with versions
from `Package.resolved`. It is the resolved native list of `native-probe/`, a build-only app whose pubspec
`serenity_tool native-deps` generates from every `packages/*` member **and every `app_direct_dependencies` plugin**
(`flutter_foreground_task`, `local_auth`, `pdfium_flutter`, …): plugin registration links each plugin's native code
even though no Dart calls it, so a version-only bump that adds an artifact inside an app-direct plugin is caught too
(the catalog would miss them, since it imports only kit packages). **`native-probe` is a kit workspace member
(round 4, architect Q2):** its pubspec has `resolution: workspace` and is listed in the root `workspace:`, so it
resolves from the kit lock and has no lock of its own, and the native code it describes is exactly what apps get from
that lock. The generated pubspec is committed and `serenity_tool native-deps` fails when it is stale against
`packages/*` and `app_direct_dependencies`. Its `android/` and `ios/` projects are never hand-kept: `sync` writes them
as for a synthetic app that has every capability, every `android_app_dependencies` entry whose `when` is `{plugin}` or
`{serenity_yaml}`, and every `forbidden_native_exceptions` entry (so a PLT-13b `exclude` reaches its Gradle block as it
reaches the apps'), and `serenity_tool check` runs on it like on an app. A Flutter or AGP bump therefore reaches it
through `sync` with no manual edit. It has no tests and sits outside the coverage gate, like `catalog/`. Kit's
`native-deps` job regenerates the list (Android part on ubuntu; iOS part on macOS with
`flutter build ios --config-only --no-codesign` followed by
`xcodebuild -resolvePackageDependencies -workspace ios/Runner.xcworkspace -scheme Runner`, because the config-only
build writes `Podfile.lock` but may not resolve SwiftPM or write `Package.resolved`; round 4, engineer note) and fails
if it differs from the committed file ("run `serenity_tool native-deps --write`"). **SwiftPM binary targets** (for
example pdf-tools' PDFium XCFramework) never appear in `Package.resolved`, and neither do Flutter plugins' own local
SwiftPM packages, so the iOS part also runs `swift package dump-package` on every local plugin package under the
generated `FlutterGeneratedPluginSwiftPackage` and every package checked out from `Package.resolved`, and records each
target of type `binary` as `swiftpm-binary <package>/<target> <url host> <checksum>`. `lockdiff` flags an added binary
target or a changed URL host like an added Maven artifact (a checksum change alone, as on a version bump, is listed in
the table but not flagged), and the `forbidden_native_groups.ios` patterns are matched against binary target names
too. `lockdiff` diffs the **base and head
versions of `native-deps.lock` from git**, so it needs no artifacts and behaves the same on every run, and flags any
**added native artifact** (group:name), even inside an existing plugin, for code-owner approval like a new package.
The same `forbidden_native_groups` check runs there, so a forbidden group fails before it reaches any app.

**Play Billing (round-3 review hand-off, verify in PLT-13b).** `in_app_purchase` brings
`com.android.billingclient:billing`, which stays allowed, but whether it pulls any `com.google.android.gms` or
`com.google.android.datatransport` artifact transitively is not verified. PLT-13b checks it first: run
`./gradlew :app:dependencies --configuration releaseRuntimeClasspath` on the catalog with core's `SupporterStore`
wired and look for those groups. If none appears, nothing changes. If one does, the fallback, in this order: (1) a
`forbidden_native_exceptions` entry with `action: exclude` (sync writes the Gradle exclude into the managed block) and
proof that a test purchase still completes on the Play internal track before any release; (2) only if billing can't
run without it, the same entry with `action: allow` (`via: com.android.billingclient:billing`, `apps: all`), and Q16's
Data-safety answer is revisited with that artifact in mind. **`via` is enforced on every path (round 4, security
Q2):** an `allow` entry lets the artifact through only where every path to it in the resolved dependency tree
(`./gradlew :app:dependencies --configuration releaseRuntimeClasspath`, in each app's `build-android` and in kit's
`native-deps` on `native-probe`) passes through the `via` artifact; any other path to it (a second plugin that starts
pulling the same artifact, even in a version-only bump whose `group:name` line is already in `native-deps.lock`) fails
like a forbidden group. Either entry is a `platform.yaml` (gate-path) change the
maintainer approves. Never remove the group from `forbidden_native_groups`.

- **Breaking changes:** pre-1.0 SemVer, so a breaking kit change bumps the minor. The CHANGELOG has a "Migration"
  block; mechanical renames ship as `serenity_tool migrate --from X.Y` codemods that `sync` runs; APIs are
  deprecated for one kit release before removal. Cost scales with *built* apps, which grow one at a time.
- **Order** (ENGINEERING §1 amended): workflows → kit → template → apps; template is just another fan-out target.
- **Flutter upgrades:** monthly PLT-style item: bump `platform.yaml` flutter + `flutter pub upgrade --major-versions`
  in kit, run `serenity_tool tree-shake-baseline --write` and `serenity_tool native-deps --write` in the same PR (kit
  CI fails if either file is stale; round 4, architect Q1), fix, release; fan-out does the rest. No workflows PR is
  needed for a Flutter bump.
- **Rollback:** revert in kit and release again (never hand-pin an app to an old SHA).
- **Emergency one-app fix:** `dependency_overrides` only with an `override_exceptions` entry that expires; tradeoff:
  overrides switch off pub's constraint checking for that package and hide incompatibilities, which is why CI fails
  them once expired.
- **Dependabot (round 3, ARC-24 + SEC-04):** only for `github-actions` in `kit` and `workflows`, with
  `cooldown: {default-days: 7}`; pub updates come from the scheduled `serenity_tool outdated --min-age 7d` job above
  (no dependence on Dependabot's pub-workspace support). **Off in apps** (it would fight the kit lock and the pinned
  workflow SHA).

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
6. **Install App** → serenityapps → **Only select repositories** → kit, workflows, app-template and the app repos
   that exist (round 3, SEC-03: not `.github`, not `roadmap`). Add each new app repo here when it's created (§10).
7. https://github.com/organizations/serenityapps/settings/variables/actions → New variable `PLATFORM_BOT_CLIENT_ID` = Client ID.
8. **Environment secret, not an org secret** (round 3, SEC-02): https://github.com/serenityapps/kit/settings/environments
   → New environment `platform-bot` → Deployment branches: **Selected branches → `main`** → Add secret
   `PLATFORM_BOT_KEY` = the `.pem` contents. Repeat in https://github.com/serenityapps/workflows/settings/environments.
   Delete the downloaded `.pem`.

Workflows use [`actions/create-github-app-token@v3`](https://raw.githubusercontent.com/actions/create-github-app-token/v3/README.md)
(pinned by SHA) in a job with `environment: platform-bot`, with `client-id: ${{ vars.PLATFORM_BOT_CLIENT_ID }}`,
`private-key: ${{ secrets.PLATFORM_BOT_KEY }}`, `owner: serenityapps`, `repositories: <one repo>` and explicit
`permission-contents: write`, `permission-pull-requests: write`, `permission-workflows: write`. Tokens expire after
an hour. No branch other than `main` can read the key, so a PR branch's workflow can't print it.

### 3.6 Repository rules and release environments (maintainer, once per repo; round 3, SEC-01/02, DECISIONS-round1 #11)

PLT-1c. The agent writes `CODEOWNERS` files (managed in apps, §6); the settings below need an admin.

1. **Ruleset on `main`** in kit, workflows, app-template and each app repo: https://github.com/serenityapps/<repo>/settings/rules
   → New branch ruleset → Target: default branch → tick **Require a pull request before merging** and **Require review
   from Code Owners**, **Require status checks to pass** (`ci`, and in kit `downstream`), **Block force pushes** →
   Bypass list: **empty** (not the bot, not the nightly session's identity). Code owners: you, for the gate paths in
   §7.11. Required approvals: 0, so PRs that touch no gate path still merge on green checks.
2. **Release environment** in each app repo: https://github.com/serenityapps/<repo>/settings/environments → New
   environment `release` → **Required reviewers: you** → Deployment branches: **Selected branches → `main`** → add the
   secrets `UPLOAD_KEYSTORE`, `UPLOAD_KEYSTORE_PASSWORD`, `UPLOAD_KEY_ALIAS`, `UPLOAD_KEY_PASSWORD`,
   `PLAY_SERVICE_ACCOUNT_JSON`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` (when the store accounts exist). No org- or
   repo-level copies of any of them.
3. **Play service account** (when you buy the Play account): release permission for **internal and testing tracks
   only**; production promotion stays a click in Play Console (Q14).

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
| `ci.yml` | `kind` (app\|kit), `coverage-min` (default from serenity.yaml: 95 app / 100 package), `run-goldens` (true), `apt-packages` (round 3: allowlisted names only, `ffmpeg`, `libimage-exiftool-perl`, round 3b `poppler-utils` (kit only, `pdftotext` cross-check); for asset decode checks and test oracles) | — | `coverage` | format (tracked files), analyze, `flutter test --coverage` (kit: per member via `serenity_tool each`, `--changed` on PRs, full on `main`), coverage gate excluding l10n/generated/main.dart and `lib/src/native/**` (§2) and never below base branch; kit gate measures `packages/*/lib` only (`catalog/` runs its tests, outside the gate; `serenity_versions` has no code), goldens (Linux), kit ancestry (apps and app-template only, before `flutter pub get`: an inline bash/git step that runs no kit code; every `serenity_*` `ref` and lock `resolved-ref` must be one SHA on kit `main` or an ancestor of it; fails on any non-zero `merge-base` exit; the one online step, round-3 review SEC-31, round 4, §3.2), `serenity_tool check` twice (base and head kit SHA, §3.2), licence check (Very Good CLI, pinned), conventional PR title |
| `update-goldens.yml` | `paths` | — | `goldens` artifact | `--update-goldens --tags golden`, uploads images; the agent commits them with a listed reason |
| `build-android.yml` | `build-type` (release), `split-per-abi` (true), `sign` (throwaway\|none\|upload), `android-unit-tests` (round 3b, from `serenity.yaml tests.android_unit`, default false) | none (sign=upload reads the `release` environment, below) | APKs per ABI + AAB artifacts, `apk-arm64-kb` | build with `--split-debug-info`, `--dart-define=SERENITY_VERSION`; aapt2 permission diff vs the **effective** permission set (§6); exported components vs the allowed list (§6, SEC-08); size budget (§15); **network tree-shaking step** (round-2 review SEC-29), run when `serenity_tool` reports a `network_dependency_exceptions` entry for this app (read from `platform.yaml`, so `app.yml` stays identical): a separate `flutter build apk --release --target-platform android-arm64 --analyze-size` (its own step, since `--analyze-size` can't share `--split-debug-info` with the release build; flags verified in PDF-E0) that fails if the code-size JSON lists any `package:http/` library at all, or any `dart:_http` / `dart:io` HTTP/socket library or class beyond the control baseline in kit's `tree-shake-baseline.json` (round-3 review SE-119; moved to kit in round 4, architect Q1: what the unmodified template app retains at this Flutter version, recorded in PLT-49c as `{flutter, retained: [...]}`; read from the app's pinned kit checkout through `.dart_tool/package_config.json`, as `check` reads `platform.yaml`, and that kit SHA is on `main` by the ancestry step, so the file went through code-owner review; the step fails with "regenerate the baseline" when the baseline's `flutter` differs from the app's); Dart AOT tree-shaking is the same on iOS for these packages, so this Linux step covers the iOS build; **resolved native dependency check** (SEC-30): `./gradlew :app:dependencies --configuration releaseRuntimeClasspath` saved as the `native-deps-android` artifact, failing on any group in `platform.yaml forbidden_native_groups`; with `android-unit-tests`, `./gradlew :app:testDebugUnitTest` for app-owned Kotlin (data request 8: steps, and qr/compass/level native helpers) |
| `build-ios.yml` | `build-type` | — | `Runner.app` (unsigned) artifact, `native-deps-ios` artifact | macOS runner, `--no-codesign`; Info.plist usage strings and background modes vs serenity.yaml; linked frameworks vs usage keys (ARC-13); resolved native dependency check (SEC-30): `Podfile.lock` and `Package.resolved` saved as an artifact and matched against `platform.yaml forbidden_native_groups.ios`, failing on any hit; `PrivacyInfo.xcprivacy` equals the generated one **and** every required-reason symbol found in the built binary (symbol/string scan) has a declared reason in the app's or a bundled plugin's manifest (SEC-06) |
| `integration-test.yml` | `api-level` (34), `locales` (from serenity.yaml), `pseudo-locales` (default `[en-XA, ar-XB]`, round 3 ARC-22), `app-path` (`.`; kit passes `catalog`), `system-events` (false), `runner` (`flutter`; `patrol` only after an org ADR), `ios-simulator` (false) | — | screenshots per locale (pseudo-locale screenshots are artifacts, never store screenshots) | Android emulator runs `integration_test/`; with `system-events: true` the test runs in two phases with a host-side step between them (SE-09). These four are protected broadcasts that the `adb shell` uid can't send (round-2 review SE-114), so with `system-events: true` the emulator uses a `default` (AOSP) or `google_apis` system image, never `google_apis_playstore`, and runs `adb root` before phase 2. Real triggers where they exist: `adb install -r` of the same APK for MY_PACKAGE_REPLACED; `adb shell cmd alarm set-timezone <tz>` for TIMEZONE_CHANGED; `adb shell settings put global auto_time 0` then `adb shell date <MMDDhhmmYYYY.ss>` as root for TIME_SET; `adb shell am broadcast -a android.intent.action.BOOT_COMPLETED -p <pkg>` as root (flags verified on API 34 in PLT-45). Then `dumpsys deviceidle force-idle` and `bmgr` backup/restore; permissions pre-granted with `adb shell pm grant` where a test needs them; `ios-simulator: true` adds a simulator job for Swift parts |
| `test-release.yml` | — | — | APK on the `test-build` pre-release + build provenance attestation | on push to main: throwaway key generated in the job, `gh release upload --clobber`, APK SHA-256 in the release notes, `actions/attest-build-provenance` (SHA-pinned; round 3 SEC-13; caller grants `contents: write`, `id-token: write`, `attestations: write` to this job only) |
| `release.yml` | — | — | tag + release `vX.Y.Z` | on push to main when pubspec `version:` changed; notes = CHANGELOG section |
| `publish-play.yml` | `track` (`internal` \| `alpha` \| `beta`; no production) | none passed: the job declares `environment: release` and reads `PLAY_SERVICE_ACCOUNT_JSON`, `UPLOAD_KEYSTORE*` from it | — | fastlane supply; skipped green when the environment has no secrets; every run waits for the maintainer's approval (environment reviewer); production is promoted by hand in Play Console (round 3, SEC-02) |
| `publish-appstore.yml` | `lane` (testflight default) | none passed: `environment: release` (`ASC_*`, signing material) | — | fastlane pilot/deliver; same skip and approval rules |
| `lint-workflows.yml` | — | — | — | actionlint + zizmor on `.github/workflows/**` |

Environment secrets can't be passed by a caller (`workflow_call` has no `environment`); a called job that declares
`environment: release` reads that environment's secrets from the caller repo, which is what the publish workflows do,
so callers never use `secrets: inherit` **(verify with the first publish dry run in PLT-16e)**.

Non-reusable workflows: `workflows/.github/workflows/platform-pr.yml` (push to main → bot PR to kit updating
`workflows_sha`, `environment: platform-bot`); `kit/.github/workflows/kit.yml` (calls `ci.yml` with `kind: kit`;
`downstream` matrix on PRs; `integration` through `integration-test.yml` with `app-path: catalog` when a PR touches
`packages/*/android/**`, `packages/*/ios/**` or `catalog/integration_test/**`, and on every release; `native-deps` (round-2 review SEC-30; round-3 review SE-118: builds `native-probe/`'s Android `releaseRuntimeClasspath` and iOS `Podfile.lock`/`Package.resolved`, checks `forbidden_native_groups`, fails if the result differs from the committed `native-deps.lock`; no artifacts, `lockdiff` reads the file from git, §3.3) on every PR that changes the lock, `native-deps.lock`, `native-probe/**`, `platform.yaml` or `packages/*/android/**`/`packages/*/ios/**`, and on `main`; `tree-shake-baseline` (round 4, architect Q1: on every PR that changes `platform.yaml` or
`tree-shake-baseline.json`, regenerates the baseline on the same read-only `--candidate` template clone `downstream`
uses and fails if it differs from the committed file or its `flutter` ≠ `platform.flutter`); then `release` +
`fan-out-sync` + `fan-out-push` jobs, §3.3); `kit/.github/workflows/scheduled.yml` (weekly: `outdated --min-age 7d`
PR, `deps-health`); kit and workflows both call `lint-workflows.yml`.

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
  ios:           {needs: ci, if: "!contains(github.event.pull_request.labels.*.name, 'platform-noop')", uses: serenityapps/workflows/.github/workflows/build-ios.yml@<workflows_sha>, permissions: {contents: read}}
  integration:   {needs: ci, if: "!contains(github.event.pull_request.labels.*.name, 'platform-noop')", uses: serenityapps/workflows/.github/workflows/integration-test.yml@<workflows_sha>, permissions: {contents: read}}
  test-release:  {needs: [android, integration], if: github.event_name == 'push', uses: serenityapps/workflows/.github/workflows/test-release.yml@<workflows_sha>, permissions: {contents: write, id-token: write, attestations: write}}
  release:       {needs: [android, ios, integration], if: github.event_name == 'push', uses: serenityapps/workflows/.github/workflows/release.yml@<workflows_sha>, permissions: {contents: write}}
  publish-play:  {needs: [ci, android, ios, integration], if: inputs.publish == 'play-internal', uses: serenityapps/workflows/.github/workflows/publish-play.yml@<workflows_sha>, permissions: {contents: read}}
  publish-ios:   {needs: [ci, android, ios, integration], if: inputs.publish == 'testflight', uses: serenityapps/workflows/.github/workflows/publish-appstore.yml@<workflows_sha>, permissions: {contents: read}}
```
Round 3 changes: `platform-noop` skips (ARC-02; on push to `main` the label condition is empty, so nothing is
skipped there), provenance permissions on `test-release` (SEC-13), `needs` on publish jobs (ARC-21), no
`secrets: inherit` (SEC-02).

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

**What belongs in `serenity_ui` (round 3, ARC-19):** domain-free primitives and components with **2+ named users**.
A single-app composite lives in that app's `lib/ui/core/`, built only from `serenity_ui` primitives (ENGINEERING §3
allows `ui/core/`), and moves into kit when a second user appears. Moved to apps in round 3: `CentsMeter` (tuner),
`MixerTile` (white-noise), `TapTempoButton` (metronome), `WaveformView` and `RecordButton` (voice-recorder),
`QuadEditor` (doc-scanner), `MoneyField` and `PersonChip` (bill-split); round 3b (camera request 10): `BeforeAfterCompare`
and `MetadataList` (image-resizer, their only named user). Their primitives (`ArcGauge`, `LevelBars`,
`DraggableHandle`, `NudgePad`, `SerenityChip`, `NumberField`) stay in kit.

**Cross-app UI rules (round 3):**
- **Settings location (UX-03, D12):** Settings is always the labelled gear `SerenityIconButton` at the trailing end of
  the app bar on every top-level screen; never a navigation destination, never an overflow item.
  `SerenityNavigationBar` holds **2–4 content destinations** only; an app with one content screen has no bar.
- **Choices (UX-05, D28, D33):** `SegmentedControl` takes 2–3 options and switches to a vertical radio list when any
  label doesn't fit on one line at the current width and text scale (measured; goldens at 2× text and pseudo-locale).
  More than 3 options use `SerenityChip`s in a `Wrap`, or a choice row that opens a `SerenitySheet`. Chip rows always
  wrap; nothing scrolls sideways.
- **Undo toast (UX-06, D21, D30; DECISIONS-round1 #4):** `SerenityToast` duration = max(6 s, the platform's
  recommended accessibility timeout: Android `AccessibilityManager.getRecommendedTimeoutMillis`); while a screen reader
  is on (or Android "Time to take action" is set) it stays until the user acts or dismisses it. It announces politely
  ("Deleted Read. Undo available") without taking focus, and its Undo is reachable by swipe/explore. Destructive
  actions on data that matters are also undoable from "Recently deleted" (§7.9).
- **Spoken values (UX-07, D29):** `BigReadout` (and `TimerReadout`, `Dial`, `ArcGauge` readouts) is one focusable node
  that reads the current value with unit and context on focus. A visible "Announce" button appears while a screen
  reader is on. `announceChanges: AnnounceChanges.off | band | always`. `band`: behind the app setting "Announce
  changes" (off by default unless the app spec says otherwise), announces only when the app-defined band changes
  (`announceBand: (v) => bandId`). `always` (round 3b, sensors R6): no settings row, for readouts that change only
  in response to the user's own input (units' result); every settled value (`settle`, e.g. 500 ms with no new value)
  counts as a band change. Both modes: at most one announcement per 2 s with a **trailing** throttle, so a change
  suppressed inside the window is announced (latest value only) when the window closes; never per keystroke. A value
  is never both a live region and manually announced. App specs name only their band or `settle`.
- **Freeze (UX-11):** `HoldButton` is renamed **`FreezeToggle`**: a tap toggles Held; label changes "Hold" ↔
  "Release"; state shown by text and icon, not colour; announced "Held at 2.3 degrees". No press-and-hold gesture.

Components, grouped by the first app that needs them (each lands in kit before that app's first UI item, with
goldens ×8 + tablet, a11y test, 2× text, RTL; one component, or at most three small ones, per PR with its goldens).
Round 2 moved a component earlier wherever an earlier app uses it.

| Wave (lands before) | Components |
| --- | --- |
| **W1 — units 1.0** (PLT-12) | `SerenityScaffold` (exists), `SerenityButton` (exists, fix `Opacity` G14), `SerenityIconButton`, `SerenityListTile` (exists), `SettingsRow` (switch/choice/link/value variants), `SectionHeader`, `NumberField` (exists), `SerenitySearchField`, `SegmentedControl` (2–3 options, radio fallback), `SerenitySheet` (bottom sheet), `SerenityDialog` (outcome-named buttons, scrim/back/× close), `SerenityToast` (Undo; accessible timeout, above), `EmptyState`, `ErrorState` (cause + next step), `SupportCard` (equal buttons), `InlineTip` (D04), `CopyableValue` (one-tap copy + confirm), **`SerenityChip`** (selectable/removable; menu on long-press with a tap alternative), **`BigReadout`** (value + unit, tabular, one focusable node + Announce button and band-change announcements per the rule above; moved from W2), focus ring + `PressableFeedback` |
| **W2 — compass/level** (PLT-19) | `Dial` (rotating card with ticks/labels; compass, tuner face), `ArcGauge` (needle or fill; sound meter, tuner, level degrees), `FreezeToggle` (was `HoldButton`), `CalibrationHint`, **`SerenityNavigationBar`** (2–4 content destinations, label + icon, ≥48 dp, selected state not colour-only, safe areas; level, focus-timer, voice-recorder, habits, bill-split, pdf-tools; Settings never a destination) |
| **W3 — magnifier/qr** (PLT-21, PLT-22, PLT-27) | PLT-21: `PermissionCard` (rationale / denied / open settings; used by `PermissionGate`). PLT-22b: `CameraOverlayFrame`, `ZoomSlider` (with +/- tap alternative), `TorchToggle`; PLT-22c: `ResultSheet`, **`NudgePad`** (round 3b, sensors R3: moved from W7; magnifier's gesture-free pan of a frozen still is its first user; later pdf-tools placement, doc-scanner corners, voice-recorder trim). PLT-27: **`WarningLine`** (icon + text + severity caution/danger, never colour-only), **`CodePreview`** (crisp module grid at any size, quiet zone, high contrast in every scheme, semantics label) |
| **W4 — sound-meter** (PLT-28) | `LiveLineChart` (rolling series, min/avg/max markers, CustomPainter, no chart dependency), `LevelBars` (scrolling amplitude bars; also voice-recorder's live waveform), `StatTriplet` (min/avg/max) |
| **W5 — interval/focus timers** (PLT-32, PLT-35) | PLT-32: `TimerRing` (phase colour + label), `PhaseList`, `Stepper` (+/- with long-press repeat), `DurationPicker` (segmented fields, no wheel), `TransportControls`, **`TimerReadout`** (giant tabular m:ss / h:mm:ss, auto-fit, semantics "12 seconds left"), **`ReorderList`** (drag handle **and** move up/down buttons, D30), **`SwatchPicker`** (chartSeries1..4 + neutral, always with a text label), `VolumeSlider` (+ step buttons; moved from W6: interval-timer uses it first). PLT-35: `BarChart` (daily totals; focus-timer, habits, water, steps, meds) |
| **W6 — metronome/tuner/white-noise** (PLT-36) | `BeatIndicator` (accent/beat dots + optional flash respecting reduce-motion, hard-capped rate; metronome, interval-timer countdown). Round 3: `TapTempoButton`, `MixerTile`, `CentsMeter` moved to their apps |
| **W7 — voice-recorder** (PLT-39, PLT-39b) | PLT-39: **`DraggableHandle`** (optional loupe; first used by voice-recorder's trim handles; reused by pdf-tools placement and doc-scanner's quad editor), `ProgressPanel` (determinate, cancellable, D10; voice-recorder uses it first). PLT-39b (round 3b, camera 11 / data 13): **`RecentlyDeletedList`** and **`MissingMediaGroup`**, presentational and fed their text as data (round-2 review ARC-73, same pattern as `SupportCard`/`SupportPromptSlot`): `RecentlyDeletedList({required List<TrashRow> rows, required RecentlyDeletedLabels labels, required onRestore, required onDeleteNow})`, where `TrashRow` carries `id`, `title` and `daysAgo`; `TrashRow`, `RecentlyDeletedLabels` and `MissingMediaLabels` are defined in `serenity_ui` (core only builds them). Count-bearing labels are plural-aware functions, not plain strings (round-3 review UX note; pt and es need ICU plural forms, D32): `RecentlyDeletedLabels.deletedDaysAgo` is `String Function(int days)` ("Deleted today" / "Deleted 1 day ago" / "Deleted 3 days ago") and `MissingMediaLabels.groupTitle` is `String Function(int count)` ("Not on this phone (N)"); fixed texts (Restore, Delete now, empty state, explanation, Remove from list) stay `String` (rows "Deleted 3 days ago", Restore per row, "Delete now" with confirm, empty state; voice-recorder, doc-scanner, habits, bill-split, meds); `MissingMediaGroup({required int count, required MissingMediaLabels labels, required onRemove})` (collapsed "Not on this phone (N)" group, explanation, "Remove from list"; voice-recorder, doc-scanner). ds imports no `serenity_core`: core supplies the labels (`CoreLocalizations`, §7.4) and `daysAgo` comes from `serenity_time` `TrashRetention`; core's `RecentlyDeletedSection` binds both. Round 3: `WaveformView` and `RecordButton` moved to voice-recorder (built from `LevelBars`, `DraggableHandle`, `NudgePad`); round 3b: `NudgePad` lands earlier, in W3 |
| **W8 — image-resizer/pdf-tools/doc-scanner** (PLT-40b, PLT-41) | PLT-40b: `ThumbnailGrid` (reorderable with move-up/down buttons, and a strip mode; round 3b, camera request 9: moved from PLT-49 because image-resizer's strip is its first user; then pdf-tools, doc-scanner). PLT-41: **`OutputPanel`** (before/after size, file list, primary Share, Save menu: Photos / file(s) / folder; saving/saved/failed states). Round 3: `QuadEditor` moved to doc-scanner; round 3b: `BeforeAfterCompare` and `MetadataList` moved to image-resizer |
| **W9 — habits/steps/water/bill-split/meds** (PLT-43, PLT-46, PLT-48) | PLT-43: `CalendarHeatmap`, `StreakBadge` (no guilt copy), `ProgressBarGoal`, `ScheduleEditor` (times mode with weekdays and an optional per-time quantity: meds, habits; **window mode** start/end/every/weekdays: water; its 4-way kind selector (daily, weekdays, per week, every N days) is wrapping `SerenityChip`s, not a `SegmentedControl`, round 3b data request 14), `TimeField` (12/24 h from device). PLT-46: **`HistoryView`** (Week · Month · Year `SegmentedControl`, previous/next, `BarChart` or `CalendarHeatmap` body, `StatTriplet`, optional goal line, day tap, "Show as list" text table for screen readers). PLT-48: `QuickAddChips` (on `SerenityChip`; water, bill-split). Round 3: `MoneyField`, `PersonChip` moved to bill-split |

`ReminderStatusCard` is built from these components but lives in `serenity_notify` (it reads notification state).
`SupportCard` (W1) is presentational and owned here; core's `SupportPromptSlot` decides when it shows (ARC-18).
Single-app visuals stay in the app (bubble vial, ruler, protractor, magnifier filters, signature pad, quad overlay
painter, metronome flash layer, and the round-3 moves above). A `catalog/` app in kit renders every component in every scheme; it doubles as the
source for mock screenshots and as a manual a11y test bed.

---

## 6. App template changes (`app-template`, rebuilt in PLT-14 = G9)

A new app = `gh repo create … --template serenityapps/app-template` (§10) + one PR running
`dart run serenity_tool new-app <id> --name-en … --name-pt … --name-es …`, which renames ids and fills placeholders.
The template ships:

- **Layout per ENGINEERING §3**: `main.dart` composition root only, `app.dart`, `routing/routes.dart` (typed
  Navigator 1.0 routes), `ui/home/` sample screen + view model, `ui/core/` (single-app composites), `domain/`
  (incl. `domain/use_cases/`), `data/`, `testing/fakes/`, `integration_test/app_test.dart`. Round 3:
  - Long-lived orchestrators (a running workout, timer or player) are `domain/use_cases/<name>_session.dart`: streams
    out, view models observe; never in `ui/` (SE X5).
  - `lib/background_entrypoints.dart` beside `main.dart` (generated by sync when `notify.system_changes` or
    `homewidget` is set; composition-root level, may import anything, policy treats it like `main.dart`) (SE-111,
    ARC-09).
- **Shell**: `SerenityShell` from core with the 4 core Settings rows of §2.3 (Appearance, Haptics if
  `haptics: true`, Support and rate, Help and about) and room for ≤8 app rows; `SupportPromptSlot` wired to the app's
  declared `isIdle` and slot (§7.5).
- **l10n**: `l10n.yaml` per §10, `l10n/app_{en,pt,es}.arb` with `@` descriptions, app name strings; Android
  `values-*/strings.xml` and iOS `InfoPlist.strings` for the localized app name generated by sync. Every PR that adds
  strings adds en, pt and es in the same PR (§7.10).
- **`serenity.yaml`** (extended in round 2; the single contract that sync and policy read):
  ```yaml
  kind: app
  id: org.serenityapps.example
  network: false
  haptics: false            # round 3 (UX-10): true → core shows the Haptics row; false → no row, Haptics calls no-op
  locales: [en, pt, es]
  size_budget_kb: {apk_arm64: 9000}
  permissions:               # only permissions NOT derived from other keys (round 3, ARC-12; table below)
    android: []             # names, or {name: WRITE_EXTERNAL_STORAGE, max_sdk: 28} to keep a plugin permission capped
    ios: []                 # usage-string keys, e.g. [NSCameraUsageDescription, NSPhotoLibraryAddUsageDescription]
  capabilities: []          # kit packages added on sync, e.g. [camera, barcode, permissions, time, text]
  android:
    foreground_services: [] # mediaPlayback | microphone | health
    exact_alarm: none       # none | schedule (SCHEDULE_EXACT_ALARM) | use (USE_EXACT_ALARM + SCHEDULE_EXACT_ALARM max_sdk 32)
    tiles: []               # Quick Settings tiles, e.g. [{class: .MagnifierTileService, label: tile_label, icon: ic_tile}]
    components: []          # app-owned services/receivers, e.g. [{kind: service, class: .StepCounterService, fgs_type: health},
                            #   {kind: receiver, class: .StepBootReceiver, actions: [BOOT_COMPLETED]}]; `exported: false` may be
                            #   written per component and is the only value accepted (sync writes it anyway, SEC-08)
    remove:                 # round 3b (camera request 13): plugin manifest entries sync removes with tools:node="remove"
      permissions: []       #   e.g. [RECEIVE_BOOT_COMPLETED] (voice-recorder: flutter_foreground_task's boot restart)
      components: []        #   e.g. [com.pravera.flutter_foreground_task.service.RebootReceiver, ….RestartReceiver]
                            #   check fails if an entry names something another key derives
  ios:
    background_modes: []    # e.g. [audio]
    app_group: null         # e.g. group.org.serenityapps.habits (needs the Apple account, Q4)
    time_sensitive: false   # com.apple.developer.usernotifications.time-sensitive entitlement (Apple account, Q4)
  audio: {background: false, speech: false}   # background → audio_service blocks; speech → TTS <queries> intent
  notify: {system_changes: false}             # true → kit receivers: boot, package replaced, time/time zone, exact-alarm permission
  files:
    incoming: []            # share targets with size caps (round 3, SEC-05), e.g. [{type: image/*, max_mb: 100},
                            #   {type: application/pdf, max_mb: 500}, {type: text/plain, max_kb: 64}, {type: application/json, max_mb: 1}]
    open_with: []           # Android VIEW filters + iOS CFBundleDocumentTypes, e.g. [application/pdf]
  backup:
    exclude: []             # app-relative paths kept out of Android Auto Backup, e.g. [files/recordings, files/scans/*/orig]
                            # (KeyValueStore.deviceLocal is always excluded, on both platforms)
  homewidget: {android: [], ios: []}
  tests: {runner: flutter, system_events: false, android_unit: false}   # round 3: integration-test.yml inputs (patrol
                            # only after an org ADR); round 3b: android_unit → build-android runs Gradle JVM tests of app Kotlin
  supporter: {card: true}   # round 3 (UX-02): false → no unrequested card, Settings rows only (meds, Q10)
  app_lock: false           # round 3b (data request 5): true → core AppLockGate wired above the Navigator; requires the
                            # app's local_auth allowlist entry (check fails otherwise); derives the rows below
  ```
  **Derived permissions (round 3, ARC-12).** `serenity_tool sync` computes the effective set; `check` fails if an app
  also lists a derived one; the aapt2 diff and `docs/store-answers.md`'s permission table use the effective set.

  | Key | Android adds | iOS adds |
  | --- | --- | --- |
  | `audio.background: true` | FOREGROUND_SERVICE, FOREGROUND_SERVICE_MEDIA_PLAYBACK, WAKE_LOCK, audio_service service + receiver | `UIBackgroundModes: audio` |
  | `audio.speech: true` | TTS `<queries>` intent | — |
  | `android.foreground_services: [x]` | FOREGROUND_SERVICE, FOREGROUND_SERVICE_<X> (`microphone` adds no `mediaPlayback` and implies no iOS audio session mode; round 3b) | — |
  | `notify.system_changes: true` | RECEIVE_BOOT_COMPLETED, kit receivers | — |
  | `exact_alarm: use` | USE_EXACT_ALARM, SCHEDULE_EXACT_ALARM `max_sdk: 32` | — |
  | `exact_alarm: schedule` | SCHEDULE_EXACT_ALARM | — |
  | `capabilities` contains `notify` | POST_NOTIFICATIONS, VIBRATE (both from flutter_local_notifications' manifest; round 3b names VIBRATE) | — |
  | `capabilities` contains `notify` (round-3 review SE-116; through the desugaring entry's `when: {plugin: flutter_local_notifications}`, §3.1) | `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:<pinned>")` in the managed `dependencies {}` block and `isCoreLibraryDesugaringEnabled = true` in the managed SDK block's `compileOptions` (flutter_local_notifications won't build without both) | — |
  | `tests.android_unit: true` (round-3 review SE-116/ARC-74; junit entry's `when`) | `testImplementation("junit:junit:<pinned>")` in the managed `dependencies {}` block | — |
  | `app_lock: true` (round 3b; was "local_auth allowlisted") | USE_BIOMETRIC, MainActivity `FlutterFragmentActivity` | `NSFaceIDUsageDescription` |
  | `android.components` receiver with `BOOT_COMPLETED` | RECEIVE_BOOT_COMPLETED | — |

  **Exported components (round 3, SEC-08).** Sync writes `android:exported="false"` on every service and receiver it
  generates (kit system-change receivers, `HomeWidgetBackgroundReceiver`, notification receivers, app-owned
  `android.components`; system broadcasts still arrive). `exported="true"` only for MainActivity, a `TileService`
  (with `BIND_QUICK_SETTINGS_TILE`) and `AppWidgetProvider`s; `build-android.yml` compares the release APK's exported
  components to that list. Plugin components we don't use (e.g. flutter_foreground_task's exported `RebootReceiver`)
  are removed through `android.remove` (round 3b).

  **iOS compile switches (round 3, ARC-13).** Sync derives per-plugin switches from the usage keys: no
  `NSMicrophoneUsageDescription` → `AUDIO_SESSION_MICROPHONE=0` (audio_session) **(verify for 0.2.4 under SwiftPM)**;
  no `NSPhotoLibraryAddUsageDescription` → `gal` not linked; writes them into the managed Podfile/SwiftPM settings.
  `build-ios.yml` checks linked frameworks against usage keys; final proof is the first TestFlight upload (Q4).

  **Privacy manifest (round 3, SEC-06).** Sync generates `PrivacyInfo.xcprivacy` from a per-capability table in kit,
  always with `NSPrivacyTracking false`, no tracking domains, no collected data types: core → UserDefaults `CA92.1`
  and FileTimestamp `C617.1` (round 3b: `WorkDir` and trash housekeeping moved to core; declared conservatively for
  file-system calls on the app's own container); files → DiskSpace `E174.1` (`FreeSpace`); rows are added when a package starts using another required-reason API (the PR adding the API adds the
  row, and `build-ios.yml`'s symbol scan fails otherwise).
  Round 1's `android.boot` is gone: notification apps use `notify.system_changes`, and steps declares its own boot
  receiver under `android.components`. **MainActivity base class** is chosen by sync: `FlutterActivity` by default,
  `AudioServiceActivity` when `audio.background`, `FlutterFragmentActivity` when `local_auth` is allowlisted for the
  app (`app_lock: true`, meds; round 3b), `AudioServiceFragmentActivity` if both ever apply **(verify the class name in
  audio_service 0.18.19)**.
- **Managed files** (written by `serenity_tool sync`, checked by CI; edits go to the kit templates instead):
  `.github/workflows/app.yml`, `.github/PULL_REQUEST_TEMPLATE.md` (§18 checklist), `analysis_options.yaml`,
  `l10n.yaml`, `.gitignore`, `android/settings.gradle.kts` plugin versions, `android/gradle/wrapper/gradle-wrapper.properties`,
  `android/app/build.gradle.kts` SDK block (incl. `compileOptions`) **and its whole `dependencies {}` block** (empty
  plus the `platform.yaml android_app_dependencies` entries whose `when` matches the app; round-2 review SEC-30,
  round-3 review ARC-74/SE-116), a delimited block in `AndroidManifest.xml` (permissions incl.
  `maxSdkVersion`, `tools:node="remove"` lines, kit and app-owned services, receivers, tiles, intent filters,
  `<queries>`), MainActivity's base class, Info.plist usage strings/background modes/document types, entitlements,
  `ios/Podfile` / deployment target, `android/app/src/main/res/xml/backup_rules.xml` + `data_extraction_rules.xml`,
  `PrivacyInfo.xcprivacy`, the shared part of `AGENTS.md` (CLAUDE.md = `@AGENTS.md`), `.github/CODEOWNERS` (§7.11),
  `lib/background_entrypoints.dart` (when generated), the NOTICE "Third-party assets" block and
  `assets/third_party_assets.json` (both from `ASSETS.yaml`; the JSON feeds core's licences page, round 3b).
  Not managed, check-only (round-3 review SE-117): `ios/Runner.xcodeproj/project.pbxproj`. `sync` never rewrites it
  (a safe pbxproj editor is out of scope, and Flutter's SwiftPM migration edits the same sections); `check` fails on any
  Swift package reference other than Flutter's generated plugin package (§3.2), and the fix is a manual revert.
  Dependabot config is absent in apps on purpose (§3.3). The PR template checklist adds (round 3): strings in en/pt/es;
  the item's integration test for its ACs; no `hashCode`/`Object.hash` in anything persisted; no `Timer`/
  `DateTime.now()` outside `SystemClock`.
- **Assets manifest (round 3, ARC-14):** `assets/ASSETS.yaml` lists every non-generated file under `assets/` and
  `testing/fixtures/`: `path`, `sha256`, `licence` (§13.3 allowlist), `author`, `source_url`, `checked_on`, optional
  `processing` (e.g. "trimmed to a seamless loop, normalised to −16 LUFS"). Runtime data the app reads (white-noise's
  loop frames) stays in the app's own JSON under `assets/`, never in `ASSETS.yaml`, because apps don't parse YAML at
  runtime (round 3b, audio request 5). `serenity_tool assets` (run by `check`) verifies
  it, needs no app dev dependencies, and can decode audio with `ffmpeg` when `ci.yml` installs it through
  `apt-packages`. Kit uses the same file for Lucide and `SerenitySounds`.
- **Docs**: README (with a `gh attestation verify` line for test APKs, SEC-13), NOTICE, CHANGELOG (Keep a Changelog), `docs/PRODUCT.md` (acceptance criteria), `docs/STATUS.md`,
  `docs/decisions/0001-record-architecture-decisions.md`, `docs/plans/`, PRIVACY.md, `docs/perf.md`, `docs/a11y.md`,
  `docs/store-answers.md` skeleton (data safety, privacy labels, content rating), and the release checklist template
  with rows for notification-shade taps, widget taps and a real reboot when `notify.system_changes` or `homewidget` is
  set (round 3b, data request 3; these stay manual, §8).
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

| App | What fires | Timing (`DeliveryTiming`) | Android permission | iOS |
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
public version when the user hides names. Actions that change data (Taken, Snooze, Done, +250 ml) set
`authenticationRequired` when the app lock is on or names are shown on the lock screen, on iOS and Android 12+
(SEC-20). Notification payloads and `HomeWidgetBridge.launches` URIs only navigate (behind `AppLockGate` where it
exists); any write needs a tap in the app or a background action we created, and ids are looked up in the DB, never
trusted from the payload (SEC-08). Battery optimisation: apps may read the state and open the system list page
from `ReminderStatusCard`; never `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`. No `USE_FULL_SCREEN_INTENT`, no `alarmClock`
mode (it exposes the next alarm to other apps; revisit only if meds' device tests show late exact alarms). iOS 26
AlarmKit (per [Apple docs](https://developer.apple.com/documentation/alarmkit.md)) is a later option for
meds/focus-timer via a small native module; not in v1.

### 7.2 Background execution

| App | Mechanism |
| --- | --- |
| interval-timer, metronome, white-noise | `AudibleSession` over `BackgroundPlayback` (audio_service; round 3: `AudibleSession` is the only caller, so this rule is enforced once): Android `mediaPlayback` FGS (`FOREGROUND_SERVICE_MEDIA_PLAYBACK`), iOS `audio` background mode. **The audio device keeps rendering only while a session with audible output is running** (a workout with at least one sound cue, a playing metronome including its muted trainer bars, a playing sound). Between cues the engine may render silence (`keepAlive`) for that session only; never silent audio to keep an app alive otherwise. App Review notes for interval-timer say "audible workout cues while the phone is locked" |
| voice-recorder | Android `microphone` FGS via flutter_foreground_task, started only while the app is visible (Android forbids starting it from the background) ([types](https://developer.android.com/develop/background-work/services/fgs/service-types)); iOS `audio` background mode |
| focus-timer | no background work: wall-clock `SegmentClock` + scheduled notifications per boundary |
| steps | **Exception (round 2, conditional on steps Q1):** Android `health` FGS (`FOREGROUND_SERVICE_HEALTH`) registering `TYPE_STEP_COUNTER` with batching, plus the app's own boot receiver to restart counting, both only while the user's "Count steps" switch is on; Android 9+ delivers no step events to background apps without an FGS. iOS reads CoreMotion history on open (no background mode) |
| habits, water, meds | no running work: notification action and widget handlers (background engine) and the kit system-change receivers (`notify.system_changes`) |
| all others | none; camera/mic/sensors stop on `paused` through `LiveSourceLifecycle` |

No `specialUse` FGS, no `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`. Boot receivers only from `notify.system_changes`
(kit) and steps' own (`android.components`). Each FGS type needs Play Console's foreground-service declaration
(maintainer, at store setup).

### 7.3 Permission flow (one pattern, `PermissionGate` + `PermissionCard`)
1. Nothing is asked at launch, **including first launch** (round 3, DECISIONS-round1 #2). Camera, microphone and
   location are asked only after the user taps a clear start control on the `PermissionCard` ("Start scanning",
   "Start measuring", "Start listening"); later launches open live once granted. Photo, create and import paths stay
   usable without the permission (qr, doc-scanner, magnifier, tuner, sound-meter, voice-recorder, bill-split scan).
   The rationale line sits on the card if the platform says one is advisable.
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
  (§7.8). Round 3b (sensors R5): an app with no import (sound-meter) shares its CSV **alone** through `ShareService`;
  the JSON envelope exists for backup and import, so an app that has neither doesn't produce one just to carry CSV
  metadata.
- Import: wrong `format`/`app` → specific error; `schemaVersion` newer than the app → "Update the app to import
  this file"; older → `EnvelopeMigrator`; preview counts; replace atomically (merge only where the app spec says).
  Imported files and codes are untrusted input (§7.7).
- Backups: Android Auto Backup on, with managed `backup_rules.xml`/`data_extraction_rules.xml` including
  shared_prefs, databases and the app files dir, excluding caches, `KeyValueStore.deviceLocal`, `KeyValueStore.session`,
  work sessions (`work/`) and `serenity.yaml backup.exclude`; iOS documents/app-support are backed up by default;
  caches, the device-local and session stores and `work/` are excluded. The supporter-prompt "answered" flag lives in backed-up prefs. A restore test per app with user data
  (D24).
- **D24 exception (round 2), large media:** voice recordings and scan page images are excluded from Android Auto
  Backup, because Auto Backup's quota is 25 MB per app and an app over it gets no cloud backup at all. Names,
  bookmarks, manifests and other metadata stay in; iOS backs everything up. Each such app's Help says so and points
  to Share / Save as file. PLT-6 records this in DELIGHT D24 and DECISIONS.
- **Restored rows whose media wasn't backed up (round 3, DECISIONS-round1 #5, UX-08):** when a restored row's media
  file is missing, the item appears in a collapsed group "Not on this phone (N)" with the text "Android backups don't
  include recordings. Items you shared or saved elsewhere are safe." (scans: "…don't include scanned pages…") and one
  action "Remove from list" (ds `MissingMediaGroup`, PLT-39b); the damaged-file error is never shown for them. Before any loss, a one-time `InlineTip`
  above the list, once the first item exists: "Android backups don't include recordings. Share or save the ones you
  want to keep." (closes forever, D04). Strings in `CoreLocalizations`; the check is `File.exists` on list load.
- **Per-device values** (level calibration and ruler scale, sound-meter offset) live in `KeyValueStore.deviceLocal`
  and are excluded on both platforms: restoring them onto another phone would give wrong readings.
- **Session and restore state** (round 3, SEC-12) never goes in backed-up storage: it lives in
  `KeyValueStore.session()` or a `WorkSession` manifest, both backup-excluded.

### 7.5 Supporter purchase
- Product id `org.serenityapps.<id>.supporter`, non-consumable, one price tier chosen by the maintainer per store.
- `in_app_purchase`: query product (local price string), buy, listen to `purchaseStream`, `completePurchase`
  (acknowledges on Play), restore (Settings row on both platforms; Apple requires Restore for non-consumables
  **(verify guideline number)**). No receipt server (no network, and the purchase unlocks nothing).
- Prompt rules (ANTI-FEATURES "Our supporter prompt" fixes 1–6; the default per DECISIONS-round1 #3, confirmed in Q9):
  ≥10 min total, ≥3rd session, ≥2 distinct days, not install day, only at an idle moment the app declares through
  `SupportPromptPolicy.isIdle`, shown as a non-blocking `SupportCard`; buttons "Support · <price> once" /
  "Rate on <store>" / "No thanks", equal style, no default focus; offline → card waits; never after a purchase; never
  shown to supporters. Round 3 additions (UX-02):
  - (a) Every app spec states its `isIdle` rule and its card slot (the recommended table is in
    `reviews/round1/ux-expert.md` "UX-02 recommended idle hooks and card slots").
  - (b) The card is shown in **one session only**: leaving the screen or closing the app without answering counts
    as "No thanks", stored in backed-up prefs.
  - (c) The slot is in the normal layout flow below the screen's primary content, never over a live preview, dial,
    gauge, waveform or timer, and never on a screen where a recording, measurement, timer, playback or scan runs.
  - (d) Screen readers hear it once as a polite announcement ("Support this app, card"); it never takes focus.
  - (e) An app may declare no unrequested card (`serenity.yaml supporter.card: false`): Settings rows only. meds
    does (Q10).
  - Support, Rate and Restore are always reachable from Settings → "Support and rate".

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
- **Value ranges (round 3, SEC-07):** decoders also validate the *values* inside models before the preview:
  `Recurrence.fromJson`'s ranges (§2.3), and each app's ranges listed in its spec (e.g. interval-timer `repeat` ≤99,
  intervals ≤200; metronome setlist length). Fuzz tests include semantic mutations (zero, negative, huge, empty lists).
- **Phone service codes (round 3, DECISIONS-round1 #14, SEC-15):** a `tel:` or `sms:` target containing `*`, `#`,
  `,`, `;`, `p` or `w` is a service code: `SafeLauncher` refuses to open it (whatever `allowedSchemes` says) and the
  caller shows a danger `WarningLine` with Copy only.
- **Shared files** follow the intake rules in §2.3 `serenity_files` (content URIs only, generated names, sniffed type,
  size caps) (SEC-05). Images over 100 MP are refused before decoding (SEC-14).
- **No network code (SEC-09):** "no network" is enforced on iOS (which has no OS-level switch) by the policy scan in
  §3.2 and `banned_entry_points`, not only by the missing Android `INTERNET` permission.

### 7.8 CSV
All CSV goes through `serenity_text` `CsvWriter`: RFC 4180 quoting, locale-free numbers, and formula-injection
escaping (String cells starting with `=`, `+`, `-`, `@`, tab or CR are prefixed with `'`; `num` cells are written
locale-free and never prefixed, so `-2.5` stays numeric; round 3b, sensors R4), so an exported file opened in a
spreadsheet never runs a formula. CSV is strictly a table (header + rows, no comment or preamble lines); metadata
(device, weighting, app version) goes in the JSON envelope when one is shared alongside it (SE-14), and otherwise
into plain per-row columns where a reader needs it to interpret the numbers (sound-meter's `weighting` and
`offset_db`, §7.4).

### 7.9 Undo and deletion (round 3, DECISIONS-round1 #4, UX-06)
- Every destructive action shows `SerenityToast` with Undo (accessible timeout, §5).
- Where the data matters (habits, meds, bill-split groups, voice recordings, scans), deletion also goes to
  **"Recently deleted"** for 30 days: rows carry `deleted_at` through `serenity_db` `SoftDelete` (doc-scanner, which
  has no database, keeps `deletedAt` in `scan.json`); both use `serenity_time` `TrashRetention` (ARC-73) on the injected `Clock`, and
  media files are deleted only when the launch-time purge returns their ids. "Recently deleted" is one list screen
  built on ds `RecentlyDeletedList` (round 3b, PLT-39b), reached from a row under the main list or the app's Backup
  row (never an overflow menu, UX-03); it has Restore per item and "Delete now". Settings counts it as no extra row.
- Exports of the whole app never include trashed items; imports never resurrect them.

### 7.10 Translations and locales (round 3, DECISIONS-round1 #6, SE X1)
- Every plan item that adds strings ships en, pt and es in the same PR; there are no "translate later" items, and
  release items only review wording. CI's untranslated-key check (ENGINEERING §10) stays strict.
- pt = Brazilian Portuguese, es = neutral Latin American Spanish for 1.0 copy and regional defaults; pt-PT and es-ES
  differences come only from locale data (dates, first weekday, decimals) via `RegionDefaults` (Q11).
- Every feature item writes the integration test for its own ACs (SE X2); the late "polish" item does store
  screenshots and the pseudo-locale run only.

### 7.11 Repository gates (round 3, DECISIONS-round1 #11, SEC-01/02/03)
The maintainer is required code owner (`CODEOWNERS` + ruleset, §3.6) for every **gate path**:
- kit: `packages/serenity_tool/**`, `platform.yaml`, `apps.yaml`, `tree-shake-baseline.json` (round 4),
  `packages/serenity_versions/**`, every `packages/*/pubspec.yaml`, `pubspec.yaml` (root), `.github/**`, `CODEOWNERS`;
- workflows: the whole repo;
- each app and app-template: `serenity.yaml`, `.github/**`, `CODEOWNERS` (not `pubspec.yaml`: fan-out bumps its kit
  ref every release, and the dual-SHA check already fails any direct dependency outside the allowlist); and, until
  PLT-14e lands (round-2 review SEC-30), `android/app/build.gradle.kts` and
  `ios/Runner.xcodeproj/project.pbxproj`. After PLT-14e the Gradle `dependencies {}` block is a managed file, so
  changing it needs a `platform.yaml` (gate path) change; app-owned Kotlin/Swift with native deps (steps, compass,
  level, qr) goes through `android_app_dependencies` with `when: {apps: [...]}` the same way. The pbxproj is not
  managed but guarded by the required check-only rule (§3.2, round-3 review SE-117), which the dual-SHA run keeps
  out of a PR's reach, so it can leave the gate-path list after PLT-14e too.
- each app and app-template: the kit ancestry step (§3.2, round-3 review SEC-31) is a required part of `ci`, so a
  `pubspec.yaml` `ref` change can't pin a kit commit that isn't on kit `main`, even though `pubspec.yaml` isn't a
  gate path. It lives inline in the workflows repo's `ci.yml` and runs no kit code (round 4), so a pinned kit commit
  can't change it.
- kit `pubspec.lock` content: a required check `lockdiff` fails when the lock gains a package, or a package gains
  `android/`, `ios/`, `darwin/` or `hook/` code, or the committed `native-deps.lock` (base vs head, read from git;
  round-3 review SE-118) gains a Maven, CocoaPods or SwiftPM artifact or a SwiftPM binary target (round-2 review SEC-30; binary targets round 4), until a code owner has approved the PR (the job reads the PR's
  reviews with `pull-requests: read`).

The nightly agent never merges a PR that touches a gate path, not even with green checks; such PRs wait for the
maintainer (a batch approve command is in §10). Everything else (code, tests, docs, lock-only bumps with no new
package and no new native/hook code, managed files other than `.github/**`) keeps auto-merging. Publish credentials
live only in each app's `release` environment (main only, maintainer approval for every publish); the bot key lives
only in the `platform-bot` environment of kit and workflows; the bot App is installed on selected repositories only;
fan-out runs project code without any token (§3.3).

---

## 8. Plan items (platform), interleaved with the app build order

Each is one PR (≤ ~400 lines of hand-written code) unless marked *maintainer*. Round 2 renumbered everything so each
capability lands right before its first app; "Was" maps round-1 ids, the app specs' proposed ids (PLT-A1…A5,
PLT-34…39) and their kit sub-items (QR-K…, VR-K…, IR-K…, PDF-K…, DS-K…, HAB-0, UNT-4/8 kit parts, SND-8 kit part,
LVL-3, MAG-9 sync part). "Replaces" maps old backlog ids.

**Rules (round 3).** Ids are never renumbered; an item split in round 3 keeps its id with a letter suffix, and an app
spec that cites the bare id means "all its parts" (SE-07). A design-system component lands in its own PR with its
goldens (one component, or up to three small ones, per PR). Every item that adds strings adds en, pt and es (§7.10).
Every item whose done-when names an emulator, simulator or native behaviour proves it in the kit integration job
(PLT-55), not by a one-off check; what can't run there is listed in `kit/docs/device-checks.md`.

| Id | Repo | Item | Done when | Lands before | Was |
| --- | --- | --- | --- | --- | --- |
| **Platform + units** | | | | | |
| PLT-1a | — | *maintainer*: create `kit` repo (§10) | repo exists | PLT-2 | PLT-1 |
| PLT-1b | — | *maintainer*: create the platform bot, installed on selected repos, key as `platform-bot` environment secret (§3.5) | `PLATFORM_BOT_CLIENT_ID` variable and `platform-bot` environments exist | PLT-15a | PLT-1 |
| PLT-1c | — | *maintainer*: rulesets on `main` + `release` environments (§3.6) | ruleset visible in kit, workflows, template, units | PLT-4a | new (SEC-01/02) |
| PLT-3a | wf, units | `build-android.yml` (throwaway signing) + `test-release.yml`, called from today's units on its current pins (DECISIONS-round1 #9) | units has a `test-build` APK on its releases page | the maintainer's Dec 24 request; reused by PLT-16a/d | new (ARC-03) |
| PLT-2 | kit | Workspace skeleton: subtree-import design-system and app-core with history, path deps, lockstep 0.3.0, Flutter 3.50.4 / `^3.14.0`, `platform.yaml` v1, `apps.yaml`, `serenity_versions` (incl. `very_good_analysis`), empty `serenity_time`/`serenity_text` members, root CHANGELOG, `CODEOWNERS` (§7.11), ADRs `docs/decisions/0001–0007` (kit monorepo, lockstep version, lock-copy versioning, foundation layer, native sensors, background engine path, no Patrol) | `dart pub get` at root resolves; all imported tests pass locally | units B-items | PLT-2 (+ ARC-25) |
| PLT-3 | wf | Reusable `ci.yml` supporting `kind: kit` and `kind: app`, coverage scope (§4), `apt-packages`; kit and units callers (replaces A1, G1 CI part, G10) | kit CI green through workflows; logs show 3.50.4; deleting a test turns it red | | PLT-3 |
| PLT-4a | kit | `serenity_tool check`, platform part (§3.2 incl. dev-dependency allowlist, transitive forbidden/licence scan, dual-SHA mode) | fixture apps with a skewed lock, a direct plugin, a wrong workflow SHA, an unlisted dev dependency each fail; a template-shaped app with `very_good_analysis` + `integration_test` passes | | PLT-4 |
| PLT-4b | kit | `serenity_tool policy` (§13.4, layer rules incl. layer 3.5, name-clash rule, network-API and banned-entry-point scan, time-source rule, literal pref keys, `lib/src/native/` exclusion cap) | one failing fixture per rule; kit's "import everything" file compiles | | PLT-4 |
| PLT-4c | kit | `serenity_tool each [--changed]` (replaces G11) | runs per member; `--changed` picks members whose files or dependencies changed | | PLT-4 |
| PLT-5 | units, tpl | Move units and template to kit deps at one SHA; "moved" notes in old repos' READMEs (replaces G2) | both green; `serenity_tool check` green | UNT-1 | PLT-5 |
| PLT-6 | roadmap | Amend ENGINEERING §1/§3/§10/§11/§12/§13.1 (if Q17)/§13.2 (kit SHA = the app pubspec `ref`, no SHA in `apps.yaml`; ARC-72)/§13.4, DECISIONS (kit monorepo, lock-copy versioning, Dependabot actions-only, testing.dart, adapters/ports + native exclusion, Clock rule, foundation packages, sensors_plus dropped, release cadence, gate paths), DELIGHT D24 large-media exception, BACKLOG ids → kit; DECISIONS lines link kit ADRs | merged | | PLT-6 |
| PLT-7 | — | *maintainer*: archive design-system and app-core (§10) | archived | | PLT-7 |
| PLT-8 | kit | core 0.3: Result, Command0/1, ViewModelHost, AppScope, Log, installErrorHandlers (replaces G6); fix dropped future (G4); `serenity_time` `Clock` (+ `timer`/`periodic`) / `SystemClock` / `FakeClock.elapse`; core `IdGenerator` + `SeededIdGenerator` (round 3b) | 100% coverage; a periodic timer and a stopwatch advance together under `elapse`; v4 version/variant bits and uniqueness over 100k ids; NOTICE credits flutter/samples | UNT-2 | PLT-8 |
| PLT-9a | kit | core: `KeyValueStore` (Result setters; `backedUp`/`deviceLocal`/`session` API, native parts in PLT-20), `PrefKey<T>` + codecs + `PrefStore` enum, `PickedFile` (replaces B1 part) | corrupt values → fallback + log; write failure; key format `<app>.v<N>.<name>` with a lowerCamelCase const name (policy fixture) | UNT-3 | PLT-9 |
| PLT-9b | kit | core: `ExportEnvelope` (v-tagged), `ExportService`/`ImportService`, `EnvelopeMigrator`, `DocumentPicker` | envelope fixtures; wrong app/format/newer schema errors | UNT-3 | PLT-9 |
| PLT-9c | kit | core: `ShareService`, `ClipboardService` (`sensitive`), `SafeLauncher` (scheme policy + service-code refusal, §7.7; no punycode yet) | refused schemes and service codes tested | UNT-3 | PLT-9 |
| PLT-9d | kit | core: `ScreenAwake`, `Haptics` (+ `haptics` flag), `LiveSourceLifecycle` | lifecycle debounce tests | UNT-3 | PLT-9 |
| PLT-10 | kit | `serenity_text` v1: `LocaleNumberParser` (+ `ignoredSuffix`), `SignificantFormatter` (`DigitPrecision`), `foldForSearch`, `stableHash`, `RegionDefaults` (incl. distance and volume, round 3b) | parser table ≥40 cases en/pt/es ("1,000" bug fixed; "5 km", "1 1/2"); FNV-1a vectors; region table (US, GB, BR, PT, MX, ES, DE, LR); 100% | UNT-4, UNT-8, UNT-13 | UNT-4/UNT-8 kit parts |
| PLT-11 | kit | serenity_test: golden variants, a11y suite, pump helpers, core fakes, `relaunch`, `expectPrefKeyContract`, `integration_test` dependency; ds goldens for existing components (replaces B10) | ds goldens committed; CI compares; a relaunch test reads back a value written before relaunch | UNT-3 (UNT-3 and UNT-11 use `relaunch`; round-2 review SE-115) | PLT-10 |
| PLT-12a | kit | ds W1 tokens + Lucide icons + `ASSETS.yaml` + `serenity_tool assets` + managed NOTICE block | assets check fails on a missing entry, a wrong hash, a disallowed licence | UNT-9 | PLT-11 (+ ARC-14) |
| PLT-12b…h | kit | ds W1 components (incl. `SegmentedControl` fallback, accessible `SerenityToast`, `SerenityChip`, `BigReadout` announce rule, `SupportCard`), 1–3 per PR | each with goldens + a11y; toast stays while a screen reader is on (semantics test); segmented control switches to a radio list at 2× text | UNT-9 | PLT-11 |
| PLT-13a | kit | core: Settings shell (4 core rows, ≤8 app rows asserted), About, Help, Diagnostics, shared strings en/pt/es (replaces B2, B4) | widget + a11y tests; Haptics row absent when `haptics: false` | UNT-14 | PLT-12 |
| PLT-13b | kit | core: `SupporterStore` (in_app_purchase + fake), `SupportPromptPolicy` (rules a–e, §7.5), `SupportPromptSlot` (replaces B3) | policy tests (one session only, ignored = No thanks, never to supporters, `card: false`); real store untested until accounts; Play Billing verify (round-3 review hand-off, §3.3): the catalog's `releaseRuntimeClasspath` with `SupporterStore` wired lists no `com.google.android.gms` or `com.google.android.datatransport` artifact, or the PR adds the §3.3 fallback entry for the maintainer | UNT-14 | PLT-12 |
| PLT-14a | tpl | Rebuild template per §6 on kit (replaces G9) | template app green on kit | first app repo creation | PLT-13 |
| PLT-14b | kit | `serenity_tool sync` v1: managed files incl. `CODEOWNERS`, derived permissions, exported components, privacy manifest table, iOS compile switches, `background_entrypoints.dart` | fixture app per key; idempotent second run | first app repo creation | PLT-13 |
| PLT-14c | kit | `serenity_tool new-app` (renames ids, fills placeholders, adds the `apps.yaml` line `{repo, state: building}` through the bot; ARC-72) | `gh repo create` + `new-app` in a scratch repo yields a green app | first app repo creation | PLT-13 |
| PLT-14d | kit | `sync` round 3b keys: `android.remove`, `app_lock` derivations, `tests.android_unit` → `build-android` input, `assets/third_party_assets.json` from `ASSETS.yaml` + core licences page listing it | fixture app per key; `check` fails on `app_lock: true` without the `local_auth` allowlist entry and on an `android.remove` entry that another key derives | first app repo creation | new (round 3b) |
| PLT-14e | kit | `sync` manages the whole `dependencies {}` block and `compileOptions` of `android/app/build.gradle.kts` (from the `android_app_dependencies` entries whose `when` matches, round-3 review ARC-74/SE-116); `check` compares it, and checks the Runner's Swift package references without writing them (round-3 review SE-117); `platform.yaml` `android_app_dependencies` + `forbidden_native_groups` (round-2 review SEC-30). Until it merges, both files are gate paths (§7.11) | an extra Maven line in a fixture app's `dependencies {}` fails `check` and `sync` restores it; a fixture with an extra remote SwiftPM reference and one with an extra local reference each fail `check` (`sync` doesn't write the pbxproj, SE-117); template app passes; second `sync` run idempotent; `when` selection (ARC-74/SE-116): units' generated block is empty except junit when `tests.android_unit` is set, a fixture notify app gets the desugaring line and `isCoreLibraryDesugaringEnabled = true` while one without `notify` gets neither, and an `apps: [steps]` entry isn't written into units; a `platform.yaml` entry with no `when` fails `check` | first app repo creation | new (SEC-30) |
| PLT-15a | kit, wf | `release`, `fan-out-sync` (no token) and `fan-out-push` (per-repo token, `platform-bot` environment) jobs; `platform-pr.yml` in workflows; `apps.yaml` schema `{repo, state}` with no SHA, and fan-out skips `ahead` repos (ARC-72) | a kit version bump opens green bump PRs in units and template; the sync job's logs show no token; a `building` app whose `ref` is on a newer `main` SHA than the release gets no fan-out PR (job summary says "skipped: ahead") | | PLT-14 |
| PLT-15b | kit, wf | Required `downstream` job on the PR's merge ref with `sync --candidate` (DECISIONS-round1 #10); `serenity_tool affected` (incl. `ahead`) + `platform-noop` label; `sync` no-downgrade and main-only rules (§3.3 rule 1a, ARC-72, SEC-31); kit ancestry step inline in `ci.yml` before `pub get`, running no kit code (bash, git, `yq`), required in apps and app-template (round-3 review SEC-31, round 4); `serenity_tool kit-ancestry` as the local equivalent; `migrate` scaffold | a kit PR that renames a used core API fails `downstream` until a codemod is added; an unaffected app's bump PR is labelled `platform-noop`; `sync --kit` to an ancestor of the app's `ref` fails; `affected` reports `ahead` for that fixture; a fixture app whose `ref` is an open kit PR's head SHA fails CI at the ancestry step, and the same fixture on a kit `main` SHA passes; a fixture whose pinned kit commit (not on `main`) patches `serenity_tool kit-ancestry` to exit 0 still fails CI; a fixture with an unknown SHA (`merge-base` exit 128) fails; a fixture whose lock `resolved-ref` differs from the pubspec `ref` fails; `sync --kit <open PR head SHA>` exits with "kit X is not on main" | | new (ARC-01/02) |
| PLT-15c | kit | `scheduled.yml`: `outdated --min-age 7d` grouped PR, `lockdiff` required check (incl. added native artifacts from the `native-deps` job, SEC-30), `deps-health`; Dependabot for actions only with cooldown; `native-probe` as a workspace member with `sync`-written `android/`/`ios/` (round 4, architect Q2); the iOS part runs `xcodebuild -resolvePackageDependencies` after the config-only build and records SwiftPM binary targets (round 4, engineer notes) | a fixture lock gaining a native package fails `lockdiff` until approved; a fixture plugin bump that adds `com.google.android.gms:play-services-base` to its existing `android/build.gradle` is flagged as an added native artifact and fails `lockdiff` until approved, and fails `native-deps` outright as a forbidden group; a PR whose committed `native-deps.lock` is stale fails `native-deps`, and `lockdiff` passes with no artifacts present (it reads base and head `native-deps.lock` from git, round-3 review SE-118); a fixture version bump of an `app_direct_dependencies` plugin that adds a Maven artifact is flagged (it is in `native-probe`); `native-probe` resolves from the kit lock (no separate lock), `serenity_tool check` passes on it, its `android/`/`ios/` match what `sync` writes for a synthetic app with every capability, and a fixture `forbidden_native_exceptions` exclude reaches its Gradle block; the committed `native-deps.lock` has a `Package.resolved`-derived SwiftPM section (the file exists after `xcodebuild -resolvePackageDependencies`) and lists PDFium's XCFramework as a `swiftpm-binary` entry; a fixture plugin that adds a binary target, or changes its URL host, fails `lockdiff` until approved; deps-health warns on a fixture 10-month-old package | | new (SEC-04, ARC-11/24) |
| PLT-16a | wf | `build-android` (size budget, effective-permission aapt2 diff, exported-components check, resolved native dependency check vs `forbidden_native_groups.android`, SEC-30) on top of PLT-3a (replaces A2) | units' diff and exported list match; units' `native-deps-android` artifact uploaded; units, with core's billing (`in_app_purchase` → Play Billing Library), passes the forbidden-groups check (round-3 review hand-off; PLT-13b verified it first); a fixture app with `com.google.firebase:firebase-analytics` in its classpath fails; with a fixture `forbidden_native_exceptions` `allow` entry (`via` a fixture artifact), the allowed artifact passes when every path goes through `via`, and a second fixture plugin pulling the same artifact fails (round 4, security Q2) | units 1.0 | PLT-15 |
| PLT-16b | wf | `build-ios` (usage strings, background modes, linked frameworks vs usage keys, privacy symbol scan, resolved native dependency check over `Podfile.lock`/`Package.resolved` vs `forbidden_native_groups.ios`, SEC-30) (replaces A3) | units' unsigned `Runner.app` artifact; a fixture missing a reason fails; a fixture whose `Podfile.lock` lists `FirebaseCore` fails | units 1.0 | PLT-15 |
| PLT-16c | wf | `integration-test` (pseudo-locales, `app-path`, `system-events`, `runner`, `ios-simulator`) (replaces A4) | units' integration run with en-XA and ar-XB screenshots | UNT-3 (round 3b, sensors R7: per-item AC tests start there) | PLT-15 |
| PLT-16d | wf | `test-release` with provenance attestation + `release` (replaces A5, G18) | `gh attestation verify` passes on the units test APK | units 1.0 | PLT-15 |
| PLT-16e | wf | publish skeletons on the `release` environment (no `secrets: inherit`), `lint-workflows` (replaces A7, G19) | publish jobs skip green without secrets; zizmor clean | units 1.0 | PLT-15 |
| PLT-16f | kit | `serenity_tool store` + length checks (replaces G20) | fixture listing over a limit fails | units 1.0 | PLT-15 |
| PLT-55 | kit, wf | Kit integration job: `catalog/integration_test/` host, `kit.yml` `integration` job (path-filtered + every release), Gradle JVM unit tests for pure Kotlin, iOS simulator job for Swift that runs there, `docs/device-checks.md` (SE-04, ARC-15) | a catalog integration test calling a platform channel that already exists in kit (core `ScreenAwake` or `Haptics`, PLT-9d) passes on API 34; deleting it turns the job red. The `bmgr` restore test belongs to PLT-20, which needs this host (round-2 review SE-113) | PLT-17 | new |
| **compass, level** | | | | | |
| PLT-17a | kit | `serenity_sensors` API (`TiltReading`, `GravitySample`, `Heading` with both axes, pitch, roll and timestamp), fakes, `CircularSmoother`/`Hysteresis`, `PointingAxisSelector` (round 3b) | fixture tests (flat, tilted, upright, landscape, 359°→0°); selector fixtures across the 55–65° band (no flapping) | CMP-2, LVL-2 (fakes only) | PLT-16 |
| PLT-17b | kit | `serenity_sensors` Android native (rotation vector + accuracy, gravity, accel+mag fallback, display-rotation remap; both heading axes and event timestamps) + JVM unit tests of the remap + catalog emulator test (`adb emu sensor set`) | emulator test green incl. a 35° pitch tilt case for both axes; Android device heading check logged in device-checks | CMP-2 | PLT-16 |
| PLT-18 | kit | `serenity_sensors` iOS native (`CMDeviceMotion` `.xMagneticNorthZVertical`: both heading axes, gravity with timestamp, accuracy, field magnitude; interface-orientation remap) | iPhone heading check vs a known landmark bearing logged | CMP-12, LVL-13 (iOS device checks; round 3b) | PLT-16 |
| PLT-19 | kit | ds W2 incl. `SerenityNavigationBar` (2–4 content destinations) and `FreezeToggle` | goldens + a11y | CMP-3, LVL-4 (LVL-3 folded into LVL-4, round 3b) | PLT-16 (W2), LVL-3 |
| PLT-20 | kit | `sync` v2: `deviceLocal` + `session` stores (Android prefs files + iOS backup-excluded files), managed backup rules with `backup.exclude` and `work/`, permissions with `max_sdk`, `android.tiles`, `files.open_with` | catalog restore test (`bmgr`) in the PLT-55 integration job (needs PLT-55; SE-113): deviceLocal and session back to defaults, settings kept; fixture manifests for tiles/max_sdk/open_with | LVL-5, LVL-8, SND-4 (before the first per-device key is written), MAG-9 (tiles); round 3b ids | MAG-9 sync part, new |
| **magnifier** | | | | | |
| PLT-21 | kit | `serenity_permissions` (layer 3.5) + `PermissionGate` + ds `PermissionCard` with start control (§7.3) (`locationApproximate` only if compass Q1) | tests for each state incl. not-asked-yet, permanently denied + resume | MAG-1 (and CMP-9 if compass Q1 = yes) | PLT-17 |
| PLT-22a | kit | `serenity_camera`: `CameraService`, session (preview with `PreviewQuality`, torch + `torchState`, zoom, exposure, freeze, focus/lock, capture with `CaptureQuality` standard/high/max), `FakeCameraService`, lifecycle | catalog example; fake-driven tests of every `Result` path | MAG-0 | PLT-18 + magnifier §8.4 |
| PLT-22b | kit | managed removal of RECORD_AUDIO/WRITE_EXTERNAL_STORAGE; ds W3 `CameraOverlayFrame`, `ZoomSlider`, `TorchToggle`; no-GPS check | release APK of a camera app lists only CAMERA (+ billing); no GPS tags in captures on both reference phones | MAG-0 | PLT-18 |
| PLT-22c | kit | ds W3 `ResultSheet`, `NudgePad` (round 3b, sensors R3: moved from PLT-39) | goldens + a11y (each arrow a labelled button, repeat on long-press with a tap alternative) | MAG-2 (pan in MAG-3) | PLT-39 part |
| PLT-23 | kit | `serenity_files` part 1: `PhotoPicker`, hardened `IncomingShare` (files + text, Android; §2.3 intake rules, names from `IdGenerator`); core `WorkDir`/`WorkSession` with manifest, `pendingSessions`, 24 h after last change (round 3b: in core) | fixture intents (file: URI refused, `../` display name, wrong MIME, over cap); pending-session restore test; expiry on `FakeClock` 24 h after the last `writeManifest` | MAG-6 | PLT-19 |
| **qr** | | | | | |
| PLT-24 | kit | `serenity_camera` frames: `LumaFrame` (core) stream, `FrameOptions.analysisSize`, `FrameGeometry`, orientation on capture | tests on fakes; corner-mapping fixtures in portrait/landscape | QR-3 | DS-K2 |
| PLT-25 | kit | `serenity_text` `Punycode` + `UrlInspector`; `SafeLauncher` warnings + `confirmed` | RFC 3492 vectors; one fixture per rule (qr §8.4); 100% | QR-4 | QR-K1 |
| PLT-26 | kit | `serenity_files` part 2: `FileSaver.saveAs` + `saveAllTo` (native SAF / UIDocumentPicker, " (2)" on name clashes), `GallerySaver` (gal); native `DocumentPicker` if Q17 = no | fake tests incl. a clash; catalog emulator SAF test; iOS simulator check logged | QR-7 (and so before IR-6) | QR-K2 (+ UX-43) |
| PLT-27 | kit | `serenity_barcode` (flutter_zxing: reader, writer, `BarcodeContent`, PNG/SVG, `decodeImage` caps) + ds `WarningLine`, `CodePreview` | decode fixtures (QR, DataMatrix, EAN-13…), encode round trip incl. 4,200-char base45 at v40-L, >100 MP refused, fakes; goldens; host-run verified or moved to PLT-55 | QR-1 | QR-K3, bill-split's PLT-38 |
| **sound-meter** | | | | | |
| PLT-28a | kit | `serenity_mic`: `MicInput` + `MicSession` (source selection, actual rate), core `AudioSessionPolicy` (`playback`, `mixWithOthers`, `measure`, `record`; round 3b), iOS measurement Swift, `PcmFrame.clippedRatio`, `PcmWindow`, `LevelMeter` | LevelMeter/PcmWindow math tests; device check on two phones in `docs/perf.md` | SND-0 | PLT-20 + PLT-A5 |
| PLT-28b | kit | core `StreamWorkerFactory` + `StreamWorker` + `InlineStreamWorker(Factory)`; ds W4 | spawn/push/back-pressure/dispose/error tests; goldens | SND-0 | new (ARC-07) |
| PLT-29 | kit | `serenity_text` `CsvWriter` (formula-injection escaping on String cells, `num` cells never prefixed) | RFC 4180 + escaping table tests incl. `-2.5` as a number and `"-2.5"` as text | SND-8 | SND-8 kit part, habits' PLT-35 (CSV) |
| **interval-timer** | | | | | |
| PLT-30 | kit | `serenity_audio` engine: `AudioEngineFactory`, profiles (applying `AudioSessionPolicy`), loadAsset/loadBytes, play (loopFrames, protect), playAt, tone waveform, PcmSink, outputLatency, interruptions (`shouldResume`), 64 voices, `no_xiph_libs`; SoLoud licence audit; iOS `AUDIO_SESSION_MICROPHONE` switch | latency/jitter measured on the reference Android phone and logged; catalog iOS-simulator `measure` → `playback` → `record` switch test | INT-1 | PLT-21 + white-noise additions |
| PLT-31a | kit | `serenity_audio` `CueScheduler` (maxPending), `keepAlive`, `duckOthersDuring`, `SerenitySounds` | 400 BPM × 4 cap test on `FakeAudioEngine` with `FakeClock` | INT-3 | PLT-A2 |
| PLT-31b | kit | `BackgroundPlayback` + `AudibleSession` (only caller of keepAlive; events incl. `becomingNoisy`, round 3b) + sync `audio.background` (MainActivity) | session event tests incl. becoming-noisy; survives screen-off 30 min on device (device-checks) | INT-6 | PLT-22 (BackgroundPlayback) + ARC-08 |
| PLT-32a | kit | `serenity_time` `SegmentClock` (v-tagged `ClockSnapshot` + fixtures) | every transition, skip/back, extend, restore across boundaries on FakeClock; format fixtures | INT-3 | PLT-A1 |
| PLT-32b…e | kit | ds W5 part 1 (`TimerRing`, `PhaseList`, `Stepper`, `DurationPicker`, `TransportControls`, `TimerReadout`, `ReorderList`, `SwatchPicker`, `VolumeSlider`), 1–3 per PR | goldens + a11y each | INT-3, INT-4 | PLT-22 (W5) + PLT-A4 |
| PLT-33 | kit | `serenity_db`: `DatabaseOpener`, migrate, transaction, export/replace, WAL, busy_timeout, change counter, `MigrationHarness`, `SoftDelete` | harness test with two fixture schemas; soft-delete purge test | INT-7 | PLT-23 |
| PLT-34 | kit | `serenity_audio` `SpeechRenderer` (native TTS to file, silence trim, `stableHash` cache) + sync `audio.speech` | fake tests; device check en/pt/es | INT-10 | PLT-A3 |
| **focus-timer** | | | | | |
| PLT-35a | kit | `serenity_notify` v1: `Notifier` (full `NotifyContent` incl. chronometer and `timeoutAfter`, `DeliveryTiming`, Android `authenticationRequired`), channels, `exactAlarmState` | fake + catalog emulator tests (a `timeoutAfter` notification is gone after its time with the app killed); the catalog release build with `serenity_notify` succeeds (desugaring entry and flag written by the `when` rule, round-3 review SE-116) | FOC-4 | PLT-24 + focus-timer R2 |
| PLT-35b | kit | `RollingScheduler` with priorities, `ReconcileResult`, `lastKeptNote` (round 3b) | reconcile tests (budget, priorities, tz change, past occurrences, truncation note on the last kept one, `scheduledUntil`) | FOC-4 | PLT-24 |
| PLT-35c | kit | sync `exact_alarm` (none/schedule/use) + `ios.time_sensitive` | manifest fixtures | FOC-4 | PLT-24 |
| PLT-35d | kit | ds `BarChart` | goldens | FOC-7 | PLT-24 |
| PLT-42a | kit | `serenity_time` days: `DayKey`, `DailySeries`, `SeriesStats`, `PeriodWindow` (round 3: moved before focus-timer) | DST, week-start (from `RegionDefaults`) and tz fixtures; 100% | FOC-2 | habits' PLT-35 (time series), ARC-16 |
| **metronome** | | | | | |
| PLT-36 | kit | ds W6 (`BeatIndicator`) | goldens | MET-4 | PLT-25 |
| **tuner, white-noise**: no new platform items (PLT-19, PLT-21, PLT-28, PLT-30–32 cover them) | | | | | |
| **voice-recorder** | | | | | |
| PLT-37 | kit | `serenity_mic` `Recorder`: crash-safe ADTS, `recover`, native remux/trim, WAV header repair (after VR-0) | fixture partial ADTS file remuxes in the PLT-55 catalog emulator test | VR-4 | VR-K1 |
| PLT-38 | kit | `serenity_audio` `FilePlayer` (`SoloudFilePlayer`) + `serenity_files` `FreeSpace` | fakes; device check logged; if VR-0 picks just_audio, this PR ships the interface only and adds the conditional allowlist line | VR-6 | VR-K2 |
| PLT-39 | kit | ds W7 (`DraggableHandle` with loupe option, `ProgressPanel`; `NudgePad` moved to PLT-22c in round 3b) | goldens + a11y (slider semantics) | VR-4 | PLT-26 |
| PLT-39b | kit | ds `RecentlyDeletedList`, `MissingMediaGroup`, and the types `TrashRow`, `RecentlyDeletedLabels`, `MissingMediaLabels` (all defined in `serenity_ui`; count labels are `String Function(int)`, round-3 review UX note); `serenity_time` `TrashRetention`; core builds the two label objects in `CoreLocalizations` (ICU plural messages in en/pt/es) + `RecentlyDeletedSection` (round 3b; seam per ARC-73) | goldens + a11y; retention tests on `FakeClock` (day 29 kept, day 30 purged); plural tests: `deletedDaysAgo` and `groupTitle` for 0, 1, 2 and 5 in en, pt and es match the ARB plural messages; policy green: no `serenity_core` import under `packages/serenity_ui` | VR-7 | new (camera 11, data 13) |
| **image-resizer** | | | | | |
| PLT-40a | kit | `serenity_image`: `MetadataReport`, `stripMetadata(StripPolicy)`, resize (decode rule, 100 MP cap), isolates | pixel-equality tests for lossless strip; exiftool oracle in kit CI via `apt-packages` | IR-3 | PLT-28 + IR-K1 |
| PLT-40b | kit | ds `ThumbnailGrid` (reorderable + strip mode; moved from PLT-49 in round 3b; `BeforeAfterCompare`/`MetadataList` moved to image-resizer) | goldens + a11y (move-up/down buttons) | IR-4 | PLT-49 part |
| PLT-41 | kit | core `JobRunner`; `serenity_image` `estimateSize` + `TargetSizeSearch`; ds `OutputPanel` | tests incl. cancel mid-batch; goldens | IR-4 | IR-K2 |
| **habits** | | | | | |
| PLT-42b | kit | `serenity_time` `Recurrence` (v-tagged, validated `fromJson`, `isDue`, occurrence cap) | DST gap/overlap fixtures; every out-of-range value refused; format fixtures; 100% | HAB-3 | habits' PLT-37 (Recurrence), ARC-58, SEC-07 |
| PLT-43a | kit | `serenity_homewidget` (+ `registerActionHandler`) + sync widget templates | Android widget in a sample app updates from Dart | HAB-5 | PLT-27 |
| PLT-43b | kit | ds W9 part 1: `CalendarHeatmap`, `StreakBadge`, `ProgressBarGoal` | goldens | HAB-5 | PLT-27 |
| PLT-43c | kit | ds `ScheduleEditor` (times/quantity/window modes; kind selector as wrapping chips) + `TimeField` | goldens + a11y; 2× text golden of the kind chips wrapping | HAB-5 | PLT-27 |
| PLT-44 | kit | Background write path: core `BackgroundTask.run`, `registerBackgroundHandler`, `registerActionHandler` wiring, `open(background: true)`, change counter + resume reload helper, `BackgroundHarness`, generated `background_entrypoints.dart`; spike note | catalog emulator test: a `BackgroundHarness` action writes in the second engine and the foreground app sees it after resume | HAB-9 (first background action) | habits' PLT-34 / HAB-0 (+ ARC-09, SE-09) |
| PLT-45 | kit | `serenity_notify` `registerSystemChangeHandler` (receivers + headless engine), `channelState`, battery state/settings, `ReminderStatusCard` (incl. iOS "Scheduled until"); sync `notify.system_changes`; template release-checklist rows (shade taps, widget taps, reboot) | catalog emulator test with `system-events: true`: tz change and TIME_SET with the app killed trigger reconcile; each of MY_PACKAGE_REPLACED, TIMEZONE_CHANGED, TIME_SET and BOOT_COMPLETED is shown to reach the catalog's receiver on the CI runner image (one asserted receiver log line per event, non-Play image + `adb root`, real triggers per §4; SE-114); reboot in device-checks | HAB-8 | habits' PLT-37 (status card), meds §8.3 item 1–2 |
| PLT-46 | kit | ds `HistoryView` | goldens; screen-reader list alternative test | HAB-7 (FOC-7 if focus-timer adopts it) | habits' PLT-36 |
| **steps** | | | | | |
| PLT-47 | kit | `sync`: `android.components` (app-owned services/receivers, `exported="false"`) + `health` FGS type | fixture manifest for steps' service and receiver | STP-4 | steps' PLT-39 |
| **water**: no new platform items | | | | | |
| **bill-split** | | | | | |
| PLT-48 | kit | ds W9 part 2 (`QuickAddChips`) | goldens | BSP-3 | PLT-32 |
| **pdf-tools** | | | | | |
| PLT-49a | kit | `serenity_pdf` writer on `pdf`: `imagesToPdf` (JPEG passthrough), `PageLayout`, `PageSizeDefaults` (round 3b split; `ThumbnailGrid` moved to PLT-40b; PDFium size is pdf-tools' PDF-E0) | 100 JPEG pages round-trip with peak memory logged; JPEG bytes unchanged inside the PDF | PDF-1 | PLT-29 + PDF-K1 (reshaped, ARC-10) |
| PLT-49c | kit, wf | `serenity_tool`: `network_dependency_exceptions` checks (`via`, `apps`, `review_by`, upstream `importers` set, widened to `dart:io` `HttpClient`/`Socket`/`RawSocket`/`SecureSocket`/`WebSocket`; §3.1–3.2) + the PLT-54 hook (round 3b, camera request 2); `build-android.yml` network tree-shaking step, required for any app with an entry (§4; round-2 review SEC-29). PDF-E0 runs the step once on a scratch app first. Control baseline first (round-3 review SE-119): run `flutter build apk --release --target-platform android-arm64 --analyze-size` on the unmodified template app and record the `dart:_http`/socket libraries and classes it retains in kit's `tree-shake-baseline.json` (`{flutter, retained}`; empty if none, then the original "none at all" rule stands; round 4, architect Q1: a kit gate path, regenerated by `serenity_tool tree-shake-baseline --write` on a synced template clone, checked by kit's `tree-shake-baseline` job) | the unmodified template app passes the step; a kit PR that bumps `platform.flutter` without regenerating the baseline fails; fixtures: `http` via an unlisted package, in an unlisted app, an expired entry, a new importer file and a new `dart:io` `HttpClient(` use in a `via` source each fail; a fixture app whose release build retains `package:http` code (it calls `Pdfrx.createHttpClient`) fails the tree-shaking step, and the same app without that call passes | PDF-1 | new |
| PLT-50 | kit | core `UndoableList`; `serenity_files` iOS "Open in" forwarding | tests; iOS simulator open-in check | PDF-3 | PDF-K2 (DocumentPicker is in core since PLT-9b; handles/nudge since PLT-39) |
| PLT-51 | — | **Retired in round 3** (ARC-10): `stampStrokes`, `rasterCompress`, `composeToFile`, page text and the PDFium spike are pdf-tools app items | — | — | PDF-K3 |
| **meds** | | | | | |
| PLT-52 | kit | `serenity_notify` hardening for meds: exact-alarm grant flow UI, late-delivery note, budget priority tests with follow-ups/refills, Doze integration test | catalog emulator test toggling Alarms & reminders off; forced-idle phase (`system-events`) | MED-6 | PLT-31 |
| PLT-49b | kit | `serenity_pdf` `PdfReportBuilder` + `PdfReport.pages`; `PdfTextOracle` in `testing.dart`; kit CI cross-check against `pdftotext` (round 3b, data request 4) | a 3-page fixture report with pt/es/RTL text: oracle text equals the builder's runs and `pdftotext`'s output per page | MED-15 | PLT-49 part + new |
| PLT-52b | kit | core `AppLockGate` + `DeviceAuthenticator` (`AuthOutcome`) + fake (route queue, monotonic timeout, fail-closed outcomes), wired by `serenity.yaml app_lock` | tests: cold and warm notification tap show the lock first; a wall-clock change doesn't skip it; each `AuthOutcome` | MED-16 | new (DECISIONS-round1 #15) |
| **doc-scanner** | | | | | |
| PLT-53 | kit | `serenity_image` `ImagePrimitives`, `perspective` (out size, maxPixels), `filter` | rectify and filter golden-image tests; 100% | DS-1 | PLT-30 + DS-K1 (`QuadEditor` moved to doc-scanner) |
| **Recurring** | | | | | |
| PLT-54 | kit | Monthly: Flutter + plugin upgrade release (first in Feb 2027), run with the PLT-55 integration job and `device-checks.md`; compare pdf-tools' PDFium pin with the newest `bblanchon/pdfium-binaries` release and assert no `-v8` archive (SEC-10); out-of-band release when Chrome stable notes list PDFium security fixes; the `network_dependency_exceptions` importer-set check on the upgraded sources (PLT-49c) | fan-out PRs green | recurring | PLT-33 |

Order of play: PLT-3a first (test APK), then PLT-1…16 interleave with units B-items (units 1.0 = PLT-16 done + its
release item); PLT-55 before compass. Then each app's own items start after the PLT items listed under it. Apps reuse
everything above them: tuner needs PLT-19/21/28/30; white-noise PLT-30/31/32 (+14d for its sound credits); water
PLT-33/35/42a/42b/43–46; bill-split PLT-21–24/27/29/33/39b; meds PLT-33/35/39b/42a/42b/43–46/49b/52b; doc-scanner
PLT-21–24/26/28b/39/39b/40/41/49a/53. habits also needs PLT-39b (Recently deleted).

---

## 9. Questions for the maintainer

1. **Create one `kit` repo for all shared packages and archive `design-system` and `app-core` after the move?**
   Recommended: yes. One SHA per app, skew becomes impossible, one CI. History is kept (subtree import).
2. **Create the `serenityapps-platform-bot` GitHub App (§3.5) so platform updates open PRs in every app?**
   Recommended: yes. A personal token expires with you and its PRs come from your account; an App is scoped to the org.
3. **Let the nightly session merge green platform-bump PRs like its own PRs, except those that touch a gate path
   (Q13)?** Recommended: yes (extends your Dec 24 "Yes, auto-merge"; production releases still wait for your click).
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
8. **One Play upload key for all apps, with Play App Signing holding each app's signing key?** Recommended: yes,
   decide when you buy the Play account; fewer keys to rotate. Round 3: the key is still stored per app as a
   `release` environment secret (§3.6), not as an org secret, so only `main` with your approval can read it.

Added in round 3 (from the round-1 reviews; each is already the default in this spec, so builds never wait on them):

9. **Adopt the six supporter-prompt fixes from ANTI-FEATURES as the default for every app** ("No thanks", price and
   "one-time" on the button, ≥10 min over ≥3 sessions on ≥2 days and not on install day, only at a natural break, a
   non-blocking card shown in one session only, never to supporters, always reachable from Settings)? Recommended:
   yes. §7.5 already builds them; without your yes 20 specs say "pending".
10. **Show no unrequested supporter card in meds (Support, Rate and Restore stay in Settings)?** Recommended: yes.
    Asking for money next to dose actions feels wrong, and meds has no clear natural break.
11. **Write "pt" as Brazilian Portuguese and "es" as neutral Latin American Spanish for 1.0 copy and regional
    defaults, with pt-PT/es-ES differences only through locale data (dates, first weekday, decimals)?**
    Recommended: yes. The specs already assume pt-BR (Pix, "xícara"); writing it down stops each spec guessing.
12. **Let thin plugin adapters (≤20-line ports in `lib/src/native/`, no branches) skip the 100% unit-coverage gate,
    only when the kit's emulator/simulator integration job covers them?** Recommended: yes. Without it the gate can't
    pass for the camera, audio, barcode, mic and image packages, and the nightly agent would be pushed to weaken it.
13. **Make yourself the required code owner for the gate paths (§7.11: the policy tool, `platform.yaml`, allowlists,
    package pubspecs, workflows, each app's `serenity.yaml` and `.github/`), with the nightly agent never merging a
    PR that touches them?** Recommended: yes. It's a few PRs a month (mostly `app.yml` after a workflows bump; §10 has
    a one-line command to approve a whole batch), and it's the only thing that stops a mistaken or manipulated night
    from shipping a dependency to every app.
14. **Keep store credentials only in each app's `release` environment (readable only from `main`, every publish
    waits for your approval, internal and TestFlight included), and give the Play service account release
    permission for internal and testing tracks only, promoting to production yourself in Play Console?**
    Recommended: yes. A leaked CI credential then can't reach users' phones.
15. **Batch shared-platform releases (at most weekly, at an app's release candidate, or for a fix a released app
    needs), and let the app being built use the newest green shared code without a release?** Recommended: yes. It
    keeps bump PRs and CI runs across 20 apps manageable, and nothing waits for a release mid-build.
16. **At store setup, check Google's Play SDK Index / guidance for the Play Billing Library before answering "no data
    collected" in Data safety?** Recommended: yes. No official data-disclosure page for `com.android.billingclient`
    was found on Dec 25, so the answer is unconfirmed rather than wrong.
17. **Amend ENGINEERING §13.1 so that, for federated flutter.dev plugins, a release of an implementation package
    in use counts toward the 12-month rule?** Recommended: yes. `file_selector` 1.1.0 (the app-facing package) is
    from 2025-11-21, but `file_selector_android` was released 2026-12-21 and `file_selector_ios` 2026-10-17; the
    code that actually runs is maintained. If no, `DocumentPicker` goes native (~80 lines) in PLT-26.

---

## 10. gh commands (for the maintainer)

Round 2 adds no repositories: `serenity_time`, `serenity_text` and `serenity_barcode` are packages inside `kit`.
Round 3 adds none either; it adds the repo settings in §3.6 (rulesets, environments) and a batch-approve command.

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

**App repos (round 3, ARC-23): create each repo when its app starts**, after PLT-14 (rebuilt template), so it
starts from the current template and doesn't sit receiving bump PRs for months. A repo joins `apps.yaml` (and so
fan-out) only when its `new-app` PR has merged. After creating one: add it to the bot's installation (§3.5 step 6)
and give it the ruleset and `release` environment (§3.6). The commands, in build order:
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

**Approve a batch of gate-path bump PRs (round 3, Q13)**, after you've reviewed the kit PR that caused them
(replace `X.Y.Z`; flags checked with local `gh search prs --help` and `gh pr review --help`):
```sh
gh search prs --owner serenityapps --state open --head platform/kit-X.Y.Z --json repository,number \
  --jq '.[] | "\(.repository.nameWithOwner) \(.number)"' |
  while read -r repo n; do gh pr review "$n" --repo "$repo" --approve; done
```

---

## Not verified (carry into the named PLT item)
- iOS `CMDeviceMotion` heading accuracy mapping to our 4 levels; Android devices without a rotation-vector sensor (PLT-17/18).
- Android media-session exemption from `POST_NOTIFICATIONS` wording (PLT-31); `AudioServiceFragmentActivity` class name (PLT-31/§6).
- iOS AGC/measurement mode with `record` and our Swift session setup (PLT-28); `record` AAC stream + pause + amplitude (VR-0 → PLT-37).
- Licences of SoLoud's bundled third-party sources with `no_xiph_libs` (PLT-30); PDFium licence text (pdf-tools).
- Placing vector strokes on an existing PDF page with raw PDFium bindings, and a file writer for `composeToFile` in
  `pdfrx_engine` (now pdf-tools app items, round 3).
- (round 3) `pdf` embeds JPEG bytes without re-encoding and writes a ToUnicode map for embedded TTF fonts (PLT-49).
- (round 3) Environment secrets readable by a called reusable workflow job that declares `environment:` (PLT-16e).
- (round 3) `record` 7.2.0's iOS option to leave `AVAudioSession` alone (PLT-28a); `AUDIO_SESSION_MICROPHONE=0`
  for audio_session 0.2.4 under SwiftPM (PLT-30); linked-API purpose-string rules for App Store processing (first
  TestFlight upload).
- (round 3) flutter_local_notifications exposing Android 12+ `setAuthenticationRequired` on actions (PLT-35a).
- (round 3) Host (`ubuntu-latest`) availability of zxing-cpp, SoLoud and `flutter_image_compress` under
  `flutter test` (each item's spike, §2).
- (round 3) Monotonic uptime across backgrounding for `AppLockGate` on both platforms (PLT-52b).
- (round 3b) `pdf` 3.14.0 holding the whole document in memory: peak for 100 × 12 MP JPEG pages (PLT-49a); its
  ToUnicode CMap format being simple enough for `PdfTextOracle` (PLT-49b).
- (round 3b) `audio_session` 0.2.4 exposing a becoming-noisy stream on both platforms (PLT-31b; iOS maps it from a
  route change with reason `oldDeviceUnavailable`); flutter_local_notifications 23.2.0 exposing
  `AndroidNotificationDetails.timeoutAfter` (PLT-35a).
- (round 3b) Fully-qualified class names of flutter_foreground_task 11.0.3's `RebootReceiver` and `RestartReceiver`
  for `android.remove` (VR item that adds the FGS).
- `com.android.vending.BILLING` added by the Billing Library; Apple guideline number for Restore; store text
  length limits (PLT-13/16).
- (round-3 review) Whether the Play Billing Library pulls any `com.google.android.gms` or
  `com.google.android.datatransport` artifact transitively (PLT-13b; fallback in §3.3 "Play Billing").
- (round-3 review SE-119) What a plain Flutter 3.50.4 release build retains of `dart:_http`/socket code with no
  networking package (the PLT-49c control baseline).
- (round 4, engineer note) Whether `flutter build ios --config-only` alone writes `Package.resolved` (the job runs
  `xcodebuild -resolvePackageDependencies` anyway), and whether `swift package dump-package` reads every Flutter plugin
  package and checkout on the macOS runner (PLT-15c reads both on the first run).
- (round-3 review SE-117) The exact path string Flutter 3.50.4 writes for `FlutterGeneratedPluginSwiftPackage` in
  `project.pbxproj` (PLT-14e reads it from the template app before writing the check).
- Lucide licence file contents and the SVG→PNG icon pipeline tool (PLT-12, PLT-14).
- `receive_sharing_intent` iOS share-extension setup effort (after the Apple account) and whether it forwards
  `application(_:open:)` for "Open in" (PLT-50).
- `home_widget` interactive callbacks on iOS 17 AppIntents (PLT-43); two-engine SQLite writes (PLT-44 spike).
- `pdf` 3.14.0 and `flutter_zxing` 4.2.0 resolving together with `image` 4.14.0 and `camera` 0.12.2 in the kit lock
  (PLT-27 for zxing; PLT-49 for `pdf`).
- Camera captures carry no GPS EXIF on both reference phones (PLT-22).

---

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
