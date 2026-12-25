# Software-engineer review · round 2

Reviewer: `software-engineer` (agents/software-engineer.md), re-review per agents/README.md. Inputs: my round-1 review
(`reviews/round1/software-engineer.md`), the authors' logs (`reviews/round1/resolution-PLATFORM.md`,
`resolution-PLATFORM-3b.md`, `resolution-sensors.md`, `resolution-camera.md`, `resolution-audio.md`,
`resolution-data.md`, `DECISIONS-round1.md`), and the current `specs/PLATFORM.md` (draft v3b) and 20 app specs.

Method: each round-1 id was checked against the **current spec text**, not just the log (grep plus reading the cited
section and plan rows). Round-2 rules: earlier ids marked `resolved` / `not resolved` / `dispute accepted`; no new
minors; new blockers or majors only where the changes caused them or one was clearly missed.

Counts: round-1 findings **109 of 109 closed** (107 resolved, 2 dispute accepted: SE-11 and SE-20; 0 not resolved; SE-07 resolved with its PLT-30 part accepted as argued), plus cross-app
patterns X1–X9 all resolved. **New: 0 blockers, 3 majors** (SE-113, SE-114 in PLATFORM; SE-115 in units). New ids
start at SE-113.

| Spec | Verdict |
| --- | --- |
| PLATFORM | approve with changes (SE-113, SE-114) |
| units | approve with changes (SE-115) |
| compass, level, magnifier, qr, sound-meter, interval-timer, focus-timer, metronome, tuner, white-noise, voice-recorder, image-resizer, pdf-tools, habits, steps, water, bill-split, meds, doc-scanner | approve |

---

