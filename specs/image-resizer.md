# image-resizer: resize, compress, convert and remove photo info

Status: draft v1, 2026-12-25, spec writer. Build order #13. Follows `specs/PLATFORM.md` (kit 0.3.x package names).

## 1. Summary

Share photos to this app (or pick them inside it), choose a size, and share or save smaller copies, with the
hidden photo info (location, camera serial, date, embedded thumbnail, edit history) removed. Before you
send, it shows exactly what was found in the file and what will be removed. It also converts between JPEG,
PNG and WebP, turns HEIC into JPEG, and can hit a target file size such as "under 1 MB". Originals are never
changed. Everything runs on the phone.

| | |
| --- | --- |
| Repo | `serenityapps/image-resizer` |
| App id | `org.serenityapps.imageresizer` |
| Launcher name | en "Resize" · pt "Redimensionar" · es "Redimensionar" |
| Store title (≤30) | en "Image Resizer & Photo Info" · pt "Redimensionar Fotos" · es "Redimensionar Fotos" |
| Short description | en "Resize, compress and convert photos. Remove location and hidden info. No ads, no tracking." |

## 2. Who it's for and the job

**Job:** "Make this photo small enough to send, and don't leak where I took it."

People: anyone hitting an upload limit (forms, job sites, government portals that cap files at 500 KB or 2 MB),
people selling things online who don't want to publish their home's GPS, people converting iPhone HEIC photos
for a site that only takes JPEG.

**Path:**
- From the gallery: Share → this app → the edit screen opens with the photo(s) and the last-used preset →
  **Share** (1 tap inside the app, 2 counting the share sheet).
- From launch: **Choose photos** (system picker) → preset → Share (2 taps + picking).

## 3. Why ours beats the built-in app, and the incumbents

**Built in (partial):** iOS lets you turn off location in the share sheet's Options when sharing from Photos, and
Mail offers smaller sizes for attached photos; resizing to exact pixels or a file-size target needs Shortcuts.
On Android, Google Photos can remove location from photos shared by link, and some makers' galleries (e.g.
Samsung) have resize or "remove location" options **(verify exact current menus before store text)**.

Why ours is better:
1. **It shows you what's actually in the file** (GPS coordinates, camera serial number, owner name, embedded
   thumbnail, editing software history) and marks what will be removed. Built-ins offer a location switch and
   say nothing about the rest.
2. **Exact control:** long edge in pixels, percentage, exact width × height, or "under 500 KB / 1 MB / 2 MB",
   with a live size estimate and a zoomable before/after preview.
3. **Batch:** dozens of photos at once with progress and cancel.
4. **Format conversion:** HEIC → JPEG, PNG ↔ JPEG, WebP, with transparency handled.
5. **Removes the extras built-ins miss:** embedded thumbnails (which can show the uncropped original), XMP
   edit history, IPTC captions, and motion-photo video appended to the JPEG.
6. **Same app on Android and iOS**, no account, no ads, no upload to a web "compressor".

