# magnifier: camera magnifier with light, freeze and contrast filters

Status: draft v1, 2026-12-25, spec writer. Follows `specs/PLATFORM.md`. Facts checked on 2026-12-25 are linked;
anything not checked is marked **(verify)**.

## 1. Summary

Point the phone at small print and read it: big, simple controls for zoom, light and freeze; freeze grabs a sharp
full-resolution still you can pan and zoom further; contrast filters (high contrast, inverted, yellow on black…)
make text readable for low vision. Opens straight into the magnifier after the first-time camera allow. Can also
magnify a photo without any permission. No ads before magnifying, no account, nothing saved unless you share it.

- Repo: `magnifier` · App id: `org.serenityapps.magnifier`
- Launcher name: en "Magnifier", pt "Lupa", es "Lupa"
- Store name (≤30): en "Magnifier – No Ads, Private" · pt "Lupa – Sem Anúncios" · es "Lupa – Sin Anuncios"
- `serenity.yaml`: `network: false`, `capabilities: [camera, permissions, files]`,
  permissions `android: [CAMERA]`, `ios: [NSCameraUsageDescription]`

## 2. Who it's for and the job

Older adults and people with low vision reading labels, menus, receipts, medicine leaflets and serial numbers;
anyone peering at a splinter or a tiny screw. **Job:** "Make this small thing big and clear enough to read, now."

Path from cold launch: **0 taps** once camera access was granted (live view, last zoom). First launch ever:
**1 tap** ("Start magnifier" → system camera dialog). Light: 1 tap. Freeze: 1 tap.

## 3. Why ours beats the built-in app, and the incumbents

