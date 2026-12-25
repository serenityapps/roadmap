# qr: QR and barcode scanner and generator

Status: draft v1, 2026-12-25, spec writer. Build order #5. Follows `specs/PLATFORM.md` (kit 0.3.x package names).

## 1. Summary

A scanner that reads QR codes and barcodes and shows you what's inside before anything happens. It never opens
a link by itself. It shows the real address, decodes look-alike (punycode) domains and warns about tricks. It can
also make QR codes for a link, text, Wi-Fi network or contact. It works offline, collects nothing and keeps no
history unless you turn it on. Engine: zxing-cpp through `flutter_zxing`, so no Google Play Services or ML Kit.

| | |
| --- | --- |
| Repo | `serenityapps/qr` |
| App id | `org.serenityapps.qr` |
| Launcher name | en "QR Scanner" · pt "Leitor QR" · es "Lector QR" |
| Store title (≤30) | en "QR & Barcode Scanner" · pt "Leitor QR e Código de Barras" (28) · es "Lector de QR y Códigos" |
| Short description | en "Scan and make QR codes. Safe link preview. No ads, no tracking." (pt/es translated in `store/listing.yaml`) |

## 2. Who it's for and the job

**Job:** "Tell me what this code says, and let me act on it safely."
Secondary job: "Make a code someone else can scan (my Wi-Fi, a link, my contact)."

**Path from launch:** 0 taps. The app opens on the live scanner (after the one-time camera permission dialog,
which appears on the first launch only because the scanner *is* the feature on screen, see §7). A code in view
opens the result sheet. Acting on it (open, join, copy) is 1 tap and, for links, a confirm.

People: anyone at a restaurant menu, parking meter, Wi-Fi card, event ticket, product barcode; people in
Brazil paying with Pix who want to see who they're paying before their bank app opens.

## 3. Why ours beats the built-in app, and the incumbents

**Built in:** the iOS Camera and Control Center's Code Scanner read QR codes; on Android, most camera apps,
Google Lens and the Quick Settings scanner (a Google Play services feature) do too.

Why ours is still worth installing:
1. **You see the destination before you go.** iOS Camera shows a small banner with the domain and opens Safari
   on one tap; Android camera apps open straight to the browser. We show the full address, the decoded
   Unicode host for punycode (`xn--`) domains with a warning, `user@host` tricks, raw IP addresses, plain-http and
   shortener links, and then ask. Quishing (QR phishing) on parking meters and parcels is the threat this answers.
