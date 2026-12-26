# doc-scanner: document scanner to PDF, on device

Status: draft v2 (round-1 review resolved, see [resolution-camera.md](../reviews/round1/resolution-camera.md)), 2026-12-25, spec writer. Build order #20. Follows `specs/PLATFORM.md` (kit 0.3.x package names) and [DECISIONS-round1.md](../reviews/round1/DECISIONS-round1.md).
Reuses almost everything from qr (camera), image-resizer (image ops, output) and the kit's pure-Dart PDF writer shared with pdf-tools and meds (DECISIONS-round1 #8: this app ships no PDFium).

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
| Stores | Google Play only for now (PLATFORM §7.12: Notes and Files scan to PDF on iPhone); iOS code keeps compiling. Owns "photos to PDF" in store text (pdf-tools doesn't lead with it, critic CR-18) |

## 2. Who it's for and the job

**Job:** "Turn this paper into a clean, small PDF I can send now."

People: anyone sending receipts, IDs, signed forms, school work or contracts by email or upload portal.

**Path:** first launch → the camera area shows a `PermissionCard` "Scan paper with your camera" with primary
**Start scanning** and "Import photos" visible; the system dialog appears only after that tap (DECISIONS-round1 #2,
D01, ANTI 12/21). Later launches → live camera with the detected page outlined (0 taps) → shutter (1) → crop
check, auto-accepted when confident → **Done** (2) → **Share PDF** (3). Multi-page: shutter again before Done.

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

ACs (a *device* row is a maintainer protocol row in §10, never a done-when; critic CR-02) run with `FakeCameraSession` feeding fixture frames and captures (photos of documents on varied backgrounds,
committed; synthetic renders plus CC0 photos from named sources logged in `ASSETS.yaml` for 1.0, critic CR-19; a `needs-vitor` issue asks the maintainer for 10 real phone photos as an optional later set), plus the real detector in pure-Dart tests.

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | Live edge detection | On the 40-image fixture set (light page on dark desk, white on white, wood, patterned cloth, angled, partial page, glare), the detector returns a quad whose corners are within 3% of the image diagonal of the hand-labelled truth on ≥85% of images, and "no document" on the 5 no-document images; on an Android phone the overlay updates ≥8 times per second with the preview at 30 fps (*device*: protocol row DS-P1, never a done-when) | MVP |
| F2 | Capture | On-screen shutter button (≥64 dp) captures full resolution; the page appears in the session strip within 1 s with a spinner until processed. (Volume-key shutter moved to Later: `CameraSession` has no key API, SE-110) | MVP |
| F3 | Auto-crop and review | After capture, the quad is refined on the full image; if confidence ≥ threshold the page is accepted straight away (crop editable later from the strip); otherwise the crop screen opens | MVP |
| F4 | Crop editor | App-local `QuadEditor` (built from kit `DraggableHandle` + `NudgePad`, ARC-19): four draggable corners with a magnifier loupe while dragging, nudge pad for the selected corner (tap alternative), "Detect again", "Use whole photo", rotate 90°; the straightened preview updates on release | MVP |
| F5 | Perspective correction | Output page from a quad is rectangular with aspect ratio from the quad's edge lengths (or snapped to A4/Letter ratio within 3%); a synthetic skewed-grid fixture comes out with straight lines (max deviation 1% of width) | MVP |
| F6 | Filters | Original, Enhanced (first-run default: auto white balance + contrast stretch + light sharpen; then the last used filter), Grayscale, Black & white (adaptive threshold, Sauvola-style with integral image), as `SerenityChip`s in a `Wrap` (UX-05); apply to this page or all pages; B/W on a text fixture keeps all glyphs (≥99% foreground pixel recall vs reference) | MVP |
| F7 | Multi-page session | Session strip (`ThumbnailGrid` strip mode): add pages, tap to edit, reorder (drag + move buttons), delete with Undo (`UndoableList`; toast with the platform accessibility timeout, stays while a screen reader is on, DECISIONS-round1 #4), retake replaces in place; page count shown | MVP |
| F8 | Export PDF | `OutputPanel`: Share PDF (primary), Save as file; page size Auto (fit page) / A4 / Letter (Settings default, first run from region), quality Standard (200 dpi, JPEG 75) / High (300 dpi, JPEG 85) / Small (150 dpi, JPEG 60) with estimated size (last used remembered); built with kit `serenity_pdf.imagesToPdf` (pure Dart; page JPEGs embedded without another re-encode); output page count and order match the session | MVP |
| F9 | Export images | Share, Save to Photos, or Save as files (one folder picker for all pages, `FileSaver.saveAllTo`) as JPEGs (one per page), camera EXIF removed (kit strip) | MVP |
| F10 | Import from photos | "Import photos" (system picker, multi) and share intake of images (`content:` URIs only, generated names, >100 MP refused by the kit header check, PLATFORM SEC-05/SEC-14) add pages through the same detection → crop → filter path | MVP |
| F11 | Scans library | Home lists saved scans (name, date, page count, first-page thumbnail); open → session view to add/reorder/re-export; rename; delete moves the scan to **Recently deleted** with an Undo toast (DECISIONS-round1 #4); Recently deleted lists scans with days left, Restore and "Delete now" (confirm "Delete permanently?" / "Delete permanently" / "Keep"); folders are removed 30 days after deletion (`Clock`, checked at launch); a session is saved continuously (draft) so killing the app after page 5 restores 5 pages (serenity_test `relaunch()` test) | MVP |
| F12 | Torch | Torch toggle when the camera has one | MVP |
| F13 | Camera permission flow | Fresh install: no system dialog until **Start scanning** is tapped (test: `FakePermissionService` records zero `request` calls after cold launch and 2 s idle); the card "Scan paper with your camera" shows Start scanning and Import photos. Tap → dialog; granted → live camera, and later cold launches open live. Denied → the card reads "Camera is off. You can still import photos."; permanently denied → "Open settings" on the next tap; returning with permission granted starts the preview without a restart | MVP |
| F14 | Target size | Export option "Keep under…" 1 MB / 2 MB / 5 MB / custom (chips in a `Wrap`): searches quality then dpi (kit `TargetSizeSearch`); if impossible at Small: "Can't get under 1 MB with N pages; try fewer pages or Black & white" | 1.0 |
| F15 | Auto-capture (option) | Settings switch, off by default; when on, a stable confident quad for 1.2 s triggers capture with a visible countdown ring and a haptic; moving the phone cancels | 1.0 |
| F16 | Naming | Default name "Scan 2026-12-25 14.03" (locale date format); rename in session view; exported file name follows the scan name, sanitized | 1.0 |
| F17 | Storage awareness | Library footer shows space used (incl. Recently deleted, said so); before capture, free space (`FreeSpace`, injected) below 200 MB shows a warning line; capture blocked below 50 MB with the reason | 1.0 |
| F18 | Keep originals option | Settings "Keep original photos" (on). Turning it off applies to new pages: their originals are deleted once the page is accepted, halving storage; re-crop then works on the processed page only (stated). If saved scans hold originals, turning it off asks "Delete originals of 38 pages (frees 72 MB)?" with "Delete originals" / "Keep them" (UX-61) | 1.0 |
| F19 | Restored library without images | After a restore to a new phone (manifests present, page images absent: Android Auto Backup excludes them), those scans appear in a collapsed group "Not on this phone (6)" with the text "Android backups don't include scanned pages. Scans you exported or shared are safe." and one action "Remove from list"; they never open to a broken page. Before any loss, a one-time `InlineTip` above the library once the first scan exists: "Android backups don't include scanned pages. Export the ones you want to keep." (closes forever, D04; DECISIONS-round1 #5, UX-08). Widget tests for both | MVP |

## 5. Out of scope, later, and anti-features

**Later:** volume-key shutter (needs a key API in `serenity_camera`, SE-110); OCR / searchable PDF (no ML Kit; Tesseract is Apache-2.0 but its language data is large; research item);
ID-card mode (both sides on one page); book mode (two pages, curve flattening); batch auto-scan; signature on scans
(needs PDFium, which lives only in pdf-tools; would move it to a kit `serenity_pdfium` package then); passcode lock
for the library.

**Not doing:** cloud backup/sync, "AI enhance", fax/email services, QR detection inside scans (that's the qr app).

**App-specific anti-features:**
- No upload, no cloud OCR, no account, no watermark, no page limit.
- Never save scans to the gallery or anywhere outside the app unless the user exports.
- Never keep camera frames; only captured photos the user chose to keep.
- No auto-capture by default (unexpected captures of IDs/documents are worse than one tap).
- **Supporter card (DECISIONS-round1 #3, UX-02):** `isIdle` is true only on the Library with no sheet open and ≥2 s
  idle; never on Camera, Crop, Page or Export. Slot: below the library list, in the normal layout flow. Shown in one
  session only.

## 6. Screens

| Screen | Main elements | States |
| --- | --- | --- |
| **Camera** (default on launch) | Full-bleed preview, live quad overlay (filled translucent with outline + corner dots; colour plus a text badge "Page found"/"Looking for page…" so it's not colour-only; screen readers hear the badge change at most once per 2 s, politely), shutter, torch, "Import photos", session strip with count and "Done" (when ≥1 page), close/back to library, Settings gear (trailing, translucent top bar, UX-03) | *Permission not asked yet:* `PermissionCard` "Scan paper with your camera" + primary **Start scanning**, "Import photos" visible, no dialog until the tap. *Denied / permanently denied* per F13; *No camera*: library + import only; *Camera busy* error; *Low light* hint line "More light helps" when mean luma is low; *Processing last capture* spinner on its thumbnail |
| **Crop editor** | Captured photo, app-local `QuadEditor` (kit handles, loupe, nudge pad), Detect again, Use whole photo, Rotate, "Keep" (primary), Retake | *No page found*: quad set to inset rectangle with line "We couldn't find the page edges. Drag the corners." |
| **Page view / filter** | Processed page large, filter chips in a `Wrap` (Original · Enhanced · Grayscale · Black & white) with live preview, "Apply to all pages", Crop, Rotate, Delete | *Processing* shimmer on the image ≤2 s, then `ProgressPanel` |
| **Session (document) view** | Name (tap to rename), page grid with reorder/move, Add page (camera), Import photos, Export (primary) | *Unsaved?* no such state: always saved; *Empty session* returns to camera |
| **Export sheet** | Format PDF/JPEG, page size, quality with estimated size, Keep under… (1.0), then `OutputPanel` (Share, Save as file, Save to Photos for JPEG) | *Exporting* progress; *Failed* with cause; *Target impossible* message |
| **Library (home of saved scans)** | App bar: Settings gear (trailing). One-time backup tip (F19), list or 2-column grid of scans, search by name (1.0), "Not on this phone (N)" group when present, "Recently deleted · N" row, "New scan" (primary, opens camera) | *Empty:* "Scans you make stay here until you delete them." + "New scan" |
| **Recently deleted** | Deleted scans with days left, Restore, Delete now, "Empty Recently deleted" | *Empty:* "Nothing here. Deleted scans stay for 30 days." |
| **Settings** | App rows (4, UX-01): Default page size, Auto-capture (off), Keep original photos (on), Storage used. Core rows Appearance, Haptics (`haptics: true`: capture and auto-capture), Support and rate, Help and about: 8 rows. Quality and filter are remembered from last use, so they aren't settings | Turning Keep original photos off with saved originals: dialog per F18 |

Navigation decision: the app opens on the **Camera**, not the library (D02); back from the camera goes to the
library. With an unfinished session the camera shows its strip, so nothing is lost. Before the camera permission
is granted, the Camera screen is the `PermissionCard` with Start scanning and Import photos (never a dialog at
launch).

## 7. Permissions and privacy

| Permission | When asked | If refused |
| --- | --- | --- |
| Camera (`CAMERA`; iOS "Used to scan documents. Photos stay on your phone.") | Only after the user taps **Start scanning** (DECISIONS-round1 #2, same as qr); never at launch | Import photos and the library still work |
| Photos add-only (iOS `NSPhotoLibraryAddUsageDescription`; Android `WRITE_EXTERNAL_STORAGE maxSdkVersion=28`) | First "Save to Photos" (JPEG export) | Share / Save as file still work |

- `network: false`. Managed manifest removes `RECORD_AUDIO` from the camera plugin and keeps
  `WRITE_EXTERNAL_STORAGE` only with `maxSdkVersion="28"` (same sync feature as qr/image-resizer).
- Storage: `app-support/scans/<scanId>/` with `scan.json` manifest, `orig/<pageId>.jpg` (originals, EXIF stripped on
  write except orientation), `page/<pageId>.jpg` (processed). Exports are built in a core `WorkDir` session (`work/`, never backed up) and
  deleted on leaving the export sheet, or 24 h after the last change if the app was killed meanwhile. Delete sets
  `deletedAt` in `scan.json`; the folder is removed 30 days later or on Delete now.
- **Backups:** scans are documents people expect to keep, but Android Auto Backup caps at 25 MB per app (a few
  scans). Decision: `scan.json` manifests and settings are backed up; page images are excluded on Android (they'd
  silently exceed the cap) and included on iOS (device/iCloud backup). The one-time tip and Help say "Export scans
  you need to keep elsewhere", and restored scans without images show as "Not on this phone" (F19). Stated
  exception to D24, same as voice-recorder (Q2).
- Documents can be sensitive (IDs). No screenshot blocking (consistent with pdf-tools Q3); library has no lock in
  v1 (later).
- Logs never contain scan names.
- **Store answers:** Data Not Collected; no data collected or shared. `PrivacyInfo.xcprivacy` generated by sync
  (PLATFORM SEC-06): UserDefaults CA92.1, FileTimestamp C617.1, DiskSpace E174.1 (`FreeSpace`).

## 8. Implementation plan

### 8.1 Architecture

```
lib/
  domain/
    models/  Scan (id, name, createdAt, deletedAt?, pages, imagesPresent), Page (id, quad?, rotation, filter,
             originalFile, processedFile, state: processing|ready|failed), Quad (4 normalized points +
             confidence), FilterKind, ExportSpec
    edges/   EdgeDetector (pure Dart, §8.4): preprocess → edges → contours → quad candidates → scoring;
             QuadTracker (temporal smoothing, stability for auto-capture)
    geometry/ QuadMath (ordering, area, convexity, angle checks, aspect estimate, snap to paper ratios)
    edges/   EdgeStep implements kit `WorkerStep<LumaFrame, QuadCandidate?>` (wraps EdgeDetector)
  data/
    services/  edge worker = kit `StreamWorker<LumaFrame, QuadCandidate?>` with `Backpressure.dropWhileBusy`
               (DECISIONS-round1 #12, ARC-07/ARC-70); tests use kit `InlineStreamWorker`, which processes every
               frame, plus one drop-policy test with a controllable completer (SE-109);
               ScanStore (folder + scan.json, atomic writes via temp + rename, schema version)
    repositories/  ScanRepository (library CRUD, soft delete/restore, 30-day purge on Clock, missing-image
                   grouping), CaptureRepository (camera capture → refine quad → enqueue processing),
                   PageProcessingRepository (JobRunner: perspective → filter → encode),
                   ExportRepository (kit `imagesToPdf` / JPEG export / TargetSizeSearch)
  ui/ core/ (QuadEditor: app-local, built from kit DraggableHandle + NudgePad + loupe, ARC-19)
      camera/ crop/ page/ session/ export/ library/ deleted/ settings/
```

- **Live loop:** the injected `CameraService.open(frames: FrameOptions(analysisSize: s640x480))` (DECISIONS-round1
  #7; only after Start scanning or with permission already granted) → `LumaFrame` (Y plane, rotation metadata) →
  `StreamWorker.push(frame)` (dropped while busy) → `results` → `QuadTracker` (EMA on corners, reject jumps >8%
  diagonal, confidence, stability timer on the injected `Clock`) → overlay painter in preview coordinates via
  `FrameGeometry`.
- **Capture:** `CameraSession.capture()` → full-res JPEG → decode downsampled to ≤3,000 px long edge
  (`serenity_image`) → re-run `EdgeDetector` at ~1,000 px seeded with the live quad → accept or open crop editor.
- **Processing:** `serenity_image.perspective(src, quad)` → `serenity_image.filter(kind)` → encode JPEG at the
  session's working quality (q90, ≤3,000 px) → `page/<id>.jpg`. Export re-encodes at the chosen dpi/quality.
- **PDF:** kit `serenity_pdf.imagesToPdf(jpegs, PageLayout, out)` (pure Dart on `pdf`; DECISIONS-round1 #8,
  ARC-71) — the exact writer pdf-tools uses for Images to PDF. Reordering never edits a PDF: export always rebuilds
  from the page JPEGs, which are embedded without re-encoding when the export quality equals the working quality
  **(verify JPEG pass-through in PLT-49)**. This app ships no PDFium binary.
- **Process death:** the session is the `ScanStore` folder, written after every capture/edit; reopening the app
  with a draft session returns to that session's camera/strip (serenity_test `relaunch()` test, PLATFORM SE-08).
- **Missing images after a restore:** on library load, scans whose `page/*.jpg` files are absent are grouped as "Not
  on this phone" (F19); "Remove from list" deletes the manifest folder only.

### 8.2 Shared packages used

| Package | What it uses |
| --- | --- |
| `serenity_core` | Shell, settings, supporter (`isIdle` rule in §5), Commands, `PrefKey<T>`, `ShareService.shareFiles`, `JobRunner`, `UndoableList<Page>` (PLT-50), `Haptics`, `StreamWorker` (PLT-28), `Clock` |
| `serenity_permissions` | `PermissionGate(camera)` |
| `serenity_camera` | `CameraService` (injected) → preview, `frames`, `FrameGeometry`, `capture`, torch, focus (PLT-22/PLT-24) |
| `serenity_files` | `PhotoPicker`, `IncomingShare` (`image/*`), `GallerySaver`, `FileSaver.saveAs` + `saveAllTo`, `FreeSpace`; core `WorkDir` sessions (PLATFORM round 3b) |
| `serenity_image` | `perspective`, `filter` (Enhanced, Grayscale, B/W adaptive), `stripMetadata`, downsampled decode, `TargetSizeSearch`; **additions §8.4** |
| `serenity_pdf` | `imagesToPdf`, `PageLayout`, `PageSizeDefaults` (pure-Dart writer; no `composeToFile`, no PDFium) |
| `serenity_ui` | W1 set, `CameraOverlayFrame` (dim surround off; quad overlay is app-specific painter), `TorchToggle`, `PermissionCard`, `ThumbnailGrid`, `DraggableHandle`, `NudgePad` (loupe option), `ProgressPanel`, `OutputPanel`, `SegmentedControl`, `SerenityChip`, `EmptyState`, `ErrorState`, `SerenityToast`, `InlineTip`. `QuadEditor` has one user, so it lives in this app's `lib/ui/core/` (ARC-19) |

### 8.3 Third-party packages

None app-direct. Everything via kit (`camera`, `image`, `flutter_image_compress`, `pdf`, `gal`, `image_picker`,
`receive_sharing_intent`; all listed in PLATFORM §2.2 or qr §8.6). No `pdfrx_engine`/PDFium (DECISIONS-round1 #8). **No ML Kit** (forbidden,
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
6. **Tracking:** EMA over frames, stability timer for auto-capture (on `Clock`).

Tuned only on the committed fixture set; the accuracy AC (F1) runs in CI on every PR so tuning can't regress.
Generic image primitives (box downscale, Gaussian blur, Sobel, integral image, adaptive threshold) live in
`serenity_image` because `filter(blackAndWhite)` already needs integral-image thresholding; the quad logic stays in
the app (one user, PLATFORM §2.3). The worker isolate plumbing is kit `StreamWorker`; the app supplies only the
`WorkerStep`.

### 8.5 New shared code (kit)

| Where | What | Why |
| --- | --- | --- |
| `serenity_image` | Expose `ImagePrimitives` (downscale, blur, sobel, integralImage, adaptiveThreshold, histogram stretch, gray-world white balance) operating on `Uint8List` planes | used by `filter` itself; future magnifier/level camera features |
| `serenity_image` | `perspective(src, quad, {Size out})` with output size from quad edge lengths and a `maxPixels` cap; bilinear sampling in an isolate | PLATFORM has it; this fixes the contract |
| `serenity_camera` | `frames` must carry rotation and the mapping from frame to preview coordinates (`FrameGeometry`), and `capture()` must report the same orientation; also `analysisSize` choice (640×480 for doc-scanner, larger for qr) | qr needs the mapping to draw detected code corners too |
| `serenity_pdf` | pure-Dart writer on `pdf` (`imagesToPdf`, `PageLayout`, `PageSizeDefaults`; DECISIONS-round1 #8) | pdf-tools, meds |
| `serenity_core` | `StreamWorker<I, O>` + `InlineStreamWorker` (DECISIONS-round1 #12) | sound-meter, tuner |
| `serenity_files` + core | core `WorkDir` sessions with 24 h expiry (round 3b), `FileSaver.saveAllTo` (requested in image-resizer §8.4) | image-resizer, pdf-tools, voice-recorder |

`QuadEditor` was planned for kit W8/PLT-53; under ARC-19 it moves into this app (one user) and PLT-53 keeps only
`ImagePrimitives`, `perspective` and `filter` (requested of PLATFORM).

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
`scans/*/scan.json`; ≤500 scans expected, listing is lazy. Schema 1 includes `"deletedAt"` (null unless in Recently
deleted). Settings are `PrefKey`s (DECISIONS-round1 #12): `docscanner.v1.defaultPageSize`,
`docscanner.v1.autoCapture`, `docscanner.v1.keepOriginals`, `docscanner.v1.lastQuality`, `docscanner.v1.lastFilter`,
`docscanner.v1.backupTipClosed`; each with a contract test. Export (D24): the PDFs/JPEGs; "Export all" shares one
PDF per scan (1.0) — see Q2.

## 9. Risks and unknowns

1. **Detector quality and speed in pure Dart** (biggest risk). Spike DS-0 first: build steps 1–5, run on the
   fixture set (synthetic renders + CC0 photos, CR-19) on the host and in an AOT build on the emulator; a real phone
   is protocol row DS-P1 (critic CR-02). Bar: F1 accuracy and ≤40 ms per frame at 320 px. If missed:
   (a) lower live rate and detect only on capture, (b) OpenCV fallback with ADR and size budget change.
2. **Perspective + filter time on 12 MP captures** in Dart: target ≤1.5 s per page (emulator AOT measured per release;
   a phone in protocol row DS-P1) with the
   ≤3,000 px cap; processing runs in the background while the user keeps scanning (queue in `JobRunner`).
3. **Memory:** keep only one full-res decode in memory at a time; thumbnails from processed files.
4. **Camera API gaps:** `camera` + CameraX capture resolution and focus behaviour vary. Volume-key shutter is
   out of 1.0 (no key API in `serenity_camera`).
5. **Storage growth:** originals + processed ≈ 2–4 MB per page, plus 30 days of Recently deleted; F17/F18 and the
   Storage used row (with "Empty Recently deleted") cover it.
6. **Store policy:** none special. Copy must not claim "OCR" or "searchable".

## 10. Plan items

Prerequisites (PLATFORM round 2 ids): PLT-21, PLT-22/PLT-24 (camera; frames incl. `FrameGeometry` = DS-K2), PLT-23/PLT-26 (files), PLT-28
(`StreamWorker`), PLT-38 (`FreeSpace`), PLT-39 (`DraggableHandle`), PLT-22c (`NudgePad`, round 3b), PLT-39b (`RecentlyDeletedList`, `MissingMediaGroup`), PLT-40/PLT-41 (image, `JobRunner`, `TargetSizeSearch`,
`OutputPanel`, `ThumbnailGrid`), PLT-49 reshaped (pure-Dart `imagesToPdf`), PLT-50 (`UndoableList`), PLT-53 (perspective, filters,
`ImagePrimitives` = DS-K1; `QuadEditor` moves to DS-5), `WorkDir` sessions + `FileSaver.saveAllTo` (requested of PLATFORM).

Rules for every item (SE-108, X1): each item adds its strings in en, pt (Brazilian) and es (neutral Latin American)
in the same PR (DECISIONS-round1 #6); each feature item's "done when" includes the AC tests for its features. The
repo already exists (README only, from `scripts/create-repos.sh`); `new-app` fills it from the template in DS-1's PR (ARC-77).

| Id | Item | Done when |
| --- | --- | --- |
| DS-0 | Spike: Dart edge detector steps 1–5 + fixture set (40 labelled images: synthetic renders + CC0 photos from named sources, `ASSETS.yaml`; `needs-vitor` issue for 10 optional real photos, CR-19) + emulator AOT timing | ADR `0002-edge-detection.md`: accuracy table, ms/frame on the emulator; go/no-go for Dart with conservative live rate until DS-P1 |
| DS-K1 | (= PLATFORM PLT-53) kit: `ImagePrimitives`, `perspective` contract, `filter` kinds (Enhanced, Grayscale, B/W); no `QuadEditor` | golden-image tests; 100% coverage |
| DS-K2 | (= PLATFORM PLT-24, lands before qr) kit `serenity_camera`: `FrameGeometry`, analysis size option, orientation on capture | tests on fakes; camera demo in catalog |
| DS-1 | App from template, `serenity.yaml` (camera, photos add maxSdk 28, incoming `image/*`, `haptics: true`) | green CI; permission diff |
| DS-2a | Edge detector stages 1–3: preprocess, auto-Canny, contour following + `QuadMath` (SE-106) | unit fixtures per stage; 100% coverage of those files |
| DS-2b | Stages 4–5: polygon approximation, scoring, Hough fallback + the F1 accuracy suite in CI | F1 accuracy test green in CI |
| DS-2c | `QuadTracker` (EMA, jump rejection, stability on `Clock`) + `EdgeStep` for kit `StreamWorker` | tracker table tests on `FakeClock`; drop-policy test |
| DS-3 | ScanStore (atomic manifest, migrator, `deletedAt`) + ScanRepository (library, soft delete/restore, 30-day purge, missing-image grouping) | migration harness fixture v1; purge test on `FakeClock` |
| DS-4 | Camera screen: Start scanning card, preview, live overlay via `StreamWorker`, shutter, torch, permission states (F1, F2, F12, F13) | F1 (UI part)/F2/F12/F13 AC tests incl. "no dialog before Start scanning"; integration test with fake frames |
| DS-5 | Capture refine + app-local `QuadEditor` + crop editor (F3, F4) | F3/F4 AC tests; `QuadEditor` goldens ×4 + RTL; nudge-only crop test (no drag) |
| DS-6 | Processing pipeline + filters + page view (F5, F6) | F5/F6 AC tests; fixture outputs compared to goldens |
| DS-7 | Session view: strip, reorder/delete/undo, retake (F7) + library, Recently deleted, "Not on this phone" + backup tip (F11, F19) | F7/F11/F19 AC tests; `relaunch()` restore test |
| DS-8 | Export PDF/JPEG on kit `imagesToPdf` incl. save-all-to-folder + import from photos/share (F8–F10) | F8–F10 AC tests; page count/order round-trip; EXIF absent in JPEG exports |
| DS-9 | MVP polish: a11y pass (overlay badge announced at most every 2 s), supporter slot (`isIdle`), pt/es wording machine-checked (pt review is protocol row DS-P3), store listing, pseudo-locale screenshots | DELIGHT pass; `test-build` APK |
| DS-10a | Target size (F14) | F14 AC tests incl. "impossible" message |
| DS-10b | Auto-capture (F15) | F15 AC tests; off by default verified |
| DS-10c | Naming, storage awareness, keep originals incl. the delete-originals prompt (F16–F18) | F16–F18 AC tests |
| DS-11 | 1.0 release PR | checklists, emulator perf numbers (ms/frame, s/page), store answers, `docs/device-protocol.md` |

### Maintainer protocol (critic CR-02: not done-whens; on the test build whenever you choose)

| Row | What | How | Minutes |
| --- | --- | --- | --- |
| DS-P1 | Real scans | Scan 5 papers (a receipt, a crumpled page, white paper on a white desk, dim light, a two-page letter): edges found or easy to fix, each page ready in ~2 s, PDF opens elsewhere | 10 |
| DS-P2 | Real photos for the fixture set (optional, `needs-vitor` issue) | Upload 10 phone photos of documents (no personal data) to the issue | 10 |
| DS-P3 | pt wording (optional) | Read the pt screens and store text | 10 |
| DS-P4 | Cold start and "Don't keep activities" (D06, D22) | As in units' protocol | 5 |

## 11. Questions for the maintainer

Former Q1 (camera dialog on first launch) is closed by DECISIONS-round1 #2: a **Start scanning** button gates the
dialog, as in qr. Shared questions (supporter prompt, pt/es variants, Recently deleted, thin-adapter coverage) are
asked once in DECISIONS-round1, not here.

1. **Ship v1 without OCR (scans are image PDFs)?** Recommended: yes. On-device OCR without ML Kit means bundling
   Tesseract language data (tens of MB); revisit as a separate research item after 1.0.
2. **Page images excluded from Android Auto Backup (25 MB cap), manifests included, with a one-time tip, a Help note
   and "Not on this phone" for restored scans (DECISIONS-round1 #5)?** Recommended: yes, same rule as voice-recorder
   recordings, so the two apps behave alike.
3. **If the pure-Dart detector misses the bar, accept OpenCV (bigger download) rather than ship manual corners
   only?** Recommended: first try "detect on capture only" (no size cost); OpenCV only if that also fails.
