# Round 1 resolution: qr, voice-recorder, image-resizer, pdf-tools, doc-scanner

Author: spec writer for the camera/files/media group · 2026-12-25 · Inputs: the four round-1 reviews,
[DECISIONS-round1.md](DECISIONS-round1.md), `specs/PLATFORM.md` (draft v2, being revised in parallel; package names
followed as of 21:58). Specs edited: [qr](../../specs/qr.md), [voice-recorder](../../specs/voice-recorder.md),
[image-resizer](../../specs/image-resizer.md), [pdf-tools](../../specs/pdf-tools.md),
[doc-scanner](../../specs/doc-scanner.md); each is now "draft v2" and links here.

Facts checked while resolving (Dec 25, local package sources in `/tmp/pkgs`): `pdfrx_engine` 0.11.0 imports
`package:http` only in `lib/src/pdfrx.dart` (`Pdfrx.createHttpClient`) and `lib/src/native/pdf_file_cache.dart`
(the `openUri` download path), and has a chunked, cancellable `saveTo` writer and `PdfPage.loadText()`;
`pdfium_dart` 0.4.5 imports `http` only from its build hook (`hook/build.dart` → `lib/src/proxy_http_client.dart`,
not exported); `flutter_foreground_task` 11.0.3's manifest declares `FOREGROUND_SERVICE`, `WAKE_LOCK`,
`RECEIVE_BOOT_COMPLETED`, `POST_NOTIFICATIONS`, an exported `RebootReceiver` and a `RestartReceiver`.

## Findings on these specs

