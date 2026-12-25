# Software-engineer review · round 1

Reviewer: `software-engineer` (agents/software-engineer.md). Inputs: `specs/PLATFORM.md` (draft v2) and the 20 app
specs in `specs/`, against ENGINEERING.md, DELIGHT.md §2/§5/§8, ANTI-FEATURES.md C/F and DECISIONS.md. Existing code
in `units`, `design-system`, `app-core`, `app-template` read for reference only.

Finding ids are numbered across the whole file (SE-01 … SE-112; SE-67, SE-70 and SE-88 are unused, folded into
other findings) so none repeats in later rounds. Findings that are
the same pattern in several specs are listed in each spec they affect (the plan in that spec has to change) and
summarised once in the cross-app section at the end.

Facts checked while reviewing (Dec 25): Flutter 3.50.4 `widgets.dart` declares `enum Orientation` (media_query.dart)
and exports only `Matrix4` from vector_math; Dart SDK `Object.hash` doc says the value "is *not* guaranteed to be
stable over different runs of the same program"; `intl` 0.20.x `DateSymbols.FIRSTDAYOFWEEK` is 6 (Sunday) for `pt`,
`en_US`, `es_MX` and 0 (Monday) for `es`; `image` 4.3.0 in the local pub cache has a WebP decoder and no WebP or HEIC
encoder (4.14.0 not checked).

Counts: **0 blockers, 49 majors, 60 minors** (58 minors in spec sections + 2 cross-app). Every spec:
`approve with changes`.

---

