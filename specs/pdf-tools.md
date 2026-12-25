# pdf-tools: merge, split, reorder, rotate, compress and sign PDFs on the phone

Status: draft v2 (round-1 review resolved, see [resolution-camera.md](../reviews/round1/resolution-camera.md)), 2026-12-25, spec writer. Build order #18. Follows `specs/PLATFORM.md` (kit 0.3.x package names) and [DECISIONS-round1.md](../reviews/round1/DECISIONS-round1.md). Under DECISIONS-round1 #8 this app is the **only** one that ships PDFium: the reader/editor engine lives here, behind its own `PdfEngine` interface; kit `serenity_pdf` is the pure-Dart writer (images → PDF) shared with doc-scanner and meds.

## 1. Summary

Open one or more PDFs and work on their pages in one grid: reorder, rotate, delete, add pages from another PDF or
from photos, pull pages out into a new file, shrink the file, and place a drawn signature. Nothing is uploaded;
the PDF engine (PDFium) runs on the phone. The signature is a picture of your handwriting placed on the page. It is
**not** a certified or cryptographic digital signature, and the app says so where you sign.

| | |
| --- | --- |
| Repo | `serenityapps/pdf-tools` |
| App id | `org.serenityapps.pdftools` |
| Launcher name | en "PDF Tools" · pt "Ferramentas PDF" · es "Herramientas PDF" |
| Store title (≤30) | en "PDF Tools: Merge, Split, Sign" (29) · pt "PDF: Juntar, Dividir, Assinar" (29) · es "PDF: Unir, Dividir, Firmar" |
| Short description | en "Merge, split, reorder, compress and sign PDFs on your phone. No upload, no ads." |

## 2. Who it's for and the job

**Job:** "Fix this PDF (combine, cut, turn, shrink, sign) and send it, without uploading it to a stranger's server."

People: someone sending documents to a bank, school, employer or government portal that wants one file under a
size limit; a freelancer signing a contract PDF someone emailed; anyone who got a scan upside down.

**Path:** Open PDF (share sheet / "Open with" → straight into the page grid, 0 taps in the app; or launch →
"Open PDF" → system picker, 1 tap) → act on pages → **Save** (Share / Save as file).

## 3. Why ours beats the built-in app, and the incumbents

**Built in:** iOS Files can combine selected files into a PDF ("Create PDF"), rotate pages and mark up with a
drawn signature in Quick Look **(verify current iOS menus: page insert/delete and reorder in Quick Look's
thumbnails)**. Android has no system PDF editor; depending on the phone, Google Drive's viewer can annotate and
fill forms, and makers' apps vary.

Why ours is better:
1. **Split and extract by page range** ("pages 3–5 into a new file", "every page as its own file"); iOS has no
   split, most Android phones have no PDF tools at all.
2. **Compress with a visible before/after size** and an honest warning about what compression does.
3. **One page grid for everything** across several PDFs, with undo.
4. **Images to PDF with page size and margins** (A4/Letter/fit), not just "whatever the photo was".
5. **On-device on both platforms.** Popular web and app PDF tools often process files on their servers; we never
   do. Same app on Android and iPhone.

