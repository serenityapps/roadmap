# PLATFORM.md: the shared platform for all 20 serenityapps

Status: draft v4 (critic round), 2026-12-25, by the software-architect role. Final word on shared code,
versions and CI (supersedes the "tentative" platform notes in `_BRIEF.md`). App specs name the shared APIs they use
from here; where an app spec needs something this file doesn't have, the app spec says so and this file gets a PLT item.
Round 2 reconciled the 20 app specs' requests ("Change log, round 2"). Round 3 resolves the round-1 expert reviews
(`reviews/round1/`) and applies `reviews/round1/DECISIONS-round1.md`; every change is in "Change log, round 3" at the
end and, per finding, in `reviews/round1/resolution-PLATFORM.md`. Round 3b answers the four app groups' "Requests
for PLATFORM" from the same round ("Change log, round 3b" at the end; per request in
`reviews/round1/resolution-PLATFORM-3b.md`). The critic round (`reviews/critic/`) cut the supply-chain machinery,
removed gates before store setup, moved device checks to a maintainer protocol and added the store plan
(§7.12); the round 2–4 change logs moved to `specs/PLATFORM-history.md`. **PLT ids are never renumbered**: items split
in round 3 keep their id with a letter suffix (PLT-9a…9d), and cut items keep theirs marked "retired (critic)".

Facts checked on 2026-12-25 are linked. Package versions, publishers and licences come from the pub.dev API
(`/api/packages/<name>`, `/publisher`, `/score`) on that date; plugin manifest permissions come from reading each
plugin's `android/src/main/AndroidManifest.xml` in its pub.dev archive. Things not verified are marked **(verify)**.

Contents: 1 repo map · 2 capability packages · 3 one version set · 4 workflows · 5 design system ·
6 app template · 7 shared policies (7.12 store release plan) · 8 plan items · 9 questions · 10 gh commands ·
not verified · change log, critic round.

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
    platform.yaml              # Flutter/Dart/Android/iOS versions (workflows SHA is in policy.yaml, SEC-35)
    policy.yaml                # allowlists, banned entry points, forbidden lists, exceptions (critic round, §3.1)
    apps.yaml                  # app repos in the agent's weekly kit-bump sweep: {repo, state: building | released} (ARC-72)
    CHANGELOG.md               # one changelog, sections per package, "Migration" and "Format changes" notes
    docs/decisions/            # kit ADRs 0001–0007 (§8 PLT-2)
    docs/device-checks.md      # maintainer protocol rows for kit native code (CR-02, PLT-55)
                               # .github/CODEOWNERS written by PLT-16e; enforced from store setup (§7.11)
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
                               # integration-test host for native code (PLT-55) and the forbidden-native grep target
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
1. **Maintainer:** run `scripts/create-repos.sh` (PLT-1a/1c, §10), ~5 minutes: it creates `kit` and the app repos
   and applies the ruleset and `release` environments (§3.6). No bot (critic round).
2. **PLT-2:** import history: `git subtree add --prefix=packages/serenity_ui https://github.com/serenityapps/design-system main`,
   same for `app-core` → `packages/serenity_core`. Add the workspace root, switch `serenity_core`'s
   `serenity_ui` dependency to `path: ../serenity_ui`, set every package to `version: 0.3.0`,
   `environment: {sdk: ^3.14.0, flutter: 3.50.4}`, `resolution: workspace`. Commit `platform.yaml` v1.
3. **PLT-3/4:** kit CI through `workflows`; `serenity_tool check` exists.
4. **PLT-5:** units and app-template switch to kit git dependencies at one SHA (fixes G2 for good).
   Backlog items that targeted `ds`/`core` (G2, G6, G4, B1–B4, B10) now target `kit`.
5. **Maintainer:** archive the old repos (§10, PLT-7, before compass). Archived repos stay readable, so any old SHA still resolves.
   Before archiving, PLT-5 adds a README line "Moved to serenityapps/kit/packages/…".
6. Remove `SHARED_PINS.md` from ENGINEERING §13.2 in favour of "the kit SHA is the `ref` of the `serenity_*`
   dependencies in the app's own `pubspec.yaml` (the single record): the latest kit release for released apps, any
   green kit `main` SHA (never a commit off `main`, SEC-31) that isn't older than its current `ref` for the app under
   construction" (§3.3, ARC-72;
   PLT-6 edits ENGINEERING/DECISIONS). `apps.yaml` records membership and state only.

---

## 2. Capability packages

