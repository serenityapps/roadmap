# sound-meter: sound level meter (dB)

Status: draft v2, 2026-12-25, spec writer (round-1 findings resolved; log in
`reviews/round1/resolution-sensors.md`). Follows `specs/PLATFORM.md`. Facts checked on 2026-12-25 are linked;
anything not checked is marked **(verify)**.

## 1. Summary

An honest phone sound level meter: tap Start and read dB(A) with fast or slow response, plus the session's average
(Leq), minimum and maximum, a live chart, and a plain reference scale ("normal conversation 60–70 dB(A)"). It uses
the microphone with the phone's voice processing turned off, lets you calibrate against a known source, says what a
phone can and can't measure, and exports a session as CSV. Nothing is recorded or stored as audio, ever.

- Repo: `sound-meter` · App id: `org.serenityapps.soundmeter` (no hyphen allowed in an Android package name)
- Launcher name: en "Sound Meter", pt "Decibelímetro", es "Sonómetro"
- Store name (≤30): en "Sound Meter: dB Level" · pt "Decibelímetro: Nível de Som" · es "Sonómetro: Nivel en dB"
  (critic CR-11: no promotional words in titles, PLATFORM §7.6)
- Stores: Google Play, then the App Store as the 2nd iOS submission (PLATFORM §7.12: the iPhone has no dB meter)
- `serenity.yaml`: `network: false`, `capabilities: [mic, permissions, text]`, `haptics: false` (the app fires no
  haptics, so core hides the row, UX-10), `locales: [en, pt, es]`, permissions `android: [RECORD_AUDIO]`,
  `ios: [NSMicrophoneUsageDescription]`

## 2. Who it's for and the job

People with a noisy neighbour, bar or construction site who want a number to note; parents checking a room for a
sleeping baby; musicians and teachers checking classroom or rehearsal levels; anyone wondering "is this loud enough
to hurt my ears?" **Job:** "How loud is it here, roughly, and over the last few minutes?"