**Incumbents** (research R11, [IDEAS-RESEARCH.md](../research/IDEAS-RESEARCH.md)): Adobe Acrobat Reader (500M+
installs, [Android Police](https://www.androidpolice.com/2019/11/22/adobe-acrobat-reader-passes-500-million-installs-on-the-play-store/)),
which puts merge/compress/organize behind a subscription; "PDF Reader" style apps with trial traps
([App Store listing](https://apps.apple.com/us/app/pdf-reader-edit-scan-pdf/id368377690)). Research risk noted: no
full pure-Dart PDF library, licences (answered by PDFium via `pdfrx_engine`, app-direct here, §8.3).

## 4. Feature list v1.0

ACs use fixture PDFs committed in `testing/fixtures/` (text PDF, scanned-image PDF, mixed page sizes, rotated
pages, 300-page PDF, password-protected, broken/truncated, PDF with form fields, PDF with an existing digital
signature). PDFium can't encrypt or sign, so those fixtures are **made offline** with named tools (qpdf for
encryption; a signing tool such as pyHanko for the signed one), committed with their sha256 and recorded in
`assets/ASSETS.yaml` and `tool/fixtures/README.md`; tests never generate them (SE-83). UI tests use `FakePdfEngine`;
real-engine tests run against `PdfiumEngine` in this repo (on the host if PDF-E1's check shows the pinned PDFium
loads under `flutter test`, otherwise in the emulator integration job, SE-06).

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | Open PDF | "Open PDF" opens the system document picker filtered to PDF (multi-select); chosen files load into the page grid; a non-PDF or broken file shows "This file isn't a PDF we can open" next to its name; others still load | MVP |
| F2 | Open with / share intake | Android `VIEW` and `SEND`/`SEND_MULTIPLE` for `application/pdf` open the grid with the file(s); iOS "Open in…" through document types (no share extension needed) **(verify iOS open-in flow with `receive_sharing_intent` or a 20-line handler, §8.5)** | MVP |
| F3 | Page grid | `ThumbnailGrid` shows every page (lazy render, ~180 px thumbnails cached in memory with an LRU cap); each tile shows page number, source file colour band + label (letter A/B/C, not colour only) and rotation; a 300-page fixture scrolls at 60 fps on the reference phone | MVP |
| F4 | Select pages | Tap to select (checkbox overlay), "Select all", "Select range…" dialog ("3-5, 8"); selection count in the toolbar; screen readers announce "Page 4, selected" | MVP |
| F5 | Reorder | Long-press drag *and* "Move" action (Move to start / end / after page N; Move up/down for one page); result order is what `composeToFile` writes (round-trip test reads the output page order) | MVP |
| F6 | Rotate | "Rotate" turns selected pages 90° right on each tap; its menu also offers "Rotate left" (UX-56); output pages have the expected `/Rotate` (test) | MVP |
| F7 | Delete pages, with Undo | Delete selected → `SerenityToast` with Undo (platform accessibility timeout, ≥6 s, stays while a screen reader is on, DECISIONS-round1 #4); every grid edit is also on an undo stack (Undo/Redo buttons in the app bar, 50 steps), so Undo stays reachable after the toast | MVP |
| F8 | Merge | Opening several PDFs or "Add PDF" (inserts after selection or at end) puts all pages in one grid; Save writes one PDF with all pages in grid order | MVP |
| F9 | Extract / split | "Extract selected" saves the selected pages as a new PDF; "Split" offers: every page as its own file, every N pages, or by ranges; outputs are shared together; file names `<name>-p3-5.pdf` | MVP |
| F10 | Save | `OutputPanel`: Share (primary), Save as file (system save dialog; several outputs from Split → one folder picker, `FileSaver.saveAllTo`), editable file name (default `<first-name>-edited.pdf`); output size shown; the original file is never modified. If the OS kills the app while the share sheet or save dialog is open, the next cold start shows "Continue where you left off?" with Continue / Discard and restores the workspace and outputs (UX-09; `relaunch()` test) | MVP |
| F11 | Images to PDF | "Images to PDF" picks photos (system picker) or takes shared images; page size A4 / US Letter (default from the device region) / Fit to image; orientation auto per image; margins None/Small; photo info removed from embedded images (kit strip); HEIC/PNG converted to JPEG; output page count = images; ≤100 images per PDF (the pure-Dart writer holds the images in memory; the cap is stated next to the picker). Built with kit `serenity_pdf.imagesToPdf` (the same writer doc-scanner and meds use); "Add images" in the workspace writes a temporary PDF that way and opens it as a source | MVP |
| F12 | Compress | "Compress" with Small / Medium / High quality (96/150/200 dpi, JPEG 60/70/80); shows original size, estimated then actual new size; warning shown before running: "Pages become images. Text can't be selected or searched afterwards, and links stop working."; if the result isn't smaller: "This PDF is already small; compressing would make it bigger" and the original is kept | 1.0 |
| F13 | Password-protected PDFs | Opening an encrypted fixture asks for the password (masked field, reveal toggle); wrong password: "That password didn't work" next to the field; once open, saving shows "The new PDF won't have a password" before the save sheet | MVP |
| F14 | Page preview | Tapping the preview icon on a tile (or double-tap) opens a zoomable full-page view with page N of M and swipe/arrow buttons; text is rendered sharp at zoom (re-render at zoom level) | MVP |
| F15 | Visual signature: create | Draw a signature on a `SignaturePad` (finger/stylus, thickness smoothing, Clear, Undo stroke) **or** type a name and pick from 3 bundled OFL handwriting-style fonts (recorded in `assets/ASSETS.yaml`, NOTICE block generated, ARC-14); optional "Remember this signature on this phone" (off by default); saved signatures list with delete (Undo toast) | 1.0 |
| F16 | Visual signature: place | Choose a page → tap to place → drag to move, corner handle to resize, plus nudge and size buttons (tap alternatives, D30); colour black/blue; "Apply" flattens it into the page as vector strokes; the output page renders with the signature at the placed position (render-compare test) and the page's text is unchanged: `PdfiumEngine.pageText(page)` before and after `stampStrokes` returns the same string (SE-80) | 1.0 |
| F17 | Signature honesty notice | The place screen shows, every time, a non-blocking line: "This adds a picture of your signature. It is not a certified digital signature." with "Learn more" (Help page explaining the difference and that some institutions require certified signatures); opening a PDF that already carries a digital signature shows "Editing will invalidate the existing digital signature" before the first edit | 1.0 |
| F18 | Large-file safety | A 300-page, 150 MB fixture merges with another and saves without the app being killed on the reference Android phone (*device*); output is streamed to a file through pdfrx_engine's `saveTo` writer (chunked, cancellable, read in 0.11.0's `pdf_document_save.dart`), not returned as bytes; progress shown, cancellable | 1.0 |
| F19 | Document info | Grid header shows file name(s), page count, size; overflow "Document info" lists title, author, producer, creation date, page sizes, encryption, and "Remove document info on save" switch (on by default, removes Title/Author/Subject/Keywords/Creator/Producer and XMP metadata stream) | 1.0 |

## 5. Out of scope, later, and anti-features

**Later:** fill PDF forms (PDFium supports AcroForm filling; needs a form UI); add text/date stamps; page
numbers; watermark; crop pages; OCR; reading mode/annotations; re-encrypting output with a password (PDFium has no
save-with-encryption API, per the engine's `encodePdf({incremental, removeSecurity})` signature; would need another
library); certified digital signatures (PAdES with a certificate: needs key management and trust lists, a
different product).

**Not doing:** cloud conversion (Word/Excel ↔ PDF), e-signature workflows (sending for signature, audit trails),
PDF reader features beyond preview.

**App-specific anti-features:**
- Never call the visual signature "digital signature", "legally binding", "e-signature" or "certified" anywhere:
  UI, store text, screenshots.
- Never overwrite the user's original file.
- Never keep copies of opened PDFs after the session ends: a session ends on Save-and-leave, Discard, or 24 h
  after the last change (see §7). No "recent files" list in v1, because it would keep paths to the user's
  documents.
- Never store a signature unless the user ticks "Remember this signature on this phone"; saved signatures are
  deletable in one tap from Settings.
- Never upload or render remote content (`openUri` exists in the engine and is a banned entry point; §8.7).
- **Supporter card (DECISIONS-round1 #3, UX-02):** `isIdle` is true only when Home is visible after a completed save
  that returned ≥2 s ago; never in the workspace or any sheet. Slot: below Home's actions, in the normal layout flow.
  Shown in one session only.

## 6. Screens

| Screen | Main elements | States |
| --- | --- | --- |
| **Home** | App bar: Settings gear (trailing, UX-03). Primary "Open PDF", secondary "Images to PDF", `InlineTip` "You can also open PDFs from other apps with 'Open with'" | *Unfinished session:* inline line "Continue where you left off?" with Continue / Discard |
| **Page grid (workspace)** | App bar: file name(s), page count, Undo/Redo, overflow (Add PDF, Add images, Document info). Grid of tiles. Bottom bar changes with selection: none → Add · Compress (1.0) · Sign (1.0) · **Save** (primary); some selected → Rotate (cycles right; "Rotate left" in its menu) · Move · Delete · More (Extract), so at most four labelled actions fit 320 dp with pt/es labels (UX-56). | *Loading* (tiles render progressively; skeleton tiles), *Password needed* (sheet), *Partially failed* (warning line "1 file couldn't be opened"), *Unsaved changes on back* (dialog "Discard your changes?" / "Discard" / "Keep editing"), *Rendering error on a page* (tile shows "Can't show this page", page still kept) |
| **Password sheet** | Masked field + reveal, "Open", "Cancel" | Wrong password error under the field |
| **Range dialog** | Text field "e.g. 1-3, 7", validation inline ("Page 40 doesn't exist; this PDF has 32 pages") | — |
| **Split sheet** | Options: Every page, Every N pages (stepper), Custom ranges (field), preview of resulting file count | Invalid ranges inline |
| **Images to PDF** | Picked images in `ThumbnailGrid` (reorder), page size `SegmentedControl` (3 options; vertical radio list when a label doesn't fit, UX-05), margins, "Create PDF" | Skipped images listed (animated/unsupported); *Over 100 images:* "Up to 100 images per PDF" |
| **Compress sheet** (1.0) | Original size, quality options with estimates, warning text, "Compress" | *Running:* `ProgressPanel`; *Not smaller* result message; *Done:* before/after |
| **Signature create** (1.0) | Draw/Type tabs, `SignaturePad` with baseline guide, Clear, Undo stroke, colour, "Remember on this phone" checkbox, "Use signature" | Empty pad: "Use" disabled with hint "Draw your signature above" |
| **Signature place** (1.0) | Full-page view, placed signature with handles, nudge (arrows) and size (+/−) buttons, honesty line, "Apply", "Cancel" | Existing digital signature warning (one line, once per document) |
| **Page preview** | Zoomable page, page N of M, prev/next buttons | Render error state |
| **Saving / result** | `ProgressPanel` → `OutputPanel` (name field, size, Share, Save as file), password-removed note when applicable | *Save failed* with cause ("Not enough space on your phone") and keeps the workspace |
| **Settings** | App rows (3, UX-01): Default page size (Auto/A4/Letter), Remove document info on save, Saved signatures (list, delete). Core rows Appearance, Support and rate, Help and about (no Haptics row: `haptics: false`): 6 rows. The backup export sheet (core) has a switch "Include saved signatures", off by default (SEC-27) | — |

## 7. Permissions and privacy

No runtime permissions. Document picking uses the system picker (Storage Access Framework / `UIDocumentPicker`);
saving uses the system save dialog (`FileSaver`); images use the photo picker.

- `network: false`. PDFium binaries are fetched **at build time** by `pdfium_dart`'s build hook from a pinned
  source with SHA-256 checks (`pdfium_archive_integrity.dart`); the app never downloads anything. The `http`
  package is in the dependency graph through pdfrx_engine and pdfium_dart's build hook; how that's contained is
  §8.7.
- Working copies of opened PDFs live in a core `WorkDir` session (`work/`, never backed up) under generated names
  (PLATFORM SEC-05: `content:` URIs only, sniffed type, size cap 500 MB). The session manifest (sources, page
  order, rotations, undo-stack top, outputs; JSON with `"v"`) lives in the same folder, not in prefs, so it never
  reaches a cloud backup (SEC-26). Deleted on Save-and-leave, Discard, or 24 h after the last change (UX-09).
- Saved signatures (opt-in): vector strokes JSON in app support storage (`signatures/`), included in device
  backups (they're user data the user chose to keep) and deletable from Settings. Typed-name signatures store the
  text and font id. The shareable JSON backup includes them only when "Include saved signatures" is switched on
  for that export (off by default), because that file gets passed around in chats and mail (SEC-27).
- No screenshot blocking (`FLAG_SECURE`) on any screen (Q3).
- Logs never contain file names, page text or passwords. Passwords are held in memory only for the session.
- **Store answers:** Data Not Collected; no data collected or shared. `PrivacyInfo.xcprivacy` generated by sync
  (PLATFORM SEC-06): UserDefaults CA92.1, FileTimestamp C617.1 (session expiry), DiskSpace E174.1 (`FreeSpace`).

## 8. Implementation plan

### 8.1 Architecture

```
lib/
  domain/
    models/  SourceDoc (id, displayName, pageCount, encrypted, sizeBytes), PageRef (sourceId, index, rotation),
             Workspace (List<PageRef> + sources), SplitPlan (sealed: EveryPage, EveryN, Ranges),
             RangeSpec parser ("1-3, 7" → indices, errors), SignatureStrokes (normalized points, width, colour),
             Placement (page, rect in PDF points), CompressPreset
    editing/  WorkspaceEditor built on serenity_core UndoableList<PageRef> (move, rotate, delete, insert)
    naming/   OutputNamer
    engine/   PdfEngine (app interface: open, render, pageText, composeToFile, stampStrokes, rasterCompress,
              estimateRasterCompress) + PdfDoc; no pdfrx types cross it
  data/
    services/  pdfium_engine.dart: PdfiumEngine implements PdfEngine; the ONLY file that imports
               `pdfrx_engine` (policy check). Static entry points (`PdfDocument.openFile`, `pdfrxInitialize`)
               sit behind a one-method port in `lib/data/services/native/pdfium_port.dart` (≤20 lines, no
               branches), the only path excluded from the unit coverage gate and covered by the emulator test
               (SE-05, DECISIONS-round1 #7 Q)
    repositories/  DocumentRepository (open/close sources via PdfEngine, thumbnail cache), ComposeRepository
                   (compose/extract/split via PdfEngine; images→PDF via kit serenity_pdf; writes to WorkDir),
                   SessionRepository (WorkDir manifest: restore, discard, 24 h expiry on Clock),
                   SignatureRepository (PrefKey index + files), SettingsRepository
  ui/ home/ grid/ split/ images_to_pdf/ compress/ signature/ preview/ result/ settings/
```

- PDF reading and editing go through the app's `PdfEngine` interface; only `PdfiumEngine` imports `pdfrx_engine`
  (ARC-66, DECISIONS-round1 #8). Writing PDFs from images uses kit `serenity_pdf.imagesToPdf` (pure Dart, `pdf`).
  If a second app ever needs to read PDFs, `PdfiumEngine` moves to a kit `serenity_pdfium` package unchanged.
- Thumbnails: `PdfDoc.render(page, width: 180*dpr)` on the engine's worker; LRU cache of ~150 tiles; cancelled
  when scrolled away.
- Process death (D22, UX-09, SEC-26): the workspace (source files in the `WorkDir` session + `List<PageRef>` +
  undo stack top + outputs) is written to the session manifest after each edit; the next cold start offers
  "Continue where you left off?" (Continue / Discard). Missing source files → "Your PDF was closed. Open it
  again." (sources are cache copies we own, so normally present). Passwords aren't persisted: an encrypted source
  asks again after process death. Tested with serenity_test `relaunch()` (PLATFORM SE-08).

### 8.2 Shared packages used

| Package | What it uses |
| --- | --- |
| `serenity_core` | Shell, settings, supporter (`isIdle` rule in §5), Commands, `PrefKey<T>`, `ShareService.shareFiles`, `JobRunner` (PLT-41), `UndoableList<T>` (PLT-50), `DocumentPicker` (PLT-9), `Clock` |
| `serenity_files` | `IncomingShare` (`application/pdf`, `image/*`), `PhotoPicker`, `FileSaver.saveAs` + `saveAllTo`, `FreeSpace`; core `WorkDir` sessions with manifest (PLATFORM round 3b) |
| `serenity_pdf` | `imagesToPdf(jpegs, PageLayout, File out)`, `PageLayout`, `PageSizeDefaults` (pure-Dart writer on `pdf`, DECISIONS-round1 #8). The PDFium engine is **not** in kit; it's `PdfiumEngine` in this app (§8.1) |
| `serenity_image` | images → JPEG conversion and metadata strip before embedding (`resize`, `stripMetadata`) |
| `serenity_ui` | W1 set, `ThumbnailGrid` (reorderable, move buttons), `ProgressPanel`, `OutputPanel`, `SegmentedControl`, `Stepper`, `EmptyState`, `ErrorState`, `SerenityDialog`, `SerenityToast`, `InlineTip`, `DraggableHandle`, `NudgePad` |

`SignaturePad` stays in this app (one user, PLATFORM §5 says so). The placement overlay with handles + nudge
buttons is built from kit `DraggableHandle` and `NudgePad` (W7 and W3 primitives with several users: pdf-tools, doc-scanner's
app-local `QuadEditor`, voice-recorder's trim), ARC-19.

### 8.3 Third-party packages

App-direct (DECISIONS-round1 #8; `platform.yaml` `app_direct_dependencies: {pdfrx_engine: [pdf-tools],
pdfium_flutter: [pdf-tools], pdfium_dart: [pdf-tools]}`, versions still pinned in the kit lock through `serenity_versions`):

| Package | Publisher | Licence | GMS/ML Kit/Firebase | Network | Notes |
| --- | --- | --- | --- | --- | --- |
| `pdfrx_engine` 0.11.0 | espresso3389.jp (verified) | MIT | no | `http` ^1.6.0 imported in `lib/src/pdfrx.dart` (`Pdfrx.createHttpClient`) and `lib/src/native/pdf_file_cache.dart` (the `openUri` range-request download path); nothing else (read in 0.11.0's source). Contained per §8.7 | Has a streaming `saveTo` writer with cancellation and `PdfPage.loadText()`, so `composeToFile` and `pageText` need no extra FFI. One maintainer: exit plan is a fork into the org (MIT) or our own FFI for the ~10 PDFium calls we use over `pdfium_dart`; listed in PLATFORM's risk register (ARC-11) |
| `pdfium_flutter` 0.4.4 / `pdfium_dart` 0.4.5 | espresso3389.jp (verified) | MIT; PDFium BSD-3 **(verify licence text in PDF-E1)** | no | `pdfium_dart` uses `http` only in its **build hook** (`hook/build.dart` → `lib/src/proxy_http_client.dart`, not exported) to download PDFium at build time with SHA-256 checks; the runtime library doesn't import it | Non-V8 (no JavaScript) PDFium archives; the pinned PDFium release is compared with the newest upstream monthly in PLT-54 and an out-of-band update ships when Chrome lists PDFium security fixes (SEC-10) |

Typed signatures need three OFL-1.1 handwriting fonts bundled in the app (≈50–150 KB each; candidates checked at
PDF-9; entries in `assets/ASSETS.yaml` with sha256, licence, author and source, NOTICE block generated by
`serenity_tool assets`, ARC-14). No other app-direct packages.

### 8.4 New shared code (kit)

| Where | What | Why shared |
| --- | --- | --- |
| `serenity_pdf` (pure Dart on `pdf`, DECISIONS-round1 #8) | `imagesToPdf(List<EncodedImage> jpegs, PageLayout, File out)` embedding JPEG bytes as-is (no re-encode **(verify in PLT-49)**); `PageLayout` (A4/Letter/fit, margins, orientation auto); `PageSizeDefaults.forRegion(countryCode)` (US, CA, MX, PH… → Letter; else A4) | doc-scanner (export, reorder rebuilds from page JPEGs), meds (report) |
| `serenity_core` | `DocumentPicker.pick(mimes, {multiple})` (wraps `file_selector`; PLT-9) | core import uses it; pdf-tools needs mime filters and multiple |
| `serenity_files` | iOS document types "Open in" handling without an App Group (CFBundleDocumentTypes + `application(_:open:)` forwarding to `IncomingShare`) | image-resizer, doc-scanner, qr get iOS intake before the share extension exists (smaller ask than PLATFORM Q4) |
| `serenity_files` + core | core `WorkDir` sessions with manifest + 24 h expiry (round 3b); `FileSaver.saveAllTo` (requested in image-resizer §8.4) | image-resizer, doc-scanner, voice-recorder |
| `serenity_core` | `UndoableList<T>` (apply/undo/redo of move/insert/remove/replace, bounded stack, change stream) | doc-scanner pages, habits/meds reordering |
| `serenity_ui` | `DraggableHandle` (PLT-39), `NudgePad` (PLT-22c, round 3b) | doc-scanner, voice-recorder |

**App code that was kit in round 1** (moves here under DECISIONS-round1 #8; same interface, now
`lib/domain/engine/pdf_engine.dart` + `lib/data/services/pdfium_engine.dart`):

| What | Notes |
| --- | --- |
| `open(PickedFile, {password})`, `PdfDoc` (`pageCount`, `pageSize`, `isEncrypted`, `hasDigitalSignature`, `info`, `render(page, width)`, **`pageText(page)`** via `PdfPage.loadText()`) | `pageText` is the text oracle for F16 (SE-80); file cap 500 MB checked before open |
| `composeToFile(List<PageRef>, File out, {bool stripInfo})` | merge/split/reorder/delete/rotate, streamed to disk with pdfrx_engine `saveTo` (chunked writer, cancellation token); peak *native* memory for a 150 MB file is measured in PDF-E1 **(verify: the doc comment says PDFium finishes encoding before the first chunk)** |
| `stampStrokes(doc, page, SignatureStrokes, Rect, colour)` | vector paths with PDFium path objects (`FPDFPageObj_CreateNewPath`, `FPDFPath_MoveTo/LineTo/BezierTo`, stroke colour/width, `FPDFPage_InsertObject`, `FPDFPage_GenerateContent`) through `pdfium_dart` bindings; fallback: raster stamp of that page only |
| `rasterCompress(doc, File out, {dpi, quality})` + `estimateRasterCompress(samplePages: 3)` | to a file |

### 8.5 Platform-specific code

None in the app beyond what `serenity_tool sync` generates from `serenity.yaml`:
`files.incoming: [application/pdf, image/*]`, Android `VIEW` intent filter for PDFs (`files.open_with:
[application/pdf]`, a PLATFORM round 2 key) and iOS `CFBundleDocumentTypes` for `com.adobe.pdf`. PDFium's native
library comes from `pdfium_flutter` (build hook + SwiftPM/XCFramework with a pinned checksum), not from app code.
This app ships no `gal` code on iOS (no Photos-add usage key; ARC-13 compile switch).

### 8.6 Data model

No database. Settings are `PrefKey`s (DECISIONS-round1 #12): `pdftools.v1.defaultPageSize`,
`pdftools.v1.stripInfo`, `pdftools.v1.signatures` (index of saved signature files), `pdftools.v1.openWithTipClosed`;
each with a contract test. The workspace is **not** a pref: it's the `WorkDir` session manifest (§7). Saved
signatures: `signatures/<id>.json` `{"v":1, kind: strokes|typed, strokes:[[x,y,t]...], width, fontId?, text?}` with a
frozen fixture per released `v` (DECISIONS-round1 #13). Export/import (D24): saved signatures go in the core envelope
(`data: {signatures: [...]}`) only when "Include saved signatures" is on for that export; documents are the user's
own files. The importer validates each signature (≤5,000 points, coordinates 0–1, width 0.5–20, known font id,
text ≤100 chars) before the preview.

### 8.7 Network surface: the `http` exception (DECISIONS-round1 #8, ANTI 19)

ANTI 19 says CI fails on HTTP client dependencies. `http` reaches this app two ways: `pdfrx_engine` imports it for
`PdfDocument.openUri` (range-request download, `pdf_file_cache.dart`) and the `Pdfrx.createHttpClient` hook, and
`pdfium_dart` imports it only in its build hook. Options considered:

| Option | Cost | Verdict |
| --- | --- | --- |
| **A. Documented exception + CI allowlist + banned entry points** | one `platform.yaml` entry and checks we need anyway (PLATFORM SEC-09) | **Proposed** |
| B. Fork/patch pdfrx_engine to drop `http` | 3 files patched, then a merge on every upstream release (0.x, frequent) for one nightly agent; a fork also falls off the 12-month and verified-publisher checks, and we'd carry PDFium pin updates ourselves (SEC-10) | Fallback only (below) |
| C. Wait for upstream to make `http` optional | not in our control | Pursued in parallel: one upstream issue/PR proposing `openUri` in a separate library so `http` becomes optional; if merged, drop the exception |

What A means, concretely:
1. **`platform.yaml`** gains a `network_dependency_exceptions:` entry (PLATFORM §3.1 schema, round 3b): `package: http`, `via: [pdfrx_engine,
   pdfium_dart]`, `apps: [pdf-tools]`, `importers` (the three known files), `reason`, `adr`, `review_by` (12 months, or the
   next pdfrx_engine minor); `PdfDocument.openUri`, `pdfDocumentFromUri` and `Pdfrx.createHttpClient` sit in the
   global `banned_entry_points` list. `serenity_tool check`
   fails if `http` appears in the lock through any other package, or in any other app's resolved graph. Editing the
   entry is a code-owner path (DECISIONS-round1 #11).
2. **Static checks (policy, every PR):** no file in `lib/` imports `package:http` or `dart:io` `HttpClient`/
   `Socket`/`WebSocket`; only `lib/data/services/pdfium_engine.dart` imports `pdfrx_engine`; none of the banned
   entry points is referenced anywhere in `lib/`.
3. **Upstream surface check (monthly upgrade, PLT-54, and every kit bump that moves pdfrx_engine):**
   `serenity_tool` greps the resolved `pdfrx_engine` and `pdfium_dart` sources for (a) `package:http` importers and
   (b) `dart:io` network classes: `HttpClient`, `HttpClient(`, `Socket`, `RawSocket`, `SecureSocket`, `WebSocket`
   (SEC-29). Each is a fixed set: (a) must equal the two known runtime files plus the build hook, (b) must stay empty
   outside the build hook. Any difference fails the check, so a new network path upstream can't arrive silently
   (lockdiff, PLATFORM SEC-04, labels it for the maintainer's review). This check proves where network code
   *is*; check 4 proves whether it *ships*.
4. **Release-build tree-shaking check (SEC-29; PLATFORM PLT-49c, required for any app with a
   `network_dependency_exceptions` entry):** a separate step in `build-android.yml` runs
   `flutter build apk --release --target-platform android-arm64 --analyze-size` (its own step, because
   `--analyze-size` can't share `--split-debug-info` with the release build; exact flags verified in PDF-E0) and
   fails if the code-size JSON lists any `package:http/` library at all, or any `dart:_http` / `dart:io` HTTP/socket
   library or class beyond the **control baseline**: what the unmodified template app retains at the same Flutter
   version (kit's `tree-shake-baseline.json`, recorded in PLATFORM PLT-49c and regenerated in the kit PR that bumps
   Flutter; round-3 review SE-119, moved to kit in round 4), so code every
   Flutter release build keeps can't make this check, or PDF-E0, fail for the wrong reason. Dart AOT tree-shaking keeps the same code on iOS and Android here (both use pdfrx_engine's native path, not
   the web one), so this one Linux check covers the iOS build too. What CI proves is exactly this: **the release
   build contains no `package:http` code and no HTTP/socket code beyond what a plain Flutter app keeps (it is
   tree-shaken out), and CI fails if an upgrade changes that.** On top of it,
   Android release has no `INTERNET` permission (aapt2 permission diff in `build-android.yml`), so even retained
   code would fail at the OS there; iOS has no such switch and relies on this check.
5. **Fallback to B** when check 4 fails (some `http` code, or socket code beyond the template baseline, is retained
   in the release build), when check 3
   shows a new network importer that can't be shown unreachable, or when either check can't be kept green. That
   switch is an ADR (`0003-pdfrx-fork.md`) and a maintainer question; nightly runs don't make it. PDF-E0 runs check 4
   once before any app code, after the same step on the unmodified template app as the control: if `http` is
   retained beyond that baseline even then, option A's premise is false and the fallback-B ADR
   goes to the maintainer before PDF-1 starts.

## 9. Risks and unknowns

1. **Vector signature stamping via raw PDFium bindings** (PDF-E0 spike). If paths fail, raster-stamp that page
   (text on that page becomes non-selectable; the UI says so for that page only).
2. **Memory with big PDFs:** pdfrx_engine 0.11.0's `saveTo` streams chunks to a writer, but its doc comment says
   PDFium finishes encoding before the first chunk, so native peak memory may still be the file size. PDF-E0
   measures a 150 MB save on the reference phone; if it's killed, `PdfiumEngine` calls `FPDF_SaveAsCopy` with our
   own `FPDF_FILEWRITE` through `pdfium_dart` (~60 lines).
3. **Compression honesty:** raster compression wrecks text PDFs. We show the warning every time and recommend
   Medium. True object-level image recompression (keep text, recompress embedded images) isn't available in
   PDFium's public API; later research item.
4. **PDFium build-time download** is a supply-chain point: pinned version + SHA-256 (`pdfium_dart`); CI fails if
   the checksum changes or an archive name contains `-v8` (JavaScript build). PDFium security fixes reach us only
   when `pdfium_dart` bumps its pin: tracked monthly (SEC-10, PLT-54).
4a. **`http` in the graph:** contained per §8.7. Risk is upstream adding a network path or making existing `http`
   code reachable from paths we call; the release-build tree-shaking check (§8.7 item 4) fails on the second, the
   widened surface check (item 3) on the first.
5. **Malicious PDFs** (CODE-4): PDFium is the same engine Chrome uses and is fuzzed heavily, but we still: never
   execute JavaScript (non-V8 PDFium archives, checked by name in CI), cap opened file size at 500 MB,
   render on a worker, and catch engine errors per page.
6. **Legal perception of signatures:** mitigated by F17 and store copy; reviewed by the critic.
7. **Existing digital signatures and forms:** editing pages drops them; warning covers signatures; form fields on
   kept pages are preserved as-is by PDFium page import **(verify)**.

## 10. Plan items

Prerequisites: PLT-23/PLT-26 (files), PLT-38 (`FreeSpace`), PLT-39 (`DraggableHandle`), PLT-22c (`NudgePad`, round 3b), PLT-40/PLT-41 (image, `JobRunner`,
`OutputPanel`, `ThumbnailGrid`), PLT-49 reshaped (kit `serenity_pdf` writer on `pdf`: `imagesToPdf`, `PageLayout`, `PageSizeDefaults`),
PLT-50 (`UndoableList`, iOS open-in), `WorkDir` sessions + `FileSaver.saveAllTo`, and the `network_dependency_exceptions` check in `serenity_tool` (PLT-49c)
(all requested of PLATFORM). PLT-51 and the PDFium parts of PLT-49 move into this app as PDF-E0…E2.

Rules for every item (SE-81, X1): each item adds its strings in en, pt (Brazilian) and es (neutral Latin American)
in the same PR (DECISIONS-round1 #6); each feature item's "done when" includes the AC tests for its features. The
repo is created when PDF-1 starts (ARC-23).

| Id | Item | Done when |
| --- | --- | --- |
| PDF-K2 | (= PLATFORM PLT-50) kit: `UndoableList` (core), iOS open-in (files); `DocumentPicker` is in core since PLT-9, `DraggableHandle` in ui since PLT-39, `NudgePad` since PLT-22c | tests, goldens |
| PDF-E0 | Spike (was PLT-49's signature spike): vector stroke stamping through `pdfium_dart`; 150 MB `saveTo` peak memory on the reference phone; whether PDFium loads under host `flutter test` on ubuntu (pinned, cached, no runtime download); the §8.7 item 4 `--analyze-size` step (flags verified) run first on the unmodified template app as the control baseline (round-3 review SE-119; the JSON's `dart:_http`/socket nodes are recorded for PLATFORM PLT-49c's kit `tree-shake-baseline.json`), then on a scratch app that calls `openFile`/`openData`, render, `saveTo` and `loadText` | ADR `0002-pdf-engine.md` with numbers, including the code-size result: no `package:http/` code retained and no `dart:_http`/socket code beyond the template baseline. If more is retained, PDF-E0 ends with the fallback-B ADR (`0003-pdfrx-fork.md`) as a maintainer question, and PDF-1 waits for the answer (SEC-29) |
| PDF-1 | App from template, `serenity.yaml` (incoming pdf/images, open-with pdf, `haptics: false`), `platform.yaml` `network_dependency_exceptions` + `app_direct_dependencies` entries (code-owner review), fixtures folder + `tool/fixtures/README.md` + ASSETS.yaml | green CI incl. the §8.7 checks and the release-build tree-shaking check (item 4); a scratch commit importing `package:http` turns CI red; a scratch commit calling `Pdfrx.createHttpClient` turns both the policy check and the tree-shaking check red |
| PDF-E1 | `PdfEngine` interface + `PdfiumEngine`: open (500 MB cap, password), render, flags, info, `pageText`, `composeToFile` via `saveTo` (+ own file writer if PDF-E0 says so); `pdfium_port.dart`; `FakePdfEngine` | round-trip tests on fixtures (order, rotation, 300 pages); `pageText` fixture test; port covered by the emulator test |
| PDF-2 | Domain: Workspace editor, RangeSpec parser, SplitPlan, naming | 100% |
| PDF-3 | Open + intake + password sheet + session restore (F1, F2, F13, F10 restore part) | F1/F2/F13 AC tests; integration test with encrypted and broken fixtures; `relaunch()` restore test |
| PDF-4 | Page grid + selection + preview (F3, F4, F14) | F3/F4/F14 AC tests; goldens; 300-page scroll perf logged as a device row |
| PDF-5 | Reorder/rotate/delete with undo (F5–F7), bottom bar with More | F5–F7 AC tests through `composeToFile` output; goldens at 320 dp in pt/es |
| PDF-6 | Merge, extract, split, save incl. save-all-to-folder (F8–F10) | F8–F10 AC tests; output round-trips |
| PDF-7 | Images to PDF on kit `imagesToPdf` (F11) | F11 AC tests; page count/size tests; EXIF stripped from embedded JPEGs; 100-image cap |
| PDF-8 | MVP polish: a11y (drag alternatives), supporter slot (`isIdle`), native review of pt/es wording, store listing, pseudo-locale screenshots, session expiry checks | DELIGHT pass; `test-build` APK |
| PDF-9 | Signature create (F15) incl. fonts in ASSETS.yaml | F15 AC tests; NOTICE block regenerated |
| PDF-E2 | (was PLT-51) `PdfiumEngine.stampStrokes` (per PDF-E0) + `rasterCompress` to file + estimate | render-compare tests; `pageText` unchanged after stamping |
| PDF-10 | Signature place + honesty notices (F16, F17) | F16/F17 AC tests; render-compare test; copy reviewed against §5 |
| PDF-11a | Compress (F12) | F12 AC tests incl. "not smaller" |
| PDF-11b | Document info + "Remove document info on save" (F19); export switch "Include saved signatures" | F19 AC test; export without signatures by default |
| PDF-12 | 1.0 release PR: large-file device check (F18, 150 MB), checklists, store answers | release checklist done; F18 device row logged |

## 11. Questions for the maintainer

1. **Signature wording: "Add your signature (a picture of it)" with the permanent line "not a certified digital
   signature"?** Recommended: yes. Plain, accurate, and keeps us clear of e-signature claims in store review.
2. **No "recent files" list in v1?** Recommended: none. A recents list keeps references to private documents and
   needs persisted URI permissions; reopening via the picker or "Open with" is fast.
3. **No screenshot blocking (`FLAG_SECURE`) for open documents?** Recommended: none. The documents are the user's
   own, screenshots are a feature, and blocking them also blocks screen sharing when someone helps the user.
4. **Compress as a 1.0 feature (not MVP), since it's lossy and needs careful copy?** Recommended: yes; MVP is
   organize/merge/split/images-to-PDF.
5. **Ship pdf-tools with `http` in its dependency graph as a documented, CI-checked exception to ANTI 19 (§8.7,
   option A), instead of maintaining a fork of pdfrx_engine?** Recommended: yes. The only importers are the
   `openUri` download path and a build hook, and the app never references them (CI-checked). CI proves the release
   build contains no `http` code (tree-shaken), and fails if an upgrade changes that; this covers iOS too. Android
   release also has no INTERNET permission. The monthly check fails if upstream adds a new `http` importer or any
   `dart:io` socket/HTTP class. If PDF-E0 finds `http` code retained beyond what a plain Flutter app keeps, this question comes back to you as the fork
   ADR before PDF-1. A fork would cost a merge on every upstream release for one nightly agent and loses
   verified-publisher and PDFium pin tracking.

Shared questions (supporter prompt, pt/es variants, thin-adapter coverage, gate paths) are asked once in
DECISIONS-round1, not here.