Rule: a capability package exists only if 2+ approved apps use it, and it wraps plugins so apps never import those
plugins directly. Plugins that only one app needs go in that app (listed in `policy.yaml` `app_direct_dependencies`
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
  `PeriodWindow`), schedules (`Recurrence`), `TrashRetention` (ARC-73) and `Result` (kit ADR 0009, proposed). 8 apps.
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
| breathe | ● | | | | | | | ● | | | | | | | |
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
`serenity_test`, `serenity_tool`. Users per package: time 8, text 12, permissions 13, sensors 2, camera 4, barcode 2,
mic 3, audio 7, notify 4, db 10, files 7, image 3, pdf 3 (writer only), homewidget 3. breathe, interval-timer, metronome
and white-noise need no `serenity_permissions`: their only notification is the media-session one, which Android 13+ exempts from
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
| ~~wakelock_plus~~ | — | — | — | — | — | — | — | dropped 2026-12-26: pulls `http` via package_info_plus; core's `ScreenAwake` uses its own `serenityapps/screen` channel (DECISIONS) |
| [share_plus](https://pub.dev/packages/share_plus) | 13.3.1 | fluttercommunity.dev | BSD-3 | 2026-10-01 | no | no | none | core (`ShareService`) |
| [file_selector](https://pub.dev/packages/file_selector) | 1.1.0 (impl. `file_selector_android` 0.5.2+13, 2026-12-21; `file_selector_ios` 0.5.3+7, 2026-10-17) | flutter.dev | BSD-3 | 2025-11-21 (app-facing package) | no | no | none | core (`DocumentPicker`, import). **Fails §13.1's 12-month rule on the app-facing package**; passes if the implementation packages count (Q17). If Q17 is no: `DocumentPicker` goes native next to `FileSaver` (~80 lines, same SAF / UIDocumentPicker APIs) in PLT-26 |
| [in_app_purchase](https://pub.dev/packages/in_app_purchase) | 3.3.2 | flutter.dev | BSD-3 | 2026-12-10 | Play Billing Library 9.1.0 (via `in_app_purchase_android` 0.5.5) pulls datatransport, Firebase encoder and Play services modules; allowed only in that subtree (§3.3, `forbidden_native.allowed_via`) | store only; the library sends diagnostics to Google | `com.android.vending.BILLING`, `INTERNET`, `ACCESS_NETWORK_STATE` (verified; sync derives them, §6) | `serenity_billing` (opt in, kit ADR 0008; was core) |
| shared_preferences, path_provider, url_launcher, intl | 2.5.6, 2.1.7, 6.3.3, 0.20.3 | flutter.dev / dart.dev | BSD-3 | 2026 | no | no | none | core (`intl` also text) |

**`serenity_sensors` wraps no plugin** (round 2): it is native on both platforms (§2.3). `sensors_plus` is dropped.

App-only plugins (in `serenity_versions`, not wrapped):

| Plugin | Version | Publisher | Licence | Notes | App |
| --- | --- | --- | --- | --- | --- |
| [flutter_foreground_task](https://pub.dev/packages/flutter_foreground_task) | 11.0.3 (2026-09-07) | pravera.me | MIT | Supports Android 14 `microphone` type. Its manifest adds FOREGROUND_SERVICE, WAKE_LOCK, **RECEIVE_BOOT_COMPLETED**, POST_NOTIFICATIONS and an exported `RebootReceiver` plus a `RestartReceiver` → voice-recorder removes RECEIVE_BOOT_COMPLETED and both receivers with `serenity.yaml android.remove` (round 3b, §6). | voice-recorder |
| [local_auth](https://pub.dev/packages/local_auth) (+ local_auth_android 2.4.0) | 3.0.4 (2026-12-15) | flutter.dev | BSD-3 | system biometrics/PIN for the app lock; adds `USE_BIOMETRIC`; needs `MainActivity : FlutterFragmentActivity` (sync, §6) | meds |
| [pdfrx_engine](https://pub.dev/packages/pdfrx_engine) + [pdfium_flutter](https://pub.dev/packages/pdfium_flutter) / [pdfium_dart](https://pub.dev/packages/pdfium_dart) | 0.11.0 (2026-12-25) / 0.4.4 (2026-11-17) / 0.4.5 (2026-12-21) | espresso3389.jp | MIT; PDFium BSD-3 **(verify)** | **Round 3: moved out of kit (one user).** PDFium engine behind pdf-tools' own `PdfEngine` (open, render, page text, compose to file, stamp, raster compress). `pdfrx_engine` depends on `http` for `openUri` only; never referenced by our code (`openUri` is a banned entry point, §3.1) and confirmed absent from the release build by a one-time `--analyze-size` check in PDF-E0, repeated monthly in PLT-54; Android release builds also have no INTERNET permission. pdf-tools records this in an ADR and one `policy.yaml` `network_dependency_exceptions` entry (critic round, §3.3; round 3b chose this over a fork, pdf-tools §8.7). PDFium binaries are downloaded at build time (Android: bblanchon/pdfium-binaries, checked by `verifyPdfiumArchive`; iOS: XCFramework via SwiftPM with a pinned checksum); pinned to `chromium/8125` non-V8 archives | pdf-tools |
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

"12-month" = the date §13.1's rule fails if no new release appears. PLT-54's monthly run reads these dates and opens
an issue for any plugin past 10 months, so a replacement is planned before a plugin ages out of every app at once (the
scheduled `deps-health` job is deferred until 3+ apps are in a store, critic round).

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

**`serenity_time`** (foundation, pure Dart; deps `timezone`, `meta`). Users: breathe, interval-timer, focus-timer,
white-noise (`SegmentClock`); focus-timer, habits, steps, water, meds (days; round 3: focus-timer uses them, PLT-42a
lands before it); habits, water, meds (`Recurrence`); every package and view model that needs time (`Clock`).
`Result<T>` (`Ok`/`Error`) lives here too and core re-exports it (kit ADR 0009, proposed).
```dart
abstract interface class Clock {            // SystemClock; FakeClock in testing.dart
  DateTime now(); Stopwatch stopwatch();
  Timer timer(Duration d, void Function() cb);                 // round 3 (SE-03): timers come from the clock too
  Timer periodic(Duration d, void Function(Timer t) cb);
}
// FakeClock.elapse(Duration) advances wall time, every stopwatch and pending timers together (hand-written,
// no `fake_async`: foundation packages depend only on intl/timezone/meta; DECISIONS 2026-12-26). Policy (ENGINEERING §12, PLT-6): no `Timer(`, `Timer.periodic(`, `DateTime.now()` or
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
- Architecture: `Result<T>` (`Ok`/`Error`; defined in `serenity_time` and re-exported, kit ADR 0009, proposed),
  `Command0<T>`, `Command1<T, A>`, `ViewModelHost<T>`, `AppScope`,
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
  `SupportCard({required String price, onSupport, VoidCallback? onRate, onDismiss})` is owned by `serenity_ui`; core
  passes `onRate: null` on iOS, which hides the Rate button (critic CR-04, §7.5).
- Links: `SafeLauncher.open(Uri u, {bool untrusted = false, Set<String> allowedSchemes = defaultSchemes, bool
  confirmed = false})`, policy in §7.7; `StoreLinks`.
- Device: `ScreenAwake` (own `serenityapps/screen` channel, handler in PLT-20; `keepOnWhile(Listenable)`), `Haptics` (`selection()`, `success()`,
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
platform writes none (checked on the emulator in PLT-22b and on real phones in the maintainer protocol; doc-scanner and image-resizer also run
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

**`serenity_audio`**. Users: breathe, interval-timer, focus-timer, metronome, tuner, white-noise, voice-recorder.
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
  CueScheduler(AudioEngine e, {required Clock clock, Duration horizon = const Duration(seconds: 2),
      int maxPending = 24, Duration refill = const Duration(milliseconds: 500)});   // kit: refill runs on
                                                                                   // clock.timer (no `Timer` in lib/)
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

**`serenity_test`** (dev). `goldenVariants()` (light, dark, light at 2× text, high-contrast dark; §5) + `tabletVariant()`,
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
`each <cmd> [--changed]` (kit only), `new-app <id>` (§6), `assets` (§6 `ASSETS.yaml`, ARC-14), `kit-ancestry`
(local twin of the CI step, §3.2). The critic round dropped `affected`, `lockdiff`, `outdated`, `deps-health`,
`migrate`, `native-deps` and `tree-shake-baseline` (§3.3).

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
| Reusable workflows | `policy.yaml` `workflows_sha` (moved from `platform.yaml` in the critic confirmation, SEC-35, so it is code-owned once gates are on) |
| What may ship (critic round) | `kit/policy.yaml`: allowlists, banned entry points, forbidden lists, exceptions, `network_apps`, `workflows_sha`; the only kit file code-owned once gates are on at store setup (§7.11) |

```yaml
# kit/platform.yaml: versions only
platform: 0.3.0                 # = version of every kit package
flutter: 3.50.4
dart_sdk: ^3.14.0
android: {compile_sdk: 36, target_sdk: 36, min_sdk: 24, ndk: 28.2.13676358, agp: 9.3.1, kotlin: 2.4.20, gradle: 9.5.0}
ios: {deployment_target: "15.0"}
```

```yaml
# kit/policy.yaml: what may ship (critic round; was part of platform.yaml)
workflows_sha: <40-char sha>    # reusable workflows every app runs (SEC-35: here so it is code-owned with the rules)
network_apps: []                # {app, feature, adr}; empty: ANTI 19. `serenity.yaml network: true` needs an entry (SEC-33)
app_direct_dependencies:        # third-party packages an app may list itself; version still from kit/pubspec.lock
  intl: all
  flutter_foreground_task: [voice-recorder]
  local_auth: [meds]
  pdfrx_engine: [pdf-tools]     # round 3 (ARC-10): PDFium engine moved out of kit; `pdf` is in serenity_pdf
  pdfium_flutter: [pdf-tools]
  pdfium_dart: [pdf-tools]      # raw bindings for stroke stamping if PDF-E0 needs them
  # just_audio: [voice-recorder]  # added only by the VR-0 ADR PR if SoLoud fails as the file player (§2.3)
app_direct_dev_dependencies: {very_good_analysis: all, integration_test: all}
foundation_allowlist: [intl, timezone, meta]   # the only packages serenity_time/serenity_text may depend on
override_exceptions: []         # {app, package, reason, issue, expires: 2027-02-01}; empty by default
network_dependency_exceptions: [] # {package, apps, adr}; PDF-1 adds {package: http, apps: [pdf-tools],
                                  #   adr: docs/decisions/<n>-pdfium-http.md} (critic round: no via/importers/review_by)
banned_entry_points:            # never called anywhere; policy greps Dart for them (SEC-09)
  pdfrx_engine: [openUri, PdfDocument.openUri, pdfDocumentFromUri, Pdfrx.createHttpClient]
  flutter_zxing: [readBarcodeImageUrl]
  flutter_soloud: [loadUrl]
forbidden_native:               # critic round (CR-05a): grepped in build-android / build-ios (§3.3)
  android: [com.google.android.gms, com.google.firebase, com.google.mlkit, com.google.android.datatransport,
            "com.google.android.play:core", com.crashlytics, com.appsflyer, com.adjust, com.amplitude, com.mixpanel,
            io.sentry, com.facebook]   # Play Billing (com.android.billingclient) itself is in no group
  ios: [Firebase, GoogleMLKit, MLKit, GoogleUtilities, GoogleAppMeasurement, GoogleDataTransport, FBSDK, AppsFlyer,
        Adjust, Amplitude, Mixpanel, Sentry]   # matched over Podfile.lock and Package.resolved
  allowed_via:                  # 2026-12-27, maintainer: "Keep billing, reword text" (kit ADR 0008); the only exception
    - parent: com.android.billingclient:billing   # a listed module passes only below this module in the tree
      requires: serenity_billing                  # only in apps whose pubspec.lock has it
      decision: docs/decisions/0008-billing-opt-in.md
      android: [com.google.android.datatransport:transport-api, com.google.android.datatransport:transport-backend-cct,
                com.google.android.datatransport:transport-runtime, com.google.firebase:firebase-encoders,
                com.google.firebase:firebase-encoders-json, com.google.firebase:firebase-encoders-proto,
                com.google.android.gms:play-services-base, com.google.android.gms:play-services-basement,
                com.google.android.gms:play-services-location, com.google.android.gms:play-services-places-placereport,
                com.google.android.gms:play-services-tasks]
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
and reads `platform.yaml`, `policy.yaml` and `pubspec.lock` from there. It fails when:
- `environment.flutter` ≠ `platform.flutter` or `sdk` ≠ `platform.dart_sdk`;
- `serenity_*` refs differ from each other, don't point at `github.com/serenityapps/kit`, or aren't a full 40-char SHA
  (whether that SHA is on kit `main` is the online ancestry step below);
- a package in the app lock has a different version or source than in the kit lock;
- the app lock contains a third-party package absent from the kit lock ("add it to `serenity_versions` first");
- a direct dependency or dev dependency is not Flutter SDK, `serenity_*` or allowlisted for this app;
- any `uses: serenityapps/workflows/...@<ref>` differs from `workflows_sha`;
- managed files differ from what `sync` would write (§6);
- `dependency_overrides` exist without a live `override_exceptions` entry (expired → red);
- the forbidden-package and licence checks fail on **any** package in the app lock, transitives included, or a
  `network_dependency_exceptions` package is in the lock of an app not in its `apps`;
- Dart in kit or app `lib/` references `dart:io` `HttpClient`/`Socket`/`WebSocket`, `package:http`, or a
  `banned_entry_points` name, unless `serenity.yaml network: true` (SEC-09);
- `serenity.yaml network: true` while the app isn't in `policy.yaml network_apps` (SEC-33). The dual-SHA base run
  reads the base `policy.yaml`, so a PR that adds both the flag and the entry still fails;
- a permission in `serenity.yaml permissions` is one that another key already derives (§6), or
  `ios.background_modes` repeats `audio.background` (ARC-12);
- a file under `assets/` or `testing/fixtures/` has no `ASSETS.yaml` entry, a hash differs, a licence is outside
  §13.3, or the NOTICE assets block differs from the generated one (ARC-14);
- `PrivacyInfo.xcprivacy` differs from what the capability table generates (§6, SEC-06).

**Kit ancestry step (SEC-31; kept in the critic round), the one online check.** An inline step of the workflows
repo's `ci.yml` (`kind: app`), required in every app and in app-template, that runs **before `flutter pub get`** with
bash, git and the runner's `yq` only: no Dart, no `serenity_tool`, no kit checkout, so a never-merged kit commit can't
approve itself by patching the tool. Apps pin the workflows by SHA in their managed `app.yml`, which the base-branch
`check` compares, so an app PR can't change the step; a kit PR that moves `workflows_sha` can, which is why
`workflows_sha` lives in `policy.yaml` and the workflows that hold the step are code-owned once gates are on (§7.11,
SEC-35). Before store setup this route stays open: there are no secrets and no users yet. Under `set -euo pipefail` it:
1. reads every `serenity_*` git `ref` from `pubspec.yaml` and every `serenity_*` `resolved-ref` from `pubspec.lock`,
   and fails unless there is at least one of each and all are one identical 40-char lowercase hex SHA on
   `github.com/serenityapps/kit`;
2. does an anonymous blobless clone of the public kit repo (`git clone --filter=blob:none --no-checkout`, no token);
3. runs `git merge-base --is-ancestor <sha> origin/main` and fails on **any** non-zero exit (1, not an ancestor; 128,
   unknown commit, e.g. reachable only from `refs/pull/N/head`), so it fails closed.

A commit only reachable as a PR head (fork PRs included) can never be pinned. `serenity_tool kit-ancestry` keeps the
same logic for local use and for `sync` (§3.3); CI never runs it.

**Dual-SHA rule (round 3, SEC-01; kept in the critic round):** PR CI in kit and in apps runs `serenity_tool check`
twice: with the tool, `platform.yaml` and `policy.yaml` from the **base** branch's kit SHA and from the **head**'s. Both
must pass, so a PR can't relax the rules that judge it. With no human gate before store setup (§7.11), this is
what keeps a mistaken or manipulated night from loosening its own checks. The native greps in `build-android` and
`build-ios` aren't `check`, so they get the same idea another way: they judge against the **union** of the base and
head `forbidden_native` lists (§3.3, SEC-34).

### 3.3 Rolling out an update (critic round, CR-05)

```
kit PR ─ kit CI: tests, catalog build with the forbidden-native grep, dual-SHA check ─ green → merge
kit main ─ release job: tag vX.Y.Z + GitHub release from CHANGELOG, when platform.yaml `platform` changed (batched)
apps ─ the nightly agent bumps each app's kit ref itself, one PR per app:
        serenity_tool sync --kit <sha> → commit "chore(platform): kit X.Y.Z" → app CI → green → merge;
        red → the agent fixes the app in the same PR (CHANGELOG "Migration" notes), or fixes kit first
workflows change ─ kit PR bumping workflows_sha → the next kit-bump PR rewrites each app's app.yml
```

**When an app gets bumped.** (a) The app being built syncs to any green kit `main` SHA whenever it needs a kit change
(no release needed). (b) Every other app in `apps.yaml` is bumped when the agent next touches it, and in a **weekly
sweep** (first night of the week): released apps to the latest kit release, at most one PR per app. This is how a
core-library update still reaches all 20 apps, as the brief asks, without a bot.

**Rules.**
1. `apps.yaml` lists `{repo, state: building | released}` for the sweep; `new-app` adds the line in a normal kit PR,
   and the app's RC PR flips `state`. Nothing gates on it.
2. **Main only, no downgrades (SEC-31, ARC-72):** `serenity_tool sync --kit X` refuses an X that isn't kit `main` or
   an ancestor of it ("kit X is not on main"; same blobless clone as the ancestry step) and refuses to move an app to
   an ancestor of its current `ref` ("kit X is older than this app's ref Y"), so a weekly release cut from an older SHA
   never moves the building app backwards.
3. Kit releases are batched: at most weekly, or when an app reaches its release candidate, or for a fix a released
   app needs (Q15).
4. **Breaking changes:** pre-1.0 SemVer, so a breaking kit change bumps the minor; the CHANGELOG has a "Migration"
   block; APIs are deprecated for one kit release before removal; the agent applies the migration in each bump PR
   (no codemod tool). Cost scales with *built* apps, which grow one at a time.
5. **Order:** workflows → kit → template → apps.
6. **Flutter upgrades:** monthly PLT-54: bump `platform.yaml` flutter + `flutter pub upgrade --major-versions` in kit,
   taking only versions published ≥7 days earlier (SEC-04), fix, release; the sweep does the rest.
7. **Rollback:** revert in kit and release again (never hand-pin an app to an old SHA).
8. **Emergency one-app fix:** `dependency_overrides` only with an `override_exceptions` entry that expires; overrides
   switch off pub's constraint checking for that package, which is why CI fails them once expired.
9. **Dependabot:** only for `github-actions` in `kit` and `workflows`, with `cooldown: {default-days: 7}`. **Off in
   apps** (it would fight the kit lock and the pinned workflow SHA).

**Native dependencies (CR-05a).** Pub names alone miss a plugin release that adds a Maven or CocoaPods/SwiftPM
dependency to its existing native code. One step catches it per platform, in every app build and in kit's catalog
build: `build-android` runs `./gradlew :app:dependencies --configuration releaseRuntimeClasspath` and fails if any
`policy.yaml forbidden_native.android` group appears; `build-ios` greps `ios/Podfile.lock` and `Package.resolved` for
`forbidden_native.ios`. **Both fail closed** (SEC-32): they run under `set -euo pipefail` and fail when `gradlew`
exits non-zero, when its output has no `releaseRuntimeClasspath` tree, or when neither `ios/Podfile.lock` nor any
`Package.resolved` (`find ios -name Package.resolved`) exists after the build. **Both use base ∪ head** (SEC-34): the
forbidden list is the union of the head's and the base's `policy.yaml forbidden_native`; a kit PR reads the base with
`git show origin/$GITHUB_BASE_REF:policy.yaml`, an app PR reads the base pubspec's kit SHA and takes `policy.yaml` at
that SHA from a blobless anonymous kit clone (as the ancestry step makes). So a PR that drops a group is still judged
by it. Kit's catalog covers every kit plugin (so a bad plugin bump fails at the kit PR); app builds
cover app-direct plugins. Together with the forbidden-package and licence scans, the aapt2 permission diff (no
`INTERNET` in release) and the Dart network scan, that is the supply-chain check.

**Play Billing (PLT-13b, decided 2026-12-27).** The check found that Play Billing Library 9.1.0 (from
`in_app_purchase_android` 0.5.5) pulls `com.google.android.datatransport` (transport-api, transport-backend-cct,
transport-runtime), `com.google.firebase` (firebase-encoders, -json, -proto) and `com.google.android.gms`
(play-services-base, -basement, -location, -places-placereport, -tasks), and adds `com.android.vending.BILLING`,
`INTERNET` and `ACCESS_NETWORK_STATE`. Billing became opt in (`serenity_billing`, kit ADR 0008), and the maintainer chose
to keep it and reword the store text ("Keep billing, reword text") over a Gradle `exclude`. The groups stay in
`forbidden_native`; the exception is the one `allowed_via` entry above, under these rules:
1. **Narrow.** It names `group:artifact` modules, never a group; parent `com.android.billingclient:billing` and opt-in
   `serenity_billing` are the only accepted values (`serenity_tool check` and `build-android` both fail anything else).
2. **Subtree only.** `build-android` walks the `releaseRuntimeClasspath` tree with each line's ancestors: a listed
   module passes only where the parent is above it. The same module anywhere else, including a `(*)` repeat, and any
   other module of those groups (analytics, ads, measurement) fail.
3. **Opt-in apps only.** It applies when the app's `pubspec.lock` has `serenity_billing`, the same signal from which
   sync derives the three permissions (§6) and `store` picks the reworded line (§7.6); in any other app the billing
   tree fails.
4. **Base ∩ head.** Unlike the lists (base ∪ head), an exception counts only when the base and the head kit both have
   it, so a PR can't add an exception that judges itself. An app therefore bumps to the kit that has it in one PR and
   adds `serenity_billing` in the next.
5. **Updates.** A billing update that pulls another module of a forbidden group fails until a kit PR names that module,
   with the maintainer's say-so.
Q16's Data-safety answer has to account for the library's diagnostics.

**pdf-tools and `http` (CR-05b).** `pdfrx_engine` depends on `http` for paths we never call (`openUri` is a banned
entry point). pdf-tools records this in an ADR (PDF-1) and the one `policy.yaml` exception above; PDF-E0 runs
`flutter build apk --release --target-platform android-arm64 --analyze-size` once and confirms no `package:http`
code is retained, and PLT-54 repeats that check monthly. Android release builds have no `INTERNET` permission anyway.

**Retired (critic):** the platform bot, fan-out, `platform-pr.yml`, `downstream`, `affected`/`platform-noop`,
`migrate`, `native-probe`, `native-deps.lock`, `lockdiff`, `forbidden_native_exceptions`, `android_app_dependencies`,
the pbxproj check, `tree-shake-baseline.json`. **Deferred until 3+ apps in a store:** provenance on test APKs, the
iOS binary symbol scan (or before the first iOS submission, whichever comes first; SEC-04), `deps-health` and the scheduled `outdated` PR (PLT-15c). Their designs are in
`specs/PLATFORM-history.md` if a later need brings them back.

### 3.4 Why not `dependency_overrides` everywhere or exact pins in kit
Overrides in every app would force versions but disable resolution checks and need editing 20 files per bump.
Exact pins in kit packages would fix direct plugins only (transitive packages still float) and fight §13.2. The
lock-copy + check gives identical versions for the whole graph with no overrides.

### 3.5 What the maintainer must create (once)

**Retired (critic, CR-05):** there is no GitHub App bot, no private key and no `platform-bot` environment. The
maintainer runs `scripts/create-repos.sh` once (§10); every other chore is in `MAINTAINER.md`.

### 3.6 Repository rules and release environments (critic round, CR-01/CR-07)

`scripts/create-repos.sh` applies both; the maintainer runs it (admin rights needed).

1. **Ruleset `main`** on the default branch of kit, workflows, app-template, units and every app repo: require a pull
   request (0 approvals, **no code-owner review** until store setup), block force pushes and deletion, empty bypass
   list, and require **every job that judges code** as a status check (SEC-32): in app-template, units and every app
   the checks of the `ci`, `android`, `ios` and `integration` jobs of `app.yml`; in kit its `ci` job and the catalog
   `build-android` job; in workflows its `lint-workflows` job. PLT-3 writes the exact names to the committed
   `scripts/required-checks.env` (`REQUIRED_CHECKS`, `KIT_REQUIRED_CHECKS`, `WORKFLOWS_REQUIRED_CHECKS`), and the script
   reads that file whenever the variables are unset, so every re-run (`--gates` included) keeps them (ARC-76). The
   maintainer re-runs the script after PLT-5, when app-template has `app.yml` and can report the checks
   (`MAINTAINER.md` §2). Kit's catalog job is gated with a job-level `if:`, not a workflow path filter, so on a PR that
   doesn't need it the job is skipped and reports success instead of leaving a required check pending. At store
   setup, before the first `release` secret is added, `--gates` turns on code-owner review in kit and workflows only
   (§7.11); it refuses to run until both repos have `.github/CODEOWNERS` (PLT-16e, SEC-35).
2. **`release` environment** in units and every app repo: required reviewer = the maintainer, deployment branches =
   `main` only. Secrets are added per app at store setup: `UPLOAD_KEYSTORE`, `UPLOAD_KEYSTORE_PASSWORD`,
   `UPLOAD_KEY_ALIAS`, `UPLOAD_KEY_PASSWORD`, `PLAY_SERVICE_ACCOUNT_JSON`, and for the iOS apps of §7.12 `ASC_KEY_ID`,
   `ASC_ISSUER_ID`, `ASC_KEY_P8`. No org- or repo-level copies.
3. **Play service account** (when the Play account exists): release permission for **internal and testing tracks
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
| `ci.yml` | `kind` (app\|kit), `coverage-min` (default from serenity.yaml: 95 app / 100 package), `run-goldens` (true), `apt-packages` (round 3: allowlisted names only, `ffmpeg`, `libimage-exiftool-perl`, round 3b `poppler-utils` (kit only, `pdftotext` cross-check); for asset decode checks and test oracles) | — | `coverage` | format (tracked files), analyze, `flutter test --coverage` (kit: per member via `serenity_tool each`, `--changed` on PRs, full on `main`), coverage gate excluding l10n/generated/main.dart and `lib/src/native/**` (§2) and never below base branch; kit gate measures `packages/*/lib` only (`catalog/` runs its tests, outside the gate; `serenity_versions` has no code), goldens (Linux), kit ancestry (apps and app-template only, before `flutter pub get`: an inline bash/git step that runs no kit code, §3.2; kept in the critic round), `serenity_tool check` twice (base and head kit SHA, §3.2), licence check (Very Good CLI, pinned), conventional PR title |
| `update-goldens.yml` | `paths` | — | `goldens` artifact | `--update-goldens --tags golden`, uploads images; the agent commits them with a listed reason |
| `build-android.yml` | `build-type` (release), `split-per-abi` (true), `sign` (throwaway\|none\|upload), `android-unit-tests` (round 3b, from `serenity.yaml tests.android_unit`, default false) | none (sign=upload reads the `release` environment, below) | APKs per ABI + AAB artifacts, `apk-arm64-kb` | build with `--split-debug-info`, `--dart-define=SERENITY_VERSION`; aapt2 permission diff vs the **effective** permission set (§6); exported components vs the allowed list (§6, SEC-08); size budget (§15); **forbidden-native grep** (critic round, §3.3): `./gradlew :app:dependencies --configuration releaseRuntimeClasspath` piped through `grep` for every `policy.yaml forbidden_native.android` group, failing on any hit; with `android-unit-tests`, `./gradlew :app:testDebugUnitTest` for app-owned Kotlin (data request 8: steps, and qr/compass/level native helpers) |
| `build-ios.yml` | `build-type` | — | `Runner.app` (unsigned) artifact | macOS runner, `--no-codesign`; Info.plist usage strings and background modes vs serenity.yaml; linked frameworks vs usage keys (ARC-13); **forbidden-native grep** (critic round, §3.3) over `ios/Podfile.lock` and `Package.resolved` for every `policy.yaml forbidden_native.ios` name; `PrivacyInfo.xcprivacy` equals the generated one (SEC-06). The binary required-reason symbol scan is deferred until 3+ apps are in a store |
| `integration-test.yml` | `api-level` (34), `locales` (from serenity.yaml), `pseudo-locales` (default `[en-XA, ar-XB]`, round 3 ARC-22), `app-path` (`.`; kit passes `catalog`), `system-events` (false), `runner` (`flutter`; `patrol` only after an org ADR), `ios-simulator` (false) | — | screenshots per locale (pseudo-locale screenshots are artifacts, never store screenshots) | Android emulator runs `integration_test/`, launched with `-camera-back emulated` and without `-noaudio` when the app
or catalog uses `serenity_camera` or `serenity_mic` (SE-C4; mic tests assert that frames arrive at the reported rate,
silence is fine, never level content); with `system-events: true` the test runs in two phases with a host-side step between them (SE-09). These four are protected broadcasts that the `adb shell` uid can't send (round-2 review SE-114), so with `system-events: true` the emulator uses a `default` (AOSP) or `google_apis` system image, never `google_apis_playstore`, and runs `adb root` before phase 2. Real triggers where they exist: `adb install -r` of the same APK for MY_PACKAGE_REPLACED; `adb shell cmd alarm set-timezone <tz>` for TIMEZONE_CHANGED; `adb shell settings put global auto_time 0` then `adb shell date <MMDDhhmmYYYY.ss>` as root for TIME_SET; `adb shell am broadcast -a android.intent.action.BOOT_COMPLETED -p <pkg>` as root (flags verified on API 34 in PLT-45). Then `dumpsys deviceidle force-idle` and `bmgr` backup/restore; permissions pre-granted with `adb shell pm grant` where a test needs them; `ios-simulator: true` adds a simulator job for Swift parts |
| `test-release.yml` | — | — | APK on the `test-build` pre-release | on push to main: throwaway key generated in the job, `gh release upload --clobber`, APK SHA-256 in the release notes (caller grants `contents: write` to this job only). Build provenance attestation is deferred until 3+ apps are in a store (critic, CR-05e) |
| `release.yml` | — | — | tag + release `vX.Y.Z` | on push to main when pubspec `version:` changed; notes = CHANGELOG section |
| `publish-play.yml` | `track` (`internal` \| `alpha` \| `beta`; no production) | none passed: the job declares `environment: release` and reads `PLAY_SERVICE_ACCOUNT_JSON`, `UPLOAD_KEYSTORE*` from it | — | fastlane supply; skipped green when the environment has no secrets; every run waits for the maintainer's approval (environment reviewer); production is promoted by hand in Play Console (round 3, SEC-02) |
| `publish-appstore.yml` | `lane` (testflight default) | none passed: `environment: release` (`ASC_*`, signing material) | — | fastlane pilot/deliver; same skip and approval rules |
| `lint-workflows.yml` | — | — | — | actionlint + zizmor on `.github/workflows/**` |

Environment secrets can't be passed by a caller (`workflow_call` has no `environment`); a called job that declares
`environment: release` reads that environment's secrets from the caller repo, which is what the publish workflows do,
so callers never use `secrets: inherit` **(verify with the first publish dry run in PLT-16e)**.

Non-reusable workflows (critic round: no `platform-pr.yml`, no `downstream`, no `native-deps`, no
`tree-shake-baseline`, no fan-out): `kit/.github/workflows/kit.yml` calls `ci.yml` with `kind: kit`; runs
`build-android.yml` on `catalog` (forbidden-native grep for every kit plugin) on PRs that change the lock,
`policy.yaml` or `packages/*/android/**`, and on `main`, gated by a job-level `if:` on a changed-files step so a
skipped run still reports success to the required check (SEC-32); runs `integration` through `integration-test.yml` with `app-path: catalog`
when a PR touches `packages/*/android/**`, `packages/*/ios/**` or `catalog/integration_test/**`, and on every release;
then the `release` job (tag `vX.Y.Z` + GitHub release from CHANGELOG with `GITHUB_TOKEN`, when `platform.yaml`
`platform` changed). A workflows change reaches apps as a kit PR that bumps `workflows_sha`, then the agent's
kit-bump PRs (§3.3). Kit and workflows both call `lint-workflows.yml`; Dependabot updates their GitHub Actions only.
**Stubs (ARC-75).** GitHub resolves every `uses:` when a run starts, skipped jobs included, so PLT-3 adds a passing
stub for every called workflow that isn't built yet (`build-ios.yml`, `integration-test.yml`, `release.yml`,
`publish-play.yml`, `publish-appstore.yml`, `lint-workflows.yml`): `on: workflow_call` with the final inputs and one
job that prints "not built yet (PLT-16x)" and succeeds. PLT-16b–16e replace the bodies, so `app.yml` and `kit.yml`
are valid from the first day.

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
  publish-play:  {needs: [ci, android, ios, integration], if: inputs.publish == 'play-internal', uses: serenityapps/workflows/.github/workflows/publish-play.yml@<workflows_sha>, permissions: {contents: read}}
  publish-ios:   {needs: [ci, android, ios, integration], if: inputs.publish == 'testflight', uses: serenityapps/workflows/.github/workflows/publish-appstore.yml@<workflows_sha>, permissions: {contents: read}}
```
`needs` on publish jobs (ARC-21), no `secrets: inherit` (SEC-02). The critic round removed the `platform-noop` skips
and the provenance permissions.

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
goldens ×4 (light, dark, light at 2× text, high-contrast dark; critic CR-10) + RTL, a11y test; one component, or at most three small ones, per PR with its goldens).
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

A new app = a README-only repo from `scripts/create-repos.sh` (§10; no `--template`, ARC-77) + one PR running
`dart run serenity_tool new-app <id> --name-en … --name-pt … --name-es …`, which copies the template content in,
renames ids and fills placeholders. The template has no `.github/dependabot.yml` (§3.3 rule 9).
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
  network: false            # true only with a policy.yaml network_apps entry (SEC-33); ANTI 19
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
  | `capabilities` contains `notify` (round-3 review SE-116) | `isCoreLibraryDesugaringEnabled = true` in the managed SDK block's `compileOptions`; the app's own PR that adds `notify` writes `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:<version from serenity_notify's README>")` into its unmanaged `dependencies {}` block (critic round: that block is no longer managed; flutter_local_notifications won't build without both) | — |
  | `tests.android_unit: true` | nothing derived; the app adds `testImplementation("junit:junit:…")` to its own `dependencies {}` block (critic round) | — |
  | `app_lock: true` (round 3b; was "local_auth allowlisted") | USE_BIOMETRIC, MainActivity `FlutterFragmentActivity` | `NSFaceIDUsageDescription` |
  | `android.components` receiver with `BOOT_COMPLETED` | RECEIVE_BOOT_COMPLETED | — |
  | `serenity_billing` in the app's `pubspec.lock` (kit ADR 0008, 2026-12-27; not a `serenity.yaml` key, so nothing can disagree with the dependency) | `com.android.vending.BILLING`, INTERNET, ACCESS_NETWORK_STATE (Play Billing Library 9.1.0's manifest) | — |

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
  row; the binary symbol scan that would catch a missed row is deferred until 3+ apps are in a store, §3.3).
  Round 1's `android.boot` is gone: notification apps use `notify.system_changes`, and steps declares its own boot
  receiver under `android.components`. **MainActivity base class** is chosen by sync: `FlutterActivity` by default,
  `AudioServiceActivity` when `audio.background`, `FlutterFragmentActivity` when `local_auth` is allowlisted for the
  app (`app_lock: true`, meds; round 3b), `AudioServiceFragmentActivity` if both ever apply **(verify the class name in
  audio_service 0.18.19)**.
- **Managed files** (written by `serenity_tool sync`, checked by CI; edits go to the kit templates instead):
  `.github/workflows/app.yml`, `.github/PULL_REQUEST_TEMPLATE.md` (§18 checklist), `analysis_options.yaml`,
  `l10n.yaml`, `.gitignore`, `android/settings.gradle.kts` plugin versions, `android/gradle/wrapper/gradle-wrapper.properties`,
  `android/app/build.gradle.kts` SDK block (incl. `compileOptions`; its `dependencies {}` block is the app's own since
  the critic round, judged by the forbidden-native grep in `build-android`, §3.3), a delimited block in `AndroidManifest.xml` (permissions incl.
  `maxSdkVersion`, `tools:node="remove"` lines, kit and app-owned services, receivers, tiles, intent filters,
  `<queries>`), MainActivity's base class, Info.plist usage strings/background modes/document types, entitlements,
  `ios/Podfile` / deployment target, `android/app/src/main/res/xml/backup_rules.xml` + `data_extraction_rules.xml`,
  `PrivacyInfo.xcprivacy`, the shared part of `AGENTS.md` (CLAUDE.md = `@AGENTS.md`),
  `lib/background_entrypoints.dart` (when generated), the NOTICE "Third-party assets" block and
  `assets/third_party_assets.json` (both from `ASSETS.yaml`; the JSON feeds core's licences page, round 3b).
  `ios/Runner.xcodeproj/project.pbxproj` is not managed or checked (the round-3 check-only rule is retired in the
  critic round; remote Swift packages show up in `Package.resolved`, which `build-ios` greps).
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
- **Docs**: README, NOTICE, CHANGELOG (Keep a Changelog), `docs/PRODUCT.md` (acceptance criteria), `docs/STATUS.md`,
  `docs/decisions/0001-record-architecture-decisions.md`, `docs/plans/`, PRIVACY.md, `docs/perf.md`, `docs/a11y.md`,
  `docs/store-answers.md` skeleton (data safety, privacy labels, content rating), `docs/device-protocol.md` (the
  maintainer protocol rows from the app spec, CR-02, with cold start and a "Don't keep activities" run in every app),
  and the release checklist template with rows for notification-shade taps, widget taps and a real reboot when
  `notify.system_changes` or `homewidget` is set (round 3b, data request 3; these are protocol rows, §8).
- **Store metadata skeleton**: `store/listing.yaml` (title, short, full description per locale), `store/review-note.md`
  (§7.12) and
  `store/screenshots/` filled by integration-test screenshots; `fastlane/` generated by `serenity_tool store`.
- **Icon pipeline**: `assets/icon/icon.svg` + `monochrome.svg` → adaptive/themed Android and iOS light/dark/tinted
  sets via a `serenity_tool icons` command (uses the SVG rasterizer in the `image`/`vector_graphics` stack
  **(verify which; else a committed PNG export step)**).

Template drift is controlled by keeping apps thin: logic in kit, CI in workflows, boilerplate in managed files;
template improvements reach existing apps through the agent's next kit-bump PR (`sync`, §3.3), not by hand.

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
| breathe, interval-timer, metronome, white-noise | `AudibleSession` over `BackgroundPlayback` (audio_service; round 3: `AudibleSession` is the only caller, so this rule is enforced once): Android `mediaPlayback` FGS (`FOREGROUND_SERVICE_MEDIA_PLAYBACK`), iOS `audio` background mode. **The audio device keeps rendering only while a session with audible output is running** (a breathing session with sound cues on, a workout with at least one sound cue, a playing metronome including its muted trainer bars, a playing sound). Between cues the engine may render silence (`keepAlive`) for that session only; never silent audio to keep an app alive otherwise. App Review notes for interval-timer say "audible workout cues while the phone is locked", for breathe "audible breathing cues while the phone is locked" |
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
  `SupportPromptPolicy.isIdle`, shown as a non-blocking `SupportCard`; buttons, equal style, no default focus:
  **Android** "Support · <price> once" / "Rate on Google Play" / "No thanks"; **iOS** only "Support · <price> once" /
  "No thanks" (critic CR-04: Apple 5.6.1 treats an unrequested Rate button as a custom review prompt). On iOS, Rate
  lives only in Settings → Support and rate (a button the user asked for, opening the App Store's `?action=write-review`
  page), and `requestReview` is never called at the idle moment (that would be a second unrequested prompt, ANTI 9).
  Offline → card waits; never after a purchase; never shown to supporters. Round 3 additions (UX-02):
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
org-required block from kit (localized: open source, the data line, ad free and, for apps that sell the purchase,
purchases optional), writes
`fastlane/metadata/android/<locale>/` and `fastlane/metadata/ios/<locale>/`, and fails on length limits (Play title
30, short 80, full 4000; App Store name 30, subtitle 30, keywords 100 **(verify limits in PLT-16)**).
**Title lint (critic CR-11):** it also fails when a title or subtitle contains "no ads", "ad-free", "ad free", "free",
"private", "sem anúncios", "sem propaganda", "grátis", "sin anuncios", "gratis" or "privado/privada" (case- and
accent-insensitive). Apple 2.3.7 rejects descriptive or promotional terms in names, and Play's metadata policy bars
promotional claims in titles **(verify current wording)**; the "ad free" line belongs in the org block of the full
description. Titles follow "Name: what it does". It also writes `store/review-note.md` from kit's App Review note
template (§7.12).
**Data line (2026-12-27, maintainer: "Keep billing, reword text"; kit ADR 0008).** Apps without `serenity_billing`
keep "No data tracking: no analytics, no account, works offline" on both stores and have no purchases line. The Play
listing of a `serenity_billing` app says instead: en "We collect no data: no analytics, no account, works offline. The
optional purchase goes through Google Play, whose billing library sends diagnostics to Google."; pt-BR "Não coletamos
dados: sem análises, sem conta, funciona offline. A compra opcional passa pelo Google Play, cuja biblioteca de
faturamento envia diagnósticos ao Google."; es "No recopilamos datos: sin analíticas, sin cuenta, funciona sin
conexión. La compra opcional pasa por Google Play, cuya biblioteca de facturación envía diagnósticos a Google." Its
App Store listing keeps "No data tracking" (StoreKit; Apple rejects naming another platform). Kit keeps three blocks in
`templates/store/store.yaml`: `org_block`, `org_block_billing_play`, `org_block_billing`; length limits count the
block each store gets.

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
- (Critic round, CR-02) Wording review: pt by the maintainer whenever he wants (a protocol row, never a done-when);
  es is machine-checked only (a second model pass for meaning and register, logged in the PR) unless a reviewer is
  named. meds ships in en and pt only until es medical wording has a named reviewer or the maintainer accepts
  machine-checked es (meds Q1).
- Every feature item writes the integration test for its own ACs (SE X2); the late "polish" item does store
  screenshots and the pseudo-locale run only.

### 7.11 Repository gates (critic round, CR-01; was round 3, DECISIONS-round1 #11)
**Until store setup there are no gates.** No code-owner review in any ruleset (PLT-16e writes the `CODEOWNERS`
files early, but nothing enforces them): every PR that passes CI merges, the nightly agent's own and kit-bump PRs
alike (the maintainer's Dec 24 "Yes, auto-merge"). **Merging means every check passed (SEC-32):** every job that judges
code is a required check (§3.6); until the maintainer has set them (`MAINTAINER.md` §2), the agent merges only when
`gh pr checks <n>` shows every check passed and never uses `gh pr merge --auto`.
What still holds without a human: the dual-SHA `check` (§3.2: a PR is judged by the base branch's rules too, so it
can't relax them), the kit ancestry step (§3.2), the forbidden-package and licence scans over the whole lock, the
forbidden-native greps (§3.3), the aapt2 permission diff (no `INTERNET` in release) and the Dart network/banned-entry
scan. Test APKs are throwaway-signed and reach no users. Publishing waits for the maintainer anyway: every publish
job runs in the app's `release` environment, which only `main` can use and which needs his approval (§3.6).

**From store setup, before the first `release` secret is added** (`./scripts/create-repos.sh --gates`, §10; SEC-35),
the maintainer is required code owner of only the files that decide what may ship and the workflows that check it:
- kit: `policy.yaml` (allowlists, forbidden lists, banned entry points, exceptions, `network_apps`, `workflows_sha`;
  §3.1) and `.github/CODEOWNERS`;
- workflows: `.github/workflows/publish-play.yml`, `publish-appstore.yml`, `release.yml`, `ci.yml`,
  `build-android.yml`, `build-ios.yml`, `lint-workflows.yml` and `.github/CODEOWNERS`, so a reviewed workflows SHA
  means reviewed checks.

Not tool code, package pubspecs, `platform.yaml` or `serenity.yaml`: the checks above already judge what they can do,
and `serenity.yaml network: true` fails `check` unless gated `network_apps` lists the app (SEC-33). A PR that moves
`workflows_sha` is a gate PR; the weekly review confirms the new SHA is on workflows `main` (`MAINTAINER.md` §7),
because GitHub also resolves SHAs that exist only in a fork (**verify**; zizmor's `impostor-commit` audit exists for
this). Before the first store upload the maintainer reads one `needs-vitor` "policy baseline" PR, which the agent
opens when the first app is store-ready, that diffs `policy.yaml` and the enforcement steps of `ci.yml`, `build-android.yml` and
`build-ios.yml` against their state when PLT-2/PLT-16a merged: the one human look at what unreviewed nights changed
in the rules (SEC-34; `MAINTAINER.md` §4).

**A gate PR never stops a night:** the agent opens it, labels it `needs-vitor`, and carries on; later items build on
`main` without it (if one truly can't, the agent picks the next item). The maintainer reviews the open gate PRs in one
weekly batch (about 10 minutes; `MAINTAINER.md`). Publish credentials live only in each app's `release` environment.

### 7.12 Store release plan (critic round, CR-03, CR-08)

Twenty-one small utilities from one developer, sharing one design system, one settings shell and one support card, look
like a template farm to a store reviewer. Apple's guideline 4.3 says spamming the store "may lead to your removal from
the Apple Developer Program", which would take down every app at once, and 4.2 rejects apps that only repeat a built-in
feature. Google Play's spam policy ("repetitive content") is the Android equivalent. So:

1. **Accounts:** both stores as the maintainer's LTDA, an organisation (free D-U-N-S number), before buying either
   (Q18). One seller name on every app; Play's closed-testing rule for new personal accounts doesn't apply.
2. **Android first, all 21,** each when it is store-ready, in build order. Build pace (weeks per app) already spaces
   Play submissions; never more than one new Play listing a week.
3. **iOS only where iOS has a real gap.** The App Store gets these eleven, in this order, each no earlier than two weeks
   after its Play release and **at most one new iOS submission every two weeks** (updates to approved apps don't count):

   | Order | App | Why it earns an iOS slot |
   | --- | --- | --- |
   | 1 | interval-timer | iOS Clock has one countdown, no rounds, phases or spoken cues |
   | 2 | sound-meter | the iPhone has no microphone dB meter (the Noise app is Apple Watch only) |
   | 3 | metronome | no built-in metronome |
   | 4 | tuner | no built-in tuner |
   | 5 | focus-timer | Focus modes silence notifications but time nothing |
   | 6 | habits | no built-in habit tracker; widget + export are the point |
   | 7 | bill-split | no built-in splitter; works offline with groups and QR sharing |
   | 8 | image-resizer | Photos can drop location on share but can't resize, set a target size or strip the rest of the metadata in a batch |
   | 9 | pdf-tools | Files/Markup can combine and sign roughly, but not split, reorder pages across files or compress |
   | 10 | white-noise | iOS Background Sounds exists (Accessibility) but has no mixing, sleep timer with fade or saved mixes; late because the gap is small |
   | 11 | breathe | the iPhone has no breathing guide (Apple's Mindfulness app runs only on Apple Watch, with no holds); last because the category is crowded |

   **Android only for now** (ten): units (Calculator and Spotlight convert units), compass (Compass app), level
   (Measure has a level), magnifier (Magnifier app), qr (Camera reads codes, Photos reads them in screenshots),
   voice-recorder (Voice Memos), doc-scanner (Notes and Files scan to PDF), steps (Health counts steps; Q21), water
   (a saturated category; Health logs water), and **meds** (Health's Medications feature on iOS 16+ has dose
   reminders, and meds is the riskiest app; Q22). Each ships on iOS only if the maintainer asks after the first iOS
   approvals; its spec keeps iOS code compiling (build-ios runs on every PR) so that stays cheap.
4. **Each app its own identity, on both stores:** its own icon motif and accent colour (from the four schemes, never
   the same pair twice in a row), its own screenshot style (layout, caption voice, background), a description written
   for that app (the org block from §7.6 only at the end), never a shared subtitle, never a shared keyword pattern, and
   a title of the form "Name: what it does" with no promotional words (§7.6 lint). The design system stays shared;
   the store face doesn't.
5. **Standard App Review note** (pasted per submission; `store/review-note.md` in each app, generated by
   `serenity_tool store` from kit's template with the app's own lines filled in):
   > This app is published by <seller name>, the organisation behind serenityapps, an open-source project by one
   > developer that makes separate, single-purpose utility apps instead of one app with many tools. Each app has its
   > own source repository (<repo URL>), works fully offline, has no account, ads, analytics or tracking, and needs no
   > login to review. The optional in-app purchase is a one-time "supporter" tip that unlocks nothing; it is listed in
   > Settings → Support and rate. <App-specific line: what the app does that iOS doesn't, and why any permission or
   > background mode is used, e.g. "Background audio plays audible workout cues while the phone is locked.">
6. **If Apple rejects an app under 4.2 or 4.3,** don't argue it twice: answer once with the note's facts, and if it's
   rejected again, that app stays Android-only and the next iOS slot goes to the next app on the list.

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

**Device protocol (critic round, CR-02).** The nightly agent has no phone. Anything that needs a real device (latency,
screen-off runs, soaks, real reboots, accuracy against a physical reference) and any native-speaker review is a
**maintainer protocol row**, never part of a done-when: kit rows in `kit/docs/device-checks.md`, app rows in the
app's `docs/device-protocol.md` (each app spec lists them under "Maintainer protocol"), all summarised in
`MAINTAINER.md`. Store-ready means everything except the protocol; the maintainer runs it on the test APK whenever he
chooses (Q20). Reference devices are "the maintainer's own phones". Spikes measure on the emulator or the host with
conservative defaults, and a protocol row confirms them later. Translation: pt wording is reviewed by the maintainer
when he wants; es is machine-checked only, unless a reviewer is named (§7.10).

**Status words (critic round).** "Retired (critic)": the item is cut; its id stays so references resolve.
"Deferred until 3+ apps in a store": postponed, not planned.

| Id | Repo | Item | Done when | Lands before | Was |
| --- | --- | --- | --- | --- | --- |
| **Platform + units** | | | | | |
| PLT-1a | — | *maintainer*: create `kit` repo (§10) | repo exists | PLT-2 | PLT-1 |
| PLT-1b | — | **Retired (critic, CR-05):** no platform bot; the nightly agent opens kit-bump PRs itself (§3.3) | — | — | PLT-1 |
| PLT-1c | — | *maintainer*: run `scripts/create-repos.sh` (ruleset on `main` without code-owner review, `release` environments; §3.6, §10); re-run after PLT-5 to add the required checks; at store setup, before the first `release` secret, `--gates` (§7.11) | ruleset visible in kit, workflows, template, units | PLT-4a | new (SEC-01/02), reshaped (critic, CR-01/07) |
| PLT-3a | wf, units | `build-android.yml` (throwaway signing) + `test-release.yml`, called from today's units on its current pins (DECISIONS-round1 #9) | units has a `test-build` APK on its releases page | the maintainer's Dec 24 request; reused by PLT-16a/d | new (ARC-03) |
| PLT-2 | kit | Workspace skeleton: subtree-import design-system and app-core with history, path deps, lockstep 0.3.0, Flutter 3.50.4 / `^3.14.0`, `platform.yaml` v1, `policy.yaml` (incl. `workflows_sha` and `network_apps: []`), `apps.yaml`, `serenity_versions` (incl. `very_good_analysis`), empty `serenity_time`/`serenity_text` members, root CHANGELOG, `policy.yaml` (§3.1, critic round), ADRs `docs/decisions/0001–0007` (kit monorepo, lockstep version, lock-copy versioning, foundation layer, native sensors, background engine path, no Patrol) | `dart pub get` at root resolves; all imported tests pass locally | units B-items | PLT-2 (+ ARC-25) |
| PLT-3 | wf, roadmap | Reusable `ci.yml` supporting `kind: kit` and `kind: app`, coverage scope (§4), `apt-packages`; kit and units callers, kit's with the catalog `build-android` job from the start, skipped by its job-level `if:` until `catalog/` exists (replaces A1, G1 CI part, G10); job names fixed so the ruleset's required checks can name them (critic round); passing stubs for every called workflow not built yet (`build-ios`, `integration-test`, `release`, `publish-play`, `publish-appstore`, `lint-workflows`; §4, ARC-75); roadmap `scripts/required-checks.env` with all three check lists (§3.6, SEC-32, ARC-76) | kit CI green through workflows; logs show 3.50.4; deleting a test turns it red; units' managed `app.yml` runs green with the stubs; `required-checks.env` names every code-judging job and `create-repos.sh --dry-run` prints them | | PLT-3 |
| PLT-4a | kit | `serenity_tool check`, platform part (§3.2 incl. dev-dependency allowlist, transitive forbidden/licence scan, dual-SHA mode) | fixture apps with a skewed lock, a direct plugin, a wrong workflow SHA, an unlisted dev dependency each fail; an app with `network: true` but no `network_apps` entry fails, also when the head adds the entry (base run; SEC-33); a template-shaped app with `very_good_analysis` + `integration_test` passes | | PLT-4 |
| PLT-4b | kit | `serenity_tool policy` (§13.4, layer rules incl. layer 3.5, name-clash rule, network-API and banned-entry-point scan, time-source rule, literal pref keys, `lib/src/native/` exclusion cap) | one failing fixture per rule; kit's "import everything" file compiles | | PLT-4 |
| PLT-4c | kit | `serenity_tool each [--changed]` (replaces G11) | runs per member; `--changed` picks members whose files or dependencies changed | | PLT-4 |
| PLT-5 | units, tpl | Move units and template to kit deps at one SHA; app-template gets the managed `app.yml` caller so it can report the required checks (ARC-76); "moved" notes in old repos' READMEs (replaces G2) | both green; `serenity_tool check` green; app-template PRs report every check named in `required-checks.env` | UNT-1 | PLT-5 |
| PLT-6 | roadmap | Amend ENGINEERING §1/§3/§10/§11/§12 (goldens: 4 variants, critic CR-10)/§13.1 (if Q17)/§13.2 (kit SHA = the app pubspec `ref`, no SHA in `apps.yaml`; ARC-72)/§13.4, DECISIONS (kit monorepo, lock-copy versioning, Dependabot actions-only, testing.dart, adapters/ports + native exclusion, Clock rule, foundation packages, sensors_plus dropped, release cadence, gates from store setup, before the first `release` secret (§7.11), the device-protocol line and reference devices = the maintainer's phones (CR-02), store release plan (§7.12)), DELIGHT D06/D24/D37 (device rows are protocol; large-media exception), ANTI-FEATURES supporter table and Q9 wording (iOS card without Rate, CR-04), NIGHTS ("build §7.5; Q9 pending; a different answer changes core only", CR-09; "merge only when `gh pr checks` shows every check passed, never `--auto`, until the required checks are set", SEC-32), BACKLOG ids → kit; DECISIONS lines link kit ADRs | merged | | PLT-6 |
| PLT-7 | — | *maintainer*: archive design-system and app-core (§10) | archived | | PLT-7 |
| PLT-8 | kit | core 0.3: Result, Command0/1, ViewModelHost, AppScope, Log, installErrorHandlers (replaces G6); fix dropped future (G4); `serenity_time` `Clock` (+ `timer`/`periodic`) / `SystemClock` / `FakeClock.elapse`; core `IdGenerator` + `SeededIdGenerator` (round 3b) | 100% coverage; a periodic timer and a stopwatch advance together under `elapse`; v4 version/variant bits and uniqueness over 100k ids; NOTICE credits flutter/samples | UNT-2 | PLT-8 |
| PLT-9a | kit | core: `KeyValueStore` (Result setters; `backedUp`/`deviceLocal`/`session` API, native parts in PLT-20), `PrefKey<T>` + codecs + `PrefStore` enum, `PickedFile` (replaces B1 part) | corrupt values → fallback + log; write failure; key format `<app>.v<N>.<name>` with a lowerCamelCase const name (policy fixture) | UNT-3 | PLT-9 |
| PLT-9b | kit | core: `ExportEnvelope` (v-tagged), `ExportService`/`ImportService`, `EnvelopeMigrator`, `DocumentPicker` | envelope fixtures; wrong app/format/newer schema errors | compass (CR-06) | PLT-9 |
| PLT-9c | kit | core: `ShareService`, `ClipboardService` (`sensitive`), `SafeLauncher` (scheme policy + service-code refusal, §7.7; no punycode yet) | refused schemes and service codes tested | UNT-3 | PLT-9 |
| PLT-9d | kit | core: `ScreenAwake`, `Haptics` (+ `haptics` flag), `LiveSourceLifecycle` | lifecycle debounce tests | UNT-3 | PLT-9 |
| PLT-10 | kit | `serenity_text` v1: `LocaleNumberParser` (+ `ignoredSuffix`), `SignificantFormatter` (`DigitPrecision`), `foldForSearch`, `stableHash`, `RegionDefaults` (incl. distance and volume, round 3b) | parser table ≥40 cases en/pt/es ("1,000" bug fixed; "5 km", "1 1/2"); FNV-1a vectors; region table (US, GB, BR, PT, MX, ES, DE, LR); 100% | UNT-4, UNT-8, UNT-13 | UNT-4/UNT-8 kit parts |
| PLT-11 | kit | serenity_test: golden variants (4: light, dark, light at 2× text, high-contrast dark, plus a tablet helper; critic CR-10), a11y suite, pump helpers, core fakes, `relaunch`, `expectPrefKeyContract`, `integration_test` dependency; ds goldens for existing components (replaces B10) | ds goldens committed; CI compares; a relaunch test reads back a value written before relaunch | UNT-3 (UNT-3 and UNT-11 use `relaunch`; round-2 review SE-115) | PLT-10 |
| PLT-12a | kit | ds W1 tokens + Lucide icons + `ASSETS.yaml` + `serenity_tool assets` + managed NOTICE block | assets check fails on a missing entry, a wrong hash, a disallowed licence | UNT-9 | PLT-11 (+ ARC-14) |
| PLT-12b…h | kit | ds W1 components (incl. `SegmentedControl` fallback, accessible `SerenityToast`, `SerenityChip`, `BigReadout` announce rule, `SupportCard`), 1–3 per PR | each with goldens + a11y; toast stays while a screen reader is on (semantics test); segmented control switches to a radio list at 2× text | UNT-9 | PLT-11 |
| PLT-13a | kit | core: Settings shell (4 core rows, ≤8 app rows asserted), About, Help, Diagnostics, shared strings en/pt/es (replaces B2, B4) | widget + a11y tests; Haptics row absent when `haptics: false` | UNT-14 | PLT-12 |
| PLT-13b | kit | core: `SupporterStore` (in_app_purchase + fake), `SupportPromptPolicy` (rules a–e, §7.5), `SupportPromptSlot` (replaces B3) | policy tests (one session only, ignored = No thanks, never to supporters, `card: false`, no Rate button on iOS, CR-04); real store untested until accounts; Play Billing verify (§3.3): the catalog's `releaseRuntimeClasspath` with `SupporterStore` wired lists no `forbidden_native.android` group, or the PR applies the §3.3 fallback | UNT-14 | PLT-12 |
| PLT-14a | tpl | Rebuild template per §6 on kit (replaces G9); no `.github/dependabot.yml` (§3.3 rule 9) | template app green on kit | PLT-14c | PLT-13 |
| PLT-14b | kit | `serenity_tool sync` v1: managed files, derived permissions, exported components, privacy manifest table, iOS compile switches, `background_entrypoints.dart` | fixture app per key; idempotent second run | UNT-1 | PLT-13 |
| PLT-14c | kit | `serenity_tool new-app`: copies app-template's content into the repo the script already created (README only, no `--template`, ARC-77) in the app's first PR, renames ids, fills placeholders; adds the `apps.yaml` line `{repo, state: building}` in a normal kit PR (ARC-72) | `new-app` in a scratch repo holding only a README yields a green app with no `.github/dependabot.yml` | compass (CR-06) | PLT-13 |
| PLT-14d | kit | `sync` round 3b keys: `android.remove`, `app_lock` derivations, `tests.android_unit` → `build-android` input, `assets/third_party_assets.json` from `ASSETS.yaml` + core licences page listing it | fixture app per key; `check` fails on `app_lock: true` without the `local_auth` allowlist entry and on an `android.remove` entry that another key derives | compass (CR-06) | new (round 3b) |
| PLT-14e | kit | **Retired (critic, CR-05a):** the app's `dependencies {}` block stays unmanaged; forbidden native artifacts are caught by the `build-android`/`build-ios` greps (§3.3); no `android_app_dependencies`, no pbxproj check | — | — | new (SEC-30) |
| PLT-15a | kit, wf | **Retired (critic, CR-05d):** fan-out jobs, `platform-pr.yml` and the bot token. The kit `release` tag job moves to PLT-16d; the nightly agent bumps app kit refs itself (§3.3) | — | — | PLT-14 |
| PLT-15b | kit, wf | Reshaped (critic, CR-05): kit ancestry step inline in `ci.yml` before `pub get`, running no kit code (bash, git, `yq`), required in apps and app-template (SEC-31, kept by the lead); `sync` main-only and no-downgrade rules (§3.3); `serenity_tool kit-ancestry` as the local equivalent. `downstream`, `affected`, `platform-noop` and `migrate` are **retired (critic)** | a fixture app whose `ref` is an open kit PR's head SHA fails CI at the ancestry step, and the same fixture on a kit `main` SHA passes; a fixture whose pinned kit commit (not on `main`) patches `serenity_tool kit-ancestry` to exit 0 still fails CI; a fixture with an unknown SHA (`merge-base` exit 128) fails; a fixture whose lock `resolved-ref` differs from the pubspec `ref` fails; `sync --kit <open PR head SHA>` exits with "kit X is not on main"; `sync --kit` to an ancestor of the app's `ref` fails | compass (and in any case before the first store upload) | new (ARC-01/02) |
| PLT-15c | kit | **Deferred until 3+ apps in a store (critic, CR-05e):** `scheduled.yml` with `outdated --min-age 7d` and `deps-health`. **Retired (critic):** `lockdiff`, `native-probe`, `native-deps`. Kept now, inside PLT-3: Dependabot for GitHub Actions only, `cooldown: {default-days: 7}`, in kit and workflows | — | — | new (SEC-04, ARC-11/24) |
| PLT-16a | wf | `build-android` (size budget, effective-permission aapt2 diff, exported-components check, forbidden-native grep over `./gradlew :app:dependencies --configuration releaseRuntimeClasspath`, §3.3) on top of PLT-3a (replaces A2); kit CI runs it on `catalog` | units' diff and exported list match; units, with core's billing (`in_app_purchase` → Play Billing Library), passes the grep (PLT-13b verified it first); a fixture app with `com.google.firebase:firebase-analytics` in its classpath fails; the grep fails closed when `gradlew` exits non-zero or prints no `releaseRuntimeClasspath` tree (one fixture each, SEC-32); a fixture kit PR that drops `com.google.android.gms` from `forbidden_native` and adds a GMS artifact still fails (base ∪ head, SEC-34) | units 1.0 | PLT-15 |
| PLT-16b | wf | `build-ios` (usage strings, background modes, linked frameworks vs usage keys, `PrivacyInfo.xcprivacy` equals the generated one, forbidden-native grep over `Podfile.lock`/`Package.resolved`) (replaces A3). The binary symbol scan is **deferred until 3+ apps in a store** (critic, CR-05e) | units' unsigned `Runner.app` artifact; a fixture missing a reason fails; a fixture whose `Podfile.lock` lists `FirebaseCore` fails; a build with neither `Podfile.lock` nor `Package.resolved` fails (SEC-32); base ∪ head as in PLT-16a; replaces the PLT-3 stub | compass (CR-06) | PLT-15 |
| PLT-16c | wf | `integration-test` (pseudo-locales, `app-path`, `system-events`, `runner`, `ios-simulator`) (replaces A4) | units' integration run with en-XA and ar-XB screenshots; replaces the PLT-3 stub | UNT-3 (round 3b, sensors R7: per-item AC tests start there) | PLT-15 |
| PLT-16d | kit, wf | `release.yml` (tag + release from CHANGELOG) and the kit `release` job (moved from PLT-15a); `test-release` exists since PLT-3a. Provenance attestation is **deferred until 3+ apps in a store** (critic, CR-05e) (replaces A5, G18) | a version bump in units creates `v1.0.0` with its CHANGELOG section; a kit `platform:` bump creates `vX.Y.Z`; replaces the PLT-3 `release` stub | first store upload (CR-06) | PLT-15 |
| PLT-16e | wf, kit | publish skeletons on the `release` environment (no `secrets: inherit`), `lint-workflows` (replace the PLT-3 stubs; replaces A7, G19); `.github/CODEOWNERS` in kit and workflows with the §7.11 paths (SEC-35) | publish jobs skip green without secrets; zizmor clean (incl. its `impostor-commit` audit, **verify** it still exists); both CODEOWNERS files list exactly the §7.11 paths | first store upload (CR-06) | PLT-15 |
| PLT-16f | kit | `serenity_tool store` + length checks (replaces G20) | fixture listing over a limit fails | units 1.0 | PLT-15 |
| PLT-55 | kit, wf | Kit integration job: `catalog/integration_test/` host, `kit.yml` `integration` job (path-filtered + every release), Gradle JVM unit tests for pure Kotlin, iOS simulator job for Swift that runs there, `docs/device-checks.md` (SE-04, ARC-15) | a catalog integration test calling a platform channel that already exists in kit (core `ScreenAwake` or `Haptics`, PLT-9d) passes on API 34; deleting it turns the job red. The `bmgr` restore test belongs to PLT-20, which needs this host (round-2 review SE-113); `device-checks.md` is a maintainer protocol list, not a done-when (CR-02) | PLT-17 | new |
| **breathe** (app 2): PLT-30, PLT-31a/b and PLT-32a…e land first for it (listed under interval-timer, ids kept; specs/breathe.md R1) | | | | | |
| **compass, level** | | | | | |
| PLT-17a | kit | `serenity_sensors` API (`TiltReading`, `GravitySample`, `Heading` with both axes, pitch, roll and timestamp), fakes, `CircularSmoother`/`Hysteresis`, `PointingAxisSelector` (round 3b) | fixture tests (flat, tilted, upright, landscape, 359°→0°); selector fixtures across the 55–65° band (no flapping) | CMP-2, LVL-2 (fakes only) | PLT-16 |
| PLT-17b | kit | `serenity_sensors` Android native (rotation vector + accuracy, gravity, accel+mag fallback, display-rotation remap; both heading axes and event timestamps) + JVM unit tests of the remap + catalog emulator test (`adb emu sensor set`) | emulator test green incl. a 35° pitch tilt case for both axes; Android heading on a real phone is a `device-checks.md` protocol row (CR-02) | CMP-2 | PLT-16 |
| PLT-18 | kit | `serenity_sensors` iOS native (`CMDeviceMotion` `.xMagneticNorthZVertical`: both heading axes, gravity with timestamp, accuracy, field magnitude; interface-orientation remap) | simulator build of the catalog with the native module; Swift remap unit-tested where it runs on the simulator; iPhone heading vs a landmark is a protocol row (CR-02) | CMP-12, LVL-13 | PLT-16 |
| PLT-19 | kit | ds W2 incl. `SerenityNavigationBar` (2–4 content destinations) and `FreezeToggle` | goldens + a11y | CMP-3, LVL-4 (LVL-3 folded into LVL-4, round 3b) | PLT-16 (W2), LVL-3 |
| PLT-20 | kit | `sync` v2: `deviceLocal` + `session` stores (Android prefs files + iOS backup-excluded files), managed backup rules with `backup.exclude` and `work/`, permissions with `max_sdk`, `android.tiles`, `files.open_with` | catalog restore test (`bmgr`) in the PLT-55 integration job (needs PLT-55; SE-113): deviceLocal and session back to defaults, settings kept; fixture manifests for tiles/max_sdk/open_with | LVL-5, LVL-8, SND-4 (before the first per-device key is written), MAG-9 (tiles); round 3b ids | MAG-9 sync part, new |
| **magnifier** | | | | | |
| PLT-21 | kit | `serenity_permissions` (layer 3.5) + `PermissionGate` + ds `PermissionCard` with start control (§7.3) (`locationApproximate` only if compass Q1) | tests for each state incl. not-asked-yet, permanently denied + resume | MAG-1 (and CMP-9 if compass Q1 = yes) | PLT-17 |
| PLT-22a | kit | `serenity_camera`: `CameraService`, session (preview with `PreviewQuality`, torch + `torchState`, zoom, exposure, freeze, focus/lock, capture with `CaptureQuality` standard/high/max), `FakeCameraService`, lifecycle | catalog example; fake-driven tests of every `Result` path | MAG-0 | PLT-18 + magnifier §8.4 |
| PLT-22b | kit | managed removal of RECORD_AUDIO/WRITE_EXTERNAL_STORAGE; ds W3 `CameraOverlayFrame`, `ZoomSlider`, `TorchToggle`; no-GPS check | release APK of a camera app lists only CAMERA (+ billing); an emulator capture (`-camera-back emulated`, §4 `integration-test.yml`) carries no GPS EXIF (real phones: protocol row, CR-02) | MAG-0 | PLT-18 |
| PLT-22c | kit | ds W3 `ResultSheet`, `NudgePad` (round 3b, sensors R3: moved from PLT-39) | goldens + a11y (each arrow a labelled button, repeat on long-press with a tap alternative) | MAG-2 (pan in MAG-3) | PLT-39 part |
| PLT-23 | kit | `serenity_files` part 1: `PhotoPicker`, hardened `IncomingShare` (files + text, Android; §2.3 intake rules, names from `IdGenerator`); core `WorkDir`/`WorkSession` with manifest, `pendingSessions`, 24 h after last change (round 3b: in core) | fixture intents (file: URI refused, `../` display name, wrong MIME, over cap); pending-session restore test; expiry on `FakeClock` 24 h after the last `writeManifest` | MAG-6 | PLT-19 |
| **qr** | | | | | |
| PLT-24 | kit | `serenity_camera` frames: `LumaFrame` (core) stream, `FrameOptions.analysisSize`, `FrameGeometry`, orientation on capture | tests on fakes; corner-mapping fixtures in portrait/landscape | QR-3 | DS-K2 |
| PLT-25 | kit | `serenity_text` `Punycode` + `UrlInspector`; `SafeLauncher` warnings + `confirmed` | RFC 3492 vectors; one fixture per rule (qr §8.4); 100% | QR-4 | QR-K1 |
| PLT-26 | kit | `serenity_files` part 2: `FileSaver.saveAs` + `saveAllTo` (native SAF / UIDocumentPicker, " (2)" on name clashes), `GallerySaver` (gal); native `DocumentPicker` if Q17 = no | fake tests incl. a clash; catalog emulator SAF test; iOS simulator check logged | QR-7 (and so before IR-6) | QR-K2 (+ UX-43) |
| PLT-27 | kit | `serenity_barcode` (flutter_zxing: reader, writer, `BarcodeContent`, PNG/SVG, `decodeImage` caps) + ds `WarningLine`, `CodePreview` | decode fixtures (QR, DataMatrix, EAN-13…), encode round trip incl. 4,200-char base45 at v40-L, >100 MP refused, fakes; goldens; host-run verified or moved to PLT-55 | QR-1 | QR-K3, bill-split's PLT-38 |
| **sound-meter** | | | | | |
| PLT-28a | kit | `serenity_mic`: `MicInput` + `MicSession` (source selection, actual rate), core `AudioSessionPolicy` (`playback`, `mixWithOthers`, `measure`, `record`; round 3b), iOS measurement Swift, `PcmFrame.clippedRatio`, `PcmWindow`, `LevelMeter` | LevelMeter/PcmWindow math tests; emulator mic-input test in PLT-55 (emulator launched without `-noaudio`; frames arrive at the reported rate, silence is fine; SE-C4); real phones are protocol rows (CR-02) | SND-0 | PLT-20 + PLT-A5 |
| PLT-28b | kit | core `StreamWorkerFactory` + `StreamWorker` + `InlineStreamWorker(Factory)`; ds W4 | spawn/push/back-pressure/dispose/error tests; goldens | SND-0 | new (ARC-07) |
| PLT-29 | kit | `serenity_text` `CsvWriter` (formula-injection escaping on String cells, `num` cells never prefixed) | RFC 4180 + escaping table tests incl. `-2.5` as a number and `"-2.5"` as text | SND-8 | SND-8 kit part, habits' PLT-35 (CSV) |
| **interval-timer** | | | | | |
| PLT-30 | kit | `serenity_audio` engine: `AudioEngineFactory`, profiles (applying `AudioSessionPolicy`), loadAsset/loadBytes, play (loopFrames, protect), playAt, tone waveform, PcmSink, outputLatency, interruptions (`shouldResume`), 64 voices, `no_xiph_libs`; SoLoud licence audit; iOS `AUDIO_SESSION_MICROPHONE` switch | scheduling jitter measured on the emulator and logged as a baseline; catalog iOS-simulator `measure` → `playback` → `record` switch test; real-phone latency is a protocol row (CR-02) | BRE-3 | PLT-21 + white-noise additions |
| PLT-31a | kit | `serenity_audio` `CueScheduler` (maxPending), `keepAlive`, `duckOthersDuring`, `SerenitySounds` | 400 BPM × 4 cap test on `FakeAudioEngine` with `FakeClock` | BRE-3 | PLT-A2 |
| PLT-31b | kit | `BackgroundPlayback` + `AudibleSession` (only caller of keepAlive; events incl. `becomingNoisy`, round 3b) + sync `audio.background` (MainActivity) | session event tests incl. becoming-noisy; emulator run with the screen off for 5 min keeps the FGS and session alive; 30 min on a real phone is a protocol row (CR-02) | BRE-7 | PLT-22 (BackgroundPlayback) + ARC-08 |
| PLT-32a | kit | `serenity_time` `SegmentClock` (v-tagged `ClockSnapshot` + fixtures) | every transition, skip/back, extend, restore across boundaries on FakeClock; format fixtures | BRE-4 | PLT-A1 |
| PLT-32b…e | kit | ds W5 part 1 (`TimerRing`, `PhaseList`, `Stepper`, `DurationPicker`, `TransportControls`, `TimerReadout`, `ReorderList`, `SwatchPicker`, `VolumeSlider`), 1–3 per PR | goldens + a11y each | BRE-5 (`Stepper`, `TransportControls`, `TimerReadout`, `VolumeSlider`); the rest INT-3, INT-4 | PLT-22 (W5) + PLT-A4 |
| PLT-33 | kit | `serenity_db`: `DatabaseOpener`, migrate, transaction, export/replace, WAL, busy_timeout, change counter, `MigrationHarness`, `SoftDelete` | harness test with two fixture schemas; soft-delete purge test | INT-7 | PLT-23 |
| PLT-34 | kit | `serenity_audio` `SpeechRenderer` (native TTS to file, silence trim, `stableHash` cache) + sync `audio.speech` | fake tests; emulator render in en (pt/es voices: protocol row, CR-02) | INT-10 | PLT-A3 |
| **focus-timer** | | | | | |
| PLT-35a | kit | `serenity_notify` v1: `Notifier` (full `NotifyContent` incl. chronometer and `timeoutAfter`, `DeliveryTiming`, Android `authenticationRequired`), channels, `exactAlarmState` | fake + catalog emulator tests (a `timeoutAfter` notification is gone after its time with the app killed); the catalog release build with `serenity_notify` succeeds (desugaring line in the catalog's `dependencies {}` and the flag derived by sync, §6; the package README gives apps the same line) | FOC-4 | PLT-24 + focus-timer R2 |
| PLT-35b | kit | `RollingScheduler` with priorities, `ReconcileResult`, `lastKeptNote` (round 3b) | reconcile tests (budget, priorities, tz change, past occurrences, truncation note on the last kept one, `scheduledUntil`) | FOC-4 | PLT-24 |
| PLT-35c | kit | sync `exact_alarm` (none/schedule/use) + `ios.time_sensitive` | manifest fixtures | FOC-4 | PLT-24 |
| PLT-35d | kit | ds `BarChart` | goldens | FOC-7 | PLT-24 |
| PLT-42a | kit | `serenity_time` days: `DayKey`, `DailySeries`, `SeriesStats`, `PeriodWindow` (round 3: moved before focus-timer) | DST, week-start (from `RegionDefaults`) and tz fixtures; 100% | FOC-2 | habits' PLT-35 (time series), ARC-16 |
| **metronome** | | | | | |
| PLT-36 | kit | ds W6 (`BeatIndicator`) | goldens | MET-4 | PLT-25 |
| **tuner, white-noise**: no new platform items (PLT-19, PLT-21, PLT-28, PLT-30–32 cover them) | | | | | |
| **voice-recorder** | | | | | |
| PLT-37 | kit | `serenity_mic` `Recorder`: crash-safe ADTS, `recover`, native remux/trim, WAV header repair (after VR-0) | fixture partial ADTS file remuxes in the PLT-55 catalog emulator test | VR-4 | VR-K1 |
| PLT-38 | kit | `serenity_audio` `FilePlayer` (`SoloudFilePlayer`) + `serenity_files` `FreeSpace` | fakes; long-file playback on the emulator (real phone: protocol row); if VR-0 picks just_audio, this PR ships the interface only and adds the conditional allowlist line | VR-6 | VR-K2 |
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
| PLT-49c | kit | Reshaped (critic, CR-05b): `check` honours a `policy.yaml` `network_dependency_exceptions` entry `{package, apps, adr}` (a listed package in any other app's lock fails); the pdf-tools ADR and the one-time `--analyze-size` check are pdf-tools' PDF-E0/PDF-1. **Retired (critic):** `tree-shake-baseline.json` and its job, the build-android tree-shaking step, `via`/`importers`/`review_by` | fixtures: `http` in an unlisted app fails; the same app listed passes | PDF-1 | new |
| PLT-50 | kit | core `UndoableList`; `serenity_files` iOS "Open in" forwarding | tests; iOS simulator open-in check | PDF-3 | PDF-K2 (DocumentPicker is in core since PLT-9b; handles/nudge since PLT-39) |
| PLT-51 | — | **Retired in round 3** (ARC-10): `stampStrokes`, `rasterCompress`, `composeToFile`, page text and the PDFium spike are pdf-tools app items | — | — | PDF-K3 |
| **meds** | | | | | |
| PLT-52 | kit | `serenity_notify` hardening for meds: exact-alarm grant flow UI, late-delivery note, budget priority tests with follow-ups/refills, Doze integration test | catalog emulator test toggling Alarms & reminders off; forced-idle phase (`system-events`) | MED-6 | PLT-31 |
| PLT-49b | kit | `serenity_pdf` `PdfReportBuilder` + `PdfReport.pages`; `PdfTextOracle` in `testing.dart`; kit CI cross-check against `pdftotext` (round 3b, data request 4) | a 3-page fixture report with pt/es/RTL text: oracle text equals the builder's runs and `pdftotext`'s output per page | MED-15 | PLT-49 part + new |
| PLT-52b | kit | core `AppLockGate` + `DeviceAuthenticator` (`AuthOutcome`) + fake (route queue, monotonic timeout, fail-closed outcomes), wired by `serenity.yaml app_lock` | tests: cold and warm notification tap show the lock first; a wall-clock change doesn't skip it; each `AuthOutcome` | MED-16 | new (DECISIONS-round1 #15) |
| **doc-scanner** | | | | | |
| PLT-53 | kit | `serenity_image` `ImagePrimitives`, `perspective` (out size, maxPixels), `filter` | rectify and filter golden-image tests; 100% | DS-1 | PLT-30 + DS-K1 (`QuadEditor` moved to doc-scanner) |
| **Recurring** | | | | | |
| PLT-54 | kit | Monthly: Flutter + plugin upgrade release (first in Feb 2027), taking only upstream versions published ≥7 days earlier (SEC-04), run with the PLT-55 integration job; the plugin 12-month dates of §2.2.1; compare pdf-tools' PDFium pin with the newest `bblanchon/pdfium-binaries` release and assert no `-v8` archive (SEC-10); out-of-band release when Chrome stable notes list PDFium security fixes; re-run pdf-tools' `--analyze-size` check (no `package:http` retained). Then the agent's kit-bump PRs per app (§3.3). Kit `device-checks.md` rows that the upgrade touches go to the maintainer protocol | kit release green; bump PRs green in every built app | recurring | PLT-33 |

Order of play (critic round, CR-06; CR-23): PLT-3a first (test APK), then PLT-6 (merge rule). **Units 1.0 needs only** PLT-1a, 1c, 2, 3, 4a, 4b, 5,
6, 8, 9a, 9c, 9d, 10, 11, 12a, 12b…h, 13a, 13b, 14a, 14b, 16a, 16c, 16f: about 27 platform PRs, then units' 21 UNT
items, so units 1.0 is roughly 48 PRs from today (about 7–10 nights at 5–7 merged PRs a night, with no failed
nights). PLT-4c, 7, 9b, 14c, 14d, 15b, 16b and 55 land before compass; 16d and 16e before the first store upload. Then each app's own items start after the PLT items listed under it. Apps reuse
everything above them: tuner needs PLT-19/21/28/30; white-noise PLT-30/31/32 (+14d for its sound credits); water
PLT-33/35/42a/42b/43–46; bill-split PLT-21–24/27/29/33/39b; meds PLT-33/35/39b/42a/42b/43–46/49b/52b; doc-scanner
PLT-21–24/26/28b/39/39b/40/41/49a/53. habits also needs PLT-39b (Recently deleted).

---

## 9. Questions for the maintainer

1. **Create one `kit` repo for all shared packages and archive `design-system` and `app-core` after the move?**
   Recommended: yes. One SHA per app, skew becomes impossible, one CI. History is kept (subtree import).
2. ~~Create the `serenityapps-platform-bot` GitHub App?~~ **Retired (critic, CR-05):** no bot; the nightly agent
   opens the kit-bump PR in each app itself (§3.3).
3. **(Critic round, CR-01) Until store setup, let nights merge everything on green CI with no
   code-owner review at all, keeping the dual-SHA check that stops a PR from relaxing the rules that judge it?**
   Recommended: yes. It is your Dec 24 "Yes, auto-merge" applied to platform work too; as gated before, about 20 of
   the first 35 platform PRs would have waited for you. Test APKs are throwaway-signed and reach no users;
   production releases still wait for your click.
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
   non-blocking card shown in one session only, never to supporters, always reachable from Settings), with the
   card's buttons "Support · price once" / "Rate on Google Play" / "No thanks" on Android and only "Support · price
   once" / "No thanks" on iOS (critic CR-04: Apple 5.6.1 treats an unrequested Rate button as a custom review
   prompt; Rate stays in Settings there)? Recommended: yes. §7.5 already builds them; without your yes 20 specs say
   "pending".
10. **Show no unrequested supporter card in meds (Support, Rate and Restore stay in Settings)?** Recommended: yes.
    Asking for money next to dose actions feels wrong, and meds has no clear natural break.
11. **Write "pt" as Brazilian Portuguese and "es" as neutral Latin American Spanish for 1.0 copy and regional
    defaults, with pt-PT/es-ES differences only through locale data (dates, first weekday, decimals)?**
    Recommended: yes. The specs already assume pt-BR (Pix, "xícara"); writing it down stops each spec guessing.
12. **Let thin plugin adapters (≤20-line ports in `lib/src/native/`, no branches) skip the 100% unit-coverage gate,
    only when the kit's emulator/simulator integration job covers them?** Recommended: yes. Without it the gate can't
    pass for the camera, audio, barcode, mic and image packages, and the nightly agent would be pushed to weaken it.
13. **(Rewritten in the critic round, CR-01; widened in its confirmation, SEC-35) From store setup, before the first
    `release` secret, make yourself the required code owner of only `kit/policy.yaml` (allowlists, forbidden lists,
    exceptions, `network_apps`, `workflows_sha`) and the workflows repo's `publish-play.yml`, `publish-appstore.yml`,
    `release.yml`, `ci.yml`, `build-android.yml`, `build-ios.yml` and `lint-workflows.yml`, reviewed in one weekly batch, with the nightly agent never merging
    those PRs but never waiting on them either (later items build on `main`)?** Recommended: yes. These files decide
    what may ship; tool code, package pubspecs and `serenity.yaml` are already judged by the forbidden-package,
    licence and aapt2 permission checks. Expect a handful of such PRs a month once apps are in the stores (about
    10 minutes a week), not the 60+ the round-3 gate list would have meant while building.
14. **Keep store credentials only in each app's `release` environment (readable only from `main`, every publish
    waits for your approval, internal and TestFlight included), and give the Play service account release
    permission for internal and testing tracks only, promoting to production yourself in Play Console?**
    Recommended: yes. A leaked CI credential then can't reach users' phones.
15. **Batch shared-platform releases (at most weekly, at an app's release candidate, or for a fix a released app
    needs), and let the app being built use the newest green shared code without a release?** Recommended: yes. It
    keeps the agent's kit-bump PRs and CI runs across 20 apps manageable, and nothing waits for a release
    mid-build.
16. **At store setup, check Google's Play SDK Index / guidance for the Play Billing Library before answering "no data
    collected" in Data safety?** Recommended: yes. No official data-disclosure page for `com.android.billingclient`
    was found on Dec 25, so the answer is unconfirmed rather than wrong.
17. **Amend ENGINEERING §13.1 so that, for federated flutter.dev plugins, a release of an implementation package
    in use counts toward the 12-month rule?** Recommended: yes. `file_selector` 1.1.0 (the app-facing package) is
    from 2025-11-21, but `file_selector_android` was released 2026-12-21 and `file_selector_ios` 2026-10-17; the
    code that actually runs is maintained. If no, `DocumentPicker` goes native (~80 lines) in PLT-26.

Added in the critic round (each is the default in this spec, so builds never wait on them):

18. **Open both store accounts, Google Play and Apple, as your LTDA (an organisation), before buying either? It
    needs a free D-U-N-S number.** Recommended: yes. Google Play makes personal accounts created after Nov 2023 run
    a closed test with at least 12 opted-in testers for 14 days before production, per app **(verify the current
    Play Console wording)**, which across 20 apps is a large recruiting and time cost; organisation accounts are
    exempt. It also settles meds' Apple 5.1.1(ix) question (medical apps from an organisation) and shows the same
    seller name on every app.
19. **Publish all 20 on Google Play first, and on the App Store only the ten with a real iOS gap (§7.12: sound-meter,
    interval-timer, focus-timer, metronome, tuner, white-noise, image-resizer, habits, bill-split, pdf-tools), at
    most one new iOS app every two weeks, each with its own icon, colours, screenshots and description and a
    standard App Review note?** Recommended: yes. One developer account sending 20 look-alike utilities to Apple
    risks 4.3 rejections, and repeated spam findings can end the account and all 20 apps with it. The other ten,
    meds included, stay Android-only unless you ask after the first iOS approvals.
20. **Run a short device protocol per app on its test APK (cold start, a locked-screen run, the app's own soak
    where it has one; checklist in `MAINTAINER.md` and each app's `docs/device-protocol.md`), whenever you choose,
    with "store-ready" not waiting for it? Reviews of pt wording are yours when you want them; es is machine-checked
    only unless you name a reviewer.** Recommended: yes. The nightly agent has no phone and nobody on the project is
    a native Spanish speaker; the alternative is dropping the device rows. About 15–30 minutes per app, plus
    unattended soaks (white-noise overnight, meds 7 days) on the few apps that have one. A store release waits only
    for the protocol rows its app spec marks as release gates (meds; white-noise's overnight soak).
21. **Ship steps on Android only for 1.0 (no iOS build in the App Store)?** Recommended: yes. Apple Health already
    counts steps on every iPhone, the steps spec calls iOS its weakest case, and leaving it out lowers the 4.3 risk
    for the rest (steps Q2).
22. **You held back the period tracker because you "don't want that risk yet". A medication reminder where a missed
    alert can cause harm carries at least as much risk. Keep meds in the 20 (in its list place, Android only, not
    released to the store until your own device protocol has passed once), or swap it for the next-ranked idea (breathing timer or
    video compressor)?** Recommended: keep it on those terms; otherwise swap. Details in meds Q1.

---

## 10. gh commands (for the maintainer)

Critic round (CR-07): every repo and its settings come from one script in the roadmap repo,
[`scripts/create-repos.sh`](../scripts/create-repos.sh). Run it once, now (it skips repos that exist, so a re-run is
safe). It creates `kit` and the 19 app repos (public, README only, **no `--template`**: a template copy would bring
today's `dependabot.yml` into idle repos, ARC-77) with the descriptions below, then applies the `main` ruleset (§3.6) to kit, workflows, app-template, units and every app repo
and creates the `release` environment (reviewer: you, `main` only) in units and every app repo. Store secrets are added
later, per app, at store setup (`MAINTAINER.md`). Required checks come from the committed
`scripts/required-checks.env` once PLT-3 has written it (environment variables override it).

```sh
gh auth status                        # must show the serenityapps admin account
cd roadmap && ./scripts/create-repos.sh
./scripts/create-repos.sh             # again after PLT-5: adds the required checks from scripts/required-checks.env
./scripts/create-repos.sh --gates     # at store setup, before the first release secret (§7.11); needs PLT-16e's CODEOWNERS
```

Repos exist from day one, which is harmless now: they hold only a README, nothing pushes to an app repo until its
first item, and the app's `new-app` PR (PLT-14c) copies the template content in when the app starts.

**After PLT-5 is merged** (PLT-7; archived repos stay readable, so old pins keep working):
```sh
gh repo archive serenityapps/design-system --yes
gh repo archive serenityapps/app-core --yes
```

Flags checked against local `gh 2.89.0 repo create --help` (`--public`, `--add-readme`, `--description/-d`;
non-interactive creation needs a name and a visibility flag). The round-3 batch-approve loop is gone (CR-01).

---

## Not verified (carry into the named PLT item)
- iOS `CMDeviceMotion` heading accuracy mapping to our 4 levels; Android devices without a rotation-vector sensor (PLT-17/18).
- Android media-session exemption from `POST_NOTIFICATIONS` wording (PLT-31); `AudioServiceFragmentActivity` class name (PLT-31/§6).
- iOS AGC/measurement mode with `record` and our Swift session setup (PLT-28); `record` AAC stream + pause + amplitude (VR-0 → PLT-37).
- Licences of SoLoud's bundled third-party sources with `no_xiph_libs` (PLT-30); PDFium licence text (pdf-tools).
- Placing vector strokes on an existing PDF page with raw PDFium bindings, and a file writer for `composeToFile` in
  `pdfrx_engine` (pdf-tools app items).
- `pdf` embeds JPEG bytes without re-encoding and writes a ToUnicode map for embedded TTF fonts (PLT-49); peak memory
  for 100 × 12 MP JPEG pages (PLT-49a); its ToUnicode CMap format being simple enough for `PdfTextOracle` (PLT-49b).
- Environment secrets readable by a called reusable workflow job that declares `environment:` (PLT-16e).
- `record` 7.2.0's iOS option to leave `AVAudioSession` alone (PLT-28a); `AUDIO_SESSION_MICROPHONE=0` for
  audio_session 0.2.4 under SwiftPM (PLT-30); linked-API purpose-string rules for App Store processing (first
  TestFlight upload).
- flutter_local_notifications exposing Android 12+ `setAuthenticationRequired` on actions and
  `AndroidNotificationDetails.timeoutAfter` (PLT-35a).
- Host (`ubuntu-latest`) availability of zxing-cpp, SoLoud and `flutter_image_compress` under `flutter test` (each
  item's spike, §2).
- Monotonic uptime across backgrounding for `AppLockGate` on both platforms (PLT-52b).
- `audio_session` 0.2.4 exposing a becoming-noisy stream on both platforms (PLT-31b).
- Fully-qualified class names of flutter_foreground_task 11.0.3's `RebootReceiver` and `RestartReceiver` for
  `android.remove` (VR item that adds the FGS).
- Apple guideline number for Restore (PLT-13). Verified 2026-12-26/27: store text length limits (PLT-16f); the Billing
  Library's permissions and forbidden-group modules (PLT-13b; decided in §3.3).
- What a release build of pdf-tools retains of `package:http` (the one-time `--analyze-size` check in PDF-E0, §3.3).
- Lucide licence file contents and the SVG→PNG icon pipeline tool (PLT-12, PLT-14).
- `receive_sharing_intent` iOS share-extension setup effort (after the Apple account) and whether it forwards
  `application(_:open:)` for "Open in" (PLT-50).
- `home_widget` interactive callbacks on iOS 17 AppIntents (PLT-43); two-engine SQLite writes (PLT-44 spike).
- `pdf` 3.14.0 and `flutter_zxing` 4.2.0 resolving together with `image` 4.14.0 and `camera` 0.12.2 in the kit lock
  (PLT-27 for zxing; PLT-49 for `pdf`).
- Camera captures carry no GPS EXIF (PLT-22b on the emulator; real phones in the maintainer protocol).
- Google Play's closed-testing rule for personal developer accounts (12 testers, 14 days) and the organisation
  exemption, in the current Play Console help (Q18, before buying the account).
- "Pomodoro Technique" trademark status and whether the stores act on it in titles (focus-timer CR-17; titles already
  avoid it).

---

## Change log, critic round (2026-12-25)

Applies `reviews/critic/critic.md` (CR-01…CR-19) as decided in `reviews/critic/DECISIONS-critic.md`; per finding in
`reviews/critic/resolution.md`. Rounds 2–4 change logs moved verbatim to `specs/PLATFORM-history.md`. PLT ids are
unchanged: removed items read "retired (critic)", postponed ones "deferred until 3+ apps in a store".

- **No gates before store setup (CR-01; moved from "the first store release" in the confirmation, SEC-35).** No
  code-owner review, no gate paths: green CI merges (Dec 24 "Yes, auto-merge"). The dual-SHA `check` stays. From store
  setup only `kit/policy.yaml` and the publish/release and checking workflows are code-owned, reviewed in a weekly batch that never stops a night (§7.11, Q3, Q13).
- **Simpler supply chain (CR-05).** Retired: the GitHub App bot (PLT-1b, §3.5), fan-out, `platform-pr.yml`, the
  `downstream` matrix, `affected`/`platform-noop`, `migrate` codemods, `native-probe`, `native-deps.lock`,
  `lockdiff`, `forbidden_native_exceptions`, `android_app_dependencies` and the managed Gradle `dependencies {}` block
  (PLT-14e), the pbxproj check, `tree-shake-baseline.json` and the `network_dependency_exceptions` importer/`via`/
  `review_by` fields. Replaced by: one Gradle dependency listing grepped in `build-android` and one
  `Podfile.lock`/`Package.resolved` grep in `build-ios` (§3.3), a pdf-tools ADR plus a one-time `--analyze-size`
  check (PDF-E0, then monthly in PLT-54), and the nightly agent bumping each app's kit `ref` itself (§3.3). Deferred
  until 3+ apps in a store: provenance on test APKs, the iOS binary symbol scan, `deps-health`/`outdated` (PLT-15c).
  **Kept:** the inline kit-ancestry step in `ci.yml` (SEC-31).
- **New `kit/policy.yaml`** holds the allowlists, banned entry points, forbidden lists and exceptions from the start,
  so "gate only the allowlists" later is one ruleset switch (§3.1, §7.11).
- **Device checks and native-speaker reviews are a maintainer protocol (CR-02)**, listed in `MAINTAINER.md`, never a
  done-when; store-ready excludes them. Spikes run on the emulator or host where they can (§8 rules, Q20).
- **Store release plan (CR-03, CR-08):** Android first for all 20; a curated iOS list with pacing, per-app identity
  and a standard App Review note (§7.12, Q19); both store accounts as the maintainer's LTDA (Q18).
- **iOS support card without Rate (CR-04, §7.5); title lint (CR-11, §7.6).**
- **Units carries only what it uses (CR-06):** 14c, 14d move before compass; 16b before compass; 16d, 16e before the
  first store upload; units 1.0 is about 27 platform PRs + 21 UNT items (§8).
- **One script for repos (CR-07):** `scripts/create-repos.sh` creates kit and the 19 app repos with ruleset and
  `release` environment; `MAINTAINER.md` lists every chore.
- **Goldens: 4 variants (CR-10):** light, dark, light at 2× text, high-contrast dark, plus one tablet image of each
  app's main screen.
- **NIGHTS and PLATFORM name the same supporter behaviour (CR-09):** PLT-6 edits NIGHTS to "build §7.5; Q9 pending".
- **Size:** PR-sized platform rows 97 → 94 (counting the `b…h`/`b…e` ranges); the three removed rows (14e, 15a, 15c)
  and the five that shrank (15b, 16a, 16b, 16d, 49c) were the ones most likely to spill into several PRs each, so the
  realistic platform total drops from about 110 to about 92 PRs. Whole programme ≈ 92 platform + 310 app ≈ **400
  PRs**; units 1.0 ≈ 27 platform + 21 UNT ≈ 48. No bot, no rulesets per gate path, about half the maintainer setup
  (`MAINTAINER.md`). PLATFORM.md 2,395 → about 2,000 lines.

## Change log, critic confirmation (2026-12-26)

Applies the four lanes' confirmation majors and minors (`reviews/critic/confirm-*.md`); per finding in
`reviews/critic/resolution-confirm.md`.
- **Every code-judging job is a required check (SEC-32):** `ci`, `android`, `ios`, `integration` in apps; `ci` and the
  catalog `build-android` (job-level `if:`) in kit; `lint-workflows` in workflows. Until they are set the agent merges
  only on all checks green, never `--auto` (§3.6, §7.11). The native greps fail closed (§3.3, PLT-16a/16b).
- **`network_apps: []` in `policy.yaml` (SEC-33):** `network: true` fails `check` without a gated entry (§3.1, §3.2,
  PLT-4a).
- **Native greps judge base ∪ head lists (SEC-34)**; one "policy baseline" review before the first store upload
  (§3.3, §7.11, `MAINTAINER.md` §4).
- **`workflows_sha` moved to `policy.yaml`; `ci.yml`, `build-android.yml`, `build-ios.yml`, `lint-workflows.yml`
  join the gate list; gates go on at store setup, before the first `release` secret; PLT-16e writes both CODEOWNERS
  files and `--gates` refuses without them (SEC-35;** §3.1, §3.2, §3.6, §7.11, Q13).
- **Stub workflows in PLT-3 (ARC-75)** so `app.yml` is valid from day one; UNT-1 needs PLT-14b.
- **`scripts/required-checks.env` (ARC-76)**, written by PLT-3 and read by the script whenever the variables are
  unset, so re-runs keep the checks; the maintainer re-runs the script after PLT-5.
- **App repos created with `--add-readme`, no `--template` (ARC-77);** `new-app` copies the template in its PR
  (PLT-14c, §10, script).
- Minors: `goldenVariants()` (4 + `tabletVariant()`), §7.12 "ten", emulator camera/audio flags (SE-C4), iOS symbol
  scan "or before the first iOS submission" (SEC-04), PLT-9b/14a/14b "Lands before" cells, Q22 "in its list place".

## Change log, maintainer billing decision (2026-12-27)

The maintainer chose "Keep billing, reword text" (DECISIONS 2026-12-27; kit ADR 0008 accepted).
- §2.2 `in_app_purchase` row: verified permissions and modules; owner `serenity_billing`.
- §3.1 `policy.yaml`: `forbidden_native.allowed_via`, one entry for the Play Billing subtree.
- §3.3 Play Billing: the five rules of the exception (narrow, subtree only, opt-in apps only, base ∩ head, updates).
- §6 derived permissions: `serenity_billing` in the lock derives `BILLING`, `INTERNET`, `ACCESS_NETWORK_STATE`.
- §7.6 data line per store and billing; no purchases line for apps that sell nothing.
- Workflows: Gradle on Java 21 in `build-android` and `integration-test` (AGP 9.3 lint with `in_app_purchase_android`).

## Change log, breathe (2026-12-28)

breathe is app 2, after units (maintainer pick, Dec 27; DECISIONS 2026-12-27); `specs/breathe.md`.
- §2.1: breathe row (time, audio); users time 8, audio 7; no `serenity_permissions`. §2.3 users lines.
- §7.2: breathe joins the `AudibleSession` row; review note "audible breathing cues while the phone is locked".
- §7.12: 21 apps on Play; breathe is the 11th iOS submission, after white-noise.
- §8: "Lands before" of PLT-30, PLT-31a, PLT-31b, PLT-32a and PLT-32b…e moves from INT-x to BRE-x (breathe R1).
- Kit facts: `CueScheduler` takes a required `clock:` (policy bans `Timer` in `lib/`); `Result`/`Ok`/`Error` live in
  `serenity_time`, re-exported by `serenity_core` (kit ADR 0009, proposed).