## Engineering review: PLATFORM · round 2
Spec: specs/PLATFORM.md

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-113 | major | §8 PLT-55 vs PLT-20 (caused by the SE-04 fix) | Circular plan. PLT-55's done-when is "a catalog test exercising core's `deviceLocal` exclusion (`bmgr`) …", but the native `deviceLocal` stores and managed backup rules arrive in PLT-20 (PLT-9a: "native parts in PLT-20"). PLT-55 lands before PLT-17, and PLT-20 comes after PLT-17. PLT-20's own done-when ("catalog restore test (`bmgr`)") needs PLT-55's catalog integration host. Neither item can close first (ENGINEERING §17: items in dependency order, each with a CI-verifiable done-when). | PLT-55 done-when: "a catalog integration test calling a platform channel that already exists in kit (core `ScreenAwake` or `Haptics`, PLT-9d) passes on API 34; deleting it turns the job red". Keep the `bmgr` restore test only in PLT-20 and add "PLT-55" to what PLT-20 needs. |
| SE-114 | major | §4 `integration-test.yml` `system-events`; PLT-45; also steps F5 / STP-4b, meds F9 / MED-7 (missed in round 1, including in my SE-09 fix) | The host phase sends `BOOT_COMPLETED`, `TIMEZONE_CHANGED`, `TIME_SET` and `MY_PACKAGE_REPLACED` with `adb shell am broadcast`. These are protected broadcasts. ActivityManager accepts them only from root/system/phone-type uids, and `adb shell` runs as the shell uid (2000), so the send fails with "Permission Denial: not allowed to send broadcast". `adb root` works only on non-Play emulator images. As written, PLT-45, STP-4b and MED-7 can't meet their done-whens. Severity: major until verified on the runner. | In `integration-test.yml`, when `system-events: true`: use a `default` or `google_apis` system image (never `google_apis_playstore`) and run `adb root` before phase 2. Prefer real triggers where they exist: `adb install -r` for `MY_PACKAGE_REPLACED`; `adb shell cmd alarm set-timezone <tz>` for `TIMEZONE_CHANGED` (verify on API 34); `adb shell date` as root for `TIME_SET`; `am broadcast -a android.intent.action.BOOT_COMPLETED -p <pkg>` as root. PLT-45 done-when adds: "each event is shown to reach the app's receiver on the CI runner image". App ACs don't change. |

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-01 | resolved | §2 testability rules: `CameraService`, `AudioEngineFactory`, `DatabaseOpener` injectable, fakes in `testing.dart`. `StreamWorkerFactory` follows the same rule (3b). Only entrypoint registration is static. |
| SE-02 | resolved | `TiltReading`, `DigitPrecision`, `DeliveryTiming`. §1 name-clash policy. The "import everything" compile test is in PLT-4b's done-when. |
| SE-03 | resolved | `Clock.timer`/`periodic`, `FakeClock.elapse` (dev-only `fake_async`). Policy bans direct `Timer(`, `DateTime.now()` and `Stopwatch()`. PLT-8 done-when tests timer and stopwatch together. |
| SE-04 | resolved | PLT-55 kit integration job (catalog host, Gradle JVM tests, iOS simulator, `device-checks.md`). §8 rule: native done-whens prove themselves there. One ordering defect it introduced is raised as SE-113. |
| SE-05 | resolved | §2 adapter/port rule: `lib/src/native/**` is the only gate exclusion, ≤20 lines, no branches, checked by `serenity_tool check`. Q12 asks the maintainer. |
| SE-06 | resolved | §2 rule: host availability is verified on `ubuntu-latest` first; pinned and cached, never downloaded at test time; otherwise the test moves to PLT-55. PLT-27 done-when says so. |
| SE-07 | resolved | Split with letter suffixes, plus the "one component (or up to three small ones) per PR" rule. PLT-30 was kept whole after `AudioSessionPolicy` moved to PLT-28a and `AudibleSession` to PLT-31b: dispute accepted for that part. What's left is one adapter over one plugin, and §8's ≈400-line rule still applies if it overruns. |
| SE-08 | resolved | `serenity_test` `relaunch()` (file-backed stores and db, `FakeClock` advance, composition root re-pumped). Manual "Don't keep activities" row. PLT-11 done-when. App-side ordering gap in units: SE-115. |
| SE-09 | resolved | `BackgroundHarness.fireNotificationAction/fireWidgetAction` in `serenity_notify/testing.dart`. Two-phase `system-events` host step. Reboot stays manual. Broadcast permissions are raised separately as SE-114. |
| SE-10 | resolved | Core `AudioSessionPolicy` (`playback`, `mixWithOthers`, `measure`, `record`) is the single owner. `Recorder` leaves the session alone (marked verify). Catalog iOS-simulator switch test in PLT-30. |
| SE-11 | dispute accepted | Adjusted because DECISIONS #8 moved PDFium out of kit. meds uses `PdfTextOracle` (ToUnicode-based, runs in `flutter test`), cross-checked against `pdftotext` in kit CI (PLT-49b). pdf-tools uses its own engine's `pageText`. Both oracles exist, so the intent is met. |
| SE-12 | resolved | `serenity_text` `stableHash` (FNV-1a-64, fixed vectors); `SpeechRenderer` key uses it; PR checklist bans `hashCode`/`Object.hash` in persisted data. |
| SE-13 | resolved | `NumberParse.ok(value, {readAs, ignoredSuffix})`; "5 km" and "1 1/2" in PLT-10's table. |
| SE-14 | resolved | CSV strictly tabular; metadata in the JSON envelope (§7.8). |
| SE-15 | resolved | `FreeSpace.bytesAvailable` interface + `FakeFreeSpace` (PLT-38). |
| SE-16 | resolved | `PreviewQuality {standard720, high1080, max}` on `CameraService.open`. |
| SE-17 | resolved | Kit coverage gate measures `packages/*/lib`; `catalog/` runs its tests outside the gate. |

### Declined to judge
- `network_dependency_exceptions` for pdfrx_engine's `http` and its review cadence: security-expert.
- Lockstep kit releases and weekly batching (Q15): software-architect.
- `bmgr` with the local transport on the emulator: standard tooling, no root needed. Left to PLT-20's spike.

### Questions for the maintainer
- none new (Q12 still stands).

Verdict: approve with changes

---

