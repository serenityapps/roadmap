# tuner: Chromatic instrument tuner

Status: draft v1, 2026-12-25, spec writer. Follows `specs/_BRIEF.md` and `specs/PLATFORM.md`. Shares microphone
capture with sound-meter through `serenity_mic` (PLATFORM §2.3) and reference tones with the other audio apps
through `serenity_audio`. Proposes **PLT-28** (`PcmWindow` in `serenity_mic`) and a small `tone()` change (§8.3).

## 1. Summary

A fast, accurate chromatic tuner for any instrument, with presets for guitar, bass, ukulele, violin family,
mandolin and banjo, adjustable A4, reference tones and a tuning mode that works without looking at the screen. All
presets free; the microphone signal is analysed on the phone and never recorded or sent anywhere.

- Repo: `tuner` · app id `org.serenityapps.tuner`
- Display name: en **Tuner** · pt **Afinador** · es **Afinador**
- Store title (≤30): en "Tuner: Guitar, Bass, Ukulele" · pt "Afinador: Violão, Guitarra" · es "Afinador: Guitarra, Ukelele"

## 2. Who it's for and the job

Guitarists, bassists, ukulele players, string players, singers checking a pitch, teachers with a class of
instruments.

**Job:** see (or hear) how far my note is from the target and in which direction, until it's in tune.

