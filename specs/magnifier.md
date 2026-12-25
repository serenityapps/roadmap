# magnifier: camera magnifier with light, freeze and contrast filters

Status: draft v2, 2026-12-25, spec writer (round-1 findings resolved; log in
`reviews/round1/resolution-sensors.md`). Follows `specs/PLATFORM.md`. Facts checked on 2026-12-25 are linked;
anything not checked is marked **(verify)**.

## 1. Summary

Point the phone at small print and read it: big, simple controls for zoom, light and freeze; freeze grabs a sharp
full-resolution still you can pan and zoom further; contrast filters (high contrast, inverted, yellow on black…)
make text readable for low vision. Opens straight into the magnifier after the first-time camera allow. Can also
magnify a photo without any permission. No ads before magnifying, no account, nothing saved unless you share it.

- Repo: `magnifier` · App id: `org.serenityapps.magnifier`
- Launcher name: en "Magnifier", pt "Lupa", es "Lupa"
- Store name (≤30): en "Magnifier: Light & Filters" · pt "Lupa com Luz e Filtros" · es "Lupa con Luz y Filtros"
  (critic CR-11: no promotional words in titles, PLATFORM §7.6)
- Stores: Google Play only for now (PLATFORM §7.12: iOS ships a strong Magnifier); iOS code keeps compiling
- `serenity.yaml`: `network: false`, `capabilities: [camera, permissions, files]`, `haptics: true`,
  `locales: [en, pt, es]`, permissions `android: [CAMERA]`, `ios: [NSCameraUsageDescription]`

## 2. Who it's for and the job

Older adults and people with low vision reading labels, menus, receipts, medicine leaflets and serial numbers;
anyone peering at a splinter or a tiny screw. **Job:** "Make this small thing big and clear enough to read, now."

Path from cold launch: **0 taps** once camera access was granted (live view, last zoom). First launch ever:
**1 tap** ("Start magnifier" → system camera dialog). Light: 1 tap. Freeze: 1 tap.

## 3. Why ours beats the built-in app, and the incumbents

**iOS** has Magnifier built in, and it's very good (zoom, light, filters, freeze; detection modes on LiDAR phones).
Honest position: on iOS we don't out-magnify Apple. Our iOS build offers the same simple app people use on
Android, **photo magnifying without camera access** (F9) and **one-tap share of a frozen image** (F10); that's it.
See Q1: Android only for now (PLATFORM §7.12).

