# doc-scanner: document scanner to PDF, on device

Status: draft v1, 2026-12-25, spec writer. Build order #20. Follows `specs/PLATFORM.md` (kit 0.3.x package names).
Reuses almost everything from qr (camera), image-resizer (image ops, output) and pdf-tools (PDF writing, page grid).

## 1. Summary

Point the camera at paper. The app finds the page edges live, captures, straightens the page and cleans it up
(colour, grey or crisp black-and-white), and turns one or many pages into a PDF or JPEGs to share. Edge detection
is our own classic computer-vision code in Dart: no Google Play Services, no ML Kit, no cloud. Scans are kept on
the phone until you delete them, so you can add pages or re-export later.

| | |
| --- | --- |
| Repo | `serenityapps/doc-scanner` |
| App id | `org.serenityapps.docscanner` |
| Launcher name | en "Scanner" · pt "Scanner" · es "Escáner" |
| Store title (≤30) | en "Document Scanner to PDF" · pt "Scanner de Documentos PDF" (25) · es "Escáner de Documentos PDF" (25) |
| Short description | en "Scan paper to PDF with edge detection and clean filters. On device. No ads, no tracking." |

## 2. Who it's for and the job

**Job:** "Turn this paper into a clean, small PDF I can send now."

People: anyone sending receipts, IDs, signed forms, school work or contracts by email or upload portal.

**Path:** launch → live camera with the detected page outlined (0 taps; camera dialog the first time, same
pattern as qr, Q1) → shutter (1) → crop check, auto-accepted when confident → **Done** (2) → **Share PDF** (3).
Multi-page: shutter again before Done.

## 3. Why ours beats the built-in app, and the incumbents

**Built in:** iPhone scans documents in **Notes** and **Files** (Apple VisionKit; very good and free). On Android,
Google Drive has a scanner (needs the Drive app and a Google account; scans are uploaded to Drive), Google Lens and
some makers' camera apps detect documents; many phones have no standalone scanner. Many third-party Android
scanners use Google's ML Kit document scanner, which runs in Google Play services.

Honest positioning: on iPhone, the Notes scanner covers the basic job well. Our advantages:
1. **No account and no upload on Android**, where the common built-in path (Drive) uploads every scan; works on
   phones without Google Play services.
2. **Size control:** page size (A4/Letter), quality presets with estimated size, and "make it under 2 MB" for
   upload limits; built-ins give you one size.
3. **Crisp black-and-white and "enhanced" filters** tuned for text, per page or for all pages.
4. **Scans as a small library** you can reopen, add pages to, reorder and re-export, without a notes app.
5. **Same app on Android and iPhone**, open source, so the "no upload" promise is checkable.