## Engineering review: units · round 2
Spec: specs/units.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-115 | major | §10 UNT-3, UNT-11 (caused by the SE-08/X3 and per-item-AC fixes) | UNT-3's done-when is "F2 AC passes with `relaunch`", and UNT-11 also needs a `relaunch` test. `relaunch` ships in PLT-11, whose "Lands before" is UNT-16, and neither UNT item lists it under "Needs". The nightly agent can reach UNT-3 (needs UNT-2, PLT-9, PLT-16c) before PLT-11 exists. It will then either stall or write an app-local relaunch helper that has to be removed later (ENGINEERING §17 dependency order; duplicate of a kit test API). | Add PLT-11 to the Needs of UNT-3 and UNT-11, and change PLT-11's "Lands before" in PLATFORM §8 to "UNT-3". No other app is affected, since they all start after units. |

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-18 | resolved | §10 header: per-item AC integration tests; PLT-16c before UNT-3 (in Needs and in PLATFORM §8); UNT-17 = screenshots + pseudo-locale. |
| SE-19 | resolved | App `precision.dart` removed; kit `DigitPrecision` + `precision_codec`. |
| SE-20 | dispute accepted | The "ignored" hint is kept. Doing the unit switch now instead of in 1.1 follows UX-12 (major). It's cheap because F5's index already resolves symbols, and F3 states the ambiguity rule. `UnitInputSplitter` has a table test in UNT-4. |
| SE-21 | resolved | `RegionSource` seam + fake; region → system via `RegionDefaults`; UNT-13 AC with fake US/BR/GB. |
| SE-22 | resolved | VM takes `Clock`, debounce via `Clock.timer`, tests for the 300 ms save and flush-on-paused (§8.1). |
| SE-23 | resolved | `resolveLegacy` dropped. The first removal PR adds it. |
| SE-24 | resolved | Moved to §12 Q5 (recommended: yes); ADR 0004 cites the answer. |

### Declined to judge
- Unit-switch ambiguity copy ("oz" mass vs fluid): ux-expert.

### Questions for the maintainer
- none new.

Verdict: approve with changes

---

## Engineering review: compass · round 2
Spec: specs/compass.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-25 | resolved | F2 rewritten. Tilt accuracy is a PLT-55 `adb emu sensor set` check (PLT-17b covers both axes at 35° pitch) plus a device row. The app tests the pure-Dart `PointingAxisSelector`. Native emits both axes with timestamps (§8.4, PLT-17a). |
| SE-26 | resolved | Per-item AC tests; CMP-11 = screenshots + pseudo-locale. |
| SE-27 | resolved | CMP-2 needs PLT-17 (fakes); PLT-18 gates CMP-12's iOS check. |
| SE-28 | resolved | `CompassViewModel`, `TrueNorthViewModel`, `InterferenceDetector` take `Clock`; interference windowed on sample timestamps. |
| SE-29 | resolved | Committed `wmm2025_coefficients.dart` + `tool/wmm/generate.dart` + `WMM.COF`; regenerate-and-diff test in CMP-7. |

No new findings. Verdict: approve

---

## Engineering review: level · round 2
Spec: specs/level.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-30 | resolved | `rawGravity` is `Stream<GravitySample>` (PLATFORM PLT-17a); `window_mean` selects by timestamp; LVL-1 tests irregular spacing. |
| SE-31 | resolved | Per-item AC tests; LVL-12 = screenshots + pseudo-locale. |
| SE-32 | resolved | LVL-3 folded into LVL-4; both repositories on `PrefStore.deviceLocal` from LVL-5/LVL-8 with restore tests; LVL-11 dropped. |
| SE-33 | resolved | `OrientationLock` service + fake; widget test in LVL-4. |
| SE-34 | resolved | LVL-2 needs PLT-17 only; PLT-18 gates LVL-13. |

No new findings. Verdict: approve

---

## Engineering review: magnifier · round 2
Spec: specs/magnifier.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-35 | resolved | F10/§8.1: `ColorFilter.matrix` → `PictureRecorder` (≤4096 px) → PNG. MAG-7 asserts only IHDR/IDAT/IEND chunks. No `image` dependency. Q2 withdrawn. |
| SE-36 | resolved | Per-item AC tests; MAG-10 = screenshots + pseudo-locale. |
| SE-37 | resolved | F12: ratio asserted in a widget test at 2.0× text, 320×640. |
| SE-38 | resolved | Still deleted on unfreeze, on `paused`, at next start; each tested (MAG-3). |
| SE-39 | resolved | `PreviewQuality.high1080` via `CameraService.open`. |

No new findings. Verdict: approve

---