2. **All formats, not just QR.** Built-in scanners read QR and a few others; zxing-cpp reads 32 formats
   (EAN/UPC, Code 128/39/93, ITF, Codabar, DataMatrix, Aztec, PDF417, Micro QR, rMQR, DataBar, MaxiCode)
   ([flutter_zxing README](https://pub.dev/packages/flutter_zxing)).
3. **Scan from a photo or screenshot** (also via the share sheet): built-in camera scanners can't read a QR code
   that's already on your screen.
4. **Make codes**, including a Wi-Fi code for guests and a contact card; built-ins only read.
5. **Typed content, explained:** Wi-Fi password revealed on tap and copyable, contact preview, calendar event
   preview, Pix payment payload shown as payee/amount/key (useful in Brazil; we never pay).
6. **Same app on Android without Play services**, which matters on de-Googled phones and Huawei.

**Incumbents** (research R1, [IDEAS-RESEARCH.md](../research/IDEAS-RESEARCH.md)): Gamma Play QR scanner (#65 in
Tools US, plus a PRO twin with 1M+); a popular "Barcode Scanner" with 10M+ installs that an update turned into
adware ([9to5google](https://9to5google.com/2021/02/09/barcode-scanner-app-with-over-10-million-installs-identified-as-malicious-adware/));
iOS scanner fleeceware with weekly subscriptions ([Sophos](https://www.sophos.com/blog/iphone-fleeceware)).
Model to match on honesty: BinaryEye (open source, Android only,
[ghacks](https://ghacks.net/2021/05/16/binaryeye-is-an-open-source-ad-free-barcode-scanner-for-android)).

## 4. Feature list v1.0

MVP = first store-ready build. 1.0 = complete app. Each AC is checkable by an integration or widget test
(camera tests use the `FakeCameraSession` from `serenity_camera/testing.dart` feeding fixture frames).

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | Live scan, all formats | Feeding each fixture frame (QR, Micro QR, DataMatrix, Aztec, PDF417, EAN-13, UPC-A, Code 128, ITF) to the scanner opens the result sheet with the expected text and format name within 1 s of fake time | MVP |
| F2 | One result at a time, no repeat spam | The same payload seen continuously opens the sheet once; scanning pauses while the sheet is open and resumes when it closes; a different payload after closing opens a new sheet | MVP |
| F3 | Result sheet with type detection | Fixtures for URL, Wi-Fi, vCard, MECARD, vEvent, geo, tel, sms, mailto, Pix (BR Code), plain text, binary produce the matching typed card; binary shows "Binary data, N bytes" and a hex preview; payloads over 4 KB are shown truncated with "Show all" and never freeze the UI | MVP |
| F4 | Safe link preview | A URL card shows scheme, decoded host in large text, the ASCII (`xn--`) form under it when different, path and query in smaller text; each warning rule in §8.4 shows its warning line for its fixture and none for a clean `https://example.com/menu` | MVP |
| F5 | Open link only after confirm | Tapping "Open link" on any URL shows a confirm sheet naming the host; only "Open in browser" calls `SafeLauncher`; `javascript:`, `intent:`, `file:`, `content:`, `data:` and unknown schemes show "This code contains a link type we won't open" with Copy only | MVP |
| F6 | Copy and share content | "Copy" writes the raw payload to the clipboard and shows a toast; "Share" opens the system share sheet with the text; the app never reads the clipboard | MVP |
| F7 | Torch and zoom | Torch toggle is visible only when the camera reports a torch and toggles it; zoom slider and +/- buttons change zoom within the reported range; pinch also zooms | MVP |
| F8 | Scan from photo | "Scan a photo" opens the system photo picker (no permission); a fixture image with one code opens the result sheet; with several codes a chooser lists them; with none: "No code found in this photo" with "Try another photo" | MVP |
| F9 | Generate QR: text and link | Typing text shows a live QR preview; the encoded payload round-trips through the decoder in a test; character count and "too long for a QR code" error at the format limit | MVP |
| F10 | Generate QR: Wi-Fi | SSID, security (WPA/WPA2/WPA3, WEP, none), password (masked, reveal toggle), hidden flag produce `WIFI:` payload with `\ ; , : "` escaped; round-trip test with special characters | MVP |
| F11 | Save and share generated code | "Share" sends a PNG (white margin, 1024 px); "Save to Photos" adds it to the gallery via `GallerySaver`; "Save as SVG" via `FileSaver` writes a valid SVG; all three keep working offline | MVP |
| F12 | Camera permission flow | Denied: the scanner area shows the `PermissionCard` with "Scan a photo instead" and "Make a code"; permanently denied: card shows "Open settings" on the next tap; returning with permission granted starts the preview without a restart | MVP |
| F13 | Wi-Fi join (Android 11+) | "Join network" launches the system "Save this network?" dialog (`ACTION_WIFI_ADD_NETWORKS`); on RESULT_OK a toast says saved; on cancel nothing; on Android < 11 and iOS the button reads "Copy password" and "Open Wi-Fi settings" instead | 1.0 |
| F14 | Add contact / add event | vCard/MECARD "Add to contacts" and vEvent "Add to calendar" open the system editor prefilled (Android `ACTION_INSERT`; iOS `CNContactViewController(forNewContact:)` / `EKEventEditViewController`), no contacts or calendar permission declared | 1.0 |
| F15 | History, off by default | Fresh install: Settings shows "Keep scan history" off and no history tab content beyond an explanation; when on, each scan stores payload, format, time; list is searchable, items deletable with Undo, "Delete all" with confirm "Delete N scans" / "Keep"; turning it off asks "Delete existing history?" | 1.0 |
| F16 | History export | With history on, "Export" shares JSON (`ExportEnvelope`) and CSV; CSV cells beginning with `= + - @ \t \r` are prefixed with `'`; import of the JSON restores the list | 1.0 |
| F17 | Generate: contact and email/phone/SMS | Contact form (name, phone, email, org, URL) produces a vCard 3.0 payload; round-trip test; phone/SMS/email produce `tel:`/`SMSTO:`/`mailto:` | 1.0 |
| F18 | Barcode generation | EAN-13, UPC-A, Code 128 from digits/text with check digit computed and invalid input explained next to the field | 1.0 |
| F19 | Share-sheet intake | Sharing an image to the app scans it (F8 path); sharing text or a link opens the generator prefilled (Android at 1.0; iOS when the share extension exists, PLATFORM Q4) | 1.0 |
| F20 | Haptic and sound feedback | A successful scan triggers `Haptics.success()` (respects the switch); no sound by default; optional "Beep on scan" off by default | 1.0 |
| F21 | Scanner settings | Settings: Keep history (off), Beep (off), Vibrate (on), Formats (QR and common barcodes on, rare formats on; one switch "Also read rare formats" for performance), Theme, plus the standard core sections | 1.0 |

Delight details folded into the ACs: the scan window is a hint, not a limit (the whole frame is searched);
the decoded code's corners are drawn briefly on the frozen frame so you know which code was read when several
are in view; results are announced to screen readers as a live region; focus is continuous with tap-to-focus.

## 5. Out of scope, later, and anti-features

**Later (post-1.0):** batch/continuous scanning mode with a list; styled QR codes (colours, logo); product
lookups (needs network, not planned); offline Open Food Facts style DB (size); GS1 field breakdown UI;
Passpoint/EAP Wi-Fi; iOS Wi-Fi join via `NEHotspotConfiguration` (needs the Hotspot Configuration capability on
the App ID **(verify)**, ties to the Apple account); home-screen/quick-settings tile to open the scanner.

**Not doing:** link reputation checks against online blocklists (network, and sends what you scanned
somewhere); URL unshortening (needs a network request to the shortener, which also tells it you scanned);
auto-open on scan as an option, even off by default (ANTI 29 risk and the core promise); payment or Pix
initiation; ticket/coupon wallets.

**App-specific anti-features:**
- Never open, dial, text, join or add anything without a tap on a button that names the action.
- Never auto-copy the scanned payload to the clipboard.
- Never write scanned content to logs (ENGINEERING §7), crash buffers or file names.
- No history unless the user turns it on; turning it off offers deletion; history is never shown on the lock
  screen or in notifications (there are no notifications).
- No "scan limit", "pro formats" or "rate us to unlock".

## 6. Screens

Top-level destinations (≤5, D12): **Scan** (default), **Create**, **History** (shown only when history is on;
otherwise two tabs), plus Settings from an icon button.

| Screen | Main elements | States |
| --- | --- | --- |
| **Scan** | Full-bleed `serenity_camera` preview, `CameraOverlayFrame` (dimmed surround, corner marks), `TorchToggle`, `ZoomSlider` with +/- buttons, "Scan a photo" button, Settings icon, tab bar | *Permission not asked yet:* preview area with the system dialog on first open. *Denied:* `PermissionCard` "Camera is off. You can still scan a photo or make a code." + buttons. *Permanently denied:* same card, "Open settings" appears on tap. *No camera* (some tablets/emulators): "This device has no camera" + photo/create buttons. *Camera error / in use by another app:* `ErrorState` "The camera is busy. Close other camera apps and try again." + Retry. *Paused:* frozen frame dimmed while the result sheet is open |
| **Result sheet** (`ResultSheet`) | Format chip (e.g. "QR code"), type title ("Link", "Wi-Fi network", "Contact", "Event", "Location", "Phone number", "Text", "Pix payment", "Barcode: EAN-13"), typed card (below), action row: primary action named for the type, Copy, Share; close (×, back, scrim, swipe down) | *Normal*, *warnings* (amber/red lines with icons and text, never colour alone), *truncated* ("Show all"), *binary* |
| — Link card | Big decoded host, ASCII form if different, full URL selectable, warning lines, "Open link" → confirm sheet "Open <host> in your browser?" / "Open in browser" / "Cancel" | Unsupported scheme: no Open button, explanation |
| — Wi-Fi card | SSID, security type, password masked with reveal eye, hidden flag; "Join network" (Android 11+) or "Copy password" + "Open Wi-Fi settings" | Open network: "No password" |
| — Contact / Event / Geo / Phone / SMS / Email / Pix / Product barcode cards | Preview fields; actions: Add to contacts, Add to calendar, Open in maps (confirm), Call (opens dialer, never `CALL_PHONE`), Text (opens SMS app prefilled, never sends), Email (opens mail app). Pix: payee name, city, amount (formatted BRL), key type, "Copy Pix code" only. Product barcode: number, check-digit validity, "Search the web" (confirm, opens browser with the number) | — |
| **Photo scan chooser** | Thumbnail of the photo with numbered boxes on each detected code, list of results | None found: `EmptyState` "No code found in this photo" + "Try another photo" |
| **Create** | `SegmentedControl` or list: Link/Text, Wi-Fi, Contact, Phone/SMS/Email, Barcode; form; live code preview (large, high contrast, white quiet zone); actions Share, Save to Photos, Save as SVG; "Show full screen" (max brightness hint, keeps screen awake while shown) | *Empty form:* placeholder code greyed with "Type something to make a code". *Invalid:* error next to field ("EAN-13 needs 12 or 13 digits"). *Too long:* "Too long for a QR code (max N characters)". *Save failed:* toast with cause |
| **Full-screen code** | Code centred at max size, label under it (SSID or text), close | Screen stays awake while visible (`ScreenAwake`) |
| **History** (when on) | `SerenitySearchField`, list of `SerenityListTile` (type icon, title = host/SSID/first line, time), swipe or overflow → Delete; toolbar: Export, Delete all | *Empty:* "Scans you make will appear here." *Search no match:* "No scans match '…'". Tap → result sheet (same safety rules) |
| **Settings** | `SettingsScreen` with app section (Keep history, Beep, Vibrate, Rare formats) + standard sections | — |

## 7. Permissions and privacy

| Permission | When asked | If refused |
| --- | --- | --- |
| Camera (`CAMERA` / `NSCameraUsageDescription`: "Used to scan QR codes and barcodes. Images never leave your phone.") | The first time the Scan screen is visible. The scanner is the main screen, so this is the one app where the system dialog appears on first launch; it's a direct consequence of opening the tool (D01 allows the tool; ANTI 21 is satisfied because the user opened the scanner). If the maintainer prefers, a "Start scanning" button can gate it (Q1) | Photo scan and Create work fully; `PermissionCard` per PLATFORM §7.3 |
| Photo library add (iOS `NSPhotoLibraryAddUsageDescription`: "Used to save codes you create to Photos."; Android `WRITE_EXTERNAL_STORAGE` with `maxSdkVersion="28"` for API 24–28 only) | On first "Save to Photos" | Toast "Couldn't save to Photos. Use Share or Save as file instead." |
| Photo picker | Never asks (Android Photo Picker / PHPicker) | — |
| Contacts, calendar, location, Wi-Fi state | **Not requested.** Add contact/event use system editor intents; Wi-Fi uses `ACTION_WIFI_ADD_NETWORKS`, which needs no permission ([Android docs](https://developer.android.com/guide/topics/connectivity/wifi-save-network-passpoint-config)) | — |

- `network: false`. No `INTERNET` in release. "Search the web" for a product barcode and "Open link" hand off to
  the browser; the app itself sends nothing.
- `camera_android_camerax` 0.7.6+5 declares `RECORD_AUDIO` and `WRITE_EXTERNAL_STORAGE android:maxSdkVersion="28"`
  (read in its manifest). The managed manifest removes `RECORD_AUDIO`; it keeps the `WRITE_EXTERNAL_STORAGE`
  entry *with* its `maxSdkVersion="28"` because Save to Photos needs it on Android 7–9 (PLATFORM §2.2 says
  "removed"; apps that save to the gallery need `serenity.yaml` to say keep, see §8.6).
- Camera frames live in memory only, are never written to disk; the frozen frame is discarded when the sheet
  closes. Photos picked for scanning are read from the picker's temp copy and deleted after decoding.
- History (when on) is in `serenity_db`, in Auto Backup and iCloud backup (it's user data, D24). Wi-Fi passwords
  in history are stored as scanned (they're printed on the card anyway) and shown masked.
- **Store answers:** Play Data safety: no data collected, no data shared. App Store privacy label: Data Not
  Collected. `PrivacyInfo.xcprivacy`: no tracking, no collected data; required-reason API entries for
  `UserDefaults` (CA92.1) and file timestamps if used **(verify list at PLT-16)**.

## 8. Implementation plan

### 8.1 Architecture (ENGINEERING §3–§9)

```
lib/
  domain/
    models/  ScanResult (payload text/bytes, format, corners?, time), Payload (sealed: LinkPayload,
             WifiPayload, ContactPayload, EventPayload, GeoPayload, PhonePayload, SmsPayload, EmailPayload,
             PixPayload, ProductPayload, TextPayload, BinaryPayload), CodeSpec (sealed, generator input)
    classify/  PayloadClassifier: `serenity_barcode` `BarcodeContent` → our Payload (thin adapter; no app code
               imports flutter_zxing); PixParser (EMV TLV + CRC16 check, ~120 lines)
    link_safety/  uses serenity_text UrlInspector; app adds the shortener list and product rules
    generate/  CodeComposer: CodeSpec → payload string (Wi-Fi escaping, vCard 3.0, MECARD), validation errors
  data/
    services/  BarcodeEngine (wraps `serenity_barcode` BarcodeReader/BarcodeWriter; decoding off the UI thread
               is the plugin's own), NativeActionsService (MethodChannel: wifiAddNetwork, insertContact,
               insertEvent), HistoryDatabaseService (serenity_db)
    repositories/  ScanRepository (frames → debounced ScanResult stream), HistoryRepository,
                   CodeImageRepository (PNG/SVG bytes from a symbol)
  ui/ scan/ result/ create/ history/ settings/   one ChangeNotifier view model per screen, Commands for
      open/join/save/export
```

- **Scan pipeline:** `CameraSession.open(frames: true)` → `frames` (LumaFrame, throttled by the package to
  ~10 fps) → `BarcodeEngine.read(PixelBuffer.luminance)` (decodes off the UI isolate; the README states 2–4 ms
  per frame, check on the reference phone) → `ScanRepository` debounces (same payload within 2 s or while the
  sheet is open is ignored) → `ScanViewModel.result` → sheet. On result: `CameraSession.freeze()`; on close:
  `unfreeze()`.
- **Safety:** every URL goes through `UrlInspector` (warnings) and `SafeLauncher.open(uri, untrusted: true,
  allowedSchemes: {https, http, mailto, tel, sms, geo})`; the confirm sheet is ours (consistent copy), then
  `SafeLauncher` opens externally with no second dialog.
- **Process death (D22):** the open result is restored from a `KeyValueStore` key `qr.pendingResult` (payload +
  format only, cleared on close) so rotating or backgrounding with a result open brings it back; generator
  form fields are restorable (Wi-Fi password excluded from persistence: re-typed after process death, said
  in a hint).

### 8.2 Shared packages used

| Package | What qr uses |
| --- | --- |
| `serenity_core` | Shell, Settings, About, supporter, `Result`/Commands, `KeyValueStore`, `SafeLauncher` (+ `serenity_text` **`UrlInspector`**, new, §8.6), `ScreenAwake`, `Haptics`, `ExportService`/`ImportService`, **`ShareService.shareFiles`/`shareText`** (new) |
| `serenity_permissions` | `PermissionGate(camera)` |
| `serenity_camera` | `CameraSession` (preview, frames, torch, zoom, freeze, focus) |
| `serenity_barcode` | `BarcodeReader` (frames, photos), `BarcodeWriter` (+ PNG/SVG), `BarcodeContent` (PLATFORM round 2, PLT-27; flutter_zxing moved into kit because bill-split also needs it) |
| `serenity_files` | `PhotoPicker`, `IncomingShare` (images + text), **`GallerySaver`**, **`FileSaver`** (new, §8.6) |
| `serenity_db` | History table (only opened when history is on) |
| `serenity_ui` | W1 set, `CameraOverlayFrame`, `ZoomSlider`, `TorchToggle`, `ResultSheet`, `PermissionCard`, `CopyableValue`, `SegmentedControl`, `EmptyState`, `ErrorState`, `SerenityToast`; new `WarningLine` (icon + text, severity) and `CodePreview` (renders a bit matrix crisply at any size, high contrast in every scheme) |

`WarningLine` and `CodePreview` go into `serenity_ui` (W3) because doc-scanner/pdf-tools show warnings the same
way and any future app that shows a code (bill-split "share as QR" in the research list) reuses `CodePreview`.

### 8.3 Third-party packages (ENGINEERING §13.1)

| Package | Publisher | Licence | GMS/ML Kit/Firebase | Network | Notes |
| --- | --- | --- | --- | --- | --- |
| `flutter_zxing` 4.2.0 (via `serenity_barcode`, PLATFORM round 2) | khoren.dev (verified) | MIT; zxing-cpp Apache-2.0 | none ("no ML Kit, no Google Play services, no network", README; source checked) | `readBarcodeImageUrl` exists, never called; no HTTP import in `lib/` (grep, 4.2.0) | Built from source with a native build hook. Brings `camera` (already in kit), `image_picker` (in kit), `image`, `intl`, `logging`, `web`. We import only `core.dart` and `content.dart`; its scanner widgets are unused and tree-shaken. Its content parsers (Wi-Fi, vCard, vEvent, geo, payments incl. Pix) save us ~800 lines |
| Everything else | via kit packages | | | | `gal` through `serenity_files` (§8.6) |

No package for punycode: `punycode` 1.0.0 on pub.dev was last released 2021-02-25 with no verified publisher
(fails §13.1); RFC 3492 decoding is ~80 lines and goes into `serenity_text` with test vectors from the RFC.

### 8.4 Link warning rules (`UrlInspector`, pure Dart, in `serenity_text`)

Each rule has a fixture test. Severity *caution* (amber, icon "alert-triangle") or *danger* (red, "octagon-x"):

| Rule | Severity | Copy (en) |
| --- | --- | --- |
| Host has an `xn--` label (punycode) | caution; danger if decoded host mixes scripts (e.g. Latin + Cyrillic) | "This address uses special characters (its raw form contains `xn--`). Some letters may only look like the ones you expect. Check it's the right site." |
| `user:pass@` or `something@` before the host | danger | "The part before @ is not the site. This link goes to **evil.example**." |
| Host is an IP address | caution | "This link goes to a numeric address, not a named site." |
| `http://` (not https) | caution | "Not a secure connection." |
| Known shortener host (small bundled list: bit.ly, t.co, tinyurl.com, goo.gl, ow.ly, is.gd, buff.ly, rebrand.ly, cutt.ly, shorturl.at) | caution | "Short link: we can't see where it leads without opening it." |
| Non-default port | caution | "Uses an unusual port (:8443)." |
| URL longer than 2,000 chars or contains control/bidi characters | caution | "This address is unusually long or contains hidden characters." (bidi marks shown as visible symbols) |
| Scheme not allowed | blocks Open | "We won't open `intent:` links from codes." |

We don't compute the "registrable domain" because the Public Suffix List is MPL-2.0, which isn't on our licence
allowlist (ENGINEERING §13.3); instead the whole host is shown large, so `paypal.com.evil.example` reads as is.

### 8.5 Platform-specific code (in the app, `android/` and `ios/`, ~200 lines total)

- Android `NativeActions.kt`: `wifiAddNetwork(ssid, password, security, hidden)` → `WifiNetworkSuggestion`
  list in `Settings.ACTION_WIFI_ADD_NETWORKS` (API 30+), returns per-network result codes; `insertContact`
  (`ContactsContract.Intents.Insert`); `insertEvent` (`CalendarContract.Events` `ACTION_INSERT`).
- iOS `NativeActions.swift`: `CNContactViewController(forNewContact:)` and `EKEventEditViewController`
  presented from the root view controller **(verify on iOS 15–16 that the event editor needs no calendar
  permission; on iOS 17+ it runs out of process without one. Fallback: share an `.ics` file)**.
- Contacts/calendar fallback on any failure: share a `.vcf`/`.ics` file through `ShareService`, which every
  platform's Contacts/Calendar app accepts.

### 8.6 New shared components this app needs (land in kit, not in the app)

| Where | What | Also used by |
| --- | --- | --- |
| `serenity_text` + `serenity_core` | `UrlInspector` (warnings above, punycode decode, mixed-script check via Unicode script ranges for Latin/Cyrillic/Greek) and `SafeLauncher` taking a per-call `allowedSchemes` set (ENGINEERING §14's fixed `https/market/mailto` list is too small for tel/sms/geo) | doc-scanner/pdf-tools never open links, but any app showing user text with links (habits notes, meds) uses it |
| `serenity_core` | `ShareService.shareText`, `shareFiles(List<ShareFile>)` with mime + suggested name (today core only shares export envelopes) | image-resizer, pdf-tools, doc-scanner, voice-recorder |
| `serenity_files` | `GallerySaver.saveImage(bytes, name)` on `gal` 3.0.2 (midoridesign.studio, verified; BSD-3; released 2026-12-15; its manifest adds no permissions: app adds `WRITE_EXTERNAL_STORAGE maxSdk 28` and iOS add-only usage string) | image-resizer, doc-scanner |
| `serenity_files` | `FileSaver.saveAs(bytes, name, mime)`: Android `ACTION_CREATE_DOCUMENT` (Storage Access Framework, no permission, all API levels), iOS `UIDocumentPickerViewController(forExporting:)`. Needs ~120 lines native in the package: `file_selector_android` 0.5.2+13 has no save dialog (no `getSaveLocation` in its source) | image-resizer, pdf-tools, doc-scanner, voice-recorder |
| `serenity_files` | `IncomingShare` = files **and text** (receive_sharing_intent supports text); PLATFORM round 1's `IncomingFiles` covered files only (renamed `IncomingShare` in round 2) | qr (text → generator) |
| `serenity_tool sync` | managed manifest support for "plugin permission kept with `maxSdkVersion`" | image-resizer, doc-scanner |
| `serenity_ui` | `WarningLine`, `CodePreview` | doc-scanner, pdf-tools, bill-split |

### 8.7 Data model and migrations

`serenity_db` database `qr.db`, schema 1, created only when the user turns history on:
```sql
CREATE TABLE scan (id INTEGER PRIMARY KEY, payload TEXT NOT NULL, payload_is_base64 INTEGER NOT NULL DEFAULT 0,
  format TEXT NOT NULL, type TEXT NOT NULL, created_at INTEGER NOT NULL);
CREATE INDEX scan_created ON scan(created_at DESC);
```
Search is `payload LIKE ?` (parameterized) over at most a few thousand rows; cap at 5,000 rows (oldest
removed, said in Settings). Settings keys: `qr.history.enabled` (bool, default false), `qr.beep`,
`qr.vibrate`, `qr.rareFormats`. Export envelope `data: {scans: [...]}`, schemaVersion 1.

## 9. Risks and unknowns

1. **Scan speed and blurry close-ups on low-end phones** (CameraX autofocus, no ML Kit). Spike QR-0: run zxing on
   luma frames from the reference phone; measure time-to-result on 10 printed fixtures (small, glossy, damaged,
   inverted). Decide frame size (720p vs 1080p analysis) and whether `tryHarder`/`tryInvert` stay on.
2. **Camera permission on first launch vs D01/ANTI 21** (see Q1). Store reviewers are fine with it; the risk is
   our own rules.
3. **Unicode homograph detection is heuristic.** We flag punycode and mixed scripts; whole-script Cyrillic
   look-alikes (`раураl.com` all Cyrillic) are still flagged by "uses special characters". Say "check", never
   "safe". Never show a green "safe" badge.
4. **iOS event editor permission on iOS 15–16** (§8.5). Fallback is the `.ics` share.
5. **Store policy:** Apple 4.2 (minimum functionality) is fine with a generator + safe preview; Play's
   "Deceptive behavior" bans claims like "virus-free scanning" — copy says "shows the link before opening".
6. **`flutter_zxing` single-maintainer risk.** It's a thin FFI over zxing-cpp; if abandoned, fork it into the
   org (MIT) rather than switch engines. The adapter (`BarcodeEngine`, `PayloadClassifier`) keeps the blast
   radius to two files.
7. **APK size**: zxing-cpp adds native code per ABI **(measure in QR-1; budget estimate 9–11 MB arm64)**.

## 10. Plan items

Prerequisites (PLATFORM round 2 ids): PLT-21 (permissions), PLT-22 (camera, ds W3), PLT-23 (files), PLT-24 (camera frames), PLT-33 (db,
before QR-10), PLT-29 (CsvWriter, before QR-11), plus the §8.6 kit additions as QR-K1…K3 = PLT-25, PLT-26, PLT-27 (`serenity_barcode`
is part of PLT-27); they land in kit before the app items that need them.

| Id | Item | Done when |
| --- | --- | --- |
| QR-K1 | (= PLATFORM PLT-25) kit: `UrlInspector` + punycode decoder + `SafeLauncher.allowedSchemes` | RFC 3492 vectors pass; each §8.4 rule has a fixture test; 100% coverage |
| QR-K2 | (= PLATFORM PLT-26; `ShareService` already in PLT-9) kit: `ShareService.shareText/shareFiles`; `serenity_files` `GallerySaver` + `FileSaver` (native) + `IncomingShare` text | fake tests; manual check on Android 9 and 14 + iOS simulator noted in `docs/perf.md` of kit |
| QR-K3 | (= PLATFORM PLT-27) kit: `serenity_barcode` + ds `WarningLine`, `CodePreview` | goldens ×8 + tablet, a11y |
| QR-0 | Spike: zxing on reference phone, frame size, flags; APK size | `docs/decisions/0002-scan-engine.md` with numbers |
| QR-1 | App from template (`new-app qr`), `serenity.yaml` (camera, barcode, files, permissions, text; db added at QR-10) | green CI, APK builds, permission diff = CAMERA only |
| QR-2 | Domain: `PayloadClassifier`, `PixParser`, fixtures for every type | 100% domain coverage |
| QR-3 | Scan screen + `ScanRepository` debounce + permission states (F1, F2, F7, F12) | widget tests for each state; integration test with fake frames |
| QR-4 | Result sheet + typed cards + link card with warnings (F3, F4) | goldens for each card and warning |
| QR-5 | Actions: open-with-confirm, copy, share, call/SMS/email/maps handoff (F5, F6) | tests prove no launch without confirm; refused schemes |
| QR-6 | Scan from photo + chooser (F8) | fixture images incl. none/many |
| QR-7 | Create: text/link + Wi-Fi + live preview + share/save PNG/SVG (F9–F11) | round-trip tests; save via fakes |
| QR-8 | MVP polish: process-death restore, a11y live region, l10n pt/es, store listing, screenshots | DELIGHT checklist ✅/N/A; `test-build` APK |
| QR-9 | Native actions: Wi-Fi add (Android 11+), contact/event insert with `.vcf`/`.ics` fallback (F13, F14) | manual device check logged; Dart side tested with a fake channel |
| QR-10 | History opt-in: db, list, search, delete/undo, delete all, off→delete prompt (F15) | migration harness fixture for schema 1 |
| QR-11 | History export/import + CSV escaping (F16) | injection fixture test |
| QR-12 | Generate contact/phone/SMS/email + barcodes with check digits (F17, F18) | round-trips |
| QR-13 | Share intake (F19), haptics/beep (F20), settings (F21) | Android intent-filter integration test |
| QR-14 | 1.0 release PR: DELIGHT pass, perf numbers, store answers | release checklist done |

## 11. Questions for the maintainer

1. **Camera dialog on first launch, or a "Start scanning" button first?** Recommended: dialog on first launch.
   The scanner is the app's first screen; a button adds a tap to every first use and doesn't make the dialog
   less expected. Our ANTI 21 is met because the feature is on screen. The alternative is one more tap, once.
2. **History off by default, as you asked, with no nudge to turn it on?** Recommended: yes, and no tip
   suggesting it either; the History tab only appears once it's on, so the app has two tabs by default.
3. **Show Pix (BR Code) details (payee, city, amount, key) with "Copy Pix code" only?** Recommended: yes. It's
   read-only, helps spot a swapped QR on a payment terminal, and never initiates a payment.
4. **Include a small bundled shortener list for the "short link" warning?** Recommended: yes (10 hosts, updated
   with app releases). Unshortening would need the network, which we don't use.