## Engineering review: PLATFORM · round 1
Spec: specs/PLATFORM.md

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-01 | major | §2.3 `serenity_camera`, `serenity_audio`, `serenity_db` | `CameraSession.open`, `AudioEngine.init` and `SerenityDatabase.open` are **static** members of the interfaces. View models and repositories that call them can't be given a fake, so magnifier, qr, bill-split, doc-scanner, the six audio apps and the ten db apps can't test "open fails / camera busy / db corrupt" paths without real plugins (ENGINEERING §4 constructor injection, §12 "every command running → error"). | Replace each static with an injectable factory interface held in `AppDependencies`: `abstract interface class CameraService { Future<Result<CameraSession>> open({Lens, CaptureQuality, PreviewQuality, FrameOptions?}); }`, `AudioEngineFactory.init(AudioProfile)`, `DatabaseOpener.open(name, {version, migrations, background})`. `testing.dart` ships `FakeCameraService`, `FakeAudioEngineFactory`, `InMemoryDatabaseOpener` (sqflite_common_ffi). Keep `registerActionHandler`/`registerBackgroundHandler` static (they register entrypoints, nothing to fake). |
| SE-02 | major | §2.3 names | Exported names collide: (a) `serenity_sensors.Orientation` vs Flutter's `widgets.dart` `enum Orientation` (every compass/level widget file imports both → "ambiguous import" compile error on use); (b) `Precision` is defined twice, in `serenity_text` (`SignificantFormatter(p: Precision.auto())`) and `serenity_notify` (`scheduleAt(precision: Precision.inexact)`); focus-timer, habits, water and meds import both. The agent will paper over it with `hide`/prefixes differently per app. | Rename now, before any code: `Orientation` → `TiltSample` (pitch, roll, gravity, timestamp); text's `Precision` → `DigitPrecision`; notify's → `DeliveryTiming {exact, inexact}`. Add a kit test that imports every `serenity_*` library plus `package:flutter/widgets.dart` in one file and compiles (catches future clashes). |
| SE-03 | major | §2.3 `serenity_time` `Clock` | `Clock { now(); stopwatch(); }` has no way to create timers. `SegmentClock.ticks` (250 ms), `CueScheduler` refill (500 ms / 100 ms), and every debounce/throttle in the apps use `dart:async` `Timer`, which `FakeClock` doesn't drive. Plain `test()` view-model tests then wait on real time (ENGINEERING §12 "inject clocks, seeds and timers; no real delays"), and `FakeClock`'s stopwatch can drift from the timer it doesn't control. | Extend the interface: `Timer timer(Duration d, void Function() cb)` and `Timer periodic(Duration d, void Function(Timer) cb)`. `FakeClock` advances wall time, the stopwatch and pending timers together through one `elapse(Duration)` (built on `package:fake_async` from dart.dev, dev-only, or ~60 lines of our own). Rule in ENGINEERING §12: no direct `Timer(`/`Timer.periodic(`/`DateTime.now()`/`Stopwatch()` in `lib/` outside `SystemClock` (policy-script grep). |
| SE-04 | major | §4, §8 (PLT-22, PLT-37, PLT-44, PLT-45, PLT-52) | Kit CI is `ci.yml kind: kit` only (unit + goldens on Linux). Yet PLT-37 is done "when a fixture partial ADTS file remuxes in an Android emulator test", PLT-44/45 when "emulator test: …", PLT-52 with forced idle, and roughly 1,300 lines of kit Kotlin/Swift (sensors, notify receivers, mic remux, SAF saver, deviceLocal, TTS, free space) have no automated test at all beyond "device check logged". Those done-whens can't be verified by CI, so auto-merge either merges unverified native code or the items never close. | Add PLT item "kit emulator job" before PLT-17: `catalog/` doubles as an `integration_test` host app; `kit.yml` gets an `integration` job calling `integration-test.yml` with `app-path: catalog` on API 34 x86_64. Each capability package with native code ships `catalog/integration_test/<pkg>_test.dart` exercising its channel on the emulator (sensor fake via `adb emu sensor set`, remux of a committed ADTS fixture, SAF save via `ACTION_CREATE_DOCUMENT` stub, broadcast receivers via SE-09). Pure-Kotlin logic (display-rotation remap, ADTS framing) gets JVM unit tests run by `./gradlew :<pkg>:testDebugUnitTest` in the same job. |
| SE-05 | major | §2 (all capability packages), ENGINEERING §12 | Packages must hit 100% coverage, but code that calls plugin singletons or FFI (`SoLoud.instance`, flutter_zxing's `zx`, `PdfDocument.openFile` in pdfrx_engine, `FlutterImageCompress`, `record`, `InAppPurchase.instance`, `HomeWidget`) can't run in `flutter test`. As written, PLT-27/28/30/40/49 can't pass the gate without the agent weakening it (ENGINEERING §0.7). | Write the rule into PLT-6 (ENGINEERING §12 + ADR): every plugin is wrapped by one adapter class that takes the plugin object through its constructor and holds no logic; adapter tests use `mocktail` mocks of the plugin type (allowed: SDK types). Plugin entry points that are static/top-level (`PdfDocument.openFile`, `FlutterImageCompress.compressWithFile`) go behind a one-method port in `lib/src/native/` (≤20 lines per file, no branches), the only paths excluded from the unit gate, covered instead by the SE-04 emulator job. CI checks the exclusion list matches `lib/src/native/**` and that no file there exceeds the cap. Q1. |
| SE-06 | major | §2.2, §8 PLT-27, PLT-40, PLT-49, PLT-30 | Several done-whens assume the real native engine runs in host `flutter test`: PLT-27 "decode fixtures (QR, DataMatrix, EAN-13…)", PLT-49 "round-trip tests (order, rotation, 300 pages)", PLT-40 pixel-equality through `flutter_image_compress`, PLT-30 latency. Unverified: whether flutter_zxing's native build hook compiles zxing-cpp for the Linux host under `flutter test`, whether `pdfium_flutter` provides a Linux PDFium for tests (pdfrx_engine's pure-Dart path downloads PDFium at runtime: network during tests, no checksum), and `flutter_image_compress`/SoLoud have no host implementation used by tests. | In each item's spike note, verify host availability first (`flutter test` on a scratch package calling `zx.readBarcode` / `PdfDocument.openFile` on ubuntu-latest). Where it works, pin the host binary by checksum and cache it (never a runtime download). Where it doesn't, move that test to the SE-04 emulator job and say so in the done-when. Grade stays major until verified. |
| SE-07 | major | §8 plan items | Several PLT items are far over "one PR, ≈400 hand-written lines" (ENGINEERING §17): PLT-4 (whole `serenity_tool check`: platform + policy + layers + fixtures), PLT-9 (11 APIs: KeyValueStore, PickedFile, envelope, Export/Import, DocumentPicker, ShareService, Clipboard, SafeLauncher, ScreenAwake, Haptics, LiveSourceLifecycle), PLT-14 (template rebuild + `new-app` + `sync` writing ~15 managed files), PLT-16 (8 workflows + `store`), PLT-17 (API + fakes + smoothers + Kotlin), PLT-22 (camera session + manifest removal + 4 ds components), PLT-30, PLT-31, PLT-32 (SegmentClock + 4 components ×9 goldens), PLT-35 (notify v1 + sync keys + `BarChart`), PLT-43 (homewidget + sync templates + 5 components). | Split each into sub-items with their own done-when, e.g. PLT-9a KeyValueStore + deviceLocal API, 9b Export/Import + DocumentPicker, 9c Share/Clipboard/SafeLauncher, 9d ScreenAwake/Haptics/LiveSourceLifecycle; PLT-16a build-android + size + aapt2 diff, 16b build-ios, 16c integration-test, 16d test-release/release, 16e publish skeletons + lint, 16f `store`; PLT-32a SegmentClock, 32b TimerReadout+ReorderList, 32c SwatchPicker+VolumeSlider; PLT-35a Notifier+channels, 35b RollingScheduler, 35c sync keys, 35d BarChart; etc. Rule in §8: "a component lands in its own PR with its goldens". |
| SE-08 | major | §2.3 `serenity_test` | At least nine MVP acceptance criteria say "kill and relaunch" / "process death" (units F2, level F11, interval F14/F17, focus F10, metronome F21, white-noise F13, sound-meter F11, qr §8.1, pdf-tools §8.1). `integration_test` can't kill the process, and there's no shared harness, so each app will improvise; a test that reuses an in-memory fake passes without testing persistence. | Add `relaunch(WidgetTester t, {Duration advance})` to `serenity_test`: unmounts the app, disposes `AppDependencies`, re-opens `KeyValueStore`/db from the same on-disk test directory (real `SharedPreferencesWithCache` on a temp dir via the platform-interface fake, sqflite_common_ffi file DB), advances `FakeClock`, pumps `main`'s composition root again. ACs say "relaunch (serenity_test `relaunch`)". Add one manual "Don't keep activities" row to the release checklist for real process death (D22). |
| SE-09 | major | §2.3 background write path, §8 PLT-44/45/52 | Habits F9/F13, water F8/F11 and meds F5/F9 are specified as emulator integration tests of notification actions, widget taps, boot/time-zone broadcasts. `integration_test` can't tap the notification shade or a home-screen widget, and can't send `adb` broadcasts or reboot (a reboot kills the test runner). PLATFORM names no harness, so PLT-44's own done-when is unbuildable as written. | PLT-44 ships `BackgroundHarness` in `serenity_notify/testing.dart`: from an integration test, `fireNotificationAction(id, actionId)` and `fireWidgetAction(uri)` start the registered entrypoint in the second engine exactly as the plugin does (plugin's own background-callback path), then the test resumes the app and asserts. System events (BOOT_COMPLETED, TIMEZONE_CHANGED, TIME_SET, MY_PACKAGE_REPLACED, force-idle) run as a host-side script in `integration-test.yml` behind an input `system-events: true`: `adb shell am broadcast …` / `dumpsys deviceidle force-idle` between two test phases (phase 1 schedules, phase 2 asserts `pending()`); reboot stays in the manual protocol. Patrol only if this harness fails (ADR). |
| SE-10 | major | §2.3 `serenity_mic` + `serenity_audio` (iOS) | Two packages configure `AVAudioSession`: `record` sets its own category when recording (and serenity_mic adds `.measurement`), while SoLoud plus `audio_session` set playback categories. Tuner F8 plays a reference tone while the mic session is active (a `.record` category silences output), and voice-recorder switches between record and play. Nothing says who owns the session, so behaviour depends on call order. | One owner: `serenity_core` gets `AudioSessionPolicy` (data only: `playback`, `mixWithOthers`, `measure`, `measureAndPlay`); `serenity_audio` applies it through `audio_session`; `serenity_mic` starts `record` with its iOS option to leave the session alone **(verify the option's name in record 7.2.0's `IosRecordConfig`)** and asks the policy for `measure`/`measureAndPlay`. Add a catalog integration test on iOS simulator: start mic, play tone, both work. Tuner F8 alternatively stops the mic during the tone (SE-65). |
| SE-11 | major | §2.3 `serenity_pdf` `PdfDoc` | No text access. pdf-tools F16 ("the rest of the page's text remains selectable") and meds F14 ("PDF text extraction test finds every row") need a text oracle; meds embeds Noto as a CID font, so its content streams hold glyph ids and a byte search can't find the words. | Add `Future<Result<String>> pageText(int page)` to `PdfDoc` (pdfrx_engine's page text loading over `FPDFText_*`) and expose it in `testing.dart` as `PdfTextOracle` so meds can use `serenity_pdf` as a **dev** dependency for its report test. Land it in PLT-49. |
| SE-12 | minor | §2.3 `SpeechRenderer` | "Cached by text + voice hash": if the cache file name uses `hashCode`/`Object.hash`, it changes every run (documented unstable), so the cache never hits. | Specify the key: lowercase hex of FNV-1a-64 over `utf8(locale + voiceId + text)` (10 lines in `serenity_text`, tested with fixed vectors); reuse it for any persisted hash. |
| SE-13 | minor | §2.3 `LocaleNumberParser` | Contract doesn't say what happens to trailing text; units F3 needs "5 km" → 5 and a hint. | `NumberParse.ok(value, {readAs, ignoredSuffix})`; table cases for suffix, leading sign, unicode minus, "1 1/2"; app shows "Read as 5 (km ignored)". |
| SE-14 | minor | §2.3/§7.8 `CsvWriter` | Header-only API; sound-meter F8 wants metadata lines before the table (which also breaks spreadsheet import). | Keep `CsvWriter` strictly tabular; add `ExportService.share(envelope, csv:, csvMetadata: Map<String,String>)` that writes metadata as extra constant columns or as a `.json` sidecar. Pick one in PLT-29. |
| SE-15 | minor | §2.3 `serenity_files` `Storage` | `Storage.freeBytes` is a mysterious name for a type that only reports free space, and it's a static (no fake). | `abstract interface class FreeSpace { Future<int?> bytesAvailable(Directory d); }` with `FakeFreeSpace`; inject it. |
| SE-16 | minor | §2.3 `CameraSession.open` | No preview resolution parameter; magnifier §8.7 then reaches for the plugin's `ResolutionPreset.high`. | Add `PreviewQuality {standard720, high1080, max}` to `open`, mapped to `ResolutionPreset` inside the package. |
| SE-17 | minor | §4 `ci.yml` coverage | Kit coverage scope isn't stated for `catalog/` (an app, never shipped) and `serenity_versions` (no code). | `ci.yml kind: kit` measures `packages/*/lib` only; `catalog/` runs its widget tests but is excluded from the 100% gate. |

