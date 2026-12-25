# metronome: Precise metronome

Status: draft v1, 2026-12-25, spec writer. Follows `specs/_BRIEF.md` and `specs/PLATFORM.md`. Reuses
`serenity_audio` and the shared pieces defined in `specs/interval-timer.md` §8.3: **PLT-31** (`CueScheduler`,
`keepAlive`, `outputLatency`, `SerenitySounds`), **PLT-34** (`SpeechRenderer`, voice count), **PLT-32**
(`ReorderList`).

## 1. Summary

A metronome that keeps perfect time for hours: every click is placed on an exact sample of the audio clock, so it
never drifts or wobbles, even with the screen off. Accents, subdivisions, tap tempo, setlists and a tempo trainer,
all free, offline and without an account.

- Repo: `metronome` · app id `org.serenityapps.metronome`
- Display name: en **Metronome** · pt **Metrônomo** · es **Metrónomo**
- Store title (≤30): en "Metronome: Precise & Simple" · pt "Metrônomo: Preciso e Simples" · es "Metrónomo preciso y simple"

## 2. Who it's for and the job

Musicians practising alone or in a band, students, teachers, drummers, dancers.

**Job:** hear a steady beat at the tempo and meter I need, right now, and trust that it's exact.

**Path from launch:** 0 taps to see the last tempo and meter; **1 tap** (Play). Tap tempo: tap the Tap button 4
times. Change tempo: one tap on +/- or the tempo field.

## 3. Why ours beats the built-in app, and incumbents

**Built in:** neither iOS nor Android ships a metronome app. Google Search shows a metronome widget, which needs a
browser and a network connection *(not verified today)*. So the comparison is with store incumbents.