**iOS** has Magnifier built in, and it's very good (zoom, light, filters, freeze; detection modes on LiDAR phones).
Honest position: on iOS we don't out-magnify Apple. Our iOS build offers the same simple app people use on
Android, **photo magnifying without camera access** (F9) and **one-tap share of a frozen image** (F10); that's it.
See Q1 (Android-first).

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
| F2 | Zoom: pinch, slider, −/+ | Pinch, slider drag, or −/+ buttons change zoom within the session's `zoomRange` in 0.5× steps (buttons); zoom shown as "4×" and announced; "Remember zoom" (default on) restores it next launch | MVP |
| F3 | Light | Torch button toggles the torch (hidden if `hasTorch` is false); state label "Light on/off"; turns off when the app goes to background | MVP |
| F4 | Freeze | Tap Freeze: the preview pauses instantly, then a full-resolution still replaces it within 1.5 s (spinner meanwhile); the still can be pinch-zoomed up to 4× beyond the live zoom and panned; "Back to live" returns; the still is deleted on unfreeze and on app close | MVP |
| F5 | Tap to focus, focus lock | Tap on the view focuses there (focus ring animation, static with Reduce Motion); "Lock focus" button locks focus and exposure; label "Focus locked" | 1.0 |
| F6 | Contrast filters | Filter button opens a `SerenitySheet`: Normal, High contrast, Grayscale, Inverted, White on black, Yellow on black, Black on yellow; applies to live and frozen views; last filter remembered; golden per filter on the fixture | 1.0 |
| F7 | Brightness | Brightness −/+ (camera exposure offset, within the device's range, 5 steps each way); hidden when the device reports no range | 1.0 |
| F8 | Lifecycle and errors | Background → camera released (fake records `dispose`), resume → live in ≤1 s with same zoom/filter; camera in use by another app → `ErrorState` "The camera is busy. Close other camera apps and try again." + Try again | MVP |
| F9 | Magnify a photo (no permission) | "Magnify a photo" (in the permission-denied card and in the menu) opens the system photo picker (no permission); picked image shows with zoom, pan and filters | 1.0 |
| F10 | Share the frozen image | On a frozen view, "Share" opens the system share sheet with a JPEG (filter applied, no location metadata); nothing is written to the gallery by the app | 1.0 |
| F11 | Quick Settings tile (Android) | Adding the "Magnifier" tile and tapping it opens the app live (collapsing the shade); tile label localized | 1.0 |
| F12 | Big, high-contrast controls | All controls ≥56 dp with labels under icons, on a dark translucent bar that keeps 4.5:1 contrast over any camera image; layout works at 200% text without covering more than 35% of the view (golden check at 2×) | MVP |
| F13 | Keep screen on | Screen stays on while live or frozen; released on background; Settings switch | 1.0 |
| F14 | Settings | Remember zoom, Light on when opening (default off), Keep screen on, Default filter, Haptics (core), Theme (core), Support/Rate/Restore, Help, About, Licences, Privacy, Diagnostics (≤12 rows) | 1.0 |
| F15 | Supporter prompt (platform's) | Idle hook: never while live or frozen (the user is reading); only on the photo-picker empty state or on returning from Settings, per policy rules | 1.0 |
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
     Filter; zoom slider (`ZoomSlider`, W3) above the bar; top bar: Lock focus, overflow (Magnify a photo,
     Settings, Help).
   - States: **first run** (`PermissionCard` + Start magnifier); **starting** (black view + spinner ≤1 s);
     **live**; **frozen** (still with `InteractiveViewer`, "Back to live" replaces Freeze as primary, Share
     visible); **capturing still** (paused frame + spinner); **denied** (card with Magnify a photo);
     **permanently denied** (card with Open settings on next tap); **camera busy/error** (`ErrorState`);
     **no camera** (tablet without back camera: `EmptyState` + Magnify a photo).
2. **Photo view** (from the picker): image with zoom/pan, filters, Share; "Choose another photo"; empty state
   if the picker is cancelled returns to the previous screen.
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
- **Files:** frozen stills in the app's cache directory, deleted on unfreeze and on start; the shared JPEG is
  re-encoded without EXIF (no GPS is ever written; still captures from the `camera` plugin carry no location
  unless the app adds it **(verify on device)**).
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

- `MagnifierViewModel` owns the `CameraSession` lifecycle (open on start/resume, dispose on pause through core
  `LiveSourceLifecycle`), zoom, torch, focus lock, exposure, filter and freeze. Commands (all `Result`-returning
  calls into `serenity_camera`): `start` (permission → open), `setZoom`, `toggleTorch`, `focusAt`, `toggleLock`,
  `setExposure`, `freeze` (pause → capture → write cache → state frozen), `unfreeze`, `share`.
- Filters are applied in the widget layer with `ColorFiltered(ColorFilter.matrix(...))` from the domain matrices;
  for Share, the same matrix is applied to the still in `Isolate.run` with the `image` package via
  `serenity_image` **only if** that package already exists when MAG-9 lands; otherwise a tiny matrix loop on the
  decoded pixels (≤60 lines) in the app (Q2).

### 8.2 Shared packages and design-system components

- `serenity_camera`: `open`, `preview`, `setTorch`/`hasTorch`, `zoomRange`/`setZoom`, `freeze`/`unfreeze`,
  `focusAt`, `lockExposure`, `capture`, `dispose`; **needs additions** (§8.4).
- `serenity_permissions`: `PermissionGate` + `PermissionCard` for camera.
- `serenity_files`: `PhotoPicker` (F9). (PLATFORM §2.1 matrix, round 2.)
- `serenity_core`: shell, settings, `KeyValueStore`, Commands, `ScreenAwake`, `Haptics`, `LiveSourceLifecycle`,
  share of a file (§8.4), `SupportPromptPolicy`.
- `serenity_ui`: W1 (scaffold, buttons, icon buttons, sheet, toast, states, settings rows), W3 (`ZoomSlider`,
  `TorchToggle`, `PermissionCard`).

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
| `FakeCameraSession(fixture: ImageProvider)` in `testing.dart`, with scripted failures (busy, no torch, no zoom) | `serenity_camera` | goldens and integration tests for magnifier, qr, doc-scanner |
| `ShareService.shareFile(bytes, mimeType, name)` beside `ExportService` | `serenity_core` | magnifier still, qr code PNG, image-resizer outputs, doc-scanner PDFs, voice-recorder clips, sound-meter CSV |
| magnifier uses `serenity_files` (○ → ●) | PLATFORM §2.1 matrix | F9 |
| `LiveSourceLifecycle` | `serenity_core` | as in compass/level |

### 8.5 Platform-specific code (app)

Android `MagnifierTileService` (~40 lines Kotlin, `TileService`, manifest `<service>` with
`android.permission.BIND_QUICK_SETTINGS_TILE` protection and the tile intent filter, added through the managed
manifest block from `serenity.yaml` → `android: {tiles: [{class: .MagnifierTileService, label: tile_label, icon: ic_tile}]}` (PLATFORM round 2 key, PLT-20)). On API 34+ it must use `startActivityAndCollapse(PendingIntent)` **(verify the API-level split)**.
iOS: none in 1.0.

### 8.6 Data model

`KeyValueStore`: `magnifier.zoom.v1`, `magnifier.rememberZoom.v1`, `magnifier.filter.v1`,
`magnifier.torchOnOpen.v1`, `magnifier.keepAwake.v1`. Frozen stills: `cache/frozen/<timestamp>.jpg`, at most one,
deleted on unfreeze, on start and on `paused` → `detached`. No user-created data kept: export N/A (D24).

### 8.7 Performance and size

Preview at `ResolutionPreset.high` (1080p) for steadiness and battery; capture at max. Filters via `ColorFilter`
are GPU-cheap (no `saveLayer` beyond the filter's own). Measure frame times on the reference Android phone at 8×
zoom with a filter (D09). Size: the camera plugin adds CameraX; budget = first measured + 10% **(measure; expect
+1–2 MB over units)**.

## 9. Risks and unknowns

- **Apple 4.2/4.3:** iOS ships an excellent Magnifier; App Review may see ours as duplicative. Q1.
- **Low-end Android cameras** with fixed focus or tiny zoom ranges: the app must degrade (hide focus lock, cap
  zoom) without errors; fake scripts cover it, a cheap device check is a release item.
- **Thermal:** long live sessions heat phones; mitigated by 1080p preview and Freeze; no auto-timeout in 1.0
  (it would interrupt reading, ANTI 13/36).
- **Shutter sound on capture** in some regions (e.g. Japan) on iOS **(verify)**: acceptable; Freeze explains.
- **Quick tile API differences** across Android versions (verify in MAG-11).

## 10. Plan items

| Id | Item | Done when | Needs |
| --- | --- | --- | --- |
| MAG-0 | Repo from template, `new-app magnifier`, names, `serenity.yaml` (camera, permissions, files) | CI green; release permission diff shows only CAMERA (+ billing) | PLT-14, PLT-22, repo created |
| MAG-1 | `MagnifierViewModel` on `FakeCameraSession`: first run, permission flow, live, lifecycle, errors (F1, F8, F16) | VM 100% | PLT-21, PLT-22 (+ §8.4 additions) |
| MAG-2 | Magnifier screen: preview, big control bar, zoom slider/buttons/pinch, light (F2, F3, F12) | goldens ×8 + tablet + landscape incl. 2× text; F2/F3/F12 ACs | MAG-1, PLT-22 (W3) |
| MAG-3 | Freeze with full-res still, pan/zoom, cache cleanup (F4) | F4 AC; cleanup test | MAG-2 |
| MAG-4 | Focus tap + lock, brightness (F5, F7) | ACs; hidden when unsupported | MAG-2 |
| MAG-5 | Filters: matrices, sheet, persistence (F6) | golden per filter; matrix unit tests | MAG-2 |
| MAG-6 | Photo magnifying via `PhotoPicker` (F9) | F9 AC with fake picker | PLT-23, MAG-5 |
| MAG-7 | Share frozen/photo image with filter applied, no EXIF (F10) | F10 AC; EXIF absent in output test | MAG-3, MAG-5 |
| MAG-8 | Settings (F13, F14), Help, supporter idle hook (F15) | ACs | PLT-13 |
| MAG-9 | Android Quick Settings tile via `serenity.yaml` `android.tiles` (sync support is kit PLT-20) (F11) | manual device check logged; manifest diff matches | PLT-20 |
| MAG-10 | Integration tests per AC, pseudo-locale, screenshots per locale | green on emulator | PLT-16 |
| MAG-11 | Icon, store listing en/pt/es, store answers, privacy manifest, perf (8× zoom + filter) | `serenity_tool store` green | PLT-16 |
| MAG-12 | 1.0.0 RC: DELIGHT checklist, size budget, CHANGELOG, test build | `test-build` APK at 1.0.0 | all |

## 11. Questions for the maintainer

1. **Android-first: publish magnifier on Google Play, and on the App Store only if review accepts it?**
   Recommended: yes. iOS's built-in Magnifier is strong; Android outside Pixels has nothing built in. Building the
   iOS target costs nothing extra (same code), so we try once and don't fight a 4.2 rejection.
2. **Applying the filter to shared images: wait for `serenity_image` (lands with image-resizer, app 13) or write a
   ~60-line pixel loop in the app now?** Recommended: write it in the app now and delete it when `serenity_image`
   lands; waiting would leave "Share" sending an unfiltered image for months.