**Incumbents** (research R7, [IDEAS-RESEARCH.md](../research/IDEAS-RESEARCH.md)): Photo & Picture Resizer
(~43.5M installs, [chrome-stats](https://chrome-stats.com/d/com.simplemobilephotoresizer)), ad-supported; Image
Toolbox (open source, powerful but overwhelming and with analytics, [It's FOSS](https://itsfoss.com/image-toolbox/));
Scrambled Exif (open source metadata remover, Android only, [F-Droid](https://f-droid.org/en/packages/com.jarsilio.android.scrambledeggsif/)).
Our niche: Scrambled Exif's honesty plus Photo Resizer's resizing, in one calm screen, on both platforms.

## 4. Feature list v1.0

ACs use fixture images generated in tests (synthetic JPEG/PNG/WebP/HEIC with known EXIF/XMP/IPTC/GPS written by a
test helper) and `FakePhotoPicker`/`FakeIncomingShare`/`FakeGallerySaver`/`FakeFileSaver`.

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | Pick photos | "Choose photos" opens the system picker (multi-select, no permission); chosen photos appear as thumbnails on the edit screen; cancelling returns to home unchanged | MVP |
| F2 | Share-sheet intake | Sharing 1 or N images (`image/*`, `SEND`/`SEND_MULTIPLE`) opens the edit screen with them; non-image or unreadable items are listed as skipped with a reason; Android at MVP, iOS when the share extension exists (PLATFORM Q4) | MVP |
| F3 | Resize presets | Modes: Long edge (3840/2048/1600/1280/1080/800/640 px), Percent (75/50/25), Exact W×H (aspect lock on by default; Fit inside / Fill and crop centre), Target size (≤200 KB, 500 KB, 1 MB, 2 MB, custom); never upscales unless "Allow enlarging" is on; output dimensions shown per photo | MVP |
| F4 | Quality and live estimate | JPEG/WebP quality slider (default 85) with estimated output size updated ≤400 ms after the last change (encode of a downscaled sample, then exact on export); PNG has no slider | MVP |
| F5 | Before/after preview | `BeforeAfterCompare` with a draggable divider *and* a toggle button (tap alternative); pinch-zoom to 100% to judge artefacts | MVP |
| F6 | Photo info report | For each photo, `MetadataList` groups found fields: Location (lat/long as text, altitude), Date and time, Device (make, model, lens, serial), Software and edits (software, XMP history), People and text (artist, copyright, caption, keywords), Embedded thumbnail, Motion-photo video, Other (count + expandable raw list); each group says "Will be removed" or "Will be kept"; a photo with none says "No photo info found in this copy" | MVP |
| F7 | Remove photo info (default on) | With "Remove photo info" on (default), every output file parsed by the test decoder has no EXIF except Orientation, no XMP, no IPTC, no comments, no thumbnail, no trailing data after the image end; ICC colour profile kept; turning it off keeps the original metadata in re-encoded JPEGs (except orientation, which is baked in) | MVP |
| F8 | Remove info only, no quality loss | "Only remove photo info" mode: JPEG, PNG and WebP pixel data are byte-identical to the input's (lossless container edit); HEIC is converted to JPEG and the screen says so before saving | MVP |
| F9 | Format conversion | Output: Same as original (default; HEIC → JPEG), JPEG, PNG, WebP; transparent PNG → JPEG fills with white and shows "Transparent areas will become white"; animated GIF/WebP shows "Animated images aren't supported" and is skipped | MVP |
| F10 | Output actions | `OutputPanel`: Share (primary), Save to Photos (new copies in an album named after the app; originals untouched), Save as files (system save dialog; for many files, one dialog per file is avoided by "Share" → Files); summary "12 photos · 38.2 MB → 4.1 MB" | MVP |
| F11 | Batch with progress | 50 fixture photos process with a determinate `ProgressPanel`, cancellable; cancel keeps finished outputs and says "8 of 50 done"; a corrupt file is skipped and listed without stopping the batch | MVP |
| F12 | Orientation correct | Fixtures with EXIF orientations 1–8 all come out upright when viewed by a decoder that ignores EXIF (re-encode) or with a minimal Orientation tag (lossless mode) | MVP |
| F13 | Large and odd images | A 48 MP JPEG resizes without exceeding the memory cap (decode downsampled); images over 100 MP show "This image is too large for this phone" and are skipped; 16-bit PNG and CMYK JPEG decode or fail with a clear message | MVP |
| F14 | Output naming | Files are named `<original-name>-<W>x<H>.<ext>` (or `-noinfo` in info-only mode); names with unsafe characters are sanitized; no original path or user name leaks into names | 1.0 |
| F15 | Saved presets | "Save as preset" stores the current mode, size, format, quality and info setting under a name; presets list on the edit screen; the last used is preselected; presets export/import with the core envelope | 1.0 |
| F16 | Keep date taken (option) | A switch under photo info, off by default: when on, DateTimeOriginal is kept and the report marks Date as "Will be kept" | 1.0 |
| F17 | Inspect-only | Opening a photo with "Show photo info" (from home) shows the report without producing output, with a map-free location line ("Location found: −25.43, −49.27") and Copy for each value | 1.0 |

## 5. Out of scope, later, and anti-features

**Later:** crop/rotate editor; watermark; HEIC/AVIF output; GIF/animated WebP resizing; renaming patterns;
video; "remove info from all new photos automatically" (needs broad media permissions and background work).

**Not doing:** filters/beautify (feature creep), cloud compression, "AI upscaling", editing the original file in
place (needs full media write access; we always write copies), showing location on a map (map tiles need the
network).

**App-specific anti-features:**
- Never claim a photo is "clean" or "safe": the report says what we removed from *our copy*; the original in the
  gallery keeps its info.
- Never request "All photos" / `READ_MEDIA_IMAGES`; only the system picker and share sheet.
- Never upload; never keep copies after the user leaves the result (temp files deleted, see §7).
- Never show a location on a map or reverse-geocode it.

## 6. Screens

| Screen | Main elements | States |
| --- | --- | --- |
| **Home** | Title, primary "Choose photos", secondary "Show photo info" (1.0), presets list (1.0), Settings icon; `InlineTip` "Tip: share photos to this app from your gallery" (closes forever) | — |
| **Edit** | Thumbnail strip (count; tap one to preview it), mode `SegmentedControl` (Size · Target size · Info only), preset chips, quality slider, format choice, "Remove photo info" switch with a "What's in this photo?" link to the report, `BeforeAfterCompare` preview, estimate line ("About 640 KB each · 4.1 MB total"), primary "Share", secondary "Save" (menu: Save to Photos / Save as files) | *Loading thumbnails* (skeleton ≤400 ms), *Estimating* (inline spinner on the estimate only), *Some items skipped* (warning line listing them), *Nothing usable* (`ErrorState` "None of these files are images we can open." + "Choose photos") |
| **Photo info report** | Per-photo `MetadataList`: group headings with icon, values (selectable), "Will be removed"/"Will be kept" chips with text (not colour alone); note about the picker: "Your phone may already have removed the location from this copy" when the source was the Android photo picker | *None found* `EmptyState` "No photo info found in this copy." |
| **Processing** | `ProgressPanel` "Resizing 8 of 50", Cancel | *Cancelled* summary; *Failed item* lines |
| **Result** | `OutputPanel`: before → after totals, per-file list (name, dims, size), Share / Save to Photos / Save as files; "Start over" | *Save failed* toast with cause; *Permission denied (Photos add)*: "Couldn't save to Photos. Use Share or Save as files." |
| **Settings** | App section: default output format, default quality, Keep date taken (1.0), Allow enlarging; standard sections | — |

## 7. Permissions and privacy

| Permission | When asked | If refused |
| --- | --- | --- |
| Photo picker / share intake | Never (system picker, share sheet) | — |
| Photos add-only (iOS `NSPhotoLibraryAddUsageDescription`: "Used to save resized copies to Photos."; Android `WRITE_EXTERNAL_STORAGE` with `maxSdkVersion="28"`, only Android 7–9) | First "Save to Photos" | Share and Save as files still work |

- `network: false`.
- **What the app receives may already be stripped.** Android's system photo picker removes location from photos
  it hands to apps ([Android Authority](https://www.androidauthority.com/android-photo-picker-location-3683074/));
  an opt-in to include location arrived via a 2026 Mainline update
  ([Android Authority](https://androidauthority.com/android-photo-picker-location-sharing-release-3704689)). Photos
  shared from a gallery app keep whatever that app sends. So the report is about the copy we received, and the
  guarantee is about the file we produce. We don't request the new picker location opt-in: we'd only use it to
  *show* the location, and showing "no location in this copy" is true and enough (Q2).
- Working files: picked and shared files are copied by the plugins into cache; our outputs are written to
  `cache/out/<session>/`; everything in both is deleted when the user taps Start over, leaves the result screen,
  or on next launch (`WorkDir` in `serenity_files`, §8.4). Nothing is written to app documents.
- No user data to back up except presets/settings (prefs, in backups). D24: presets export/import (1.0).
- Logs never include file names or metadata values.
- **Store answers:** Data Not Collected (App Store); no data collected or shared (Play). iOS
  `PrivacyInfo.xcprivacy` required-reason entries for file timestamp APIs if `path_provider`/file stat use
  them **(verify at PLT-16)**.

## 8. Implementation plan

### 8.1 Architecture

```
lib/
  domain/
    models/  InputImage (id, name, mime, bytes length, source: picker|share), ResizeMode (sealed: LongEdge,
             Percent, Exact(fit|fill), TargetBytes), OutputFormat, JobSpec, JobResult (per item: ok | skipped(reason)),
             Preset
    planning/  SizePlanner (input dims + mode → output dims; no upscaling rule), TargetSizeSearch
               (quality binary search 92→40, then scale ×0.85, ≤8 encodes; pure, takes an Encoder interface)
    naming/   OutputNamer, sanitizer
  data/
    services/  (none app-specific; kit ImageOps does the work)
    repositories/  ImageJobRepository (runs JobSpec over inputs with serenity_core JobRunner: progress, cancel),
                   PresetRepository (KeyValueStore, envelope export), InputRepository (PhotoPicker + IncomingShare)
  ui/ home/ edit/ report/ result/ settings/
```

- Heavy work is in `serenity_image` (isolates, memory cap). The app plans and orchestrates.
- `EditViewModel` holds the spec; the estimate is a debounced Command on a 512 px sample, then the real
  encode at export.
- Process death: the selection is restorable only while the plugin's cache copies exist (they're in cache and may
  be gone); on restore, if inputs are missing the screen says "Your photos were closed. Choose them again." (no
  silent loss; D22 satisfied by stating it). Settings and presets persist normally.

### 8.2 Shared packages used

| Package | What it uses |
| --- | --- |
| `serenity_core` | Shell, settings, supporter (`isIdle` false while processing), Commands, `KeyValueStore`, `ShareService.shareFiles` (new, see qr §8.6), **`JobRunner`** (new, §8.4), export envelope for presets |
| `serenity_files` | `PhotoPicker`, `IncomingShare`, `GallerySaver`, `FileSaver`, `WorkDir` (new), `Storage.freeBytes` (pre-check for big batches) |
| `serenity_image` | `inspect` → **`MetadataReport`**, `resize`, `stripMetadata(StripPolicy)`, `estimateSize` (additions in §8.4) |
| `serenity_ui` | W1 set, `ThumbnailGrid` (strip mode), `BeforeAfterCompare`, `MetadataList`, `ProgressPanel` (W8), **`OutputPanel`** (new, §8.4), `SegmentedControl`, `EmptyState`, `ErrorState`, `InlineTip` |

### 8.3 Third-party packages

All through kit packages; no app-direct dependency.

| Package (via) | Publisher | Licence | GMS/ML Kit/Firebase | Network | Notes |
| --- | --- | --- | --- | --- | --- |
| `image` 4.14.0 (`serenity_image`) | taosengine.com | MIT | no | no | EXIF read/write, PNG/JPEG/WebP decode, pure Dart |
| `flutter_image_compress` 2.5.1 (`serenity_image`) | fluttercandies.com | MIT | no | no | Native decode/resize/encode; HEIC input on iOS and Android 9+ **(verify Android HEIC decode on the reference phone)**; WebP output on iOS needs the libwebp coder it bundles **(verify)**. We still run our own strip pass on its output so metadata removal doesn't depend on its `keepExif` behaviour |
| `image_picker` 1.2.4, `receive_sharing_intent` 1.9.0 (`serenity_files`) | flutter.dev, kasem.dev | Apache-2.0/BSD-3, Apache-2.0 | `image_picker_android` declares a disabled `com.google.android.gms.metadata.ModuleDependencies` service entry so Play services can install the backported photo picker on old phones; it's a manifest hint, not a GMS library (checked in its manifest) | no | — |
| `gal` 3.0.2 (`serenity_files` `GallerySaver`) | midoridesign.studio (verified) | BSD-3 | no | no | Released 2026-12-15; no manifest permissions of its own |

### 8.4 New shared code (kit)

| Where | What | Also used by |
| --- | --- | --- |
| `serenity_image` | `MetadataReport inspect(file)`: groups (location, dateTime, device, software, people, thumbnail, trailingData, other) with display values and raw tags; parses EXIF/GPS (via `image`), XMP packet (string scan of `x:xmpmeta`, no XML dependency), IPTC (APP13 8BIM 0x0404 records), JPEG trailing bytes after EOI (motion photo), PNG text chunks, WebP EXIF/XMP chunks | doc-scanner (strip camera EXIF from captured pages), pdf-tools (images → PDF strips input EXIF) |
| `serenity_image` | `stripMetadata(file, StripPolicy{keepOrientationTag, keepIcc, keepDateTaken})`: JPEG keeps SOI…EOI image segments, APP0 JFIF, APP2 ICC_PROFILE, APP14 Adobe; drops APP1 Exif/XMP, APP13, COM, other APPn, MPF secondary images and everything after EOI; writes a minimal APP1 with only Orientation when ≠1. PNG keeps critical + colour chunks (IHDR, PLTE, IDAT, IEND, tRNS, gAMA, cHRM, sRGB, iCCP, sBIT, pHYs), drops tEXt/zTXt/iTXt/eXIf/tIME. WebP drops EXIF/XMP chunks and fixes VP8X flags and RIFF size. HEIC → re-encode to JPEG. Lossless for JPEG/PNG/WebP (golden test: decoded pixels equal) | doc-scanner, pdf-tools |
| `serenity_image` | `estimateSize(file, spec, sample: 512)` and `resize(..., targetBytes)` using the app-agnostic `TargetSizeSearch` (move it to kit if doc-scanner's "compress to under X MB" uses it, which it does) | doc-scanner |
| `serenity_core` | `JobRunner<I, O>`: runs a list of items through an async step with progress stream, cancellation token, per-item `Result`, concurrency 1–2, keeps the screen awake while running | pdf-tools, doc-scanner, voice-recorder (trim/remux) |
| `serenity_files` | `WorkDir`: per-session temp folder in cache, `cleanSession()`, `cleanAllOnLaunch()` | pdf-tools, doc-scanner, qr |
| `serenity_ui` | `OutputPanel`: before/after size line, file list, primary Share, secondary Save menu (Save to Photos when images, Save as file(s)), states for saving/saved/failed | pdf-tools, doc-scanner, qr (generated code) |

### 8.5 Platform-specific code

None in the app. Android intent filters for `image/*` `SEND` and `SEND_MULTIPLE` are generated by `serenity_tool
sync` from `serenity.yaml` (`files.incoming: [image/*]`). iOS share extension waits for the Apple account (PLATFORM
Q4); until then iOS users pick photos in the app.

### 8.6 Data model and migrations

No database. `KeyValueStore` keys: `ir.lastSpec` (JSON, versioned `v1`), `ir.presets` (JSON list, ≤20, versioned
`v1`), `ir.defaultFormat`, `ir.defaultQuality`, `ir.keepDateTaken`, `ir.allowEnlarge`. Corrupt values fall back to
defaults with a log line (ENGINEERING §9). Presets envelope `data: {presets: [...]}`, schemaVersion 1.

## 9. Risks and unknowns

1. **Lossless strip correctness** across real phone files (Samsung, Pixel, iPhone JPEG/HEIC, Ultra HDR gain-map
   JPEGs, motion photos). Spike IR-0: collect 20 real samples from the maintainer's and testers' phones (not
   committed if they hold personal data; synthetic fixtures are committed) and verify with an independent reader
   (`exiftool` in CI on Linux via apt, used only as a test oracle, never shipped).
2. **Ultra HDR JPEGs:** dropping MPF and the trailing gain map makes the copy SDR. Acceptable and stated in the
   report as "HDR boost data" being removed. Keeping it would also keep its XMP.
3. **Memory on big batches:** 50 × 12 MP. JobRunner concurrency 1 on devices with <4 GB RAM **(how to detect
   without a plugin: start at 1, measure; verify)**.
4. **HEIC decode on Android** varies by device (Android 9+ has a platform decoder; some phones lack it). Unreadable
   HEIC → skipped with "This phone can't open HEIC photos".
5. **What the picker hands us** (§7) may make the report look emptier than the original; copy must not mislead.
6. **Store policy:** none special; no permissions beyond add-only.

## 10. Plan items

Prerequisites: PLT-23/PLT-26 (files incl. `WorkDir`, `GallerySaver`, `FileSaver`), PLT-38 (`Storage.freeBytes`), plus IR-K1 = PLT-40
(image + ds W8 part 1) and IR-K2 = PLT-41 (PLATFORM round 2 ids).

| Id | Item | Done when |
| --- | --- | --- |
| IR-0 | Spike: strip/inspect on real samples vs exiftool; HEIC on reference phones; flutter_image_compress metadata behaviour | ADR `0002-metadata-removal.md` with a field table |
| IR-K1 | (= PLATFORM PLT-40) kit `serenity_image`: `MetadataReport` + `stripMetadata(StripPolicy)` for JPEG/PNG/WebP | golden pixel-equality tests; exiftool oracle test in kit CI |
| IR-K2 | (= PLATFORM PLT-41; `WorkDir` already in PLT-23) kit: `JobRunner` (core), `estimateSize`/`TargetSizeSearch` (image), ds `OutputPanel` | tests incl. cancel mid-batch; goldens |
| IR-1 | App from template, `serenity.yaml` (files incoming `image/*`, photos add) | green CI; permission diff |
| IR-2 | Domain: SizePlanner, modes, naming | 100% |
| IR-3 | Home + pick + share intake (F1, F2) | integration test with fake share of 3 images incl. one PDF skipped |
| IR-4 | Edit screen: modes, presets, quality, estimate, preview (F3–F5, F9) | widget tests; estimate debounce test with FakeClock |
| IR-5 | Report screen (F6) + info-on default and info-only mode (F7, F8) | report goldens; output-has-no-metadata integration test |
| IR-6 | Processing + result + output actions (F10, F11) | cancel test; save fakes |
| IR-7 | Orientation, large images, odd formats (F12, F13) | fixtures 1–8, 48 MP, 16-bit PNG, CMYK |
| IR-8 | MVP polish: l10n, a11y, store listing/screenshots, temp cleanup checks | DELIGHT pass; `test-build` APK |
| IR-9 | Naming (F14), presets + export/import (F15), keep date (F16), inspect-only (F17) | tests |
| IR-10 | 1.0 release PR | checklists, perf (48 MP resize time logged), store answers |

## 11. Questions for the maintainer

1. **"Remove photo info" on by default for every output?** Recommended: yes. It's the safe choice and the reason
   people pick this app; the report makes it visible and one switch turns it off.
2. **Don't request Android's new "include location" picker option, even to show the location in the report?**
   Recommended: don't. It would add a consent prompt to show something we then remove; "no location in this
   copy" is accurate.
3. **Keep the iOS version even though iOS covers part of the job?** Recommended: yes; the report, exact sizes,
   target size and batch aren't built in, and the shared kit code makes it cheap.