## Engineering review: qr · round 2
Spec: specs/qr.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-40 | resolved | Result sheet uses `RestorableString` (payload + format, binary as base64); never prefs or backups; `restartAndRestore` test (QR-8). |
| SE-41 | resolved | §10 rule: en/pt/es per item; QR-8 keeps only the native wording review. |
| SE-42 | resolved | `BarcodeEngine` removed; repositories take kit `BarcodeReader`/`BarcodeWriter`; app payload wraps `BarcodeContent` plus `Pix`/`Product`. |
| SE-43 | resolved | §8.3 no longer claims Pix parsing from flutter_zxing; `PixParser` stays in the app. |
| SE-44 | resolved | `LIKE ? ESCAPE '\'` with escaping of `\ % _`; tests "100%" and "a_b". |
| SE-45 | resolved | `ScanRepository` takes `Clock`; 2 s window table test. |
| SE-46 | resolved | Every feature item's done-when names its Fn AC tests. |

No new findings. Verdict: approve

---

## Engineering review: sound-meter · round 2
Spec: specs/sound-meter.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-47 | resolved | Per-item AC tests; SND-12 = screenshots + pseudo-locale. |
| SE-48 | resolved | Other route, accepted: the isolate stays (DECISIONS #12) on kit `StreamWorker`; the pipeline is a pure `WorkerStep`; VM tests use the synchronous `InlineStreamWorker`. That is the seam SE-48 asked for. |
| SE-49 | resolved | Oracle = IEC 61672-1 Annex E analytic expressions at 16/44.1/48 kHz; bands above 0.8 × Nyquist excluded and disclosed. |
| SE-50 | resolved | Constant metadata columns; `CsvWriter` stays tabular; `num` cells never prefixed (PLT-29). |
| SE-51 | resolved | Offset on `PrefStore.deviceLocal` from SND-4 with a restore test; SND-11 dropped. |

No new findings. Verdict: approve

---

## Engineering review: interval-timer · round 2
Spec: specs/interval-timer.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-52 | resolved | INT-5a/5b/5c. |
| SE-53 | resolved | `domain/use_cases/workout_session.dart`, streams out. |
| SE-54 | resolved | `FakeAudioEngine.engineTime` comes from the `FakeClock` stopwatch (also stated in PLATFORM); INT-3 runs 20 minutes, ≤1 ms agreement. |
| SE-55 | resolved | F12: render on Start (spinner ≤2 s, Cancel = beeps only); AC with a 1 s fake delay and no prep keeps the first phrase at 0:00. |
| SE-56 | resolved | INT-12a / INT-12b. |

No new findings. Verdict: approve

---

## Engineering review: focus-timer · round 2
Spec: specs/focus-timer.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-57 | resolved | `timelineId` (UUID v4 from injected `IdGenerator`) kept in the snapshot; key `"$timelineId:$segmentIndex"` with `INSERT OR IGNORE`; FOC-3 tests log-at-boundary-then-restore = one row. |
| SE-58 | resolved | F11 week start from `RegionDefaults.of(locale).firstWeekday` (intl `DateSymbols`). The AC table is now correct: pt-BR Sunday, pt-PT Monday, es-ES Monday, es-MX Sunday, en-US Sunday. |
| SE-59 | resolved | `timeoutAfter` = remaining ms on the chronometer notification; `NotifyContent.timeoutAfter` in PLT-35a with an emulator test (gone after its time with the app killed). |
| SE-60 | resolved | `FocusStats` maps onto `DayKey`/`DailySeries`/`SeriesStats`/`PeriodWindow`; PLT-42a lands before FOC-2. |
| SE-61 | resolved | Moved to `domain/use_cases/focus_session.dart` as I asked. Side effect of my own suggested name: §8.1 also lists `domain/models/focus_session.dart`, so two files (and likely two `FocusSession` types) would share one name. Name the logged record `LoggedSession`/`logged_session.dart`, or the use case `FocusRun`. A naming fix, so not a new finding (round-2 rule). |

No new findings. Verdict: approve

---

## Engineering review: metronome · round 2
Spec: specs/metronome.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-62 | resolved | MET-4a / MET-4b. |
| SE-63 | resolved | `setlist_items.id TEXT PRIMARY KEY`, non-unique `position` with an index; 1↔3 reorder test. |
| SE-64 | resolved | `domain/use_cases/click_session.dart`. |

No new findings. Verdict: approve

---

## Engineering review: tuner · round 2
Spec: specs/tuner.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-65 | resolved | F8/§8.1: `MicInput.stop()` before the tone, restart 150 ms after, `PcmWindow.reset()`; TUN-6 test asserts both. |
| SE-66 | resolved | Superseded by DECISIONS #12: kit `StreamWorker` running a pure `PitchStep`, injected; `InlineStreamWorker` in tests. |

No new findings. Verdict: approve

---

## Engineering review: white-noise · round 2
Spec: specs/white-noise.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-68 | resolved | YAML, the app check script and build-time const are gone. Licences live in `assets/ASSETS.yaml`, checked by kit `serenity_tool assets` (no app dev dependencies, no app CI step). The runtime catalog is `sounds.json` via `dart:convert` → `Result`, with a unit test on the real file. Seam checks run offline. Reading the JSON at runtime instead of a committed const is fine (one source of truth). |
| SE-69 | resolved | F1: fixed seed, Welch PSD 4096 Hann 50%, octave bands 125 Hz–8 kHz, ±1 dB/octave. |

No new findings. Verdict: approve

---

## Engineering review: voice-recorder · round 2
Spec: specs/voice-recorder.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-71 | resolved | §8.1 claim corrected. VR-0 adds the "Don't keep activities" 2-minute growth test. The ADR picks a cached `FlutterEngine` or a native ADTS writer if it fails (§9 risk 1(d)). |
| SE-72 | resolved | en/pt/es per item; VR-8 = presets, settings, polish. |
| SE-73 | resolved | F6 lazy-builder widget test; 60 fps is a device row. |
| SE-74 | resolved | `domain/use_cases/recording_session.dart` orchestrates; repositories single-purpose. |
| SE-75 | resolved | `FreeSpace` every 10 s of `Clock` time; VM test at 200/50 MB. |

No new findings. Verdict: approve

---

## Engineering review: image-resizer · round 2
Spec: specs/image-resizer.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-76 | resolved | HEIC/WebP fixtures committed (offline commands in `tool/fixtures/README.md`, sha256 in ASSETS.yaml); native encode/decode ACs on the emulator (IR-5). |
| SE-77 | resolved | en/pt/es per item; IR-8 = polish. |
| SE-78 | resolved | F13 decode rule (native resize; `image` header-only >12 MP); header-only 48/100 MP fixtures; peak memory a device row. Matches PLATFORM §2.3. |
| SE-79 | resolved | Presets moved to IR-9. Both oracles now exist: committed exiftool tag tables (app) and `apt-packages` in kit CI (PLT-40a). They don't conflict, because PLT-40a may compare against the committed tables. |

No new findings. Verdict: approve

---

## Engineering review: pdf-tools · round 2
Spec: specs/pdf-tools.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-80 | resolved | `PdfiumEngine.pageText` via `PdfPage.loadText()`; PDF-E2 checks text unchanged after stamping. |
| SE-81 | resolved | en/pt/es per item. |
| SE-82 | resolved | `composeToFile`, `imagesToPdf` throughout. |
| SE-83 | resolved | Encrypted/signed fixtures made offline (qpdf; e.g. pyHanko) and committed with sha256. |
| SE-84 | resolved | PDF-11a / PDF-11b; F18 device check in PDF-12. |

No new findings. Verdict: approve

---

## Engineering review: habits · round 2
Spec: specs/habits.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-85 | resolved | F9/F13 use `BackgroundHarness.fireNotificationAction/fireWidgetAction`, then resume and assert; real shade and widget taps in the release protocol (HAB-9, HAB-14). |
| SE-86 | resolved | en/pt/es per item; HAB-13 = wording review + listing. |
| SE-87 | resolved | One sealed `HabitSchedule` with `toRecurrence(times)` and `isDue`; stored JSON v1 spelled out in §8.5; round-trip and mapping tests in HAB-3. |

No new findings. Verdict: approve

---

## Engineering review: steps · round 2
Spec: specs/steps.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-89 | resolved | Kotlin journals raw samples only; all folding in Dart `CounterFolder` (100%, recorded sequences); STP-4a/4b. Pure Kotlin gets Gradle JVM tests via `tests.android_unit` → `build-android` (PLT-14d). |
| SE-90 | resolved | en/pt/es per item. |
| SE-91 | resolved | F10 table-driven from kit `RegionDefaults.distance` (PLT-10), shared with units and water. |
| SE-92 | resolved | F2/F4 through the channel fake and a JVM test of `NotificationThrottle`; real notification is a device row. |

No new findings. F5's `BOOT_COMPLETED` phase depends on PLATFORM SE-114 (root on the emulator). The fix is in the
workflow; the app spec doesn't change. Verdict: approve

---

## Engineering review: water · round 2
Spec: specs/water.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-93 | resolved | F8/F11 via `BackgroundHarness`; shade and widget taps in the release protocol. |
| SE-94 | resolved | en/pt/es per item. |
| SE-95 | resolved | F6: every interval from the last drink, clipped to the window; grid before the first drink; table cases given. |

No new findings. Verdict: approve

---

## Engineering review: bill-split · round 2
Spec: specs/bill-split.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-96 | resolved | BSP-7a / BSP-7b. |
| SE-97 | resolved | en/pt/es per item. |
| SE-98 | resolved | "At most n−1 transfers (greedy; not the minimum)"; property test asserts the bound and zero balances. |
| SE-99 | resolved | `Random(seed)`, seeds 0…9,999, failures print the seed (BSP-4, BSP-9). |
| SE-100 | resolved | PLT-27 done-when: 4,200-char base45 at v40-L, mode hint otherwise. |

No new findings. Verdict: approve

---

## Engineering review: meds · round 2
Spec: specs/meds.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-101 | resolved | MED-6a / 6b / 6c. |
| SE-102 | resolved | F9 is a two-phase `system-events` test; reboot, shade taps and the 7-day soak are in `docs/reliability.md`. The broadcasts' permission problem is PLATFORM SE-114. |
| SE-103 | resolved | F14/MED-15 use `serenity_pdf/testing.dart` `PdfTextOracle` (PLT-49b, cross-checked against `pdftotext`). |
| SE-104 | resolved | en/pt/es per item; MED-13 keeps the native medical-wording review. |
| SE-105 | resolved | No meds-only Patrol ADR; follows kit ADR 0007 (no Patrol); `runner` input exists. |

No new findings. Verdict: approve

---

## Engineering review: doc-scanner · round 2
Spec: specs/doc-scanner.md (+ specs/PLATFORM.md)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-106 | resolved | DS-2a / 2b / 2c. |
| SE-107 | resolved | DS-10a / 10b / 10c. |
| SE-108 | resolved | en/pt/es per item; DS-9 = polish. |
| SE-109 | resolved | Kit `StreamWorker` (`dropWhileBusy`), `InlineStreamWorker` in tests, one drop-policy test (DS-2c). |
| SE-110 | resolved | Volume-key shutter moved to Later; F2 covers the on-screen shutter. |

No new findings. Verdict: approve

---

## Cross-app patterns (round 1)

| # | status | note |
| --- | --- | --- |
| X1 translations per item | resolved | §7.10/§8 rule + every listed spec's §10 header; release items only review wording. |
| X2 per-item AC tests | resolved | units, compass, level, magnifier, sound-meter rewritten; PLT-16c before UNT-3. |
| X3 relaunch harness | resolved | `serenity_test` `relaunch()`; units' dependency gap is SE-115. |
| X4 background/broadcast harness | resolved | `BackgroundHarness` + `system-events`; root requirement is SE-114. |
| X5 orchestrators in `ui/` | resolved | `domain/use_cases/*_session.dart` in interval-timer, focus-timer, metronome, white-noise (`mix_session.dart`), voice-recorder. |
| X6 native code outside CI | resolved | PLT-55, adapter/port rule, Gradle JVM tests for app Kotlin, thin channels with Dart-side logic. |
| X7 oversized items | resolved | Splits made (PLT-30 dispute accepted, see SE-07). |
| X8 unstable hashes | resolved | `stableHash`, UUID timeline ids, checklist ban. |
| X9 region rules | resolved | Kit `RegionDefaults` (first weekday, measurement, distance, volume, paper) used by units, steps, water, pdf-tools, focus-timer. |
| SE-111 | resolved | `lib/background_entrypoints.dart` generated by sync; policy treats it like `main.dart`. habits, water and meds name the path. |
| SE-112 | resolved | §2.3 `Clock` rule + PR checklist; all listed specs inject `Clock`. |

Overall: the resolutions are real. I checked every claimed change in the spec text and found none that existed only in
a log. What remains is plan plumbing: one circular pair (SE-113), one CI-permission assumption (SE-114) and one missing
dependency (SE-115). Each is a one-line spec edit.