### Declined to judge
- `pdfrx_engine` depending on `http` and flutter_zxing's URL helper vs ANTI-FEATURES 19 "CI fails on HTTP client dependencies": supply-chain/policy question for security-expert.
- One kit monorepo vs separate repos, lock-copy versioning, Dependabot off in apps: software-architect.
- Store declarations (FGS types, exact alarms, Health apps): security/critic.

### Questions for the maintainer
- Q1: Thin plugin adapters (≤20-line ports in `lib/src/native/`, no branches) may be excluded from the 100% unit coverage gate, provided an emulator integration test covers them in kit CI (SE-04, SE-05)? Recommended: yes. Without it the gate can't pass for camera, audio, barcode, mic and pdf packages, and the agent would be pushed to weaken it.

Verdict: approve with changes

---

## Engineering review: units · round 1
Spec: specs/units.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-18 | major | §10 UNT-3…UNT-17 | Feature items' done-whens cite their ACs ("F2 AC passes", "F1/F4/F8 ACs") but the emulator job (`integration-test.yml`) only arrives with PLT-16, which comes after them; UNT-17 then adds 17 integration tests in one PR (well over ≈400 lines). Features merge without their AC test, and UNT-17 is unreviewable. | Move PLT-16c (integration-test workflow, SE-07) before UNT-3. Each UNT item writes the integration test for the ACs it implements (done when that test is green in CI). UNT-17 shrinks to "screenshots per locale + pseudo-locale run". |
| SE-19 | minor | §8.1 `domain/models/precision.dart` | Own `Precision` type alongside `serenity_text`'s (SE-02): an ambiguous name in `converter_view_model.dart`. | Use `serenity_text`'s precision type (after SE-02's rename); delete the app model. |
| SE-20 | minor | §4 F3 | "Pasted '5 km' → 5 with 'km' ignored" silently converts 5 km as 5 miles when the from-unit is mi. | Show the existing "Read as" hint for an ignored suffix ("Read as 5 · km ignored", SE-13); add the table case. A unit switch from the suffix is a 1.1 option (natural-language search). |
| SE-21 | minor | §4 F13, §8.4 | "Region read once from the platform locale": no seam named, yet the AC uses "fake locale US / BR / GB". | `RegionSource` interface in `data/services` (impl reads `PlatformDispatcher.instance.locale`), fake in `testing/fakes`; `regional_defaults` takes the region code. |
| SE-22 | minor | §8.1 `ConverterViewModel` | 300 ms debounced save and flush on `paused` need the clock seam (SE-03) and a test for "paused before the debounce fires". | Construct the VM with `Clock`; add VM tests: save after 300 ms of fake time; `onPaused()` flushes immediately. |
| SE-23 | minor | §8.3 `resolveLegacy` | Tombstone mapping for removed units when none has been removed: speculative generality. | Drop it from 1.0; the first PR that removes a unit adds the map and its test. Keep the "ids are a contract" rule. |
| SE-24 | minor | §8.3 export N/A | ENGINEERING §9/D24 require export for user-created data; favorites are user-created. The spec waives it with "if the maintainer disagrees" instead of asking. | Move it to §12 as Q5 ("Favorites and recents aren't exported; Auto Backup covers them?" Recommended: yes) so the waiver is a recorded decision, and the ADR 0004 cites the answer. |

### Declined to judge
- Store name "Unit Converter – No Ads" and minimum-functionality risk: critic/ux.
- Regional default choices per country: ux-expert.

### Questions for the maintainer
- none beyond SE-24's proposed Q5.

Verdict: approve with changes

---

## Engineering review: compass · round 1
Spec: specs/compass.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-25 | major | §4 F2, §8.7 | F2 is a "unit test of the fusion path" (tilted 35° → 120° ±1°) and §8.7 says "Fusion and WMM are pure Dart", but PLATFORM puts fusion in native code (rotation vector / CMDeviceMotion) and also decides `Heading.axis` "auto with hysteresis" natively. As written there's no Dart fusion to test, and the 65°/10° hysteresis AC only checks a value the fake emits. | Split: native emits `pitch`, `roll`, `headingScreenTop`, `headingBackCamera`, accuracy, field; a pure-Dart `PointingAxisSelector` (on `Hysteresis`) in `serenity_sensors` picks the axis: F2's switch AC tests that class with fixtures. The ±1° tilt accuracy becomes a *device* row in `docs/perf.md` (and a kit emulator check with `adb emu sensor set`, SE-04). Fix §8.7 wording. |
| SE-26 | major | §10 CMP-11 | Same as SE-18: ACs in CMP-2…CMP-10 merge without their integration tests; CMP-11 batches all of them. | Each CMP item adds its AC integration tests; CMP-11 = screenshots + pseudo-locale only. |
| SE-27 | minor | §10 CMP-2 | `CompassViewModel` on `FakeOrientationSource` waits for PLT-18 (iOS native) for no reason. | CMP-2 needs PLT-17 (API + fakes) only; PLT-18 gates CMP-12's iOS device check. |
| SE-28 | minor | §8.1 | Time-based logic (interference "over 1 s", text throttle 10 Hz, announcements ≤1 per 2 s, location 20 s timeout) has no named time source. | Inject `Clock` (SE-03) into `CompassViewModel`, `TrueNorthViewModel` and `InterferenceDetector` (window by sample timestamps, not arrival count); table tests on fake time. |
| SE-29 | minor | §8.1 WMM | "Coefficient generator script" output path and check are unstated (ENGINEERING §5 no build-time codegen). | Commit `wmm2025_coefficients.dart` plus `tool/wmm/generate.dart`; a unit test regenerates from the committed `WMM.COF` and diffs. |

### Declined to judge
- Coarse-location permission and Play Data safety wording: security-expert.
- 4.2 duplicate-of-built-in risk on iOS: critic.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: level · round 1
Spec: specs/level.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-30 | major | §4 F6, §8.4, PLATFORM §2.3 | Hold averages "the last 0.5 s of samples", but `OrientationSource.rawGravity` is `Stream<Vector3>` with no timestamps; a count-based window changes with `setRate`, device rates and dropped events, so the AC (mean within 0.05°) is nondeterministic. | Change the API to `Stream<GravitySample>` (`Vector3 g`, `Duration timestamp` from the sensor event) and have `WindowMean` select by timestamp; fixture tests with irregular spacing. |
| SE-31 | major | §10 LVL-12 | Same as SE-18 (integration tests batched at the end). | Each LVL item adds its AC tests; LVL-12 = screenshots + pseudo-locale. |
| SE-32 | minor | §10 LVL-3, LVL-11 | LVL-3 is a no-code adoption item; LVL-11 moves keys to `deviceLocal` later although PLT-20 already lands before level. | Fold LVL-3 into LVL-4. Write `CalibrationRepository`/`RulerScaleRepository` on `KeyValueStore.deviceLocal` from LVL-5/LVL-8 and drop LVL-11 (its restore test moves into LVL-8). |
| SE-33 | minor | §6 orientation | Portrait lock per tab (`SystemChrome.setPreferredOrientations`) is a platform call with no seam. | `OrientationLock` service (`lockPortrait()`, `unlock()`) with a fake; widget test asserts lock on Level/Protractor and unlock on Ruler/Settings. |
| SE-34 | minor | §10 LVL-2 | Depends on PLT-18 (iOS native) although it runs on fakes. | Needs PLT-17 only. |

### Declined to judge
- "Three tools in one app" scope: critic.
- iOS ruler starting uncalibrated: ux-expert.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: magnifier · round 1
Spec: specs/magnifier.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-35 | major | §8.1, §10 MAG-7, Q2 | Sharing a filtered JPEG needs a JPEG encoder. `dart:ui` only encodes PNG, `serenity_image` lands at app 13, and an app-direct `image` dependency isn't allowlisted (`serenity_tool check` fails on it). Q2's "~60-line pixel loop" applies the matrix but can't produce a JPEG. | Render the still through `ColorFilter.matrix` into a `PictureRecorder`, downscale to ≤12 MP, `toImage` → `toByteData(format: png)` and share a PNG (no EXIF by construction). AC F10 says PNG. Switch to JPEG via `serenity_image` when it lands (follow-up item). Q2 then has nothing to decide. |
| SE-36 | major | §10 MAG-10 | Same as SE-18. | Each MAG item adds its AC tests; MAG-10 = screenshots + pseudo-locale. |
| SE-37 | minor | §4 F12 | "Not covering more than 35% of the view (golden check at 2×)": a golden can't assert a ratio. | Widget test at 2.0× text and 320×640: `tester.getSize(controlBar).height / viewHeight ≤ 0.35`; goldens stay for looks. |
| SE-38 | minor | §4 F4 | "Deleted … on app close" isn't observable or reliably possible. | "Deleted on unfreeze, on `paused`, and at the next start" (matches §8.6); test each. |
| SE-39 | minor | §8.7 | `ResolutionPreset.high` names a plugin type in the app spec. | Use `PreviewQuality.high1080` (SE-16). |

### Declined to judge
- Android-first publishing and 4.2 risk: critic.
- Quick Settings tile API-level details: verified in MAG-9 by the spec itself.

### Questions for the maintainer
- Q2 becomes unnecessary if SE-35 is accepted (PNG now, JPEG later).

Verdict: approve with changes

---

## Engineering review: qr · round 1
Spec: specs/qr.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-40 | major | §8.1 process death | `qr.pendingResult` writes the scanned payload to shared preferences, which are in Android Auto Backup and iCloud backup. With history off, a scanned Wi-Fi password or link still persists and can reach the cloud, contradicting F15 "keeps no history unless you turn it on". | Use Flutter state restoration (`RestorationMixin`, `RestorableString` for payload + format) on the result sheet: the OS keeps it in the saved-instance bundle, not on disk backups; test with `tester.restartAndRestore()`. If restoration isn't used, store it in `KeyValueStore.deviceLocal` and clear it on close and on next start. |
| SE-41 | major | §10 QR-8 | "MVP polish: … l10n pt/es" defers translations, but CI fails on any untranslated key for a locale in `serenity.yaml` (ENGINEERING §10 [CI]); QR-3…QR-7 would be red, or the agent would drop pt/es from `serenity.yaml` meanwhile (a weakened check, §0.7). | Every item ships en/pt/es strings for what it adds (done-when "l10n check green"). QR-8 keeps only "native review of pt/es wording" and store listing/screenshots. |
| SE-42 | minor | §8.1 `BarcodeEngine`, `PayloadClassifier` | `BarcodeEngine` only forwards to `serenity_barcode` (Middle Man); `PayloadClassifier` re-declares the kit's `BarcodeContent` hierarchy (Wifi, Contact, Event, Geo, Phone, Sms, Email, Url, Text, Binary) as app types. | Inject `BarcodeReader`/`BarcodeWriter` directly. Keep app types only for what the kit lacks: `PixPayload`, `ProductPayload`; classify by wrapping `BarcodeContent` (`sealed class ScanContent { KitContent(BarcodeContent c) \| Pix(...) \| Product(...) }`). |
| SE-43 | minor | §8.1 vs §8.3 | §8.1 writes a `PixParser` (~120 lines); §8.3 says flutter_zxing's parsers already cover "payments incl. Pix" — but PLATFORM's `BarcodeContent` has no Pix type, so they can't be used without importing the plugin. | Keep `PixParser` in the app (CRC16 + TLV, fixture tests), and strike "incl. Pix" from §8.3's savings claim. |
| SE-44 | minor | §8.7 search | `payload LIKE ?` with user input treats `%` and `_` as wildcards. | `LIKE ? ESCAPE '\'` with escaping in `HistoryRepository`; test "100%" and "a_b". |
| SE-45 | minor | §8.1 `ScanRepository` | "Same payload within 2 s is ignored" and F1 "within 1 s of fake time" need the clock seam. | Inject `Clock` (SE-03); table test for repeat/different payload across the 2 s window. |
| SE-46 | minor | §10 QR-4, QR-5, QR-7, QR-12 | Done-whens name goldens/round-trips but not the AC tests for F3–F11, F17, F18. | Add "Fn AC test (widget or integration)" to each item's done-when. |

### Declined to judge
- Camera dialog on first launch vs ANTI 21 (Q1): ux-expert.
- Link warning rules and punycode copy: security-expert.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: sound-meter · round 1
Spec: specs/sound-meter.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-47 | major | §10 SND-12 | Same as SE-18. | Each SND item adds its AC tests; SND-12 = screenshots + pseudo-locale. |
| SE-48 | minor | §8.1 pipeline isolate | A long-lived isolate with `SendPort` makes `MeterViewModel` tests async across isolates and hard to step deterministically; the work is ~0.1 ms per frame by the spec's own estimate. | Put the pipeline in a pure `MeterPipeline.process(PcmFrame) → List<LevelReading>` and run it through a `MeterRunner` interface: `InlineMeterRunner` (tests, and default) and `IsolateMeterRunner` only if the SND-2 profile shows >2 ms/frame. |
| SE-49 | minor | §4 F5 | The test oracle is "the standard's table **(verify)**"; the filters are also only specified for 44.1/48 kHz while `MicSession` may deliver 16 kHz on `VOICE_RECOGNITION`. | Test against IEC 61672-1's analytic A/C weighting expressions (Annex E) at the standard frequencies, at every rate `MicSession` may report (16, 44.1, 48 kHz); above Nyquist/0.8 mark bands "not measurable" and the AC says so. |
| SE-50 | minor | §4 F8 | Metadata "header lines" before the CSV header make the file fail to import as a table. | Per SE-14: either add constant columns (`weighting,response,offset_db,start`) or a `.json` sidecar; AC updated. |
| SE-51 | minor | §10 SND-11 | Separate item to move the offset into `deviceLocal`, although PLT-20 lands before sound-meter. | Write `CalibrationRepository` on `deviceLocal` in SND-4; drop SND-11. |

### Declined to judge
- Health/reference-scale wording and "certified" claims: ux/critic.
- Microphone privacy statements: security-expert.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: interval-timer · round 1
Spec: specs/interval-timer.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-52 | major | §10 INT-5 | Home + three forms (Tabata, EMOM, AMRAP) + quick cards + first-launch default + cold-start integration test in one PR is well over ≈400 lines. | INT-5a Home + quick cards + last-used card + default Tabata (F15, D01); INT-5b one generic `WorkoutFormViewModel` + Tabata form (F1); INT-5c EMOM + AMRAP forms (F2, F3). |
| SE-53 | minor | §8.1 `ui/run/run_controller.dart` | A stateful orchestrator of clock, scheduler, playback and repositories lives under `ui/` but is held by `AppDependencies` (composition root) and used by several VMs; the layer check can't classify it. | Move to `domain/use_cases/workout_session.dart` (use cases may call repositories and services, ENGINEERING §3), exposed as streams; VMs observe it. Same pattern in focus-timer, metronome, white-noise (cross-app X5). |
| SE-54 | minor | §10 INT-3 | `FakeAudioEngine.engineTime` and `FakeClock` are two time sources; if the fake's engine time doesn't advance with `FakeClock.elapse`, cue tests and display tests can disagree. | State in PLATFORM's `FakeAudioEngine`: engine time = fake clock's stopwatch since `init`; add a 20-minute run test asserting cue offsets and displayed boundaries agree within 1 ms. |
| SE-55 | minor | §4 F12 | Phrases are pre-rendered "during the prep segment", but EMOM/AMRAP/custom can have no prep, so the first "Work" isn't ready. | `RunController.start` awaits `SpeechRenderer.render` (spinner on Start, ≤2 s, cancel keeps beeps) when voice is on; AC: with a 1 s fake render delay the first phrase is still scheduled at 0:00. |
| SE-56 | minor | §10 INT-12 | Landscape layout and export/import are unrelated changes in one item. | Split into INT-12a (F20) and INT-12b (F22). |

### Declined to judge
- iOS background-audio review risk (R1): critic/security.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: focus-timer · round 1
Spec: specs/focus-timer.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-57 | major | §8.1 idempotent logging | Session id `hash(anchorWall, segmentIndex)`: Dart's `Object.hash`/`hashCode` is documented as unstable across runs, and `anchorWall` changes on every resume (`Running(anchorWall, …)`), so after a kill the restore path can compute a different id and `INSERT OR IGNORE` double-logs (F10 fails). | Generate a `timelineId` (UUID v4) at Start, store it in the snapshot, and use the deterministic string `"$timelineId:$segmentIndex"` as the primary key. Test: log at boundary, kill, restore across the same boundary → one row. |
| SE-58 | major | §4 F11 | AC says "Monday-first in pt/es, Sunday-first in en-US", but `intl`'s `pt` (Brazilian) first day is Sunday (FIRSTDAYOFWEEK 6), `es` Monday, `es_MX` Sunday; habits F15 already says pt-BR starts Sunday. The test would encode a bug. | Week start from `DateFormat.yMd(locale).dateSymbols.FIRSTDAYOFWEEK` through `serenity_time` `DayKey.weekStart`; AC: pt-BR Sunday, es-ES Monday, en-US Sunday. |
| SE-59 | major | §4 F5 | The ongoing chronometer notification is posted per segment while the app lives; if the app is killed mid-cycle, it stays up after its segment ends and counts negative while the next exact alarm fires. | Set `timeoutAfter` (Android `AndroidNotificationDetails.timeoutAfter`, add to `NotifyContent`) to the segment's remaining ms so it disappears at the boundary; AC: content has `timeoutAfter == remaining`; *device* kill test checks no stale chronometer. |
| SE-60 | minor | §8.1 `StatsCalculator` | Re-implements local days and week windows that `serenity_time` provides (`DayKey`, `PeriodWindow`), but PLT-42 lands only before habits (app 14). | Move the `DayKey`/`PeriodWindow` half of PLT-42 before FOC-2 and use it; `Recurrence` can stay later. |
| SE-61 | minor | §8.1 `ui/timer/timer_controller.dart` | Same as SE-53. | `domain/use_cases/focus_session.dart`. |

### Declined to judge
- `USE_EXACT_ALARM` declaration (PLATFORM Q5): security/critic.
- Partial-block stats copy: ux-expert.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: metronome · round 1
Spec: specs/metronome.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-62 | major | §10 MET-4 | Readout, stepper, tap tempo, meter/subdivision sheet, per-beat accent editor (with screen-reader menu), beat indicator, goldens and an integration test in one PR. | MET-4a main screen: readout, stepper, tap, play, beat indicator (F1, F8, F9); MET-4b meter/subdivision sheet + accent editor + a11y menu (F4–F6, F23). |
| SE-63 | minor | §8.5 `setlist_items` | `PRIMARY KEY (setlist_id, position)`: reordering by updating positions violates the key mid-transaction (swap 1↔2). | Give items their own `id TEXT PRIMARY KEY` and keep `position` non-unique, or do a two-phase update (negate, then set); repository test reorders 1↔3. |
| SE-64 | minor | §8.1 `ui/metronome/player_controller.dart` | Same as SE-53. | `domain/use_cases/click_session.dart`. |

### Declined to judge
- Flash-rate safety copy: ux-expert (the hard cap is well specified).

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: tuner · round 1
Spec: specs/tuner.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-65 | major | §4 F8, §8.1 | Playing the reference tone while the mic session stays open: on iOS a record-only session silences playback (SE-10), and on Android the speaker feeds the mic. "Detection paused" doesn't close the mic. | F8: `MicInput.stop()` when the tone starts, restart 150 ms after it stops (the VM already plans the pause); AC asserts stop/start on `FakeMicInput` and the tone call on `FakeAudioEngine`. Simplest path regardless of SE-10's outcome. |
| SE-66 | minor | §8.1 analysis isolate | Same seam issue as SE-48. | `PitchRunner` interface, inline in tests; isolate impl only if TUN-4's profile needs it. |

### Declined to judge
- Default note names per language (Q1): ux-expert.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: white-noise · round 1
Spec: specs/white-noise.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-68 | major | §8.1 catalog, §8.5, §9 R3, §10 WNZ-4 | `SOUNDS.yaml` + `tool/sounds/check.dart` (YAML parse, sha256) need `yaml` and `crypto` as app dev dependencies, which `serenity_tool check` rejects (not allowlisted); the seam check "decode with ffmpeg in CI's tool step" adds an app-specific CI step, which PLATFORM §4 forbids ("never extra steps"); and "a generated Dart const at build time" is build-time codegen. | Make the manifest JSON (`assets/sounds/sounds.json`, read with `dart:convert`); put hash/licence/NOTICE checks into `serenity_tool assets` (kit already depends on `crypto`), run by `serenity_tool check`. Commit `sound_catalog.dart` with a unit test that rebuilds it from the JSON and diffs. Seam checks run offline with ffmpeg (`tool/sounds/README.md`), results recorded in `docs/sounds.md`; CI only verifies loop frames are inside the file length. |
| SE-69 | minor | §4 F1 | "Spectral slope … ±1 dB across 100 Hz–8 kHz" on one random realisation will flake unless the estimator is specified. | Fixed seed; Welch PSD (4096-point Hann, 50% overlap over the 60 s loop), average per octave band 125 Hz–8 kHz, fit slope; tolerance ±1 dB/octave. The FFT for the test lives in `test/` (or reuse tuner's once shared). |

### Declined to judge
- Sound licences (CC0 vs CC-BY, Q1): security/critic.
- Health-claim wording: critic.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: voice-recorder · round 1
Spec: specs/voice-recorder.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-71 | major | §8.1 process death, §8.4, §9.1 | The crash-safe pipeline appends `record.startStream` bytes to `.part.aac` **from Dart**. Android can destroy the activity (and with it the default `FlutterActivity` engine, where `record` is attached) while the microphone FGS keeps the process alive; the stream then stops and the recording silently ends. "flutter_foreground_task keeps the Dart isolate's recording alive" isn't true for the main engine. VR-0 tests a process kill, not activity destruction. | Add to VR-0: start recording, background, `adb shell am kill`-free activity destroy ("Don't keep activities" on), wait 2 min, return: file keeps growing. If it fails, pick one in the ADR: (a) MainActivity provides a cached `FlutterEngine` (`FlutterEngineCache`) that outlives the activity (sync template), or (b) native ADTS writing inside `serenity_mic` (Kotlin `MediaCodec` AAC + ADTS framing, ~150 lines) so Dart isn't on the write path. |
| SE-72 | major | §10 VR-8 | Same as SE-41 (l10n deferred to "MVP polish"). | Each item ships en/pt/es; VR-8 = quality presets + settings only. |
| SE-73 | minor | §4 F6 | "1,000 rows scroll at 60 fps" isn't a CI-checkable integration test on an emulator. | Widget test: with 1,000 fixture rows only the visible rows are built (lazy builder); 60 fps stays a *device* row in `docs/perf.md`. |
| SE-74 | minor | §8.1 `RecorderRepository` | One repository orchestrates the recorder, FGS, peaks, storage checks and recovery (Divergent Change). | `domain/use_cases/recording_session.dart` orchestrates; `RecordingsRepository` (db), `RecordingFiles`, `BackgroundRecordingService` stay single-purpose. |
| SE-75 | minor | §4 F13 | The 50 MB stop needs periodic free-space checks; interval and seam unstated. | Check `FreeSpace.bytesAvailable` (SE-15) every 10 s of `Clock` time while recording; VM test crossing 200 MB and 50 MB. |

### Declined to judge
- Notification permission opt-in (Q2) and Android-first positioning (Q1): ux/critic.
- Recording-consent copy: critic.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: image-resizer · round 1
Spec: specs/image-resizer.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-76 | major | §4 preamble, F2/F8/F9/F13 | "Fixture images generated in tests (synthetic JPEG/PNG/WebP/HEIC with known EXIF/XMP/IPTC/GPS written by a test helper)": pure Dart can't write HEIC, and `image` (4.3.0 checked; verify 4.14.0) has no WebP encoder. HEIC→JPEG and WebP output also go through `flutter_image_compress`, which doesn't run in host `flutter test`. | Commit binary fixtures produced offline (`tool/fixtures/README.md`: libheif/cwebp/exiftool commands, CC0, sha256 listed); JPEG/PNG fixtures may still be generated in tests. HEIC/WebP encode and decode ACs run in the integration test on the emulator; host tests cover only the strip/inspect parsers on the committed bytes. |
| SE-77 | major | §10 IR-8 | Same as SE-41. | Each item ships en/pt/es; IR-8 = store listing, screenshots, temp-cleanup checks. |
| SE-78 | minor | §4 F13, PLATFORM `ImageOps` | "Decode downsampled to cap memory" is only possible through the native path (`flutter_image_compress` `minWidth/minHeight`); `image` decodes JPEG at full size (48 MP ≈ 190 MB RGBA in an isolate). | State the rule: resize always decodes natively; `image` reads headers (`JpegDecoder.startDecode`) and metadata only, never full pixels for inputs >12 MP. The 48 MP/100 MP ACs use header-only fixtures in host tests; peak memory is a *device* row. |
| SE-79 | minor | §10 IR-4, IR-K1 | IR-4 lists "presets" though presets are F15 in IR-9; IR-K1's "exiftool oracle in kit CI via apt" is an extra CI step the shared `ci.yml` doesn't have. | Remove presets from IR-4. Add an `ci.yml` input `apt-packages` (kit only, allowlisted names) or run the exiftool comparison in IR-0 and commit its expected tag tables as fixtures. |

### Declined to judge
- Not requesting the picker's location opt-in (Q2): security/ux.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: pdf-tools · round 1
Spec: specs/pdf-tools.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-80 | major | §4 F16 | "The rest of the page's text remains selectable" has no oracle: `PdfDoc` exposes no text (SE-11). | After SE-11: F16 test compares `pageText(page)` before and after `stampStrokes` (same text); render-compare for the stamp position. |
| SE-81 | major | §10 PDF-8 | Same as SE-41. | Each item ships en/pt/es; PDF-8 = a11y review, store listing, temp cleanup. |
| SE-82 | minor | §8.2 | Uses round-1 names `compose`, `fromJpegs` that PLATFORM replaced. | `composeToFile`, `imagesToPdf`. |
| SE-83 | minor | §4 fixtures | "Generated by us" includes encrypted and digitally signed PDFs, which PDFium can't produce (no save-with-encryption, as §5 notes). | `tool/fixtures/README.md` names the offline tools (e.g. qpdf for encryption, a signing tool for the signed fixture), commits outputs with sha256; tests never generate them. |
| SE-84 | minor | §10 PDF-11 | Compress (F12), large-file path (F18) and document info (F19) in one item. | PDF-11a compress; PDF-11b document info; F18's device check goes in PDF-12. |

### Declined to judge
- Signature wording and legal perception: critic.
- PDFium build-time download and JS: security-expert.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: habits · round 1
Spec: specs/habits.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-85 | major | §4 F9, F13; §10 HAB-0, HAB-9, HAB-14 | "Integration test on emulator" for a notification "Done" action and a widget tap: `integration_test` can't tap the shade or a home-screen widget (SE-09). | Reword the ACs to use PLT-44's `BackgroundHarness.fireNotificationAction/fireWidgetAction`, then resume and assert; the real shade/widget tap goes in the manual release protocol. |
| SE-86 | major | §10 HAB-13 | Same as SE-41 (pt/es deferred to the last MVP item). | Each item ships en/pt/es; HAB-13 = store listing, screenshots, answers, icon. |
| SE-87 | minor | §8.4, §8.5 `schedule` JSON | The habit schedule is its own JSON shape ("Recurrence-like") while reminders use `serenity_time` `Recurrence`: two models for one concept, with mapping unstated. | Define `HabitSchedule` (daily, weekdays, perWeek, everyN) with `toRecurrence(times)` in the domain, round-trip tests, and say which JSON is stored. |

### Declined to judge
- Streaks at all (Q1) and guilt-word blocklist: ux-expert.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: steps · round 1
Spec: specs/steps.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-89 | major | §8.1, §8.2, §10 STP-4 | Delta/reboot/hour-attribution logic exists twice: in Kotlin (`StepCounterService` "computes the delta … adds it to the current local hour") and in Dart (`CounterFolder` "handles reboot resets and hour splits"). The Kotlin copy is tested only by "instrumented test", and no workflow runs Android instrumented tests (PLATFORM §4: no extra steps). ~300 lines of service + journal + channel + receiver is also more than one PR. | Kotlin records raw samples only (`{elapsedRealtimeNanos, wallMs, counter, bootCount}` appended to the journal) and keeps a trivial running "today" sum for the notification; all folding happens in Dart `CounterFolder` (100% tested with recorded sequences). Split STP-4 into 4a service + journal, 4b channel + boot receiver. Native checks run in the SE-04 emulator job (fake sensor via `adb emu sensor`), or stay in the device protocol. |
| SE-90 | major | §10 STP-11 | Same as SE-41. | Each item ships en/pt/es. |
| SE-91 | minor | §4 F10 | "km … (en-GB)" while units §8.4 treats GB as miles for distance: two apps, two region rules. | One `RegionDefaults` table (distance, volume, paper size, first weekday) in kit, used by units, steps, water, pdf-tools; AC follows it. (Placement: software-architect.) |
| SE-92 | minor | §4 F2, F4 | "Notification visible", "updates at most once per minute" can't be read from `integration_test`. | Assert through the `StepSource` channel fake (`start` called, notification text pushed with throttling on fake time); real notification in the device protocol. |

### Declined to judge
- `health` FGS acceptance on Play (Q1): security/critic.
- iOS positioning against Health: critic.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: water · round 1
Spec: specs/water.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-93 | major | §4 F8, F11; §10 WTR-7, WTR-11 | Same as SE-85: notification action and widget tap "on emulator" without a harness. | Use PLT-44's `BackgroundHarness`; manual shade/widget check in the release protocol. |
| SE-94 | major | §10 WTR-10 | Same as SE-41. | Each item ships en/pt/es. |
| SE-95 | minor | §4 F6 | After a drink re-anchors the next reminder (10:05 → 11:35), the AC doesn't say whether later reminders continue every 90 min from 11:35 (13:05) or snap back to the grid (12:00, 25 min later). Two reasonable implementations, one test. | Specify "every interval from the last drink, clipped to the window" and add a table case (drink 10:05 → 11:35, 13:05, 14:35…). |

### Declined to judge
- Health declaration category: security/critic.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: bill-split · round 1
Spec: specs/bill-split.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-96 | major | §10 BSP-7 | One item for the expense screen with four split modes, live remainder, payer chips, date, other currency with rate, and three ACs. | BSP-7a expense form + equal split + other currency (F3, F7); BSP-7b exact/shares/percent editors with live remainder (F4). |
| SE-97 | major | §10 BSP-14 | Same as SE-41. | Each item ships en/pt/es. |
| SE-98 | minor | §4 F5 | "Fewest transfers" while `SettleUpPlanner` is greedy (≤ n−1); the true minimum is NP-hard, and a test named "fewest" invites the wrong expectation. | Wording "at most n−1 transfers"; property test asserts that bound and zero balances. |
| SE-99 | minor | §10 BSP-4, BSP-9 | Property and fuzz tests without fixed seeds aren't reproducible (ENGINEERING §12). | Seeded `Random(seed)` per case; failures print the seed; 10k cases with seeds 0…9,999. |
| SE-100 | minor | §8.4 QR capacity | Assumes zxing-cpp encodes `SPL1`+base45 in alphanumeric mode; if it picks byte mode, capacity drops by ~35%. | Add to PLT-27's round-trip tests: a 4,200-char base45 string encodes at v40-L; else expose a mode hint in `BarcodeWriter.encode`. |

### Declined to judge
- Decoder limits and fuzzing as a security control: security-expert.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: meds · round 1
Spec: specs/meds.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-101 | major | §10 MED-6 | Permission flow, exact-alarm flow, "reconcile everywhere", grouped slot notifications, follow-ups and public versions in one PR. | MED-6a notification permission + channels + grouped slot notifications + public version (F5 foreground, F16); MED-6b exact-alarm state flow + late note (F7); MED-6c follow-ups + reconcile triggers (F6). |
| SE-102 | major | §4 F9, §8.2 tests, §10 MED-7 | "Instrumented tests: boot, `MY_PACKAGE_REPLACED`, `TIMEZONE_CHANGED`" and "integration tests on the emulator with `adb shell dumpsys deviceidle force-idle` and a reboot step": `integration_test` can't run `adb` or survive a reboot, and the shared workflow has no host step. | Use SE-09: two-phase integration test with `system-events: true` (broadcasts and force-idle from the host between phases); reboot and 7-day soak stay in `docs/reliability.md`. AC F9 rewritten to that. |
| SE-103 | major | §4 F14, §10 MED-15 | "PDF text extraction test finds every row": `pdf` only writes PDFs, and with embedded Noto (CID font) the text isn't searchable in the bytes. No oracle exists. | Dev dependency on `serenity_pdf` and its `PdfTextOracle` (SE-11); test extracts all pages and finds each log row's date, time and status. |
| SE-104 | major | §10 MED-13 | Same as SE-41 (pt/es deferred; the native medical-wording review can stay there). | Each item ships en/pt/es; MED-13 keeps the native review + listing. |
| SE-105 | minor | §10 MED-0 | Patrol ADR is proposed, but `integration-test.yml` has no input to run patrol. | If the ADR is accepted, PLATFORM adds `runner: integration_test \| patrol` to `integration-test.yml` (PLT item); otherwise SE-09 covers it and the ADR records why patrol wasn't needed. |

### Declined to judge
- Shipping meds at all, 5.1.1(ix), Health declaration: critic/security (Q1, Q2).
- No DB encryption (Q4): security-expert.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Engineering review: doc-scanner · round 1
Spec: specs/doc-scanner.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-106 | major | §8.4, §10 DS-2 | The edge detector is "~900 lines with tests" in one item. | DS-2a preprocess + auto-Canny + contour following (unit fixtures per stage); DS-2b polygon approx + scoring + Hough fallback + F1 accuracy suite; DS-2c `QuadTracker`. |
| SE-107 | major | §10 DS-10 | Five features (target size, auto-capture, naming, storage, keep originals) in one PR. | DS-10a target size (F14); DS-10b auto-capture (F15); DS-10c naming + storage + keep originals (F16–F18). |
| SE-108 | major | §10 DS-9 | Same as SE-41. | Each item ships en/pt/es; DS-9 = a11y pass, listing, screenshots. |
| SE-109 | minor | §8.1 `EdgeWorker` | Long-lived isolate that "drops frames when busy" makes the VM's behaviour timing-dependent in tests. | `EdgeRunner` interface: `InlineEdgeRunner` for tests (processes every frame), isolate impl in the app; one test of the drop policy with a controllable completer. |
| SE-110 | minor | §4 F2 | Volume-up shutter "verify feasibility via `serenity_camera`": `CameraSession` has no key API, and no plan item adds one. | Move volume-key capture to "Later" (or add a PLT item + 1.0 tier); MVP AC covers the on-screen shutter only. |

### Declined to judge
- Camera dialog on first launch (Q1), OCR scope (Q2): ux/critic.
- Auto Backup exclusion of page images (Q3): software-architect/security.

### Questions for the maintainer
- none.

Verdict: approve with changes

---

## Cross-app

Patterns that appear in several specs. Fix once, apply to each listed spec.

| # | Pattern | Specs (finding ids) | One fix |
| --- | --- | --- | --- |
| X1 | **Translations deferred** to an "MVP polish"/"l10n pt/es" item, while CI fails on untranslated keys for any locale in `serenity.yaml` (ENGINEERING §10). Plans as written are red for weeks or invite dropping locales (§0.7). | qr SE-41, voice-recorder SE-72, image-resizer SE-77, pdf-tools SE-81, habits SE-86, steps SE-90, water SE-94, bill-split SE-97, meds SE-104, doc-scanner SE-108 | Template rule in every spec's §10 header: "Each item adds its strings in en, pt and es; the release item only reviews wording." |
| X2 | **Integration tests batched** in one late item; feature PRs merge without their AC test. | units SE-18, compass SE-26, level SE-31, magnifier SE-36, sound-meter SE-47 | Each feature item writes the integration test for its ACs; the late item does screenshots and the pseudo-locale run. (interval-timer, focus-timer, metronome, tuner and white-noise already do this.) |
| X3 | **Kill/relaunch ACs** without a harness. | PLATFORM SE-08; units F2, level F11, interval F14/F17, focus F10, metronome F21, white-noise F13, sound-meter F11 | `serenity_test` `relaunch()`; manual "Don't keep activities" release row. |
| X4 | **Background actions, widget taps and system broadcasts** tested "on emulator" with `integration_test`. | PLATFORM SE-09; habits SE-85, water SE-93, meds SE-102, steps SE-92 | PLT-44 `BackgroundHarness` + `system-events` host phase in `integration-test.yml`; reboot/shade/widget by hand in the release protocol. |
| X5 | **Long-lived orchestrators in `ui/`** held by `AppDependencies` (`RunController`, `TimerController`, `PlayerController` ×2). | interval-timer SE-53, focus-timer SE-61, metronome SE-64, white-noise (§8.1 `player_controller.dart`, same fix) | `domain/use_cases/<name>_session.dart`, streams out, VMs observe; the policy layer check then classifies it. |
| X6 | **Native code outside CI**: kit Kotlin/Swift, steps' service, qr native actions, compass location, level screen metrics, magnifier tile. | PLATFORM SE-04/SE-05/SE-06, steps SE-89 | Kit emulator job (catalog `integration_test` + Gradle JVM unit tests); apps keep native code to thin channels with Dart-side logic; whatever remains is a logged device check. |
| X7 | **Oversized plan items** (≈400-line rule). | PLATFORM SE-07, interval-timer SE-52, metronome SE-62, bill-split SE-96, meds SE-101, doc-scanner SE-106/SE-107, steps SE-89 | Split as listed; one component or one feature per PR. |
| X8 | **Unstable hashes as persistent keys.** | focus-timer SE-57, PLATFORM SE-12 | Deterministic string ids or FNV-1a from `serenity_text`; ban `hashCode`/`Object.hash` in anything persisted (review checklist line). |
| X9 | **Region and calendar rules re-derived per app** (week start, km vs mi, paper size). | focus-timer SE-58, steps SE-91, units §8.4, pdf-tools `PageSizeDefaults` | First weekday from `intl` `DateSymbols`; one `RegionDefaults` table (home: software-architect). |

Cross-app-only findings:

| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-111 | minor | habits §8.1, water §8.1, meds §8.1 `background/` | A top-level `lib/background/` folder isn't in ENGINEERING §3's layout, so the layer rules in `serenity_tool policy` won't know where it sits. | Put entrypoints in `lib/background_entrypoints.dart` beside `main.dart` (composition-root level, may import anything) and list it in the template's layout; the policy treats it like `main.dart`. |
| SE-112 | minor | compass, level, qr, sound-meter, tuner, steps, voice-recorder, water (VMs with throttles, debounces, timeouts, rate limits) | Most VMs with time behaviour don't name their time source; tests would use real timers. | Every VM or use case with time behaviour takes `Clock` (after SE-03) in its constructor; review-checklist line "no `Timer`/`DateTime.now()` outside `SystemClock`". |

Overall: the specs are concrete and mostly buildable night by night; the domain math in compass, level, sound-meter,
tuner, metronome, bill-split and meds is specified with checkable numbers (spot-checked: Leq 77.4, 82.4 dB(A),
Tabata 16 segments, 137 BPM offsets, 206.14/68.72, 108.64, 21 doses all correct). The main engineering risk is not in
the apps but in the platform's test strategy for native code (SE-04/05/06/09), which every capability-using app
inherits.