Path from cold launch: **1 tap** (Start; the first time it's also the tap that asks for the microphone). Opening on
a running measurement isn't possible by design: measuring stops when the app is closed (§7).

## 3. Why ours beats the built-in app, and the incumbents

**No phone ships a sound level meter app.** Apple Watch has a Noise app
([Apple Watch User Guide](https://support.apple.com/guide/watch/noise-apd00a43a9cb/7.0)); the iPhone itself has none
**(not verified beyond Apple's app list)**, and stock Android has none. So the comparison is with store incumbents.

Incumbents (`research/IDEAS-RESEARCH.md` R6): Smart Tools sound meter ~20.6M installs, Perfect Sound Meter.
Complaint: **ads even after paying**. Ours:
1. No ads, no purchase gate, no microphone audio ever saved (F1, §7).
2. **Honest accuracy** (F9): it says it's a phone estimate and shows when the mic is out of range, instead of a
   confident wrong number; the best phone apps tested by NIOSH were within ±2 dB(A) of a reference meter, and many
   were worse ([NIOSH Science Blog, 2014](https://cdc.gov/niosh/bulletin/2014/sound-app.html)).
3. **Leq, not just a needle** (F3): the average people actually need for a complaint, plus CSV export (F8).
4. **Calibration** you can do yourself (F6).

## 4. Feature list v1.0

ACs run as integration tests with `serenity_mic`'s `FakeMicInput` fed from synthetic PCM fixtures (sines at known
dBFS, pink noise, silence, clipping), unless marked "unit test".

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | Start / stop measuring | First tap on Start asks for the microphone; granted → measuring; Stop ends the session and keeps its stats on screen; Start again begins a new session (old stats replaced, with Undo on a `SerenityToast`: accessible timeout, stays while a screen reader is on; round-1 decision 4) | MVP |
| F2 | Live level, dB(A), fast | 1 kHz sine with RMS −30 dB re 16-bit full-scale amplitude (the same reference as §8.1's CDD maths) with offset 112.4 → readout "82.4 dB(A)" ±0.2 after settling (Fast, 125 ms); readout updates 4×/s; `BigReadout` with tabular figures and its standard behaviour (PLATFORM §5, UX-07): focus reads "82.4 decibels A, fast, phone estimate", its "Announce" button is visible while a screen reader is on; no "announce changes" setting in 1.0 (levels move constantly, so reading on request is the mode) | MVP |
| F3 | Session stats: Leq, min, max, duration | 10 s at 70 dB then 10 s at 80 dB (fixtures) → Leq 77.4 ±0.2, min ≈70, max ≈80 (unit test of `LeqAccumulator`); `StatTriplet` shows "Avg (Leq) / Min / Max" and duration "0:20" | MVP |
| F4 | Live chart | `LiveLineChart` shows the last 60 s (default) or the whole session (toggle), with the 70 and 85 dB(A) reference lines labelled | 1.0 |
| F5 | Weighting and response | Settings → Frequency weighting A (default), C, Z (flat); Response Fast (default) / Slow (1 s); unit line always shows the choice ("dB(C) · slow · phone estimate"); A/C filters within IEC 61672-1 class 2 tolerances at the standard frequencies 63 Hz–8 kHz, at every rate `MicSession` may report (16, 44.1, 48 kHz); the oracle is the standard's analytic A/C weighting expressions (IEC 61672-1 Annex E), not a copied table; bands above 0.8 × Nyquist (e.g. above 6.4 kHz at 16 kHz) are "not measurable", excluded from the tolerance test and noted in Help and Diagnostics (unit test) | 1.0 |
| F6 | Calibration offset | Settings → Calibration: −20…+20 dB in 0.1 steps (−/+ buttons and field); "Compare with a sound meter you trust or a 94 dB calibrator, then adjust until they match"; "Reset to default"; the readout shows "Calibrated" or "Default calibration" | 1.0 |
| F7 | Reference scale | Tapping "What does this mean?" opens a scale: ≤70 dB(A) generally safe; ≥85 dB(A) long or repeated exposure can cause hearing loss; examples: conversation 60–70, lawnmower 80–100, sports events 94–110, sirens 110–129 (from NIDCD, cited in the app's Help); the current level is marked on it | 1.0 |
| F8 | Export session CSV | After Stop: "Export" shares `sound-meter-YYYYMMDD-HHMM.csv`. Row 1 is the column header, then one row per second: `elapsed_s,laeq_1s_db,lmax_1s_db,gap_before,weighting,response,offset_db,start_local,note`; the metadata columns (weighting, response, offset, start time in ISO 8601 local with offset) are filled on every row so the file imports as one table in Excel or Sheets; `note` = "phone estimate, not a certified measurement" on the first data row only; numbers dot-decimal and locale-free; ≤3 taps (D24) | 1.0 |
| F9 | Honest range and accuracy | Samples at ≥ −0.5 dBFS for >5% of a 1 s window → readout shows "Above the microphone's range" and max is marked "≥"; the unit line always ends with "phone estimate" (F5) and the CSV carries the same note (F8), so closing the tip removes nothing; on first use a one-line `InlineTip` adds "Phone estimate, not a certified meter. Calibrate for better accuracy." (closable, also in Help) | MVP |
| F10 | Interruptions and background | App to background → measuring pauses (state "Paused: measuring stops outside the app"), session kept; a call or another app taking the mic → "Paused: the microphone is in use" + Resume; resume continues the same session with a gap marked in the chart and CSV | MVP |
| F11 | Crash-safe session | Session series is appended to a temp file every 10 s; after a crash or kill mid-session, next launch shows "Your last session (12 min) ended unexpectedly" with Export and Discard (tested with `serenity_test` `relaunch` over the on-disk journal; real process death is the release checklist's "Don't keep activities" row). The journal's header row is a frozen v1 schema with a fixture test; an unreadable journal offers Discard only | 1.0 |
| F12 | Hold | Tap Hold (`FreezeToggle`, PLATFORM UX-11): readout freezes at the current value, label changes Hold ↔ Release, "Held" shown by text and icon, announced "Held at 68.2 decibels"; stats keep accumulating; tap to release | 1.0 |
| F13 | Keep screen on | Screen stays on while measuring; released on Stop/background; Settings switch | 1.0 |
| F14 | Settings | Core's rows (Appearance, Support and rate, Help and about; no Haptics row, `haptics: false`; round-1 decision 1) plus sound-meter's: Weighting, Response, Calibration, Keep screen on. 7 rows (D15) | 1.0 |
| F15 | Supporter prompt (platform's) | Platform rules (round-1 decision 3). Idle hook: never while measuring or paused-with-session; only after Stop and Export, or ≥2 s idle on a stopped session. `SupportPromptSlot` below the stats on a stopped session, never over the readout, gauge or chart (UX-02) | 1.0 |
| F16 | Permission denied | Denied → `PermissionCard` "Microphone access is off. Sound Meter needs it to measure." (no degraded measuring mode exists; the reference scale and Help still work); permanently denied → next Start tap shows "Open settings"; on return with access, measuring starts without another tap | MVP |

## 5. Out of scope / later, and anti-features

**Later:**
- Saved session history (list of past sessions): 1.1 candidate; 1.0 has Export + crash recovery. Would use
  `serenity_db` or JSON files.
- Background measuring (Android `microphone` foreground service + Play declaration; iOS indicator): no for 1.0;
  it changes the privacy story and needs a store declaration.
- Noise dosimeter (daily dose %, TWA): later, it implies an occupational accuracy we can't promise.
- Octave/spectrum analyser: later (feature creep risk; different job).
- External/USB microphones with calibration files: later.
- Home-screen widget, alerts above a threshold with notifications: later; alerts would need background measuring.

**Anti-features specific to sound-meter:**
- Never records, stores or plays back audio; only numbers (ANTI 19, 23; MASVS privacy).
- No "certified", "professional" or "lab-grade" wording in the app or the store listing.
- No scary health copy or colour theatre: the scale cites its source; no flashing red, no alarm sounds.
- No measurement while the app isn't visible.

## 6. Screens

1. **Meter (home)**
   - `BigReadout` "68.2" + unit line "dB(A) · fast · phone estimate" + calibration label ("Default calibration" /
     "Calibrated", tappable); `ArcGauge` (W2) 30–120 dB with the 70/85 marks; `StatTriplet` Avg (Leq) / Min / Max
     + duration; `LiveLineChart` with a 2-option `SegmentedControl` (Last 60 s / Whole session); primary
     **Start/Stop** button; secondary: Hold (`FreezeToggle`), Reset (stopped only), Export (stopped with data),
     "What does this mean?"; settings: labelled gear at the trailing end of the app bar (UX-03). Support card slot
     below the stats on a stopped session (F15).
   - States: **idle, never measured** (readout "—", one sentence "Tap Start to measure the sound around you." +
     Start); **asking permission**; **measuring**; **held**; **over range**; **paused (background)**; **paused
     (mic in use)** with Resume; **stopped with session** (stats, Export, Start new); **denied / permanently
     denied** (`PermissionCard`); **mic error** (`ErrorState` "The microphone stopped working" + "Try again");
     **recovered session** banner (F11).
2. **Reference scale** (sheet): vertical banded scale (app widget) with labelled bands, the current/last value
   marker, and the source line "Source: U.S. National Institute on Deafness and Other Communication Disorders".
3. **Calibration** (sheet from Settings or the calibration label): offset stepper, live readout beside it, Reset.
4. **Settings**, **Help** (how phone mics work, what A/C/Z and fast/slow mean, how to calibrate, why it stops in the
   background), **About**, **Licences**, **Diagnostics**: core.

Portrait and landscape (chart wider in landscape); tablet: readout and chart side by side.

## 7. Permissions and privacy

- **Microphone** (`RECORD_AUDIO`; iOS `NSMicrophoneUsageDescription`: "Sound Meter uses the microphone to measure
  how loud it is. Audio is never recorded or saved."). Asked on the first Start tap. No degraded measuring mode;
  the rest of the app works.
- **Audio data:** PCM frames are processed in memory into numbers and dropped; the only file written is the
  per-second numeric series (temp file for crash recovery, deleted on Stop+Discard/Export or after 7 days).
- **Background:** no foreground service, no iOS `audio` background mode: the stream stops on `paused`. Android's
  and iOS's own mic indicators show while measuring.
- **Network:** false. **Logging:** never logs levels or audio; logs only state changes and errors.
- **Store answers:** Play Data safety "No data collected" (audio processed on device, never transmitted); the
  Play "audio" data type is not collected **(verify wording)**; App Store "Data Not Collected";
  `PrivacyInfo.xcprivacy` (UserDefaults CA92.1; file timestamp `C617.1` for temp cleanup **(verify)**);
  content rating Everyone / 4+.

## 8. Implementation plan

### 8.1 Architecture

```
domain/
  models/  weighting.dart (A, C, Z), response.dart (fast 125 ms, slow 1 s), level_reading.dart,
           session_stats.dart, session_sample.dart (elapsed, laeq1s, lmax1s, gapBefore)
  meter/   weighting_filter.dart     # biquad cascade designed per sample rate (bilinear transform with pre-warp)
           time_weighting.dart       # exponential averaging on squared samples
           leq_accumulator.dart      # energy mean, min/max of time-weighted level
           over_range_detector.dart  # clipping ratio per 1 s window
           spl_mapping.dart          # dBFS + offset → dB, default offset per platform/source
           meter_pipeline.dart       # WorkerStep<PcmFrame, LevelReading>: filter → time weighting → Leq → over-range
           session_csv.dart          # rows → CSV text via serenity_text CsvWriter (header row + constant columns)
data/
  repositories/ meter_settings_repository.dart, calibration_repository.dart,
                session_journal_repository.dart   # temp-file append every 10 s, recovery, cleanup
ui/
  meter/  view_models/meter_view_model.dart, widgets/ (reference_scale.dart app widget)
  calibration/ view_models/calibration_view_model.dart
```

- **Pipeline (on core `StreamWorker`, round-1 decision 12 / ARC-40):** `MicInput.start(MicConfig(measurement:
  true, sampleRate: native))` → `StreamWorkerFactory.spawn<PcmFrame, LevelReading>(createMeterPipeline)` (core factory injected through
  `AppDependencies`, PLATFORM round 3b). The app
  supplies only `MeterPipeline`, a pure `WorkerStep`: Int16 frames → float → weighting filter → squared → time
  weighting (fast/slow) and 1 s Leq blocks → over-range check → `LevelReading` events at 10 Hz. Work per 48 kHz
  second is ~48k biquad steps ×2, trivial, but kept off the UI isolate to protect frames (ENGINEERING §15); the kit
  owns spawn, transfer, back-pressure and errors. VM tests use `InlineStreamWorker` (testing.dart), which runs the
  step synchronously, so they are deterministic with no cross-isolate waits (SE-48).
- **`MeterViewModel`**: gets `MicInput` and a `StreamWorker` factory injected through `AppDependencies` (round-1
  decision 7) and `Clock` (journal flush every 10 s, idle hook timing; SE-112). Commands `start` (permission → mic →
  session), `stop`, `hold`, `reset` (undo), `export` (core `ShareService`/`ExportService` CSV), `resume`; subscribes
  to `MicInput.interruptions` and core `LiveSourceLifecycle`; holds `SessionStats` and the chart's ring buffer (last
  60 s at 10 Hz; whole session at 1 Hz).
- **Default offset (`spl_mapping`)**: Android CDD asks that on `VOICE_RECOGNITION` a 90 dB SPL 1 kHz tone gives
  RMS 2500 on 16-bit samples, with AGC and noise reduction off by default (MUST)
  ([Android CDD 5.4.2](https://android.googlesource.com/platform/compatibility/cdd/+show/refs/tags/android-platform-12.1.0_r10/5_multimedia/5_4_audio-recording.md)):
  20·log10(2500/32768) = −22.35 dBFS, so the Android default offset is **112.4 dB** (sensitivity is only a SHOULD,
  so calibration still matters). `UNPROCESSED` has no such sensitivity rule; if used, the same default applies with
  the "Default calibration" label. iOS has no published equivalent: until the maintainer measures it against NIOSH's
  free Sound Level Meter app ([NIOSH, 2017](https://cdc.gov/niosh/bulletin/2017/sound-app.html)) in protocol row
  SND-P1, the iOS default is the Android value with the label "Not calibrated on this iPhone yet" (critic CR-02); the
  measured value goes in `DECISIONS.md` before the iOS submission.

### 8.2 Shared packages and design-system components

- `serenity_mic`: `MicInput` (measurement config, interruptions), **`LevelMeter` adjusted** (§8.4).
- `serenity_permissions`: `PermissionGate`/`PermissionCard` for the microphone.
- `serenity_core`: shell, settings, `KeyValueStore` (+ `deviceLocal`) + `PrefKey`, Commands, `ScreenAwake`,
  `LiveSourceLifecycle`, `StreamWorker`/`WorkerStep`, `ExportService`/`ShareService`,
  `SupportPromptPolicy`/`SupportPromptSlot`.
- `serenity_text`: **`CsvWriter`** (§8.4), `SignificantFormatter`; `serenity_time`: `Clock`.
- `serenity_ui`: W1 (scaffold, buttons, `SegmentedControl`, sheet, toast with Undo, states, settings rows,
  `InlineTip`, `BigReadout`, `SupportCard`), W2 (`ArcGauge`, `FreezeToggle`), W3 (`PermissionCard`), W4
  (`LiveLineChart`, `StatTriplet`).
  App-only: reference scale widget.

### 8.3 Third-party packages

None app-direct. `record` 7.2.0 via `serenity_mic` (BSD-3, verified publisher, no GMS, no network, adds only
`RECORD_AUDIO`; PLATFORM §2.2). Filter design and stats are ~300 lines of pure Dart; no DSP package.

### 8.4 New shared needs (to `kit`)

| Need | Package | Why |
| --- | --- | --- |
| `MicConfig(measurement: true)` on Android: use `UNPROCESSED` only when `AudioManager.getProperty(PROPERTY_SUPPORT_AUDIO_SOURCE_UNPROCESSED)` is `"true"`, else `VOICE_RECOGNITION` (AGC/NS off by CDD); report the chosen source and the **actual** sample rate in a `MicSession` result | `serenity_mic` | sound-meter needs the source for its default offset; tuner needs the real sample rate for pitch math |
| iOS `AVAudioSession` mode `.measurement` (PLATFORM marks it "verify, fallback 30 lines of Swift"): make the Swift fallback the plan unless PLT-28 proves `record` already sets it | `serenity_mic` (ios) | AGC on iOS would flatten loud readings; tuner benefits too |
| `LevelMeter` accepts `Float32List` (post-filter) as well as `PcmFrame`, and exposes mean-square per block, not only dBFS | `serenity_mic` | weighting happens before the RMS; computing Leq needs energy, not averaged dB |
| `PcmFrame.clippedRatio` | `serenity_mic` | sound-meter over-range; voice-recorder clip warning |
| `CsvWriter` (RFC 4180 quoting; **string** cells starting with `=`, `+`, `-`, `@`, tab or CR escaped; `num` cells written locale-free and never escaped, so `offset_db = -2.5` stays a number) | `serenity_text` (PLATFORM round 2) | sound-meter now; steps, water, focus-timer, bill-split exports later (PLATFORM §7.4 says CSV alongside JSON) |
| `StreamWorker<I, O>` + `InlineStreamWorker` | `serenity_core` (PLT-28) | round-1 decision 12; sound-meter first, then tuner and doc-scanner |
| `ShareService.shareFile` | `serenity_core` | as in magnifier spec |
| `LiveSourceLifecycle` | `serenity_core` | as in compass/level/magnifier |

### 8.5 Platform-specific code (app)

None in the app. Any native work (iOS measurement mode, Android source selection) goes to `serenity_mic`.

### 8.6 Data model

`PrefKey`s (round-1 decision 12; app key `soundmeter`): `soundmeter.v1.weighting`, `soundmeter.v1.response`,
`soundmeter.v1.offset` (`{"db":0.0,"src":"default|user"}`, `store: PrefStore.deviceLocal`: it's specific to this phone's mic,
so it's never backed up), `soundmeter.v1.keepAwake`; corrupt → defaults + `Log.warn`, each covered by
`expectPrefKeyContract`. Journal: `app_support/sessions/current.csv` (append-only, flushed every 10 s, removed on
Discard/Export or after 7 days); its header row is the frozen v1 schema, with a committed fixture the reader must
always accept (same rule as round-1 decision 13 for kit formats). Export is CSV (D24 satisfied for the only user-created data, the session);
import is N/A (a measurement log is not something to re-import).

### 8.7 Testing seams

- Unit: filter magnitude response at standard frequencies (synthesise sines, measure gain), time-weighting step
  response (63% at τ), Leq with known mixes, over-range ratio, CSV escaping, offset mapping.
- View model: `FakeMicInput` scripts (normal, silence, clipping, interruption, error), `InlineStreamWorker`,
  `FakeClock`.
- Device: maintainer protocol rows SND-P1–P3 (§10), logged in `docs/perf.md`; not done-whens (critic CR-02).

## 9. Risks and unknowns

- **OEM processing**: some Android phones apply processing even on `VOICE_RECOGNITION` despite the CDD; readings
  can be off by several dB. Mitigation: calibration, honest label. Real phones: protocol row SND-P2.
- **iOS AGC** if `.measurement` mode isn't applied (PLATFORM verify item): would compress loud readings; the Swift
  fallback is planned (§8.4).
- **Mic ceiling**: phone mics clip somewhere around the loud end of everyday sound; F9 shows over-range rather
  than a wrong number. The exact ceiling varies by phone **(no source; noted in protocol row SND-P2)**.
- **Store review**: Apple 4.2 is low risk (no built-in on iPhone). Play: microphone permission with a clear purpose
  and no background use needs no extra declaration **(verify)**.
- **Health wording**: the scale cites NIDCD and avoids advice beyond it; Help says to see a professional for
  workplace noise assessments.

## 10. Plan items

Every item adds its strings in en, pt and es in the same PR (round-1 decision 6) and writes the integration tests
for the ACs it implements; it's done when those are green in CI. SND-11 is kept as a dropped row so round-2
references stay stable.

| Id | Item | Done when | Needs |
| --- | --- | --- | --- |
| SND-0 | Repo from template, `new-app sound-meter --id soundmeter`, names, `serenity.yaml` | CI green; release permissions = RECORD_AUDIO (+ billing) | PLT-14, PLT-28, repo created |
| SND-1 | Domain: weighting filters (A, C, Z), time weighting, Leq, over-range, SPL mapping, `MeterPipeline` step | 100% unit tests incl. filter response vs IEC 61672-1 Annex E at 16, 44.1 and 48 kHz, and Leq mixes | SND-0 |
| SND-2 | `MeterViewModel` on `StreamWorker` (`InlineStreamWorker` in tests) + `FakeMicInput`: start/stop, permission states, interruptions, lifecycle (F1, F2, F3, F10, F16) | VM 100%; ACs on fakes | PLT-21, PLT-28 (+ §8.4 additions, `StreamWorker`), SND-1 |
| SND-3 | Meter screen: `BigReadout`, `ArcGauge`, `StatTriplet`, Start/Stop, states | goldens ×4 + tablet + landscape; F1/F2/F3 ACs | SND-2, PLT-28 (W4), PLT-19 (W2) |
| SND-4 | Calibration sheet + defaults (Android 112.4; iOS 112.4 labelled "Not calibrated on this iPhone yet" until protocol row SND-P1) (F6); `CalibrationRepository` on `PrefKey(store: PrefStore.deviceLocal)` | F6 AC; iOS label test; restore test: offset back to default, settings kept | SND-3, PLT-20 |
| SND-5 | Live chart with reference lines; Hold with `FreezeToggle` (F4, F12) | ACs; chart goldens | SND-3 |
| SND-6 | Weighting/response settings + labels (F5), settings screen (F14) | ACs | SND-3, PLT-13 |
| SND-7 | Reference scale sheet with NIDCD source (F7) + honest-range UI (F9) + inline tip | ACs; goldens | SND-3 |
| SND-8 | CSV export with `serenity_text` `CsvWriter` (kit PLT-29): header row + constant metadata columns + note (F8) | F8 AC; the exported fixture opens as one table (header row first, negative offset stays numeric) | PLT-29, SND-5 |
| SND-9 | Session journal (frozen v1 header + fixture) + crash recovery + 7-day cleanup (F11) | F11 AC with `relaunch`; journal fixture test | SND-8 |
| SND-10 | Keep screen on (F13), supporter idle hook (F15), Help text | ACs | PLT-13 |
| SND-11 | Dropped: the offset is on `deviceLocal` from SND-4, restore test moved there | — | — |
| SND-12 | Screenshots per locale + pseudo-locale run (AC tests already live in each item) | green on emulator | PLT-16 |
| SND-13 | Icon, store listing en/pt/es (no "certified" wording), store answers, privacy manifest, `docs/device-protocol.md` (rows below) | `serenity_tool store` green (length and title lint) | PLT-16f |
| SND-14 | 1.0.0 RC: DELIGHT checklist, size budget, CHANGELOG, test build | `test-build` APK at 1.0.0 | all |

### Maintainer protocol (critic CR-02: not done-whens; on the test build whenever you choose)

| Row | What | How | Minutes |
| --- | --- | --- | --- |
| SND-P1 | iOS default offset (before the iOS submission only) | On an iPhone, NIOSH SLM app and ours side by side, 1 min each in a quiet room and with music: set our offset so Leq matches; the agent writes the value into `DECISIONS.md` | 15 |
| SND-P2 | Android readings | Quiet room and loud music, compare with any meter you trust (or NIOSH on an iPhone): within a few dB, over-range shows instead of a wrong number at the loud end | 10 |
| SND-P3 | Cold start, "Don't keep activities" (D06, D22), CPU | As in units' protocol; phone not warm after 10 min measuring | 15 |

## 11. Questions for the maintainer

1. **Keep 1.0 foreground-only (measuring stops when you leave the app)?** Recommended: yes. Background measuring
   needs a microphone foreground service, a Play declaration and a harder privacy explanation, for a feature most
   people don't need; the crash-safe journal (F11) covers long sessions with the screen on.
2. **Launcher name in Portuguese "Decibelímetro" (what Brazilians search for) rather than a translation of "Sound
   Meter"?** Recommended: yes; it's the common term in pt-BR, and es "Sonómetro" likewise.