**Incumbents** (research R3, [IDEAS-RESEARCH.md](../research/IDEAS-RESEARCH.md)): CamScanner (100M+, shipped a
malicious ad module at one point, [Kaspersky](https://www.kaspersky.com/blog/camscanner-malware/28156/)); Adobe
Scan (100M+, [AppBrain](https://www.appbrain.com/app/com.adobe.scan.android)). Complaints: trials, compression
behind paywalls, OCR caps, cloud OCR. Open-source model: FairScan (on-device, edge detection, PDF/JPEG, filters,
share sheet, no OCR; [Gadget Hacks](https://android.gadgethacks.com/how-to/fairscan-open-source-scanner-challenges-adobe-scan/)).

## 4. Feature list v1.0

ACs run with `FakeCameraSession` feeding fixture frames and captures (photos of documents on varied backgrounds,
committed; shot by us or synthetic renders), plus the real detector in pure-Dart tests.

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | Live edge detection | On the 40-image fixture set (light page on dark desk, white on white, wood, patterned cloth, angled, partial page, glare), the detector returns a quad whose corners are within 3% of the image diagonal of the hand-labelled truth on ≥85% of images, and "no document" on the 5 no-document images; on the reference Android phone the overlay updates ≥8 times per second with the preview at 30 fps (*device*, logged) | MVP |
| F2 | Capture | Shutter button (≥64 dp, also volume-up key on Android **(verify feasibility via `serenity_camera`)**) captures full resolution; the page appears in the session strip within 1 s with a spinner until processed | MVP |
| F3 | Auto-crop and review | After capture, the quad is refined on the full image; if confidence ≥ threshold the page is accepted straight away (crop editable later from the strip); otherwise the crop screen opens | MVP |
| F4 | Crop editor | `QuadEditor`: four draggable corners with a magnifier loupe while dragging, nudge pad for the selected corner (tap alternative), "Detect again", "Use whole photo", rotate 90°; the straightened preview updates on release | MVP |
| F5 | Perspective correction | Output page from a quad is rectangular with aspect ratio from the quad's edge lengths (or snapped to A4/Letter ratio within 3%); a synthetic skewed-grid fixture comes out with straight lines (max deviation 1% of width) | MVP |
| F6 | Filters | Original, Enhanced (default: auto white balance + contrast stretch + light sharpen), Grayscale, Black & white (adaptive threshold, Sauvola-style with integral image); apply to this page or all pages; B/W on a text fixture keeps all glyphs (≥99% foreground pixel recall vs reference) | MVP |
| F7 | Multi-page session | Session strip (`ThumbnailGrid` strip mode): add pages, tap to edit, reorder (drag + move buttons), delete with Undo, retake replaces in place; page count shown | MVP |
| F8 | Export PDF | `OutputPanel`: Share PDF (primary), Save as file; page size Auto (fit page) / A4 / Letter (default from region), quality Standard (200 dpi, JPEG 75) / High (300 dpi, JPEG 85) / Small (150 dpi, JPEG 60) with estimated size; output page count and order match the session | MVP |
| F9 | Export images | Share or Save to Photos as JPEGs (one per page), camera EXIF removed (kit strip) | MVP |
| F10 | Import from photos | "Import photos" (system picker, multi) and share intake of images add pages through the same detection → crop → filter path | MVP |
| F11 | Scans library | Home lists saved scans (name, date, page count, first-page thumbnail); open → session view to add/reorder/re-export; rename; delete with Undo; a session is saved continuously (draft) so killing the app after page 5 restores 5 pages | MVP |
| F12 | Torch | Torch toggle when the camera has one | MVP |
| F13 | Camera permission flow | Same as qr F12: denied → `PermissionCard` with "Import photos instead"; permanently denied → Open settings on next tap | MVP |
| F14 | Target size | Export option "Keep under…" 1 MB / 2 MB / 5 MB / custom: searches quality then dpi (kit `TargetSizeSearch`); if impossible at Small: "Can't get under 1 MB with N pages; try fewer pages or Black & white" | 1.0 |
| F15 | Auto-capture (option) | Settings switch, off by default; when on, a stable confident quad for 1.2 s triggers capture with a visible countdown ring and a haptic; moving the phone cancels | 1.0 |
| F16 | Naming | Default name "Scan 2026-12-25 14.03" (locale date format); rename in session view; exported file name follows the scan name, sanitized | 1.0 |
| F17 | Storage awareness | Library footer shows space used; before capture, below 200 MB free a warning line; capture blocked below 50 MB with the reason | 1.0 |
| F18 | Keep originals option | Settings "Keep original photos for re-cropping" (on): off deletes originals after a page is accepted, halving storage; re-crop then works on the processed page only (stated) | 1.0 |

## 5. Out of scope, later, and anti-features

**Later:** OCR / searchable PDF (no ML Kit; Tesseract is Apache-2.0 but its language data is large; research item);
ID-card mode (both sides on one page); book mode (two pages, curve flattening); batch auto-scan; signature on scans
(via `serenity_pdf.stampStrokes` once pdf-tools has it); passcode lock for the library.

**Not doing:** cloud backup/sync, "AI enhance", fax/email services, QR detection inside scans (that's the qr app).

**App-specific anti-features:**
- No upload, no cloud OCR, no account, no watermark, no page limit.
- Never save scans to the gallery or anywhere outside the app unless the user exports.
- Never keep camera frames; only captured photos the user chose to keep.
- No auto-capture by default (unexpected captures of IDs/documents are worse than one tap).

## 6. Screens

| Screen | Main elements | States |
| --- | --- | --- |
| **Camera** (default on launch) | Full-bleed preview, live quad overlay (filled translucent with outline + corner dots; colour plus a text badge "Page found"/"Looking for page…" so it's not colour-only), shutter, torch, "Import photos", session strip with count and "Done" (when ≥1 page), close/back to library | *Permission states* as qr; *No camera*: library + import only; *Camera busy* error; *Low light* hint line "More light helps" when mean luma is low; *Processing last capture* spinner on its thumbnail |
| **Crop editor** | Captured photo, `QuadEditor` (handles, loupe, nudge pad), Detect again, Use whole photo, Rotate, "Keep" (primary), Retake | *No page found*: quad set to inset rectangle with line "We couldn't find the page edges. Drag the corners." |
| **Page view / filter** | Processed page large, filter chips (Original · Enhanced · Grayscale · Black & white) with live preview, "Apply to all pages", Crop, Rotate, Delete | *Processing* shimmer on the image ≤2 s, then `ProgressPanel` |
| **Session (document) view** | Name (tap to rename), page grid with reorder/move, Add page (camera), Import photos, Export (primary) | *Unsaved?* no such state: always saved; *Empty session* returns to camera |
| **Export sheet** | Format PDF/JPEG, page size, quality with estimated size, Keep under… (1.0), then `OutputPanel` (Share, Save as file, Save to Photos for JPEG) | *Exporting* progress; *Failed* with cause; *Target impossible* message |
| **Library (home of saved scans)** | List or 2-column grid of scans, search by name (1.0), "New scan" (primary, opens camera), Settings | *Empty:* "Scans you make stay here until you delete them." + "New scan" |
| **Settings** | Default page size, Default quality, Default filter, Auto-capture (off), Keep originals (on), Storage used, standard sections | — |

Navigation decision: the app opens on the **Camera**, not the library (D02); back from the camera goes to the
library. With an unfinished session the camera shows its strip, so nothing is lost.

## 7. Permissions and privacy

| Permission | When asked | If refused |
| --- | --- | --- |
| Camera (`CAMERA`; iOS "Used to scan documents. Photos stay on your phone.") | When the camera screen first shows (Q1, same as qr) | Import photos and the library still work |
| Photos add-only (iOS `NSPhotoLibraryAddUsageDescription`; Android `WRITE_EXTERNAL_STORAGE maxSdkVersion=28`) | First "Save to Photos" (JPEG export) | Share / Save as file still work |

- `network: false`. Managed manifest removes `RECORD_AUDIO` from the camera plugin and keeps
  `WRITE_EXTERNAL_STORAGE` only with `maxSdkVersion="28"` (same sync feature as qr/image-resizer).
- Storage: `app-support/scans/<scanId>/` with `scan.json` manifest, `orig/<pageId>.jpg` (originals, EXIF stripped on
  write except orientation), `page/<pageId>.jpg` (processed). Exports are built in `WorkDir` (cache) and deleted
  after sharing. Delete removes the folder after the Undo window.
- **Backups:** scans are documents people expect to keep, but Android Auto Backup caps at 25 MB per app (a few
  scans). Decision: `scan.json` manifests and settings are backed up; page images are excluded on Android (they'd
  silently exceed the cap) and included on iOS (device/iCloud backup). Help says "Export scans you need to keep
  elsewhere." Stated exception to D24, same as voice-recorder (Q3).
- Documents can be sensitive (IDs). No screenshot blocking (consistent with pdf-tools Q3); library has no lock in
  v1 (later).
- Logs never contain scan names.
- **Store answers:** Data Not Collected; no data collected or shared.

## 8. Implementation plan

### 8.1 Architecture

```
lib/
  domain/
    models/  Scan (id, name, createdAt, pages), Page (id, quad?, rotation, filter, originalFile, processedFile,
             state: processing|ready|failed), Quad (4 normalized points + confidence), FilterKind, ExportSpec
    edges/   EdgeDetector (pure Dart, §8.4): preprocess → edges → contours → quad candidates → scoring;
             QuadTracker (temporal smoothing, stability for auto-capture)
    geometry/ QuadMath (ordering, area, convexity, angle checks, aspect estimate, snap to paper ratios)
  data/
    services/  EdgeWorker (long-lived isolate running EdgeDetector on LumaFrames; drops frames when busy),
               ScanStore (folder + scan.json, atomic writes via temp + rename, schema version)
    repositories/  ScanRepository (library CRUD, undo delete), CaptureRepository (camera capture → refine quad →
                   enqueue processing), PageProcessingRepository (JobRunner: perspective → filter → encode),
                   ExportRepository (ImagesToPdf / JPEG export / TargetSizeSearch)
  ui/ camera/ crop/ page/ session/ export/ library/ settings/
```

- **Live loop:** `CameraSession.open(frames: true)` → `LumaFrame` (Y plane, ~640×480 analysis stream, rotation
  metadata) → `EdgeWorker.detect(frame)` (skips frames while busy) → `QuadTracker` (EMA on corners, reject jumps
  >8% diagonal, confidence) → overlay painter in preview coordinates.
- **Capture:** `CameraSession.capture()` → full-res JPEG → decode downsampled to ≤3,000 px long edge
  (`serenity_image`) → re-run `EdgeDetector` at ~1,000 px seeded with the live quad → accept or open crop editor.
- **Processing:** `serenity_image.perspective(src, quad)` → `serenity_image.filter(kind)` → encode JPEG at the
  session's working quality (q90, ≤3,000 px) → `page/<id>.jpg`. Export re-encodes at the chosen dpi/quality.
- **PDF:** `serenity_pdf.ImagesToPdf` with `PageLayout` — the exact code pdf-tools uses for Images to PDF.
- **Process death:** the session is the `ScanStore` folder, written after every capture/edit; reopening the app
  with a draft session returns to that session's camera/strip.

### 8.2 Shared packages used

| Package | What it uses |
| --- | --- |
| `serenity_core` | Shell, settings, supporter (`isIdle` only in the library), Commands, `KeyValueStore`, `ShareService.shareFiles`, `JobRunner`, `UndoableList<Page>` (pdf-tools §8.4), `Haptics` |
| `serenity_permissions` | `PermissionGate(camera)` |
| `serenity_camera` | preview, `frames`, `capture`, torch, focus; **additions §8.4** |
| `serenity_files` | `PhotoPicker`, `IncomingShare` (`image/*`), `GallerySaver`, `FileSaver`, `WorkDir`, `Storage.freeBytes` |
| `serenity_image` | `perspective`, `filter` (Enhanced, Grayscale, B/W adaptive), `stripMetadata`, downsampled decode, `TargetSizeSearch`; **additions §8.4** |
| `serenity_pdf` | `ImagesToPdf`, `PageLayout`, `PageSizeDefaults`, `composeToFile` (reorder without re-encoding when only order changed) |
| `serenity_ui` | W1 set, `CameraOverlayFrame` (dim surround off; quad overlay is app-specific painter), `TorchToggle`, `PermissionCard`, `ThumbnailGrid`, `QuadEditor` (+ `DraggableHandle`, `NudgePad`, loupe), `ProgressPanel`, `OutputPanel`, `SegmentedControl`, `EmptyState`, `ErrorState`, `SerenityToast` |

### 8.3 Third-party packages

None app-direct. Everything via kit (`camera`, `image`, `flutter_image_compress`, `pdfrx_engine`, `gal`,
`image_picker`, `receive_sharing_intent`; all listed in PLATFORM §2.2 or qr §8.6). **No ML Kit** (forbidden,
ENGINEERING §13.4 lists `google_mlkit*`), **no OpenCV** in v1.

Considered and rejected for v1: `opencv_dart` 2.3.3 (rainyl.dev, verified; Apache-2.0; no GMS) because it bundles
native OpenCV libraries per ABI, which would likely break the 15 MB per-ABI budget (D11) **(size not measured;
measure only if DS-0 fails)**. It's the fallback if the Dart detector misses the F1 bar, with an ADR and a budget
change.

### 8.4 Edge detection design (pure Dart, `domain/edges/`, ~900 lines with tests)

1. **Preprocess:** Y plane → downscale to 320 px long edge (box filter) → 5×5 Gaussian blur.
2. **Edges:** Sobel gradients → non-maximum suppression → hysteresis thresholds from the median gradient
   (auto-Canny) → 3×3 dilation to close gaps.
3. **Contours:** border following (Suzuki–Abe) on the edge map → convex hull → Douglas–Peucker polygon
   approximation (ε = 2% of perimeter) → keep 4-point convex polygons.
4. **Fallback for low contrast** (white page on white table): probabilistic Hough lines on the edge map, group
   into near-horizontal/vertical families, intersect the best pairs into quads.
5. **Scoring:** area (≥15% of frame), convexity, corner angles 60°–120°, edge-support (fraction of the quad
   perimeter on strong edges), aspect plausibility; confidence = weighted score. Return best or none.
6. **Tracking:** EMA over frames, stability timer for auto-capture.

Tuned only on the committed fixture set; the accuracy AC (F1) runs in CI on every PR so tuning can't regress.
Generic image primitives (box downscale, Gaussian blur, Sobel, integral image, adaptive threshold) live in
`serenity_image` because `filter(blackAndWhite)` already needs integral-image thresholding; the quad logic stays in
the app (one user, PLATFORM §2.3).

### 8.5 New shared code (kit)

| Where | What | Why |
| --- | --- | --- |
| `serenity_image` | Expose `ImagePrimitives` (downscale, blur, sobel, integralImage, adaptiveThreshold, histogram stretch, gray-world white balance) operating on `Uint8List` planes | used by `filter` itself; future magnifier/level camera features |
| `serenity_image` | `perspective(src, quad, {Size out})` with output size from quad edge lengths and a `maxPixels` cap; bilinear sampling in an isolate | PLATFORM has it; this fixes the contract |
| `serenity_camera` | `frames` must carry rotation and the mapping from frame to preview coordinates (`FrameGeometry`), and `capture()` must report the same orientation; also `analysisSize` choice (640×480 for doc-scanner, larger for qr) | qr needs the mapping to draw detected code corners too |
| `serenity_pdf` | already proposed in pdf-tools §8.4 (`ImagesToPdf`, `PageLayout`, `composeToFile`) | same PDF code in both apps |

### 8.6 Data model and migrations

No database; the folder is the record (ENGINEERING §9: "files the user creates … deleted with their record").
`scan.json` (schema 1):
```json
{"v":1,"id":"…","name":"Scan 2026-12-25 14.03","createdAt":"2026-12-25T17:03:00Z","updatedAt":"…",
 "pages":[{"id":"…","orig":"orig/….jpg","proc":"page/….jpg","quad":[[0.05,0.07],[0.95,0.06],[0.96,0.93],[0.04,0.94]],
 "rotation":0,"filter":"enhanced","state":"ready"}],
 "export":{"pageSize":"auto","quality":"standard"}}
```
Writes are atomic (write `scan.json.tmp`, fsync, rename). A `ScanStoreMigrator` upgrades manifests by `v` on load;
the migration test harness (D23) keeps a fixture folder for every released `v`. Library listing scans
`scans/*/scan.json`; ≤500 scans expected, listing is lazy. Settings in `KeyValueStore` (`ds.*`). Export (D24): the
PDFs/JPEGs; "Export all" shares one PDF per scan (1.0) — see Q3.

## 9. Risks and unknowns

1. **Detector quality and speed in pure Dart** (biggest risk). Spike DS-0 first: build steps 1–5, run on the
   fixture set and on the reference phone (AOT). Bar: F1 accuracy and ≤40 ms per frame at 320 px. If missed:
   (a) lower live rate and detect only on capture, (b) OpenCV fallback with ADR and size budget change.
2. **Perspective + filter time on 12 MP captures** in Dart: target ≤1.5 s per page on the reference phone with the
   ≤3,000 px cap; processing runs in the background while the user keeps scanning (queue in `JobRunner`).
3. **Memory:** keep only one full-res decode in memory at a time; thumbnails from processed files.
4. **Camera API gaps:** `camera` + CameraX capture resolution and focus behaviour vary; volume-key shutter may
   need a small native hook (cut if not trivial).
5. **Storage growth:** originals + processed ≈ 2–4 MB per page; F17/F18 cover it.
6. **Store policy:** none special. Copy must not claim "OCR" or "searchable".

## 10. Plan items

Prerequisites (PLATFORM round 2 ids): PLT-21, PLT-22/PLT-24 (camera; frames incl. `FrameGeometry` = DS-K2), PLT-23/PLT-26 (files), PLT-38
(`Storage.freeBytes`), PLT-40/PLT-41 (image, `JobRunner`, `TargetSizeSearch`, `OutputPanel`), PLT-49/PLT-50 (`ImagesToPdf`, `UndoableList`),
PLT-53 (perspective, filters, `ImagePrimitives`, `QuadEditor` = DS-K1).

| Id | Item | Done when |
| --- | --- | --- |
| DS-0 | Spike: Dart edge detector steps 1–5 + fixture set (40 labelled images) + device timing | ADR `0002-edge-detection.md`: accuracy table, ms/frame; go/no-go for Dart |
| DS-K1 | (= PLATFORM PLT-53) kit: `ImagePrimitives`, `perspective` contract, `filter` kinds (Enhanced, Grayscale, B/W) | golden-image tests; 100% coverage |
| DS-K2 | (= PLATFORM PLT-24, lands before qr) kit `serenity_camera`: `FrameGeometry`, analysis size option, orientation on capture | tests on fakes; camera demo in catalog |
| DS-1 | App from template, `serenity.yaml` (camera, photos add maxSdk 28, incoming `image/*`) | green CI; permission diff |
| DS-2 | Domain: models, QuadMath, EdgeDetector (from spike, hardened), QuadTracker | F1 accuracy test in CI; 100% domain coverage |
| DS-3 | ScanStore (atomic manifest, migrator) + ScanRepository (library, undo delete) | migration harness fixture v1 |
| DS-4 | Camera screen: preview, live overlay via EdgeWorker, shutter, torch, permission states (F1, F2, F12, F13) | widget tests per state; integration test with fake frames |
| DS-5 | Capture refine + crop editor (F3, F4) | goldens; nudge-only crop test (no drag) |
| DS-6 | Processing pipeline + filters + page view (F5, F6) | fixture outputs compared to goldens |
| DS-7 | Session view: strip, reorder/delete/undo, retake (F7) + library (F11) | process-death restore test |
| DS-8 | Export PDF/JPEG + import from photos/share (F8–F10) | page count/order round-trip; EXIF absent in JPEG exports |
| DS-9 | MVP polish: l10n, a11y (quad overlay announced: "Page found"), store listing, screenshots | DELIGHT pass; `test-build` APK |
| DS-10 | Target size (F14), auto-capture (F15), naming (F16), storage (F17), keep originals (F18) | tests; auto-capture off by default verified |
| DS-11 | 1.0 release PR | checklists, perf numbers (ms/frame, s/page), store answers |

## 11. Questions for the maintainer

1. **Camera dialog on first launch (the camera is the first screen), same as qr?** Recommended: yes, consistent
   across both camera apps; Import photos stays one tap away if refused.
2. **Ship v1 without OCR (scans are image PDFs)?** Recommended: yes. On-device OCR without ML Kit means bundling
   Tesseract language data (tens of MB); revisit as a separate research item after 1.0.
3. **Page images excluded from Android Auto Backup (25 MB cap), manifests included, with a Help note?**
   Recommended: yes, same rule as voice-recorder recordings, so the two apps behave alike.
4. **If the pure-Dart detector misses the bar, accept OpenCV (bigger download) rather than ship manual corners
   only?** Recommended: first try "detect on capture only" (no size cost); OpenCV only if that also fails.
