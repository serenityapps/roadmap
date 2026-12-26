# qr: QR and barcode scanner and generator

Status: draft v2 (round-1 review resolved, see [resolution-camera.md](../reviews/round1/resolution-camera.md)), 2026-12-25, spec writer. Build order #5. Follows `specs/PLATFORM.md` (kit 0.3.x package names) and [DECISIONS-round1.md](../reviews/round1/DECISIONS-round1.md).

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
| Stores | Google Play only for now (PLATFORM §7.12: iOS Camera reads codes); iOS code keeps compiling |

## 2. Who it's for and the job

**Job:** "Tell me what this code says, and let me act on it safely."
Secondary job: "Make a code someone else can scan (my Wi-Fi, a link, my contact)."

**Path from launch:** first launch, 1 tap: the Scan screen shows a `PermissionCard` "Scan codes with your camera"
with the primary button **Start scanning**; the system camera dialog appears only after that tap (D01, ANTI 12/21,
DECISIONS-round1 #2). "Scan a photo" and "Make a code" are on the same screen and need no permission. Every later
launch with the permission granted: 0 taps, the live scanner. A code in view opens the result sheet. Acting on it
(open, join, copy) is 1 tap and, for links, a confirm.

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
3. **Scan from a photo or screenshot inside the same app** (also via the share sheet), with the same safe preview,
   and without Google Lens or a Google account. (iOS Photos and Google Lens can read codes in screenshots too, so
   store text never claims built-ins can't; critic CR-12.)
4. **Make codes** for a link, text, any Wi-Fi network (not just the one you're on) or a contact card, in the same app that scans them. (Android can share the current Wi-Fi as a QR from Settings, so store text never claims built-ins can't make codes.)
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
| F1 | Live scan, all formats | Feeding each fixture frame (QR, Micro QR, DataMatrix, Aztec, PDF417, EAN-13, UPC-A, Code 128, ITF) to the scanner opens the result sheet with the expected text and format name within 1 s of `FakeClock` time | MVP |
| F2 | One result at a time, no repeat spam | The same payload seen continuously opens the sheet once; scanning pauses while the sheet is open and resumes when it closes; a different payload after closing opens a new sheet; the same payload again within 2 s of closing is ignored, after 2 s it opens again (table test on `FakeClock`). On open, screen readers hear one polite announcement "QR code found: Link, example dot com" and focus moves to the sheet title; closing returns focus to the scanner area | MVP |
| F3 | Result sheet with type detection | Fixtures for URL, Wi-Fi, vCard, MECARD, vEvent, geo, tel, sms, mailto, Pix (BR Code), plain text, binary produce the matching typed card; binary shows "Binary data, N bytes" and a hex preview; payloads over 4 KB are shown truncated with "Show all" and never freeze the UI. **Phone service codes:** a `tel:` or SMS number containing `*`, `#`, `,`, `;`, `p` or `w` shows the danger `WarningLine` "This is a phone service code, not a phone number. Codes like this can change your phone's settings, such as forwarding your calls." and offers Copy only (no Call or Text button; a test asserts no launch happens); an SMS to a number of ≤6 digits shows the caution line "Short numbers can charge you per message" above Text (DECISIONS-round1 #14) | MVP |
| F4 | Safe link preview | A URL card shows scheme, decoded host in large text, the ASCII (`xn--`) form under it when different, path and query in smaller text; each warning rule in §8.4 shows its warning line for its fixture and none for a clean `https://example.com/menu` | MVP |
| F5 | Open link only after confirm | Tapping "Open link" on any URL shows a confirm sheet naming the host; only "Open in browser" calls `SafeLauncher`; `javascript:`, `intent:`, `file:`, `content:`, `data:` and unknown schemes show "This code contains a link type we won't open" with Copy only | MVP |
| F6 | Copy and share content | "Copy" writes the raw payload to the clipboard and shows a toast; "Share" opens the system share sheet with the text; the app never reads the clipboard. Wi-Fi passwords and raw `WIFI:` payloads are copied with `ClipboardService.copy(text, sensitive: true)` (Android 13+ hides them from the clipboard preview; iOS local-only, 2-minute expiry); a test checks the flag per payload type | MVP |
| F7 | Torch and zoom | Torch toggle is visible only when the camera reports a torch and toggles it; zoom slider and +/- buttons change zoom within the reported range; pinch also zooms | MVP |
| F8 | Scan from photo | "Scan a photo" opens the system photo picker (no permission); a fixture image with one code opens the result sheet; with several codes a chooser lists them; with none: "No code found in this photo" with "Try another photo"; a header-only fixture over 100 MP (e.g. 20,000×20,000) shows "This photo is too large to scan" without decoding pixels (kit `decodeImage` reads dimensions first and downsamples to ≤4,096 px long edge, PLATFORM SEC-14) | MVP |
| F9 | Generate QR: text and link | Typing text shows a live QR preview; the encoded payload round-trips through the decoder in a test; character count and "too long for a QR code" error at the format limit | MVP |
| F10 | Generate QR: Wi-Fi | SSID, security (WPA/WPA2/WPA3, WEP, none), password (masked, reveal toggle), hidden flag produce `WIFI:` payload with `\ ; , : "` escaped; round-trip test with special characters | MVP |
| F11 | Save and share generated code | "Share" sends a PNG (white margin, 1024 px); "Save to Photos" adds it to the gallery via `GallerySaver`; "Save as SVG" via `FileSaver` writes a valid SVG; all three keep working offline | MVP |
| F12 | Camera permission flow | Fresh install: no system dialog until **Start scanning** is tapped (test: `FakePermissionService` records zero `request` calls after cold launch and 2 s idle); the card "Scan codes with your camera" shows Start scanning, Scan a photo and Make a code. Tap → dialog; granted → live preview, and later cold launches open live. Denied: the card reads "Camera is off. You can still scan a photo or make a code." with both buttons; permanently denied: the card shows "Open settings" on the next tap; returning with permission granted starts the preview without a restart | MVP |
| F13 | Wi-Fi join (Android 11+) | "Join network" launches the system "Save this network?" dialog (`ACTION_WIFI_ADD_NETWORKS`); on RESULT_OK a toast says saved; on cancel nothing; on Android < 11 and iOS the button reads "Copy password" and "Open Wi-Fi settings" instead | 1.0 |
| F14 | Add contact / add event | vCard/MECARD "Add to contacts" and vEvent "Add to calendar" open the system editor prefilled (Android `ACTION_INSERT`; iOS `CNContactViewController(forNewContact:)` / `EKEventEditViewController`), no contacts or calendar permission declared | 1.0 |
| F15 | History, off by default | Fresh install: Settings shows "Keep scan history" off and there is **no History tab** (two tabs: Scan, Create). Turning it on adds the tab; each later scan stores payload, format, time; the list is searchable, items deletable with Undo (`SerenityToast`, platform accessibility timeout, stays while a screen reader is on, DECISIONS-round1 #4), "Delete all" confirms "Delete 42 scans?" with "Delete scans" / "Keep scans". Turning history off with saved scans asks "Delete your 42 saved scans?" with "Delete scans" / "Keep scans"; kept scans stay in the database, hidden with the tab, and reappear when history is turned on again; nothing is recorded while off | 1.0 |
| F16 | History export | With history on, "Export" shares JSON (`ExportEnvelope`, `"v"` + frozen fixture, DECISIONS-round1 #13) and CSV (kit `CsvWriter`); CSV cells beginning with `= + - @ \t \r` are prefixed with `'`; import of the JSON shows a preview and restores the list; the importer validates each row (payload ≤ 64 KB, known format and type, ≤5,000 rows) before the preview | 1.0 |
| F17 | Generate: contact and email/phone/SMS | Contact form (name, phone, email, org, URL) produces a vCard 3.0 payload; round-trip test; phone/SMS/email produce `tel:`/`SMSTO:`/`mailto:` | 1.0 |
| F18 | Barcode generation | EAN-13, UPC-A, Code 128 from digits/text with check digit computed and invalid input explained next to the field | 1.0 |
| F19 | Share-sheet intake | Sharing an image to the app scans it (F8 path); sharing text or a link opens the generator prefilled (Android at 1.0; iOS when the share extension exists, PLATFORM Q4) | 1.0 |
| F20 | Haptic feedback | A successful scan triggers `Haptics.success()` (core Haptics is the only switch, UX-04; qr has no Vibrate row); no sound (critic CR-13: "Beep on scan" cut from 1.0, it would pull `serenity_audio` into a scanner for a setting few touch) | 1.0 |
| F21 | Scanner settings | App row (1): **Keep scan history** (off). Core adds Appearance, Haptics (`haptics: true`), Support and rate, Help and about (DECISIONS-round1 #1), 5 rows in all. All formats are always read; if QR-0 shows rare formats cost speed, the format set is fixed in the ADR, not offered as a setting | 1.0 |

Delight details folded into the ACs: the scan window is a hint, not a limit (the whole frame is searched);
the decoded code's corners are drawn briefly on the frozen frame so you know which code was read when several
are in view; a found code is announced once politely (F2), never as a repeating live region; focus is continuous
with tap-to-focus.

**Supporter card (DECISIONS-round1 #3, UX-02):** `isIdle` is true only when the Create tab (no field focused) or the
History tab is visible, no sheet is open, and nothing was typed or scanned for ≥2 s. Never on Scan, never while a
result sheet is open. Slot: the bottom of the Create or History content, in the normal layout flow. Shown in one
session only; leaving without answering counts as "No thanks".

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

Top-level destinations (≤5, D12): **Scan** (default), **Create**, **History** (only while history is on;
otherwise two tabs). Settings is the labelled gear `SerenityIconButton` at the trailing end of the app bar on every
top-level screen (on Scan, in the translucent top bar over the preview), never a tab (UX-03).

| Screen | Main elements | States |
| --- | --- | --- |
| **Scan** | Full-bleed `serenity_camera` preview, `CameraOverlayFrame` (dimmed surround, corner marks), `TorchToggle`, `ZoomSlider` with +/- buttons, "Scan a photo" button, Settings gear, tab bar | *Permission not asked yet:* the preview area shows `PermissionCard` "Scan codes with your camera" with primary **Start scanning**; "Scan a photo" and "Make a code" stay visible; no dialog until the tap. *Denied:* `PermissionCard` "Camera is off. You can still scan a photo or make a code." + buttons. *Permanently denied:* same card, "Open settings" appears on tap. *No camera* (some tablets/emulators): "This device has no camera" + photo/create buttons. *Camera error / in use by another app:* `ErrorState` "The camera is busy. Close other camera apps and try again." + Retry. *Paused:* frozen frame dimmed while the result sheet is open |
| **Result sheet** (`ResultSheet`) | Format chip (e.g. "QR code"), type title ("Link", "Wi-Fi network", "Contact", "Event", "Location", "Phone number", "Text", "Pix payment", "Barcode: EAN-13"), typed card (below), action row: primary action named for the type, Copy, Share; close (×, back, scrim, swipe down) | *Normal*, *warnings* (amber/red lines with icons and text, never colour alone), *truncated* ("Show all"), *binary* |
| — Link card | Big decoded host, ASCII form if different, full URL selectable, warning lines, "Open link" → confirm sheet "Open <host> in your browser?" / "Open in browser" / "Cancel" | Unsupported scheme: no Open button, explanation |
| — Wi-Fi card | SSID, security type, password masked with reveal eye, hidden flag; "Join network" (Android 11+) or "Copy password" + "Open Wi-Fi settings" | Open network: "No password" |
| — Contact / Event / Geo / Phone / SMS / Email / Pix / Product barcode cards | Preview fields; actions: Add to contacts, Add to calendar, Open in maps (confirm), Call (opens dialer, never `CALL_PHONE`), Text (opens SMS app prefilled, never sends), Email (opens mail app). Pix: payee name, city, amount (formatted BRL), key type, "Copy Pix code" only. Product barcode: number, check-digit validity, "Search the web" (confirm, opens browser with the number) | — |
| **Photo scan chooser** | Thumbnail of the photo with numbered boxes on each detected code, list of results | None found: `EmptyState` "No code found in this photo" + "Try another photo" |
| **Create** | Code type as `SerenityChip`s in a `Wrap` (Link/Text, Wi-Fi, Contact, Phone/SMS/Email, Barcode; chips wrap, nothing scrolls sideways, UX-05); form; live code preview (large, high contrast, white quiet zone); actions Share, Save to Photos, Save as SVG; "Show full screen" (max brightness hint, keeps screen awake while shown) | *Empty form:* placeholder code greyed with "Type something to make a code". *Invalid:* error next to field ("EAN-13 needs 12 or 13 digits"). *Too long:* "Too long for a QR code (max N characters)". *Save failed:* toast with cause |
| **Full-screen code** | Code centred at max size, label under it (SSID or text), close | Screen stays awake while visible (`ScreenAwake`) |
| **History** (only while history is on) | `SerenitySearchField`, list of `SerenityListTile` (type icon, title = host/SSID/first line, time), swipe or overflow → Delete (Undo toast); toolbar: Export, Delete all | *Empty:* "Scans you make will appear here." *Search no match:* "No scans match '…'". Tap → result sheet (same safety rules) |
| **Settings** | `SettingsScreen`: app row Keep scan history; core rows Appearance, Haptics, Support and rate, Help and about (5 rows, D15) | Turning history off with saved scans: dialog "Delete your 42 saved scans?" / "Delete scans" / "Keep scans" |

## 7. Permissions and privacy

| Permission | When asked | If refused |
| --- | --- | --- |
| Camera (`CAMERA` / `NSCameraUsageDescription`: "Used to scan QR codes and barcodes. Images never leave your phone.") | Only after the user taps **Start scanning** on the Scan screen's `PermissionCard` (DECISIONS-round1 #2); never at launch | Photo scan and Create work fully; `PermissionCard` per PLATFORM §7.3 |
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
  closes. Photos picked or shared for scanning are copied by `IncomingShare`/`PhotoPicker` into a `WorkDir` session
  under a generated name (PLATFORM SEC-05: `content:` URIs only, sniffed type, display name used only as a label)
  and deleted after decoding.
- The open result after process death is kept only in Flutter's state restoration bundle (OS saved-instance state,
  not in prefs and not in any backup), so "no history unless you turn it on" holds (SE-40, SEC-16).
- History (when on) is in `serenity_db`, in Auto Backup and iCloud backup (it's user data, D24). Wi-Fi passwords
  in history are stored as scanned (they're printed on the card anyway) and shown masked.
- **Store answers:** Play Data safety: no data collected, no data shared. App Store privacy label: Data Not
  Collected. `PrivacyInfo.xcprivacy`: generated by `serenity_tool sync` from the capability table (PLATFORM SEC-06:
  core → UserDefaults CA92.1 and FileTimestamp C617.1 for core `WorkDir` cleanup; files → DiskSpace E174.1), no tracking, no collected data;
  `build-ios.yml` fails on an undeclared required-reason symbol.

## 8. Implementation plan

### 8.1 Architecture (ENGINEERING §3–§9)

```
lib/
  domain/
    models/  ScanResult (payload text/bytes, format, corners?, time), Payload (sealed: KitPayload(BarcodeContent)
             | PixPayload | ProductPayload; kit's sealed BarcodeContent stays the one hierarchy for Wifi, Contact,
             Event, Geo, Phone, Sms, Email, Url, Text, Binary: SE-42, ARC-38), PhoneRisk (none | serviceCode |
             shortSms), CodeSpec (sealed, generator input)
    classify/  PayloadClassifier: upgrades kit `Text`/`Url` content to Pix or Product, flags phone service codes
               and short SMS numbers (§8.4); PixParser (EMV TLV + CRC16 check, ~120 lines, stays in the app)
    link_safety/  uses serenity_text UrlInspector; app adds the shortener list and product rules
    generate/  CodeComposer: CodeSpec → payload string (Wi-Fi escaping, vCard 3.0, MECARD), validation errors
  data/
    services/  NativeActionsService (MethodChannel: wifiAddNetwork, insertContact, insertEvent; thin, logic in
               Dart), HistoryDatabaseService (serenity_db via the injected DatabaseOpener)
    repositories/  ScanRepository (takes kit `BarcodeReader` + `Clock`: frames → debounced ScanResult stream),
                   HistoryRepository, CodeImageRepository (takes kit `BarcodeWriter`: PNG/SVG bytes)
                   (no `BarcodeEngine` pass-through layer: SE-42, ARC-37)
  ui/ scan/ result/ create/ history/ settings/   one ChangeNotifier view model per screen, Commands for
      open/join/save/export
```

- **Scan pipeline:** the injected `CameraService.open(frames: FrameOptions(...))` (DECISIONS-round1 #7; opened only
  after Start scanning or when permission is already granted) → `frames` (`LumaFrame`, throttled by the package to
  ~10 fps) → `BarcodeReader.decodeFrame(frame)` (decodes off the UI isolate; the README states 2–4 ms per frame,
  measured on the emulator in QR-0, real phone in protocol row QR-P1) → `ScanRepository` debounces on the injected `Clock` (same payload within 2 s of the
  last close, or while the sheet is open, is ignored; SE-45) → `ScanViewModel.result` → sheet. On result:
  `CameraSession.freeze()`; on close: `unfreeze()`.
- **Safety:** every URL goes through `UrlInspector` (warnings) and `SafeLauncher.open(uri, untrusted: true,
  allowedSchemes: {https, http, mailto, tel, sms, geo})`; the confirm sheet is ours (consistent copy), then
  `SafeLauncher` opens externally with no second dialog.
- **Process death (D22):** the open result sheet uses Flutter state restoration (`RestorationMixin`,
  `RestorableString` payload + `RestorableString` format; binary payloads as base64): the OS keeps it in the
  saved-instance bundle, never in prefs or backups (SE-40, SEC-16). Tested with `tester.restartAndRestore()`.
  Generator form fields are restorable the same way, except the Wi-Fi password (re-typed after process death,
  said in a hint). Nothing scanned is written to `KeyValueStore`.
- **Time:** every view model or repository with time behaviour (debounce, ≥2 s idle hook, Undo window) takes
  `Clock` in its constructor (SE-112); no `Timer`/`DateTime.now()` in `lib/` outside the kit's `SystemClock`.

### 8.2 Shared packages used

| Package | What qr uses |
| --- | --- |
| `serenity_core` | Shell, Settings, About, supporter, `Result`/Commands, `PrefKey<T>` (DECISIONS-round1 #12), `SafeLauncher` (+ `serenity_text` **`UrlInspector`**, §8.6), `ScreenAwake`, `Haptics`, `ExportService`/`ImportService`, `ShareService.shareFiles`/`shareText`, `ClipboardService.copy(sensitive:)` (PLATFORM SEC-11), `Clock` |
| `serenity_permissions` | `PermissionGate(camera)` |
| `serenity_camera` | `CameraService` (injected factory) → `CameraSession` (preview, frames, torch, zoom, freeze, focus); `FakeCameraService` in tests |
| `serenity_barcode` | `BarcodeReader` (frames, photos), `BarcodeWriter` (+ PNG/SVG), `BarcodeContent` (PLATFORM round 2, PLT-27; flutter_zxing moved into kit because bill-split also needs it) |
| `serenity_files` | `PhotoPicker`, `IncomingShare` (images + text), `GallerySaver`, `FileSaver`; core `WorkDir` (photo decode copies, PNG/SVG for Share; PLATFORM round 3b) |
| `serenity_db` | History table through the injected `DatabaseOpener` (only opened once history has been turned on) |
| `serenity_ui` | W1 set, `CameraOverlayFrame`, `ZoomSlider`, `TorchToggle`, `ResultSheet`, `PermissionCard`, `CopyableValue`, `SerenityChip`, `EmptyState`, `ErrorState`, `SerenityToast`, `SupportCard` via core's slot; `WarningLine` (icon + text, severity) and `CodePreview` (renders a bit matrix crisply at any size, high contrast in every scheme) |

`WarningLine` and `CodePreview` go into `serenity_ui` (W3) because doc-scanner/pdf-tools show warnings the same
way and bill-split shows codes too (`CodePreview`), so each has two or more named users (ARC-19 rule).

### 8.3 Third-party packages (ENGINEERING §13.1)

| Package | Publisher | Licence | GMS/ML Kit/Firebase | Network | Notes |
| --- | --- | --- | --- | --- | --- |
| `flutter_zxing` 4.2.0 (via `serenity_barcode`, PLATFORM round 2) | khoren.dev (verified) | MIT; zxing-cpp Apache-2.0 | none ("no ML Kit, no Google Play services, no network", README; source checked) | `readBarcodeImageUrl` exists, never called; no HTTP import in `lib/` (grep, 4.2.0) | Built from source with a native build hook. Brings `camera` (already in kit), `image_picker` (in kit), `image`, `intl`, `logging`, `web`. We import only `core.dart` and `content.dart` (inside kit; the app never imports it); its scanner widgets are unused and tree-shaken. Its content parsers (Wi-Fi, vCard, vEvent, geo) save us ~800 lines; Pix isn't among kit's `BarcodeContent` types, so `PixParser` stays in the app (SE-43). `readBarcodeImageUrl` is a banned entry point in `policy.yaml` (PLATFORM SEC-09) |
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

**Phone and SMS rules** (app `PayloadClassifier`, not `UrlInspector`; fixture test each, DECISIONS-round1 #14):

| Rule | Severity | Copy (en) | Actions |
| --- | --- | --- | --- |
| Number contains `*`, `#`, `,`, `;`, `p` or `w` (after percent-decoding, so `%23` counts) | danger | "This is a phone service code, not a phone number. Codes like this can change your phone's settings, such as forwarding your calls." | Copy only; no Call/Text |
| SMS to a number of ≤6 digits | caution | "Short numbers can charge you per message." | Text, Copy |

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
| `serenity_core` | `ShareService.shareText`, `shareFiles(List<ShareFile>)` with mime + suggested name (PLT-9) | image-resizer, pdf-tools, doc-scanner, voice-recorder |
| `serenity_core` | `ClipboardService.copy(text, {bool sensitive = false})` (PLATFORM SEC-11; requested in resolution-camera.md) | qr (Wi-Fi passwords); any app copying a secret |
| `serenity_files` | `GallerySaver.saveImage(bytes, name)` on `gal` 3.0.2 (midoridesign.studio, verified; BSD-3; released 2026-12-15; its manifest adds no permissions: app adds `WRITE_EXTERNAL_STORAGE maxSdk 28` and iOS add-only usage string) | image-resizer, doc-scanner |
| `serenity_files` | `FileSaver.saveAs(bytes, name, mime)`: Android `ACTION_CREATE_DOCUMENT` (Storage Access Framework, no permission, all API levels), iOS `UIDocumentPickerViewController(forExporting:)`. Needs ~120 lines native in the package: `file_selector_android` 0.5.2+13 has no save dialog (no `getSaveLocation` in its source) | image-resizer, pdf-tools, doc-scanner, voice-recorder |
| `serenity_files` | `IncomingShare` = files **and text**, `content:` URIs only, generated file names (PLATFORM SEC-05) | qr (text → generator), image-resizer, pdf-tools, doc-scanner |
| `serenity_barcode` | `decodeImage` reads the image header first, refuses >100 MP and downsamples to ≤4,096 px long edge before decoding (PLATFORM SEC-14) | qr, bill-split |
| `serenity_tool sync` | managed manifest support for "plugin permission kept with `maxSdkVersion`" (PLT-20) | image-resizer, doc-scanner |
| `serenity_ui` | `WarningLine`, `CodePreview` | doc-scanner, pdf-tools, bill-split |

### 8.7 Data model and migrations

`serenity_db` database `qr.db`, schema 1, created only when the user turns history on:
```sql
CREATE TABLE scan (id INTEGER PRIMARY KEY, payload TEXT NOT NULL, payload_is_base64 INTEGER NOT NULL DEFAULT 0,
  format TEXT NOT NULL, type TEXT NOT NULL, created_at INTEGER NOT NULL);
CREATE INDEX scan_created ON scan(created_at DESC);
```
Search is `payload LIKE ? ESCAPE '\'` (parameterized; `HistoryRepository` escapes `\`, `%` and `_` in the user's
text; tests search "100%" and "a_b", SE-44) over at most a few thousand rows; cap at 5,000 rows (oldest removed,
said in Settings). Settings are `PrefKey`s (DECISIONS-round1 #12): `qr.v1.historyEnabled` (bool, default false);
it has a contract test with corrupt values. Export envelope
`{"v": 1, ..., data: {scans: [...]}}` with a frozen fixture per released `v` (DECISIONS-round1 #13).

## 9. Risks and unknowns

1. **Scan speed and blurry close-ups on low-end phones** (CameraX autofocus, no ML Kit). Spike QR-0: run zxing on
   host and emulator against 10 rendered fixtures (small, glossy-simulated, damaged, inverted) with conservative
   defaults; time-to-result on 10 printed codes with a real phone is protocol row QR-P1 (critic CR-02). Decide frame size (720p vs 1080p analysis) and whether `tryHarder`/`tryInvert` stay on.
2. **First-launch friction:** the Start scanning tap (DECISIONS-round1 #2) costs one tap once; later launches are
   0 taps. Nothing to decide.
3. **Unicode homograph detection is heuristic.** We flag punycode and mixed scripts; whole-script Cyrillic
   look-alikes (`раураl.com` all Cyrillic) are still flagged by "uses special characters". Say "check", never
   "safe". Never show a green "safe" badge.
4. **iOS event editor permission on iOS 15–16** (§8.5). Fallback is the `.ics` share.
5. **Store policy:** Apple 4.2 (minimum functionality) is fine with a generator + safe preview; Play's
   "Deceptive behavior" bans claims like "virus-free scanning" — copy says "shows the link before opening".
6. **`flutter_zxing` single-maintainer risk.** It's a thin FFI over zxing-cpp; if abandoned, fork it into the
   org (MIT) rather than switch engines. Kit `serenity_barcode` is the only code that touches it, so the blast
   radius is one kit package; the app holds no flutter_zxing types. Listed in PLATFORM's plugin risk register
   (ARC-11) with that exit plan.
7. **APK size**: zxing-cpp adds native code per ABI **(measure in QR-1; budget estimate 9–11 MB arm64)**.

## 10. Plan items

Prerequisites (PLATFORM round 2 ids): PLT-21 (permissions), PLT-22 (camera, ds W3), PLT-23 (files), PLT-24 (camera frames), PLT-33 (db,
before QR-10), PLT-29 (CsvWriter, before QR-11), plus the §8.6 kit additions as QR-K1…K3 = PLT-25, PLT-26, PLT-27 (`serenity_barcode`
is part of PLT-27); they land in kit before the app items that need them. `ClipboardService.copy(sensitive:)` lands
before QR-5 (requested of PLATFORM).

Rules for every item (SE-41, SE-46, X1): each item adds its strings in en, pt (Brazilian) and es (neutral Latin
American) in the same PR (DECISIONS-round1 #6); each feature item's "done when" includes the widget or integration
test for its features' ACs. The repo already exists (README only, from `scripts/create-repos.sh`); `new-app` fills it from the template in QR-1's PR (ARC-77).

| Id | Item | Done when |
| --- | --- | --- |
| QR-K1 | (= PLATFORM PLT-25) kit: `UrlInspector` + punycode decoder + `SafeLauncher.allowedSchemes` | RFC 3492 vectors pass; each §8.4 rule has a fixture test; 100% coverage |
| QR-K2 | (= PLATFORM PLT-26; `ShareService` already in PLT-9) kit: `ShareService.shareText/shareFiles`; `serenity_files` `GallerySaver` + `FileSaver` (native) + `IncomingShare` text | fake tests; manual check on Android 9 and 14 + iOS simulator noted in `docs/perf.md` of kit |
| QR-K3 | (= PLATFORM PLT-27) kit: `serenity_barcode` + ds `WarningLine`, `CodePreview` | goldens ×4 + tablet, a11y |
| QR-0 | Spike: zxing on host + emulator (rendered fixtures), frame size, flags; APK size; conservative defaults until QR-P1 | `docs/decisions/0002-scan-engine.md` with numbers |
| QR-1 | App from template (`new-app qr`), `serenity.yaml` (camera, barcode, files, permissions, text; db added at QR-10) | green CI, APK builds, permission diff = CAMERA only |
| QR-2 | Domain: `PayloadClassifier`, `PixParser`, fixtures for every type | 100% domain coverage |
| QR-3 | Scan screen + `ScanRepository` debounce (`Clock`) + permission states incl. Start scanning (F1, F2, F7, F12) | widget tests for each state; F1/F2/F7/F12 AC tests incl. "no dialog before Start scanning"; integration test with fake frames |
| QR-4 | Result sheet + typed cards + link card with warnings + phone service-code rules + focus/announcement on open (F2 a11y part, F3, F4) | goldens for each card and warning; F3/F4 AC tests |
| QR-5 | Actions: open-with-confirm, copy (sensitive flag), share, call/SMS/email/maps handoff (F5, F6) | F5/F6 AC tests: no launch without confirm; refused schemes; no Call for service codes; sensitive copy flag |
| QR-6 | Scan from photo + chooser + >100 MP refusal (F8) | F8 AC test on fixture images incl. none/many/oversized header |
| QR-7 | Create: text/link + Wi-Fi + live preview + share/save PNG/SVG (F9–F11) | F9–F11 AC tests; round-trip tests; save via fakes |
| QR-8 | MVP polish: state-restoration of the result sheet and forms (`restartAndRestore` test), supporter slot (`isIdle`), pt/es wording machine-checked (pt review is protocol row QR-P4), store listing, screenshots incl. pseudo-locales (ARC-22) | DELIGHT checklist ✅/N/A; `test-build` APK |
| QR-9 | Native actions: Wi-Fi add (Android 11+), contact/event insert with `.vcf`/`.ics` fallback (F13, F14) | F13/F14 Dart-side AC tests with a fake channel; thin native code (no branches beyond intent building); real-phone check is protocol row QR-P2 (SE X6) |
| QR-10 | History opt-in: db, tab appears/disappears, list, search (`ESCAPE`), delete/undo, delete all, off → "Delete your N saved scans?" (F15) | F15 AC test; migration harness fixture for schema 1 |
| QR-11 | History export/import + CSV escaping + import validation (F16) | F16 AC test; injection fixture test; envelope `v1` fixture |
| QR-12 | Generate contact/phone/SMS/email + barcodes with check digits (F17, F18) | F17/F18 AC tests; round-trips |
| QR-13 | Share intake (F19), haptics (F20), settings row (F21) | F19–F21 AC tests; Android intent-filter integration test |
| QR-14 | 1.0 release PR: DELIGHT pass, emulator perf numbers, store answers (store text checked against §3 items 3 and 4: no "built-ins can't" claim), `docs/device-protocol.md` | release checklist done |

### Maintainer protocol (critic CR-02: not done-whens; on the `test-build` APK whenever you choose)

| Row | What | How | Minutes |
| --- | --- | --- | --- |
| QR-P1 | Scan speed | Scan 10 printed codes (a menu, a product barcode, a small or glossy one, a screen): each under ~1 s; note misses in `docs/perf.md` | 10 |
| QR-P2 | Native actions (F13, F14) | Scan a Wi-Fi code and add it; scan a contact and an event and add each | 5 |
| QR-P3 | Cold start and "Don't keep activities" (D06, D22) | As in units' protocol | 5 |
| QR-P4 | pt wording (optional) | Read the pt screens and store text | 10 |

## 11. Questions for the maintainer

Former Q1 (camera dialog on first launch) is closed by DECISIONS-round1 #2: a **Start scanning** button gates the
dialog. Shared questions (supporter prompt, pt/es variants, thin-adapter coverage, repository gates) are asked once in
DECISIONS-round1, not here.

1. **History off by default, as you asked, with no nudge to turn it on?** Recommended: yes, and no tip
   suggesting it either; the History tab only appears once it's on, so the app has two tabs by default.
2. **Show Pix (BR Code) details (payee, city, amount, key) with "Copy Pix code" only?** Recommended: yes. It's
   read-only, helps spot a swapped QR on a payment terminal, and never initiates a payment.
3. **Include a small bundled shortener list for the "short link" warning?** Recommended: yes (10 hosts, updated
   with app releases). Unshortening would need the network, which we don't use.