| finding id | spec | decision | what changed or why |
| --- | --- | --- | --- |
| UX-26 (blocker) | qr | fixed | §2 path, §6 Scan state "Permission not asked yet", §7 camera row, F12 AC: `PermissionCard` "Scan codes with your camera" + **Start scanning**; Scan a photo / Make a code visible; dialog only after the tap; later launches open live; AC "no `request` call after cold launch + 2 s". Old Q1 removed (DECISIONS #2). |
| UX-27 | qr | fixed | F15 rewritten: no History tab while off; on adds it; off with saved scans asks "Delete your 42 saved scans?" / "Delete scans" / "Keep scans"; kept scans hidden, back when re-enabled; nothing recorded while off. §6 Settings states the dialog. |
| UX-28 | qr | fixed | F2: one polite announcement "QR code found: Link, example dot com", focus to sheet title, back to scanner on close; §4 delight note no longer says "live region". |
| UX-41 | voice-recorder | fixed | F16 + §6 Trim: "Replace original" / "Keep original". |
| UX-42 | voice-recorder | fixed | F21 and §6 Settings list "Recording controls in notifications"; §7 row uses the same name. |
| UX-43 | image-resizer | fixed | F10: one file → save dialog; several → one folder picker (`FileSaver.saveAllTo`), progress, clash-safe names. Requested of PLATFORM (below); also used by voice-recorder F19, pdf-tools split, doc-scanner F9. |
| UX-44 | image-resizer | fixed | §6 Result + F18: Back returns to Edit with outputs kept; deleted on Start over, new pick, Discard or 24 h. |
| UX-45 | image-resizer | fixed | §6 Edit: "More options · JPEG · 85%" row expands in place (format chips, quality, Keep original file names). |
| UX-46 | image-resizer | fixed | F5: "100%" toggle button besides pinch. |
| UX-56 | pdf-tools | fixed | F6 + §6 grid: Rotate cycles right (Rotate left in its menu), Move, Delete, More (Extract). Goldens at 320 dp pt/es in PDF-5. |
| UX-60 (blocker) | doc-scanner | fixed | §2 path, §6 Camera state, §7 row, F13 AC, navigation note: `PermissionCard` "Scan paper with your camera" + **Start scanning**, Import photos visible; old Q1 removed. |
| UX-61 | doc-scanner | fixed | F18: off applies to new pages; with saved originals asks "Delete originals of 38 pages (frees 72 MB)?" / "Delete originals" / "Keep them". |
| UX-01 (cross) | all five | fixed | Settings rows per DECISIONS #1 and the UX-01 table: qr 2 app rows (Vibrate and Rare formats cut; format set fixed by QR-0 ADR), voice-recorder 5, image-resizer 2 (default format/quality cut, last used remembered; "Keep date taken" also mirrored in Edit as the same value), pdf-tools 3, doc-scanner 4 (default quality/filter cut). Each spec states the total with core rows (6–9, D15). |
| UX-02 (cross) | all five | fixed | Each spec states its `isIdle` rule and slot from the UX-02 table, one-session rule (DECISIONS #3). |
| UX-03 (cross) | all five | fixed | Settings is the trailing app-bar gear on every top-level screen (translucent top bar on full-bleed camera screens in qr and doc-scanner). |
| UX-04 (cross) | qr | fixed | Vibrate row removed; F20 uses core Haptics only. |
| UX-05 (cross) | qr, image-resizer, pdf-tools, doc-scanner | fixed | qr Create type → chips in a `Wrap`; image-resizer format → chips; 3-option controls (resize mode, page size) note the vertical-radio fallback; doc-scanner filters and target sizes → chips. |
| UX-06 / DECISIONS #4 (cross) | all five | fixed | Undo toasts use the platform accessibility timeout and stay while a screen reader is on. "Recently deleted" for 30 days added to voice-recorder (F9, schema `deleted_at`) and doc-scanner (F11, `deletedAt` in `scan.json`). qr history keeps Undo + confirm only: it isn't on decision 4's list and is opt-in, re-creatable scan data. pdf-tools page deletes are also on the 50-step undo stack. |
| UX-07 (cross) | voice-recorder, doc-scanner | fixed | voice-recorder F3 follows the `BigReadout` standard (focus reads value, Announce button with a screen reader, state changes announced once, no live region, no "Announce changes" row). doc-scanner overlay badge announced at most once per 2 s. |
| UX-08 / DECISIONS #5 (cross) | voice-recorder, doc-scanner | fixed | New voice-recorder F22 and doc-scanner F19: "Not on this phone (N)" group with "Remove from list", never the damaged-file error; one-time `InlineTip` before any loss. Q4 / Q2 updated. |
| UX-09 (cross) | image-resizer, pdf-tools, doc-scanner | fixed | image-resizer F18, pdf-tools F10/§8.1: `WorkDir` session manifest, "Continue where you left off?" Continue / Discard, sessions end on Start over / Save-and-leave / Discard / 24 h. Anti-feature "never keep copies after leaving" reworded to the 24 h rule. doc-scanner exports use the same 24 h fallback. Needs PLATFORM `WorkDir` change (below). |
| UX-10 (cross) | all five | fixed | `haptics: true` in qr, voice-recorder, doc-scanner; `false` in image-resizer and pdf-tools (no Haptics row). |
| SE-40 | qr | fixed | §8.1: open result sheet restored with Flutter state restoration (`RestorableString` payload + format), never prefs or backups; `restartAndRestore` test in QR-8; §7 privacy line. |
| SE-41 | qr | fixed | §10 rule: each item ships en/pt/es; QR-8 keeps only native wording review + listing. |
| SE-42 | qr | fixed | `BarcodeEngine` deleted; repositories take kit `BarcodeReader`/`BarcodeWriter`; `Payload` = `KitPayload(BarcodeContent)` \| `PixPayload` \| `ProductPayload`. |
| SE-43 | qr | fixed | §8.3 no longer claims flutter_zxing parses Pix; `PixParser` stays in the app. |
| SE-44 | qr | fixed | §8.7: `LIKE ? ESCAPE '\'` with escaping; tests "100%" and "a_b". |
| SE-45 | qr | fixed | `ScanRepository` takes `Clock`; F2 AC has the 2 s window table test. |
| SE-46 | qr | fixed | Every feature item's done-when names its Fn AC tests. |
| SE-71 | voice-recorder | fixed | §8.1 corrects the claim: the FGS keeps the process, not the main engine's Dart. VR-0 adds the "Don't keep activities" 2-minute test; ADR chooses cached `FlutterEngine` or native ADTS writer in `serenity_mic` if it fails. §9 risk 1(d). |
| SE-72 | voice-recorder | fixed | §10 rule en/pt/es per item; VR-8 = presets + settings + polish. |
| SE-73 | voice-recorder | fixed | F6: lazy-builder widget test; 60 fps is a device row. |
| SE-74 | voice-recorder | fixed | `domain/use_cases/recording_session.dart` orchestrates; repositories single-purpose. |
| SE-75 | voice-recorder | fixed | F13: `FreeSpace` checked every 10 s of `Clock` time; VM test crossing 200/50 MB. |
| SE-76 | image-resizer | fixed | §4 preamble: HEIC/WebP fixtures committed (offline tools listed, ASSETS.yaml); native encode/decode ACs on the emulator. |
| SE-77 | image-resizer | fixed | §10 rule en/pt/es per item; IR-8 = polish. |
| SE-78 | image-resizer | fixed | F13: resize decodes natively; `image` reads headers only above 12 MP; header-only fixtures; peak memory a device row. |
| SE-79 | image-resizer | fixed | Presets removed from IR-4 (IR-9). exiftool runs in IR-0 only; expected tag tables committed (no apt step in CI). |
| SE-80 | pdf-tools | fixed | F16: `pageText` before/after stamping equal; `pageText` lives on the app's `PdfiumEngine` (`PdfPage.loadText()`). |
| SE-81 | pdf-tools | fixed | §10 rule en/pt/es per item. |
| SE-82 | pdf-tools | fixed | `composeToFile`, `imagesToPdf` everywhere; `compose`/`fromJpegs` gone. |
| SE-83 | pdf-tools | fixed | §4 preamble: encrypted/signed fixtures made offline (qpdf; a signing tool such as pyHanko), committed with sha256 in ASSETS.yaml; never generated in tests. |
| SE-84 | pdf-tools | fixed | PDF-11a compress, PDF-11b document info; F18 device check in PDF-12. |
| SE-106 | doc-scanner | fixed | DS-2a/2b/2c. |
| SE-107 | doc-scanner | fixed | DS-10a/10b/10c. |
| SE-108 | doc-scanner | fixed | §10 rule en/pt/es per item; DS-9 = polish. |
| SE-109 | doc-scanner | fixed | Kit `StreamWorker` + `InlineStreamWorker` in tests; one drop-policy test (DS-2c). |
| SE-110 | doc-scanner | fixed | Volume-key shutter moved to Later; F2 covers the on-screen shutter only. |
| SE-01 / DECISIONS #7 (cross) | qr, voice-recorder, doc-scanner, pdf-tools | fixed | `CameraService`, `AudioEngineFactory`, `DatabaseOpener` injected; pdf-tools' static PDFium entry points behind a ≤20-line port (`pdfium_port.dart`) covered by the emulator test. |
| SE-03 / SE-112 (cross) | all five | fixed | VMs and use cases with time behaviour take `Clock` (debounce, idle hook, free-space checks, 30-day purge, 24 h session expiry, quad stability). |
| SE-05 / SE-06 (cross) | pdf-tools, voice-recorder | fixed | pdf-tools PDF-E0 checks whether PDFium loads under host `flutter test` (pinned, cached) and otherwise runs real-engine tests on the emulator; voice-recorder's FGS behind a port. |
| SE-08 (cross) | qr, image-resizer, pdf-tools, doc-scanner | fixed | Process-death ACs name `restartAndRestore` (qr) or serenity_test `relaunch()`. |
| SE-10 (cross) | voice-recorder | fixed (pending PLATFORM) | §8.2/§8.5: one kit session owner, `record` policy while recording, `playback` in the player; VR-0 pins the order until PLATFORM settles it. Request below. |
| SE-11 (cross) | pdf-tools | fixed | Text oracle is `PdfiumEngine.pageText` in the app (PDFium no longer in kit). meds' oracle needs another route: noted for PLATFORM. |
| SE-15 (cross) | voice-recorder, image-resizer, pdf-tools, doc-scanner | fixed | `FreeSpace.bytesAvailable` (injected) replaces `Storage.freeBytes` in all four. |
| SE X6 (cross) | qr | fixed | QR-9: Dart-side AC tests on a fake channel; native code kept to intent building, logged device check. |
| SE X7 (cross) | doc-scanner | fixed | See SE-106/107. |
| SEC-15 | qr | fixed | F3 + §8.4 phone/SMS rules: service codes (`* # , ; p w`, after percent-decoding) → danger line, Copy only, no-launch test; short SMS ≤6 digits → caution (DECISIONS #14). |
| SEC-16 | qr | fixed | Same fix as SE-40 (state restoration, not prefs). |
| SEC-17 | qr | fixed | F6: `ClipboardService.copy(…, sensitive: true)` for Wi-Fi passwords and raw `WIFI:` payloads. Needs PLATFORM SEC-11 (below). |
| SEC-22 | image-resizer | fixed | F14 moved to MVP: default names `photo-<n>-<W>x<H>.<ext>` when info removal is on and date not kept; "Keep original file names" switch (off) lives under Edit's More options rather than the output panel, because names are fixed before processing; AC with the four camera-style names (no 8-digit run). |
| SEC-26 | pdf-tools | fixed | Workspace state moved from `pdf.workspace.v1` prefs into the `WorkDir` session manifest (cache, never backed up); same change serves UX-09. |
| SEC-27 | pdf-tools | fixed | Export sheet switch "Include saved signatures", off by default; device backups unchanged. PDF-11b. |
| SEC-05 (cross) | qr, image-resizer, pdf-tools, doc-scanner | fixed | §7 of each: intake copies `content:` URIs into a `WorkDir` session under generated names, sniffed type, display name only as a label, per-app size cap. |
| SEC-06 (cross) | all five | fixed | "(verify)" privacy-manifest lines replaced: generated by sync from the capability table, with the reason codes each app needs. |
| SEC-09 (cross) | qr, pdf-tools | fixed | Banned entry points named: `readBarcodeImageUrl` (qr §8.3), `PdfDocument.openUri`, `pdfDocumentFromUri`, `Pdfrx.createHttpClient` (pdf-tools §8.7). |
| SEC-10 (cross) | pdf-tools | fixed | §8.3/§9: monthly PDFium pin check in PLT-54, out-of-band update on Chrome PDFium security fixes, CI fails on `-v8` archives. |
| SEC-11 (cross) | qr | fixed | Uses `copy(sensitive:)`; request below. |
| SEC-12 (cross) | qr, pdf-tools | fixed differently | No `KeyValueStore.session()` needed by these specs: qr uses OS state restoration, pdf-tools the cache-only session manifest. Both keep scanned content and document paths out of backups. |
| SEC-14 (cross) | qr, image-resizer, doc-scanner | fixed | qr F8 and doc-scanner F10 rely on kit header check (>100 MP refused, barcode decode downsampled to ≤4,096 px); image-resizer F13 cites the kit rule. Request below. |
| ARC-37 | qr | fixed | Same as SE-42. |
| ARC-38 | qr | fixed | Same as SE-42. |
| ARC-39 | qr | fixed | `PrefKey` `qr.v1.historyEnabled`, `qr.v1.beep` (format `<app>.v1.<name>` per DECISIONS #12, which overrides ARC-06's `<app>.<name>.v1`); `PixelBuffer` → `LumaFrame`; `qr.pendingResult` gone. |
| ARC-53 | voice-recorder | fixed | `voicerecorder.v1.*` `PrefKey`s with contract tests. |
| ARC-54 | voice-recorder | fixed | ADR `0003-microphone-fgs.md` in VR-1 (why the plugin, fallback ~150-line native FGS like steps); risk-register request. |
| ARC-55 | image-resizer | fixed | `TargetSizeSearch` removed from the app tree; `SizePlanner` calls kit `estimateSize`/`resize(targetBytes:)`. |
| ARC-56 | image-resizer | fixed | `imageresizer.v1.*` `PrefKey`s; version in the key, not the JSON. |
| ARC-66 | pdf-tools | fixed | `PdfiumEngine implements PdfEngine` in `lib/data/services/`, the only importer of `pdfrx_engine`; PLT-49 PDFium parts and PLT-51 become PDF-E0/E1/E2; Images to PDF uses kit `imagesToPdf`. |
| ARC-70 | doc-scanner | fixed | Kit `StreamWorker<LumaFrame, QuadCandidate?>` with `dropWhileBusy`; app supplies the `WorkerStep`. |
| ARC-71 | doc-scanner | fixed | Kit pure-Dart `imagesToPdf`; reorder rebuilds from page JPEGs; no PDFium binary; `composeToFile` dropped. |
| ARC-06 / DECISIONS #12 (cross) | all five | fixed | Every pref is a `PrefKey` `<app>.v1.<name>` with a contract test; no raw string keys. |
| ARC-07 (cross) | doc-scanner | fixed | See ARC-70. |
| ARC-10 / DECISIONS #8 (cross) | pdf-tools, doc-scanner | fixed | See ARC-66/71 and the `http` proposal below. |
| ARC-11 (cross) | qr, voice-recorder, pdf-tools | fixed (register is PLATFORM's) | Exit plans stated for flutter_zxing (fork), flutter_foreground_task (native FGS), just_audio (12-month date 2027-06-29), pdfrx_engine/pdfium_dart (fork or own FFI). Request below. |
| ARC-12 (cross) | voice-recorder | fixed | §7: FGS permissions derived from `foreground_services: [microphone]`; only `WAKE_LOCK`, `POST_NOTIFICATIONS` (plugin-declared, implied by no key) listed; `ios.background_modes: [audio]` explicit because the app doesn't set `audio.background`; plugin receivers/permission removed via `android.remove`. Request below. |
| ARC-13 (cross) | voice-recorder, pdf-tools | fixed (switch is PLATFORM's) | Both ship no `gal` iOS code (no Photos-add usage key). |
| ARC-14 (cross) | image-resizer, pdf-tools | fixed | HEIC/WebP and PDF fixtures and the three OFL fonts recorded in `assets/ASSETS.yaml`; NOTICE block generated. |
| ARC-19 (cross) | voice-recorder, doc-scanner, pdf-tools | fixed | `WaveformView`, `RecordButton` → voice-recorder `lib/ui/core/`; `QuadEditor` → doc-scanner `lib/ui/core/`; all built from kit `DraggableHandle`/`NudgePad` (three users). Request below. |
| ARC-22 (cross) | all five | fixed | Polish items include pseudo-locale screenshots. |
| ARC-23 (cross) | all five | fixed | Each §10 says the repo is created when the app's first item starts. |
| DECISIONS #6 | all five | applied | en/pt-BR/es (neutral LatAm) in every item's PR. |
| DECISIONS #13 | all five | applied | Export envelopes, signature JSON, `scan.json`, `WorkDir` manifests carry `"v"` with frozen fixtures; importers validate value ranges before the preview (SEC-07 spirit). |
| DECISIONS #9, #10, #11, #15 | — | n/a | No app-level change needed in these specs (test APK, kit releases, gate paths, app lock). pdf-tools' `network_exceptions` entry is a code-owner path under #11. |

No finding was disputed outright. Two were fixed in a different place than suggested (SEC-12, SEC-22's switch
location), with the reason in the table.

## Decision 8 proposal: pdf-tools and pdfrx_engine's `http` dependency

**Proposed: option A, a documented exception with a CI allowlist and banned entry points** (pdf-tools §8.7, maintainer
question pdf-tools Q5, recommended yes). Not a fork, because pdfrx_engine is a fast-moving 0.x package and a fork
means a merge on every upstream release for one nightly agent, plus losing the verified-publisher and 12-month
checks and carrying PDFium pin updates (SEC-10) ourselves. Contents:
1. `platform.yaml` `network_exceptions: [{package: http, via: [pdfrx_engine, pdfium_dart], apps: [pdf-tools],
   banned_entry_points: [PdfDocument.openUri, pdfDocumentFromUri, Pdfrx.createHttpClient], reason, review_by}]`;
   `serenity_tool check` fails if `http` reaches any other app or arrives through any other package. Code-owner path.
2. Policy on every PR: no `package:http`/`HttpClient`/`Socket` import in `lib/`; only `pdfium_engine.dart` imports
   pdfrx_engine; no banned entry point referenced.
3. Upstream surface check in PLT-54 and on any bump that moves pdfrx_engine: the set of `package:http` importers in
   the resolved pdfrx_engine/pdfium_dart sources must equal the known three files; a change fails and is labelled
   for the maintainer.
4. Android release has no `INTERNET` (aapt2 diff); on iOS the guarantee rests on 2–3.
5. In parallel, an upstream issue/PR to move `openUri` into a separate library so `http` becomes optional; switch to
   a fork (ADR + maintainer question) only if upstream calls `http` from a path we use.

## Requests for PLATFORM

1. **`serenity_pdf` reshape (DECISIONS #8):** pure-Dart writer on `pdf`: `imagesToPdf(List<EncodedImage> jpegs,
   PageLayout, File out)` (JPEG bytes embedded as-is, verify in PLT-49; note the writer holds images in memory, so
   apps cap pages: pdf-tools 100), `PageLayout`, `PageSizeDefaults.forRegion`. PLT-49 = writer only (plus
   `ThumbnailGrid` if not moved per item 9) and lands before meds; **PLT-51 removed** (now pdf-tools PDF-E2); PDFium
   rows in §2.2 marked app-direct for pdf-tools: `app_direct_dependencies: {pdfrx_engine: [pdf-tools],
   pdfium_flutter: [pdf-tools]}`, versions still in the kit lock via `serenity_versions`. SE-11's `pageText` is
   implemented in pdf-tools; meds' PDF text oracle needs another route (PLATFORM/meds author's call).
2. **`network_exceptions` schema and checks** in `platform.yaml` / `serenity_tool` as described above (allowlist by
   package + via + app, banned entry points, upstream importer-set check in PLT-54). Lands before PDF-1.
3. **`WorkDir` sessions (UX-09):** per-session folder with a JSON manifest (`"v"`), `pendingSessions()` on cold
   start for "Continue where you left off?", `discard`, expiry 24 h after the last change replacing
   `cleanAllOnLaunch`; the manifest is the session-restore store for image-resizer and pdf-tools (cache, never
   backed up). Users: image-resizer, pdf-tools, doc-scanner (exports), qr (decode copies), voice-recorder (trim temp).
4. **`FileSaver.saveAllTo(List<ShareFile>)` (UX-43):** one folder picker (Android `ACTION_OPEN_DOCUMENT_TREE`; iOS
   `UIDocumentPickerViewController(forOpeningContentTypes: [.folder])`), progress, " (2)" on name clashes; covered by
   the kit emulator job. Users: image-resizer, voice-recorder, pdf-tools, doc-scanner. Lands with or after PLT-26,
   before IR-6.
5. **`FreeSpace` (SE-15)** interface + `FakeFreeSpace` replacing static `Storage.freeBytes` in PLT-38.
6. **`ClipboardService.copy(text, {bool sensitive})` (SEC-11)** in PLT-9 or before QR-5.
7. **Image-size guard in kit (SEC-14):** `BarcodeReader.decodeImage` and `ImageOps` read the header first, refuse
   >100 MP, barcode decode downsamples to ≤4,096 px long edge.
8. **`IncomingShare`/`DocumentPicker` intake rules (SEC-05)** as reviewed; these specs rely on them (content URIs
   only, generated names, sniffed type, per-app caps from `serenity.yaml files.incoming`: images 100 MB, PDF 500 MB).
9. **Move `ThumbnailGrid` from PLT-49 to PLT-40:** image-resizer (#13) uses it in strip mode before pdf-tools (#18).
10. **ARC-19 moves:** drop `WaveformView`, `RecordButton` (PLT-39) and `QuadEditor` (PLT-53) from `serenity_ui`; they
    are app-local in voice-recorder and doc-scanner. Keep `DraggableHandle` (with a loupe option) and `NudgePad` in
    PLT-39 (users: pdf-tools, doc-scanner, voice-recorder). `BeforeAfterCompare` and `MetadataList` (PLT-40) still
    have one named user (image-resizer); PLATFORM to decide whether they stay in kit.
11. **Shared "Recently deleted" and "Not on this phone" pieces (DECISIONS #4, #5):** a core helper for soft delete +
    30-day purge on `Clock`, and `serenity_ui` components `RecentlyDeletedRow`/screen and `MissingMediaGroup`
    (collapsed group + explanation + "Remove from list") with the one-time backup `InlineTip` copy pattern. Users:
    voice-recorder, doc-scanner (and habits, meds, bill-split for Recently deleted).
12. **Plugin risk register (ARC-11) rows:** `pdfrx_engine`/`pdfium_dart`/`pdfium_flutter` (one maintainer; exit:
    fork or own FFI over `pdfium_dart`), `flutter_foreground_task` (exit: native microphone FGS), `just_audio` if
    VR-0 picks it (12-month date 2027-06-29), `flutter_zxing` (exit: fork), `gal`.
13. **`serenity.yaml` derivation (ARC-12):** a row `foreground_services: [microphone]` → FGS + FGS_MICROPHONE (no
    `mediaPlayback`, no implied iOS audio mode), and an `android.remove: {permissions, components}` key so sync
    removes `flutter_foreground_task`'s `RECEIVE_BOOT_COMPLETED`, `RebootReceiver` and `RestartReceiver`.
14. **Audio-session owner (SE-10):** if PLATFORM adopts `AudioSessionPolicy`, include a voice-recording value
    (iOS `.playAndRecord`/default mode, Bluetooth input allowed) distinct from `measure`, and have `serenity_mic`'s
    `Recorder` leave the session to the owner.
15. **Privacy-manifest capability table (SEC-06):** these specs assume files → FileTimestamp C617.1 (24 h `WorkDir`
    expiry, 30-day purges) and DiskSpace E174.1 (`FreeSpace`), core → UserDefaults CA92.1.
16. **iOS compile switch (ARC-13):** exclude `gal` when an app has no `NSPhotoLibraryAddUsageDescription`
    (voice-recorder, pdf-tools).