**Android**: Google's Magnifier app exists but only for **Pixel 5 and later** (not Pixel Tablet), with zoom, light,
11 filters, freeze, mirror mode and text search
([Google Pixel Help](https://support.google.com/pixelphone/answer/14140405?hl=en)). Everyone else gets nothing
built in (the Android accessibility "magnification" zooms the screen, not the camera). So on most Android phones,
ours is the built-in that's missing:
1. **Live in 0 taps, no ad first** (F1): the incumbents' biggest complaint.
2. **Freeze that's actually sharp** (F4): full-resolution still, then pan and zoom it.
3. **Readable filters** (F6) and **big controls** designed for low vision (F12).
4. **Quick Settings tile** (F11): pull down, tap, magnifying.

Incumbents (`research/IDEAS-RESEARCH.md` R4): Cozy Magnifier ~19.5M installs, all revenue from ads; another at
~1.1M. Complaint: **a forced ad before magnifying**.

## 4. Feature list v1.0

ACs run as integration tests with `serenity_camera`'s `FakeCameraSession` rendering a fixture image
(`testing/fixtures/camera/small_print.png`) and the fake `PermissionService`, unless marked "unit test".

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | Live magnifier on launch | With camera granted: cold launch shows the live view at the last zoom with no screen in front; first launch ever shows the camera area with a `PermissionCard` "Magnify with your camera" + "Start magnifier"; tapping it requests the permission; granted → live | MVP |
| F2 | Zoom: pinch, slider, −/+ | Pinch, slider drag, or −/+ buttons change zoom within the session's `zoomRange` in 0.5× steps (buttons); zoom shown as "4×" and announced; the last zoom is always restored next launch (no setting, UX-24) | MVP |
| F3 | Light | Torch button toggles the torch (hidden if `hasTorch` is false); state label "Light on/off"; turns off when the app goes to background | MVP |
| F4 | Freeze | Tap Freeze: the preview pauses instantly, then a full-resolution still replaces it within 1.5 s (spinner meanwhile); haptic `success` when the still is ready; the still can be zoomed up to 4× beyond the live zoom and panned, with gestures or without: Zoom −/+ act on the still, a "Move" `NudgePad` (four labelled arrows, ≥56 dp) pans by 20% of the view per tap, double-tap zooms 2× at that point, and screen readers get scroll actions (D30). AC: with no gestures, the fixture's bottom-right corner can be reached and read at 4×. "Back to live" returns; the still is deleted on unfreeze, on `paused` and at the next start (each tested) | MVP |
| F5 | Tap to focus, focus lock | Tap on the view focuses there (focus ring animation, static with Reduce Motion); "Lock focus" button locks focus and exposure; label "Focus locked" | 1.0 |
| F6 | Contrast filters | Filter button opens a `SerenitySheet`: Normal, High contrast, Grayscale, Inverted, White on black, Yellow on black, Black on yellow; applies to live, frozen and photo views; the last filter is always remembered (no "Default filter" setting, UX-24); golden per filter on the fixture | 1.0 |
| F7 | Brightness | Brightness −/+ (camera exposure offset, within the device's range, 5 steps each way); hidden when the device reports no range | 1.0 |
| F8 | Lifecycle and errors | Background → camera released (fake records `dispose`), resume → live in ≤1 s with same zoom/filter; camera in use by another app → `ErrorState` "The camera is busy. Close other camera apps and try again." + Try again | MVP |
| F9 | Magnify a photo (no permission) | "Magnify a photo" (in the permission-denied card and in the menu) opens the system photo picker (no permission); picked image shows with zoom, pan and filters, using the same gesture-free controls as F4 (Zoom −/+, Move pad, double-tap, scroll actions) | 1.0 |
| F10 | Share the frozen image | On a frozen or photo view, "Share" opens the system share sheet with a **PNG**: the still rendered through the same `ColorFilter.matrix` into a `PictureRecorder`, downscaled to ≤4096 px on the long edge, encoded by `dart:ui` (`toByteData(format: png)`), so no EXIF or location can be carried over, including from a picked photo; nothing is written to the gallery by the app. AC: output is PNG, filter applied (pixel check on the fixture), no metadata chunks besides IHDR/IDAT/IEND | 1.0 |
| F11 | Quick Settings tile (Android) | Adding the "Magnifier" tile and tapping it opens the app live (collapsing the shade); tile label localized | 1.0 |
| F12 | Big, high-contrast controls | All controls ≥56 dp with labels under icons, on a dark translucent bar that keeps 4.5:1 contrast over any camera image; layout works at 200% text without covering more than 35% of the view: widget test at 2.0× text and 320×640 dp asserts `controlBar.height / viewHeight ≤ 0.35`; goldens at 2× stay for looks | MVP |
| F13 | Keep screen on | Screen stays on while live or frozen; released on background; Settings switch | 1.0 |
| F14 | Settings | Core's rows (Appearance, Haptics, Support and rate, Help and about; round-1 decision 1) plus magnifier's: Light on when opening (default off), Keep screen on. 6 rows (D15) | 1.0 |
| F15 | Supporter prompt (platform's) | Platform rules (round-1 decision 3). Idle hook: never on the live or frozen view (the user is reading); true only on the photo view after a picker opened from "Choose another photo" has closed; otherwise magnifier shows no unrequested card (UX-25). `SupportPromptSlot` below the photo view's actions | 1.0 |
| F16 | Permission denied | Denied → card "Camera access is off. You can still magnify a photo." with "Magnify a photo"; permanently denied → the next tap on "Start magnifier" shows "Open settings"; after returning with access granted, live starts without another tap | MVP |

## 5. Out of scope / later, and anti-features

**Later:**
- Read text aloud / text search (needs on-device OCR; ML Kit is excluded and Tesseract is heavy; research R16 is a
  separate app idea).
- Mirror mode (front camera): 1.1 candidate, cheap (`Lens.front`).
- Hardware volume keys to zoom: 1.1 candidate (needs native key capture on Android).
- iOS Control Center control / Action button (iOS 18 widget extension): after the Apple account exists.
- Image stabilisation: not exposed by the `camera` plugin; Freeze is the answer.
- Saving to the gallery directly: no (needs storage/photo-add permission; Share covers it).
- Video recording: no.

**Anti-features specific to magnifier:**
- No ad or interstitial before the view (the #1 incumbent complaint).
- Frozen images are temporary; no hidden gallery or history.
- No camera access before the user taps "Start magnifier" (ANTI 21); no repeated rationale after denial (ANTI 22).
- No automatic torch at launch unless the user turns that setting on.

## 6. Screens

1. **Magnifier (home)**
   - Full-bleed camera preview (`CameraSession.preview`) inside a `ColorFiltered` layer for filters.
   - Bottom control bar (dark translucent): **Freeze** (primary, largest), Light, Zoom −, zoom value, Zoom +,
     Filter; zoom slider (`ZoomSlider`, W3) above the bar; top bar: Lock focus, "Magnify a photo" (labelled icon
     button) and the labelled settings gear at the trailing end (UX-03; Help is under Settings → Help and about).
   - States: **first run** (`PermissionCard` + Start magnifier); **starting** (black view + spinner ≤1 s);
     **live**; **frozen** (still with `InteractiveViewer`, "Back to live" replaces Freeze as primary, Share
     visible, Zoom −/+ act on the still, the "Move" `NudgePad` appears above the bar); **capturing still** (paused frame + spinner); **denied** (card with Magnify a photo);
     **permanently denied** (card with Open settings on next tap); **camera busy/error** (`ErrorState`);
     **no camera** (tablet without back camera: `EmptyState` + Magnify a photo).
2. **Photo view** (from the picker): image with zoom/pan (gestures, Zoom −/+, Move pad), filters, Share;
   "Choose another photo"; support card slot below the actions (F15); a cancelled picker returns to the previous
   screen.
3. **Filter sheet** (`SerenitySheet`), radio list with live mini-previews (fixture-rendered in goldens).
4. **Settings**, **Help** (tips: rest your elbows, use Freeze for steady reading, use Light in dim places),
   **About**, **Licences**, **Diagnostics**: core.

Portrait and landscape both supported (reading a wide label sideways); controls move to the side edge in landscape.

## 7. Permissions and privacy

- **Camera** (`CAMERA`, `NSCameraUsageDescription`: "Magnifier uses the camera to show a magnified live view.
  Nothing is recorded or saved unless you share it."). Asked on the first tap of "Start magnifier". Degraded mode:
  photo magnifying (F9) and the denied card. The `camera` plugin's `RECORD_AUDIO` and `WRITE_EXTERNAL_STORAGE`
  entries are removed by the managed manifest block (PLATFORM §2.2); the release permission diff proves it.
- **Photos:** system Photo Picker (Android) / PHPicker (iOS) through `serenity_files`: no permission.
- **Files:** frozen stills in the app's cache directory, deleted on unfreeze, on `paused` and at the next start; the
  shared image is a PNG re-rendered from pixels, so no EXIF (GPS, device, time) survives, whether the source was a
  capture or a picked photo (F10).
- **Network:** false. **Logging:** never logs images or filenames.
- **Store answers:** Play "No data collected" (camera frames processed on device only); App Store "Data Not
  Collected"; `PrivacyInfo.xcprivacy` (UserDefaults CA92.1; file timestamp API if the cache cleanup reads dates:
  `C617.1` **(verify)**); content rating Everyone / 4+.

## 8. Implementation plan

### 8.1 Architecture

```
domain/
  models/  magnifier_state.dart (sealed: firstRun, starting, live, capturing, frozen, denied, error, noCamera),
           filter_kind.dart, zoom_level.dart
  magnifier/ filter_matrices.dart   # 4×5 colour matrices per filter, pure Dart, unit-tested
             zoom_steps.dart         # clamp, step, format
data/
  repositories/ magnifier_settings_repository.dart, frozen_image_repository.dart (cache files, cleanup)
  services/     (none app-specific; camera, permissions, picker, share come from kit)
ui/
  magnifier/ view_models/magnifier_view_model.dart, widgets/ control_bar.dart, filter_sheet.dart
  photo/     view_models/photo_view_model.dart, widgets/
android/ … /MagnifierTileService.kt   # §8.5
```

- `MagnifierViewModel` gets `CameraService` (injected through `AppDependencies`, round-1 decision 7; tests use
  `FakeCameraService`) and owns the `CameraSession` lifecycle (open on start/resume with
  `preview: PreviewQuality.high1080, quality: CaptureQuality.max`, dispose on pause through core
  `LiveSourceLifecycle`), zoom, torch, focus lock, exposure, filter and freeze. Commands (all `Result`-returning
  calls into `serenity_camera`): `start` (permission → open), `setZoom`, `toggleTorch`, `focusAt`, `toggleLock`,
  `setExposure`, `freeze` (pause → capture → write cache → state frozen), `unfreeze`, `pan(direction)`, `share`.
- Filters are applied in the widget layer with `ColorFiltered(ColorFilter.matrix(...))` from the domain matrices.
  For Share, `ui/core/filtered_png_renderer.dart` draws the still through the same `ColorFilter.matrix` into a
  `PictureRecorder` at ≤4096 px long edge, `toImage` → `toByteData(format: png)` (GPU, no pixel loop, no `image`
  dependency, no later move to `serenity_image`: ARC-35, SE-35).

### 8.2 Shared packages and design-system components

- `serenity_camera`: `CameraService.open` (injectable factory) → `CameraSession`: `preview`, `setTorch`/`hasTorch`,
  `zoomRange`/`setZoom`, `freeze`/`unfreeze`, `focusAt`, `lockExposure`, `capture`, `dispose`; `PreviewQuality`;
  **needs additions** (§8.4).
- `serenity_permissions`: `PermissionGate` + `PermissionCard` for camera.
- `serenity_files`: `PhotoPicker` (F9). (PLATFORM §2.1 matrix, round 2.)
- `serenity_core`: shell, settings, `KeyValueStore` + `PrefKey`, Commands, `ScreenAwake`, `Haptics`,
  `LiveSourceLifecycle`, `ShareService.shareFile(ShareFile(bytes: …, mime: 'image/png', name: …))`,
  `SupportPromptPolicy`/`SupportPromptSlot`.
- `serenity_ui`: W1 (scaffold, buttons, icon buttons, sheet, toast, states, settings rows, `SupportCard`), W3
  (`ZoomSlider`, `TorchToggle`, `PermissionCard`, and `NudgePad`, requested earlier than W7 because magnifier is
  now its first user; see the resolution log).

### 8.3 Third-party packages

None app-direct. `camera` 0.12.2 (+ `camera_android_camerax`) via `serenity_camera`; `image_picker` via
`serenity_files`; `share_plus` via core. All flutter.dev or fluttercommunity.dev, no GMS/ML Kit/Firebase, no network
(PLATFORM §2.2).

### 8.4 New shared needs (to `kit`)

| Need | Package | Why |
| --- | --- | --- |
| `exposureRange` + `setExposureOffset(double ev)` | `serenity_camera` | F7; doc-scanner and qr (dim codes) want it too |
| `torchState` stream (torch can be switched off by the system, e.g. on low battery or when another app takes the camera) | `serenity_camera` | the Light button must not lie |
| `capture()` returns orientation-corrected JPEG bytes with **no EXIF location**, and `CaptureQuality.max` | `serenity_camera` | magnifier freeze/share, doc-scanner pages |
| `CameraService` factory (no static `open`) + `FakeCameraService` returning `FakeCameraSession(fixture: ImageProvider)`, with scripted failures (busy, no torch, no zoom, open fails) in `testing.dart` | `serenity_camera` | round-1 decision 7; goldens and integration tests for magnifier, qr, doc-scanner |
| `PreviewQuality {standard720, high1080, max}` on `open` | `serenity_camera` | keeps plugin types (`ResolutionPreset`) out of apps (SE-16) |
| `NudgePad` in W3 (PLT-22) instead of W7 | `serenity_ui` | magnifier's gesture-free pan (UX-23) is its first user |
| magnifier uses `serenity_files` (○ → ●) | PLATFORM §2.1 matrix | F9 |
| `LiveSourceLifecycle` | `serenity_core` | as in compass/level |

### 8.5 Platform-specific code (app)

Android `MagnifierTileService` (~40 lines Kotlin, `TileService`, manifest `<service>` with
`android.permission.BIND_QUICK_SETTINGS_TILE` protection and the tile intent filter, added through the managed
manifest block from `serenity.yaml` → `android: {tiles: [{class: .MagnifierTileService, label: tile_label, icon: ic_tile}]}` (PLATFORM round 2 key, PLT-20)). On API 34+ it must use `startActivityAndCollapse(PendingIntent)` **(verify the API-level split)**.
iOS: none in 1.0.

### 8.6 Data model

`PrefKey`s (round-1 decision 12): `magnifier.v1.zoom`, `magnifier.v1.filter`, `magnifier.v1.torchOnOpen`,
`magnifier.v1.keepAwake`; corrupt → defaults + `Log.warn`, each covered by `expectPrefKeyContract`. Frozen stills:
`cache/frozen/<timestamp>.jpg`, at most one, deleted on unfreeze, on `paused` and at the next start. No user-created data kept: export N/A (D24).

### 8.7 Performance and size

Preview at `PreviewQuality.high1080` for steadiness and battery; capture at max. Filters via `ColorFilter`
are GPU-cheap (no `saveLayer` beyond the filter's own). Frame times at 8× zoom with a filter (D09) are
maintainer protocol row MAG-P1; the emulator's virtual camera gives a trend number per release. Size: the camera plugin adds CameraX; budget = first measured + 10% **(measure; expect
+1–2 MB over units)**.

## 9. Risks and unknowns

- **Apple 4.2/4.3:** iOS ships an excellent Magnifier; avoided for now by shipping on Google Play only (PLATFORM
  §7.12, critic CR-03; Q1).
- **Low-end Android cameras** with fixed focus or tiny zoom ranges: the app must degrade (hide focus lock, cap
  zoom) without errors; fake scripts cover it, and a cheap real-phone check is protocol row MAG-P2.
- **Thermal:** long live sessions heat phones; mitigated by 1080p preview and Freeze; no auto-timeout in 1.0
  (it would interrupt reading, ANTI 13/36).
- **Shutter sound on capture** in some regions (e.g. Japan) on iOS **(verify)**: acceptable; Freeze explains.
- **Quick tile API differences** across Android versions (verify in MAG-11).

## 10. Plan items

Every item adds its strings in en, pt and es in the same PR (round-1 decision 6) and writes the integration tests
for the ACs it implements; it's done when those are green in CI.

| Id | Item | Done when | Needs |
| --- | --- | --- | --- |
| MAG-0 | Repo from template, `new-app magnifier`, names, `serenity.yaml` (camera, permissions, files) | CI green; release permission diff shows only CAMERA (+ billing) | PLT-14, PLT-22, repo created |
| MAG-1 | `MagnifierViewModel` on `FakeCameraService`: first run, permission flow, live, lifecycle, errors incl. open failure (F1, F8, F16) | VM 100% | PLT-21, PLT-22 (+ §8.4 additions) |
| MAG-2 | Magnifier screen: preview, big control bar, zoom slider/buttons/pinch, light (F2, F3, F12) | goldens ×4 + tablet + landscape incl. 2× text; F2/F3/F12 ACs | MAG-1, PLT-22 (W3) |
| MAG-3 | Freeze with full-res still, pan/zoom with gestures and with Zoom −/+, `NudgePad`, double-tap, scroll actions; cache cleanup (F4) | F4 AC incl. the no-gesture corner read; cleanup tests (unfreeze, `paused`, next start) | MAG-2 |
| MAG-4 | Focus tap + lock, brightness (F5, F7) | ACs; hidden when unsupported | MAG-2 |
| MAG-5 | Filters: matrices, sheet, persistence (F6) | golden per filter; matrix unit tests | MAG-2 |
| MAG-6 | Photo magnifying via `PhotoPicker` (F9) | F9 AC with fake picker | PLT-23, MAG-5 |
| MAG-7 | Share frozen/photo image as PNG with filter applied (F10) | F10 AC; output is PNG with only IHDR/IDAT/IEND chunks | MAG-3, MAG-5 |
| MAG-8 | Settings (F13, F14: 2 app rows), Help, supporter idle hook (F15) | ACs | PLT-13 |
| MAG-9 | Android Quick Settings tile via `serenity.yaml` `android.tiles` (sync support is kit PLT-20) (F11) | manifest diff matches; the tile on a real phone is protocol row MAG-P3 | PLT-20 |
| MAG-10 | Screenshots per locale + pseudo-locale run (AC tests already live in each item) | green on emulator | PLT-16 |
| MAG-11 | Icon, store listing en/pt/es, store answers, privacy manifest, `docs/device-protocol.md` (rows below) | `serenity_tool store` green (length and title lint) | PLT-16f |
| MAG-12 | 1.0.0 RC: DELIGHT checklist, size budget, CHANGELOG, test build | `test-build` APK at 1.0.0 | all |

### Maintainer protocol (critic CR-02: not done-whens; on the `test-build` APK whenever you choose)

| Row | What | How | Minutes |
| --- | --- | --- | --- |
| MAG-P1 | Smooth at 8× with a filter (D09) | Read small print at 8× with "High contrast"; no visible stutter; note in `docs/perf.md` | 5 |
| MAG-P2 | Odd camera (optional) | On an older or cheap phone: zoom caps and focus lock hide cleanly, no error | 5 |
| MAG-P3 | Quick Settings tile (F11) | Add the tile, tap it from the lock screen and from an app: magnifier opens live | 3 |
| MAG-P4 | No GPS in shared images | Freeze, share to yourself, check the file's details: no location | 3 |
| MAG-P5 | Cold start and "Don't keep activities" (D06, D22) | As in units' protocol | 5 |

## 11. Questions for the maintainer

1. **Android-first: publish magnifier on Google Play, and on the App Store only if review accepts it?**
   Superseded by PLATFORM Q19 / §7.12 (critic CR-03): Google Play only, and no iOS submission unless you ask after
   the first iOS approvals. iOS's built-in Magnifier is strong; Android outside Pixels has nothing built in.
2. ~~Applying the filter to shared images: wait for `serenity_image` or write a pixel loop now?~~ Withdrawn: the
   filter is applied on the GPU through `ColorFilter.matrix` and shared as PNG (F10), so there is nothing to wait for
   and no loop to write.