**Incumbents** (research R9): [Metronome Beats 10M+](https://www.appbrain.com/app/metronome-beats/com.andymstone.metronome),
[MWM Metronome ~1.8M](https://chrome-stats.com/d/com.mwm.metronome), [feedback themes](https://unitq.com/unitq-scorecards/metronome).
Complaints: "Pro" pushed for basics, needs internet. Our answers: accents, subdivisions, setlists and trainer are
free; works in airplane mode (D35); timing is sample-accurate by construction (F2) and measured on device each release.

## 4. Feature list v1.0

ACs checkable with `FakeAudioEngine` (records `playScheduled` engine times), `FakeClock`, in-memory db, unless
marked *device*.

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | **Tempo 20–400 BPM**, integer; +/- (long-press repeats), ±5 buttons, direct entry, drag on the readout with tap alternatives; Italian tempo name shown (Largo … Prestissimo) | Entering 401 shows "Up to 400 BPM" next to the field and keeps 400; 72 shows "Adagio" | MVP |
| F2 | **Drift-free timing**: click *n* is scheduled at `anchor + round(n × 60 000 000 / bpm)` µs on the engine clock (`playScheduled`), never by adding intervals | Unit test: at 137 BPM, click 10 000 is at exactly `round(10000×60e6/137)` µs from anchor; *device*: 10-minute recording on the reference phone shows mean interval error < 0.01% and no cumulative drift (method in `docs/perf.md`) | MVP |
| F3 | **Tempo change while playing** takes effect on the next beat without a gap or double click | Change 120→90 between beats 4 and 5: beat 5 at the old-tempo time, beat 6 at +666 667 µs after it | MVP |
| F4 | **Time signature**: beats per bar 1–16, beat unit 2/4/8/16; presets 2/4, 3/4, 4/4, 6/8, 7/8, 12/8 with sensible accents (6/8 → beats 1 and 4) | Selecting 6/8 sets accent pattern A n n a n n | MVP |
| F5 | **Accents per beat**: tap a beat dot to cycle Accent → Normal → Soft → Mute (also via a per-beat menu for screen readers) | Pattern A n m n schedules accent sound on beat 1, nothing on beat 3 | MVP |
| F6 | **Subdivisions**: none, 2 (eighths), 3 (triplets), 4 (sixteenths), swing eighths (2:1); separate subdivision volume | Triplets at 60 BPM schedule sub-clicks at 333 333 and 666 667 µs after each beat | MVP |
| F7 | **Sounds**: Click, Woodblock, Beep (from `SerenitySounds`, accent/normal/sub variants); app volume slider independent of media volume | Changing the sound affects the next scheduled click; volume 50% halves the scheduled volume | MVP (Click, Beep), 1.0 (Woodblock) |
| F8 | **Tap tempo**: average of the last up to 4 intervals, outliers (>40% from the median) ignored, resets after 2 s without taps | Taps at 500, 500, 505, 495 ms → 120 BPM | MVP |
| F9 | **Beat indicator**: dots for each beat, current one highlighted, accents larger, synced to sound using the engine clock plus `outputLatency` | Widget test: with FakeAudioEngine engine time at beat 3 + latency, dot 3 is active | MVP |
| F10 | **Screen flash** option (off by default): flashes only on bar downbeats, at most 3 flashes per second (WCAG 2.3.1), never with Reduce Motion | At 240 BPM 4/4 flash rate is 1/s; at 400 BPM 1/1 the flash is suppressed (6.7/s) and the setting shows why | 1.0 |
| F11 | **Vibrate on beat** option (foreground only, labelled "approximate") | `Haptics.tick()` called per beat while visible; never in background | 1.0 |
| F12 | **Background and lock screen**: keeps playing with the screen off; lock screen shows "120 BPM · 4/4" with Play/Pause (and Next/Previous song when a setlist is active) | Integration test asserts `BackgroundPlayback.start` with that info; *device* 60 min locked run | MVP |
| F13 | **Keep screen on while playing** (default on) | `ScreenAwake` held only while playing | MVP |
| F14 | **Interruptions**: a call or another app taking audio stops the metronome; headphone unplug stops it (it's music playback) | Fake interruption → stopped, readout unchanged | MVP |
| F15 | **Count-in**: optional one bar of voice or clicks before the first beat | With count-in on, the first accented beat is one bar after Play | 1.0 |
| F16 | **Voice count** (device TTS via `SpeechRenderer`, pre-rendered numbers 1–16 in the app language, leading silence trimmed); off above 180 BPM | With FakeSpeechRenderer, 4/4 schedules phrases "1"…"4"; at 200 BPM the option is disabled with "Voice count works up to 180 BPM" | 1.0 |
| F17 | **Songs**: save current settings as a named song (tempo, meter, accents, subdivision, sound); edit, delete with Undo | Saved song survives restart with identical settings | 1.0 |
| F18 | **Setlists**: ordered list of songs (`ReorderList`, move buttons), active setlist bar on the main screen with Previous/Next; switching song while playing re-anchors at the next beat | Next while playing → the next song's tempo starts on the following beat | 1.0 |
| F19 | **Trainer, tempo ramp**: from A to B BPM, +X every Y bars (or −X for slowing) | Ramp 100→110, +2 every 4 bars: bar 5 at 102, bar 21 at 110, then steady | 1.0 |
| F20 | **Trainer, gap**: play N bars, mute M bars, repeat (indicator keeps moving in muted bars) | Play 2 / mute 2: no clicks scheduled in bars 3–4, 7–8 | 1.0 |
| F21 | **Process-death safe** settings and active setlist position | Kill and relaunch restores tempo, meter, accents, current song | MVP |
| F22 | **Export/import** songs and setlists (JSON envelope) | Round-trip test | 1.0 |
| F23 | **Screen reader**: tempo, meter and play state announced; beats not announced; accent editor operable without drag | a11y suite; semantics test of the accent menu | MVP |

## 5. Out of scope / later, and anti-features for this app

**Later:** polyrhythms, odd groupings editor (2+2+3) beyond per-beat accents, dotted-quarter tempo for compound
meters, practice timer and stats, MIDI/Bluetooth sync, audio export of click tracks, visual-delay calibration for
Bluetooth headphones, Wear OS/Watch, widget.

**Anti-features specific to this app:**
- No sound before Play (ANTI-FEATURES 26); sound preview plays only on the user's tap.
- No flashing faster than 3 per second, ever (photosensitivity), regardless of settings.
- No practice-streak or "minutes practised" gamification.
- No supporter card while playing; only when stopped and idle ≥2 s.
- No "tuner" or "recorder" bundled in (one job; tuner is its own app).

## 6. Screens

| Screen | Main elements | States |
| --- | --- | --- |
| **Metronome** (home) | `BigReadout` BPM + tempo name; `Stepper` −/+ and ±5; `TapTempoButton`; meter chip "4/4"; subdivision chip; `BeatIndicator` (tap dots to change accents); primary Play/Stop; sound + volume (`VolumeSlider`) row; setlist bar when active (song name, Previous/Next); full-screen flash layer | Stopped; Playing; Count-in ("Count-in" label over dots); Stopped by interruption ("Stopped: call" inline); Setlist active; landscape layout with larger readout |
| **Meter & subdivision** (`SerenitySheet`) | Beats per bar `Stepper`, beat unit `SegmentedControl`, presets row, subdivision `SegmentedControl` with icons + text, subdivision volume | — |
| **Trainer** (sheet, 1.0) | Mode `SegmentedControl` Off · Tempo ramp · Gap; fields with `Stepper`s; preview text ("100 → 110 BPM, +2 every 4 bars: reaches 110 after 20 bars, about 46 s in 4/4") | Invalid (A = B with ramp): inline message |
| **Songs & setlists** (1.0) | Tabs Songs · Setlists; songs list with tempo/meter subtitles; "Save current as song"; setlist detail with `ReorderList` and Start setlist | Empty: `EmptyState` "Save the current tempo as a song" with Save button; delete → Undo |
| **Settings** | App section: Keep screen on, Screen flash, Vibrate on beat, Count-in, Voice count (voice row), Default sound, Export/Import; core sections | Voice unavailable: disabled with reason |

Top-level destinations: Metronome, Songs & setlists, Settings (3).

## 7. Permissions and privacy

| Permission | Why | When | If refused |
| --- | --- | --- | --- |
| Android `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `WAKE_LOCK` | Keep playing with the screen off | Install-time; service starts only on Play while visible | — |
| `POST_NOTIFICATIONS` | **Not requested**: media-session notifications are exempt ([Android docs](https://developer.android.com/develop/ui/views/notifications/notification-permission)) | — | — |
| `<queries>` TTS_SERVICE (via `audio.speech: true`) | Voice count | — | No engine → voice count off, clicks continue |
| iOS `UIBackgroundModes: audio` | Background playback | — | — |

`network: false`, no microphone. Store privacy: no data collected. Play Console FGS `mediaPlayback` declaration by
the maintainer.

## 8. Implementation plan

### 8.1 Architecture

```
lib/
  domain/models/    tempo.dart (Bpm value 20..400), meter.dart, accent.dart (accent|normal|soft|mute),
                    subdivision.dart, click_sound.dart, song.dart, setlist.dart, trainer.dart (sealed: off|ramp|gap)
  domain/clicks/    click_planner.dart   (Meter, accents, subdivision, tempo map, trainer) → lazy Iterable<Click>
                                          Click = (offsetFromAnchor µs, SoundRole accent|normal|soft|sub|voice, volume, beat, bar)
                    tempo_map.dart       piecewise segments (bar index → bpm), built from tempo changes and the ramp
                    tap_tempo.dart       pure, FakeClock-driven
  data/repositories/ song_repository.dart, setlist_repository.dart (serenity_db), settings_repository.dart (KV)
  ui/metronome/ ui/meter/ ui/trainer/ ui/library/ ui/settings/
  ui/metronome/player_controller.dart  ClickPlanner → CueScheduler (PLT-31) + BackgroundPlayback + ScreenAwake
```

**Timing design (the core):**
- One anchor per tempo segment: `TempoMap` stores `(startBar, startOffsetµs, bpm)`. A click's offset is
  `segment.startOffset + round(k × 60 000 000 × beatFraction / bpm)` where `k` counts sub-beats inside the segment.
  No sum of rounded intervals anywhere, so no drift; µs resolution is finer than one sample at 48 kHz (20.8 µs).
- Tempo changes, setlist "Next" and ramp steps close the current segment at the next beat boundary and open a new one
  there (F3).
- `CueScheduler` keeps ≤500 ms and ≤24 clicks scheduled ahead (whichever is smaller) and refills every 100 ms
  (R2). Stop cancels pending voices so nothing sounds after Stop.
- Visual sync: the beat indicator reads `engineTime` each frame (`Ticker`) and shows the beat whose scheduled time +
  `outputLatency` ≤ now; the UI never drives audio.
- `keepAlive(true)` while playing, so the engine clock runs through muted gap-trainer bars.
- Fallback if the device test fails F2: render the click track into PCM via `PcmSink` (same planner, offsets in
  samples). Kept as a spike note, not built unless needed.

### 8.2 Kit packages and components used

| Package | Use |
| --- | --- |
| `serenity_core` | shell, settings, supporter, `KeyValueStore`, export/import, `ScreenAwake`, `Haptics.tick()`, `Clock` |
| `serenity_audio` | `AudioEngine` (profile `playback`), `BackgroundPlayback` (play/pause/next/previous), **PLT-31** `CueScheduler` (+ `maxPending`), `keepAlive`, `outputLatency`, `SerenitySounds` (click/accent/sub, woodblock, beep); **PLT-34** `SpeechRenderer` |
| `serenity_db` | songs, setlists (PLATFORM §2.1 matrix, round 2) |
| `serenity_ui` | W1; W5 `Stepper`, `TransportControls`; W6 `BeatIndicator`, `TapTempoButton`; W5 `VolumeSlider`; `BigReadout`, `SegmentedControl`; **PLT-32** `ReorderList` |

App-local visuals: full-screen flash layer (one user). Pendulum animation: not built (decoration, D18).

### 8.3 Third-party packages

None app-direct; flutter_soloud 5.6.1, audio_session, audio_service, sqflite via kit (PLATFORM §2.2).

### 8.4 Platform-specific code

None in the app. `serenity.yaml`:
```yaml
id: org.serenityapps.metronome
capabilities: [audio, db]
android: {foreground_services: [mediaPlayback]}
ios: {background_modes: [audio]}
audio: {background: true, speech: true}
permissions: {android: [FOREGROUND_SERVICE, FOREGROUND_SERVICE_MEDIA_PLAYBACK, WAKE_LOCK], ios: []}
size_budget_kb: {apk_arm64: 11000}
```

### 8.5 Data model and migrations

```sql
CREATE TABLE songs (
  id TEXT PRIMARY KEY, name TEXT NOT NULL,
  bpm INTEGER NOT NULL CHECK (bpm BETWEEN 20 AND 400),
  beats INTEGER NOT NULL, beat_unit INTEGER NOT NULL,
  accents TEXT NOT NULL,          -- one char per beat: A n s m
  subdivision TEXT NOT NULL,      -- none|2|3|4|swing
  sound TEXT NOT NULL, sub_volume REAL NOT NULL,
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL);
CREATE TABLE setlists (id TEXT PRIMARY KEY, name TEXT NOT NULL, sort_index INTEGER NOT NULL);
CREATE TABLE setlist_items (
  setlist_id TEXT NOT NULL REFERENCES setlists(id) ON DELETE CASCADE,
  song_id TEXT NOT NULL REFERENCES songs(id) ON DELETE CASCADE,
  position INTEGER NOT NULL, PRIMARY KEY (setlist_id, position));
```
KV: `metronome.v1.current` (live settings), `metronome.v1.trainer`, `metronome.v1.active_setlist` (id + position),
`metronome.v1.prefs`. Schema v1 fixture at 1.0.

## 9. Risks and unknowns

| # | Risk | Mitigation |
| --- | --- | --- |
| R1 | Real-world latency and jitter on cheap Android phones (output path, Bluetooth adds ~100–250 ms delay but not drift) | Sample-accurate scheduling removes jitter from our side; measure on the reference phone in PLT-30 and per release; Bluetooth delay noted in Help (visual offset later) |
| R2 | **SoLoud's active-voice limit (default 16)**: scheduled-but-not-started voices count, so a 2 s look-ahead at 400 BPM sixteenths (≈53 pending) would make the engine stop the oldest voices | `CueScheduler` caps pending voices (`maxPending`, default 24) and `AudioEngine.init` raises `setMaxActiveVoiceCount` to 64; unit test at 400 BPM × 4 checks the cap (limit read in flutter_soloud 5.6.1 `play` docs) |
| R3 | iOS background audio review | It is a music tool whose purpose is audible playback while locked; standard use of the `audio` mode |
| R4 | TTS numbers have long attacks; voice count may sound late | Trim leading silence in `SpeechRenderer`; cap at 180 BPM; clicks remain the default |
| R5 | `Haptics.tick()` timing is not sample-accurate | Labelled approximate; foreground only |
| R6 | Flash rate safety | Hard cap in code with a unit test, not a setting |

## 10. Plan items

Prerequisites: PLT-30 (audio engine + latency measurement), PLT-31 (BackgroundPlayback, CueScheduler, keepAlive), PLT-36 (W6),
PLT-32 (W5 incl. `VolumeSlider`, `ReorderList`); PLT-33 before MET-8; PLT-34 before MET-10.

| Id | Item | Done when |
| --- | --- | --- |
| MET-1 | Repo from template; `serenity.yaml`; size budget | CI green; test build |
| MET-2 | Domain: Bpm, Meter, accents, subdivisions, `TempoMap`, `ClickPlanner` (F2–F6), `TapTempo` (F8) | 100% domain coverage; drift test at 10 000 beats; tempo-change test |
| MET-3 | `PlayerController` on FakeAudioEngine: scheduling window, cap, stop cancels pending, keepAlive | Controller tests incl. 400 BPM × 4 cap |
| MET-4 | Metronome screen: readout, stepper, tap, meter/subdivision sheet, accents editor, beat indicator (F1, F4–F9, F23) | Goldens; a11y; integration test cold start → Play in 1 tap |
| MET-5 | Background playback + lock screen + keep screen on + interruptions (F12–F14); settings persistence (F21) | Integration test on fakes; *device* 60 min locked + 10 min drift recording logged in `docs/perf.md` |
| — | **MVP done**: test build to maintainer | |
| MET-6 | Woodblock sound, flash (F10), vibrate (F11), count-in (F15) | Flash-cap unit test; goldens |
| MET-7 | Trainer: ramp and gap (F19, F20) | Planner tests per AC |
| MET-8 | Songs + setlists in serenity_db, `ReorderList`, setlist bar, lock-screen next/previous (F17, F18); schema fixture v1 | Integration test: Next while playing re-anchors |
| MET-9 | Export/import (F22) | Round-trip test |
| MET-10 | Voice count (F16) | Fake renderer tests; *device* check en/pt/es |
| MET-11 | Store listing, screenshots, `store-answers.md`, icon, DELIGHT pass, 1.0.0 RC | `test-build` at 1.0.0 |

## 11. Questions for the maintainer

1. **Tempo range 20–400 BPM, whole numbers only?** Recommended: yes. It covers the research's v1 range and nearly
   all practice; decimal tempos add input complexity for a handful of users.
2. **Setlists and the tempo trainer are in 1.0, voice count too (using the phone's voice)?** Recommended: yes for
   setlists and trainer (the features incumbents charge for); yes for voice count since it reuses the interval
   timer's voice renderer at little cost, and clicks stay the default.