**Path from launch:** after the first time, **0 taps**: the tuner listens as soon as it opens. First launch: 1 tap
on "Start tuning", which shows the microphone permission dialog (D01: the tool is on screen first; the dialog only
follows the user's tap).

## 3. Why ours beats the built-in app, and incumbents

**Built in:** neither iOS nor Android ships a tuner. Google Search offers a tuner in the browser, which needs a
connection and a site microphone permission *(not verified today)*.

**Incumbents** (research R10): [GuitarTuna, 4.8 / 151K ratings, plans up to $139.99/yr](https://apps.apple.com/us/app/id527588389?l=en-us).
Complaints: ads, paywalls (non-guitar tunings and extra modes locked). Our answers: every instrument and tuning
free, chromatic mode, A4 calibration and reference tones free, no account, no ads, offline.

## 4. Feature list v1.0

ACs are checkable with `FakeMicInput` (feeds synthetic or fixture PCM) and `FakeAudioEngine` injected through
`AppDependencies`, unless marked *device*.

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | **Chromatic detection** 27.5–4200 Hz: note name + octave, cents −50…+50, frequency (0.1 Hz) | FakeMicInput sine 110.00 Hz → "A2", 0 ± 1 cents, "110.0 Hz" within 300 ms of signal start | MVP |
| F2 | **Accuracy**: ±1 cent on steady synthetic tones 40–2000 Hz; ±3 cents on plucked fixtures after 300 ms; no octave errors on fixtures with a fundamental 20 dB below the 2nd harmonic | Domain test suite over synthetic sines, sawtooths, Karplus-Strong plucks and logged CC0 recordings | MVP |
| F3 | **Needle and readout**: `CentsMeter` with damping; "In tune" text + check icon when within tolerance for 300 ms; "Tune up" / "Tune down" text with arrows when outside (never colour alone, D30) | Sine at +12 cents → needle right of centre and "Tune down"; at +1 cents for 300 ms → "In tune" | MVP |
| F4 | **Noise gate and stability**: no reading below a level threshold or low clarity; last note fades to grey after 1.5 s of silence; sensitivity setting Low/Normal/High | White noise at −30 dBFS → no note shown; silence after a note → note greys after 1.5 s | MVP |
| F5 | **A4 calibration** 410–480 Hz in 1 Hz steps (default 440), shown on the main screen when not 440 | With A4 = 442, a 442 Hz sine reads "A4 0 cents"; header shows "A4 = 442 Hz" | MVP |
| F6 | **Instrument presets**: Chromatic (default); Guitar (Standard, Drop D, Half step down, Full step down, DADGAD, Open G, Open D); Bass 4 and 5 strings; Ukulele (high G, low G); Violin; Viola; Cello; Mandolin; Banjo open G | Selecting Guitar Standard shows 6 string buttons E2 A2 D3 G3 B3 E4; preset survives restart | MVP (Chromatic, Guitar, Bass, Ukulele), 1.0 (rest) |
| F7 | **String auto-select**: in a preset, the nearest string (within ±300 cents) is highlighted and cents are relative to it; tapping a string locks to it, showing "2 semitones low" when far off | Preset Standard, sine 107 Hz → string A2 highlighted, −48 cents; lock E2 then 110 Hz → "5 semitones high" | MVP |
| F8 | **Reference tone**: long-press a string (or the note in chromatic mode) to play its pitch (soft triangle wave) until tapped again; analysis pauses while it plays to avoid feedback | Long-press A2 → `FakeAudioEngine.tone(110.0, waveform: triangle)`; detection stream paused until stop | MVP |
| F9 | **Note names**: letters (C D E) or solfège (Dó Ré Mi / Do Re Mi), sharps or flats; default per Q1 | Switching to solfège shows "Lá2" (pt) / "La2" (es) for 110 Hz | MVP |
| F10 | **Eyes-free mode** (on by default when a screen reader is running): screen-reader announcement "E2, 12 cents low" at most every 1.5 s when the note or 5-cent band changes; "In tune" plus `Haptics.success()` (the haptic also works without a screen reader) | With the mode on, a sequence +12 → +6 → +1 cents produces 3 announcements spaced ≥1.5 s and one success haptic | 1.0 |
| F11 | **Tolerance**: in-tune window ±1, ±3 (default) or ±5 cents | At ±1, +2 cents never shows "In tune" | 1.0 |
| F12 | **Custom tunings**: up to 20, each 1–12 strings picked by note + octave | Saved custom tuning appears in the preset list after restart | 1.0 |
| F13 | **Battery and privacy**: microphone stops when the app is backgrounded, the screen is left, or after 2 min without a signal ("Paused to save battery. Tap to listen.") | Lifecycle `paused` → `MicInput.stop()`; 120 s of silence on FakeClock → stopped state shown | MVP |
| F14 | **Keep screen on while listening** (default on) | `ScreenAwake` held only while the mic runs | MVP |
| F15 | **Export/import** custom tunings and settings (JSON envelope) | Round-trip test | 1.0 |
| F16 | **Screen reader basics**: note, cents and direction exposed as one live region, rate-limited to 1 update/s; string buttons labelled "String 5, A2" | a11y suite; semantics rate-limit test | MVP |

## 5. Out of scope / later, and anti-features for this app

**Later:** strobe display, transposing instruments (B♭, E♭, F), temperaments other than equal, polyphonic (strum)
tuning, intonation check (12th-fret), piano/harp stretch tuning, tone generator with drones, pitch history graph.

**Out of scope:** recording, lessons, chord libraries, song tabs.

**Anti-features specific to this app:**
- Never record or store microphone audio; never keep the mic on in the background (no microphone FGS).
- No "pro" instrument lock-outs; every preset is free (ANTI-FEATURES 3).
- No sound without a tap (reference tones are user-triggered; ANTI-FEATURES 26).
- No supporter card while a note is being detected or a tone plays; only after ≥10 s without signal on the main screen.

## 6. Screens

| Screen | Main elements | States |
| --- | --- | --- |
| **Tuner** (home) | Instrument/tuning chip ("Guitar · Standard" / "Chromatic"); big note name + octave (`BigReadout`); `CentsMeter`; cents value and "Tune up / Tune down / In tune" text; frequency; string buttons row (preset mode); A4 badge when ≠ 440; listening indicator ("Listening" with mic icon) | **Not yet allowed** (first launch): face shown dimmed with primary "Start tuning" button; **Denied**: `PermissionCard` "The tuner needs the microphone to hear your instrument. Reference tones still work." + Open settings on the next tap (PLATFORM §7.3); **Listening, no signal**: "Play a note"; **Detecting**; **In tune**; **Paused to save battery**: "Tap to listen"; **Mic busy** (another app, call): "The microphone is in use by another app" + Retry; **Tone playing**: "Playing A2" with Stop |
| **Instrument picker** (`SerenitySheet`) | Groups: Chromatic, Guitar, Bass, Ukulele, Strings, Other, Custom; each tuning with its notes as subtitle | Custom empty: "Create a tuning" |
| **Custom tuning editor** (1.0) | Name; strings list with note + octave pickers (`SegmentedControl`/`Stepper`), add/remove (Undo) | Validation: at least 1 string |
| **Settings** | App section: A4 (`Stepper` with value), Note names, Sharps/Flats, Tolerance, Sensitivity, Eyes-free mode, Keep screen on, Export/Import; core sections | ≤12 items |

## 7. Permissions and privacy

| Permission | Why | When asked | Degraded mode |
| --- | --- | --- | --- |
| `RECORD_AUDIO` / iOS `NSMicrophoneUsageDescription` ("The tuner listens to your instrument to find its pitch. Sound is analysed on this phone and never recorded or sent anywhere.") | Pitch detection | First tap on **Start tuning**; never at launch | Reference tones, presets and A4 work; the card explains; "Open settings" only on the next tap |

- No foreground service, no background audio mode: the mic stops on `paused` (Android forbids starting a mic FGS
  from the background anyway).
- `network: false`. Store privacy: Play Data safety "No data collected" (audio processed only on device in memory is
  not collection); App Store "Data Not Collected". The OS mic indicator shows only while listening.
- Logs never contain audio or detected notes.

## 8. Implementation plan

### 8.1 Architecture

```
lib/
  domain/pitch/      mpm_detector.dart     McLeod Pitch Method: NSDF via FFT autocorrelation, peak picking (k = 0.9),
                                           parabolic interpolation, clarity; pure Dart, no Flutter
                     fft.dart              real radix-2 FFT (≈80 lines) — moves to serenity_mic if sound-meter needs it
                     pitch_tracker.dart    gate (level + clarity), octave-jump guard, median-of-3, needle smoothing
  domain/music/      note.dart (MIDI number ↔ name, letters/solfège, sharps/flats), tuning.dart, presets.dart (const),
                     cents.dart (1200·log2(f/ref)), string_matcher.dart
  data/repositories/ settings_repository.dart, custom_tuning_repository.dart (KeyValueStore JSON, ≤20 items)
  data/services/     analysis_isolate.dart  long-lived isolate: receives PcmFrame chunks, returns PitchReading
  ui/tuner/ ui/picker/ ui/custom/ ui/settings/
```
- **Signal path:** `MicInput.start(MicConfig(sampleRate: 48000, measurement: true))` (actual rate from `MicSession`) → `PcmWindow(size: 4096,
  hop: 1024)` (PLT-28) → analysis isolate (keeps the UI isolate under 8 ms/frame, D09) → `PitchTracker` →
  `TunerViewModel` (≈47 readings/s, UI repaints at display rate). 4096 samples at 48 kHz = 85 ms, enough for two
  periods of 5-string bass low B (30.9 Hz).
- **Detector choice:** MPM over plain YIN because its clarity measure gives a clean gate and it is less prone to
  octave errors on plucked strings; both are documented public algorithms (McLeod & Wyvill 2005; de Cheveigné &
  Kawahara 2002), implemented from the papers, no third-party code.
- **Tests:** generators in `testing/fixtures/` produce sines, sawtooths, Karplus-Strong plucks (with detuning and
  inharmonicity) and attenuated-fundamental signals at many frequencies and offsets; plus ≤6 short CC0 recordings
  (guitar, bass, ukulele, violin) logged in `testing/fixtures/SOURCES.md` (URL, author, licence, sha256).
- **Reference tone:** `AudioEngine.tone(hz, waveform: triangle)` (harmonics make low notes audible on phone
  speakers); the view model pauses the detector while a tone plays and for 150 ms after.
- **Eyes-free mode:** `SemanticsService.announce` rate-limited in the view model (spoken only when TalkBack or
  VoiceOver runs); the in-tune haptic and big text work without a screen reader. A TTS voice for sighted users
  without a screen reader is "later".

### 8.2 Kit packages and components used

| Package | Use |
| --- | --- |
| `serenity_core` | shell, settings, supporter, `KeyValueStore`, export/import, `ScreenAwake`, `Haptics`, `Clock` |
| `serenity_permissions` | `PermissionGate`/`PermissionCard` for the microphone |
| `serenity_mic` | `MicInput` (measurement mode, interruptions), **PLT-28** `PcmWindow` |
| `serenity_audio` | `AudioEngine.tone` (+ `waveform` parameter, §8.3); profile `playback` |
| `serenity_ui` | W1; W2 `ArcGauge`/`BigReadout`; W6 `CentsMeter`; `SegmentedControl`, `Stepper`, `SerenitySheet`; W3 `PermissionCard` |

### 8.3 New shared pieces (kit)

- **PLT-28 · `serenity_mic`: `PcmWindow`** (users: tuner, sound-meter): ring buffer turning variable-size
  `PcmFrame`s into fixed overlapping windows as `Float32List` (−1…1), with `size`, `hop`, `reset()` on
  interruption. ≈60 lines, 100% tested. sound-meter's 125 ms blocks are the `hop == size` case, so its
  `LevelMeter` input (sound-meter spec §8.4: `Float32List` blocks) can come from the same class. The sound-meter
  spec uses no FFT, so `Fft` stays in the tuner until a second user appears.
- **Sample rate:** pitch math uses the **actual** rate the device delivered; the sound-meter spec (§8.4) already asks
  `serenity_mic` to report it in a `MicSession` result; the tuner depends on that addition too.
- **`serenity_audio` `tone()`**: PLATFORM's `tone(double hz, {double volume})` gains
  `{ToneWaveform waveform = sine}` (sine/triangle/saw map to SoLoud `WaveForm.sin/triangle/fSaw`, read in
  flutter_soloud 5.6.1 `enums.dart`).

### 8.4 Third-party packages

None app-direct. `record` 7.2.0 (via `serenity_mic`) and flutter_soloud 5.6.1 (via `serenity_audio`) are vetted in
PLATFORM §2.2. FFT written in-house (rejected `fftea` 1.5.0+1: unverified publisher, last release 2024-07-14, fails
ENGINEERING §13.1's 12-month rule).

### 8.5 Platform-specific code

None in the app. iOS measurement mode is PLATFORM's open item (PLT-28); for pitch, AGC matters little (it changes
level, not frequency), but noise suppression can eat sustained tones, so the tuner needs `measurement: true`
honoured on both platforms.
```yaml
id: org.serenityapps.tuner
capabilities: [mic, audio, permissions]
permissions: {android: [RECORD_AUDIO], ios: [NSMicrophoneUsageDescription]}
size_budget_kb: {apk_arm64: 11000}
```

### 8.6 Data model

KeyValueStore only: `tuner.v1.settings` (a4, noteNames, accidentals, tolerance, sensitivity, spoken, keepAwake),
`tuner.v1.preset` (preset id or custom id), `tuner.v1.custom_tunings` (JSON list, ≤20, each `{id, name, strings:
[midi]}`). Corrupt JSON → defaults + log (ENGINEERING §9), one test per key. Export envelope `data: {customTunings,
settings}`.

## 9. Risks and unknowns

| # | Risk | Mitigation |
| --- | --- | --- |
| R1 | Phone microphones roll off below ~100 Hz: bass low strings arrive mostly as harmonics → octave errors | MPM + octave-jump guard + attenuated-fundamental fixtures; *device* check with a real bass on the reference phone (log in `docs/perf.md`); string mode helps by matching within ±300 cents of the expected string |
| R2 | Android audio pre-processing (noise suppression) on some devices even with `unprocessed` unsupported | `MicConfig.measurement` falls back to `VOICE_RECOGNITION` (AGC/NS off by CDD; PLATFORM §2.3 round 2) and `MicSession.source` reports it; device check |
| R3 | Isolate messaging overhead at ~47 windows/s | Send `TransferableTypedData`; measure in profile mode; reduce hop to 2048 if needed (≈23 readings/s still fine) |
| R4 | Pitch detection CPU on low-end phones | FFT size 8192 (zero-padded); budget ≤5 ms per window measured on the reference phone |
| R5 | Announcements are spoken only by a running screen reader | By design: the mode targets screen-reader users; haptics + big text for everyone; tested with TalkBack/VoiceOver |
| R6 | Licence of fixture recordings | CC0 only, logged with sha256; synthetic fixtures carry most of the test weight |

## 10. Plan items

Prerequisites: PLT-21 (permissions), PLT-28 (serenity_mic incl. `MicSession`, measurement mode and `PcmWindow`), PLT-30 (audio + `tone`
waveform), W2/W6 components (PLT-19, PLT-36).

| Id | Item | Done when |
| --- | --- | --- |
| TUN-1 | Repo from template; `serenity.yaml`; size budget | CI green; test build |
| TUN-2 | Domain music: notes, names (letters/solfège, ♯/♭), cents, presets, string matcher (F5–F7, F9 logic) | 100% coverage; every preset's notes checked against a table |
| TUN-3 | Domain pitch: FFT, MPM, tracker, fixture generators (F1, F2, F4) | Accuracy suite green (±1 / ±3 cents, octave cases) |
| TUN-4 | Analysis isolate + `TunerViewModel` on FakeMicInput, lifecycle + battery pause (F13, F14) | VM tests incl. paused/resumed, 2-min idle |
| TUN-5 | Tuner screen with permission states, needle, string buttons, A4 badge (F3, F16) | Goldens for every state ×8 + tablet; a11y; integration test with FakeMicInput |
| TUN-6 | Instrument picker (MVP presets) + reference tone (F6 MVP, F8) | Tone pauses detection test |
| TUN-7 | Settings: A4, note names, accidentals, sensitivity | Widget tests |
| — | **MVP done**: test build to maintainer; *device* accuracy check with guitar and bass logged | |
| TUN-8 | Remaining presets, tolerance (F6 1.0, F11) | Tests |
| TUN-9 | Eyes-free mode (F10) | Rate-limit tests; TalkBack/VoiceOver manual check in `docs/a11y.md` |
| TUN-10 | Custom tunings + export/import (F12, F15) | Round-trip test |
| TUN-11 | Store listing, screenshots, `store-answers.md`, icon, DELIGHT pass, 1.0.0 RC | `test-build` at 1.0.0 |

## 11. Questions for the maintainer

1. **Default note names per language: letters (C D E) in English and Portuguese, Do Re Mi in Spanish, with a
   switch on the settings screen?** Recommended: yes. Brazilian chord charts (cifras) use letters, while Spanish
   speaking teaching mostly uses Do Re Mi. You may know Brazilian usage better: if Dó Ré Mi should be the pt
   default, say so.
2. **Strobe display left for after 1.0?** Recommended: yes. The needle with ±1 cent accuracy covers the job;
   strobe is a precision nicety that doubles the visual work.
