# interval-timer: Interval, HIIT and Tabata timer

Status: draft v1, 2026-12-25, spec writer. Follows `specs/_BRIEF.md` format and `specs/PLATFORM.md` (package names,
version set, design-system waves). This spec is the **first user of the shared timer engine and the cue-scheduling
parts of `serenity_audio`**, so it defines them (§8.3). focus-timer, metronome and white-noise reuse them.

## 1. Summary

A workout interval timer that you can hear and read from across the room: Tabata, EMOM, AMRAP and custom interval
workouts, with beep and voice cues that keep going with the screen off, under your music, from the lock screen. No
ads in the middle of a set, no account, no workout tracking.

- Repo: `interval-timer` · app id `org.serenityapps.intervaltimer`
- Display name: en **Interval Timer** · pt **Timer de Intervalos** · es **Temporizador de Intervalos**
- Store title (≤30): en "Interval Timer: HIIT & Tabata" · pt "Timer de Intervalos: HIIT" · es "Temporizador HIIT y Tabata"

## 2. Who it's for and the job

People doing HIIT, Tabata, CrossFit-style EMOM/AMRAP, circuit, boxing rounds or physio exercise sets at home, in the
gym or outdoors, often with music playing and the phone on the floor.

**Job:** start a known interval workout in seconds and follow it by sound alone until it ends.

**Path from launch:** 0 taps to see the last-used workout ready on Home with a big Start button; **1 tap** (Start) to
run it. A different saved workout: 2 taps (tap it in the list, Start). A new Tabata: 1 tap on the Tabata quick card
(defaults 20 s / 10 s × 8) then Start.

## 3. Why ours beats the built-in app, and incumbents

**Built in:** iOS and Android Clock apps have single countdown timers (Android allows several at once, iOS 17+ too),
no repeating work/rest phases, no voice cues and no rounds. Apple Watch's Workout app has custom intervals, but only
on a Watch. (Platform knowledge, not re-verified today.)

| Why ours is better than the Clock app's timer | |
| --- | --- |
| Phases | Work / rest / prep / cool-down sequences, rounds and sets, compiled from Tabata, EMOM, AMRAP or your own list. The Clock app needs you to restart a timer by hand every 20 seconds. |
| Cues you can follow without looking | 3-2-1 countdown beeps, distinct work/rest sounds, optional spoken "Work", "Rest", "Round 3 of 8", "Halfway", "Last round". |
| Plays with your music | Cues mix over music (optionally lowering it during a cue on Android), instead of an alarm that stops your playlist. |
| Readable at 3 m | Full-screen phase colour **and** phase name, giant digits, landscape layout. |
| Lock screen | Phase, time left and pause/skip on the lock screen and in the notification shade. |

**Incumbents** (research/IDEAS-RESEARCH.md R25): [Tabata Timer 5M+](https://www.appbrain.com/app/tabata-timer-interval-timer/com.evgeniysharafan.tabatatimer),
[Seconds Pro, $6.99](https://play.google.com/store/apps/details?id=com.runloop.seconds). Complaints: ads during
workouts, cue volume tied to media volume. Our answers: no ads ever (ANTI-FEATURES 1), cue volume independent of the
engine's music-mix level (F9), and every feature free.

## 4. Feature list v1.0

ACs are written so an `integration_test` can check them with `FakeAudioEngine`/`FakeClock` injected through
`AppDependencies` (cue assertions read the fake's scheduled-play log) unless marked *device*.

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | **Tabata** form: prep, work, rest, rounds, sets, rest between sets (defaults 10 s / 20 s / 10 s / 8 / 1 / 60 s) | Default Tabata compiles to 16 segments (prep + 8 work + 7 rest; no rest after the last work, F6) and the form shows total 4:00 before start | MVP |
| F2 | **EMOM** form: interval length (default 1:00), rounds (default 10) | 10 × 1:00 EMOM runs 10 segments; a start cue at every interval boundary | MVP |
| F3 | **AMRAP** form: one countdown (default 12:00) with a large "+1 round" button | Tapping +1 three times during the run shows "3 rounds" on screen and in the end summary | MVP |
| F4 | **Custom** builder: ordered intervals (name, work/rest/other kind, duration), one repeat level (block × N with optional rest between repeats), optional prep and cool-down | A custom workout of 2 blocks (3 × [40 s work, 20 s rest]) + 5 min cool-down compiles to the exact segment list and total | 1.0 |
| F5 | **Run screen**: phase name + colour, giant remaining time, round "3/8", next phase preview, total remaining, progress ring | Each segment change updates phase label, colour token and round text within one frame of the boundary on FakeClock | MVP |
| F6 | **Compiler rules**: no trailing rest after the final work interval; sets insert "rest between sets"; zero-length phases are dropped | Compiler unit tests cover each rule; Tabata 8 rounds ends on work, not rest | MVP |
| F7 | **Transport**: pause/resume, skip to next phase, back to start of phase (or previous if <2 s in), stop with confirm-by-undo | Skip during work moves to the following rest; Stop shows a toast with Undo for 5 s that restores the exact position | MVP |
| F8 | **Beep cues**: 3-2-1 countdown before each phase change, distinct start-of-work and start-of-rest sounds, end-of-workout sound; per-cue on/off | With FakeAudioEngine, a 20 s work segment schedules countdown beeps at 17, 18, 19 s and the rest sound at 20 s, each within ±1 ms of engine time | MVP |
| F9 | **Cue volume** independent of media volume (app slider 0–100%), with a test-sound button | Slider change alters the volume of the next scheduled cue; test button plays the work cue once | MVP |
| F10 | **Background and lock screen**: cues keep playing with the screen off or the app in background; lock-screen/notification shows phase, time left, Pause/Skip | *device*: 20-minute workout with screen locked plays every cue on the reference Android phone and iPhone (logged in `docs/perf.md`); integration test asserts `BackgroundPlayback.start` with phase info and Pause/Skip controls | MVP |
| F11 | **Mix with music**: cues play over other apps' audio; option "Lower music during cues" (Android; iOS if PLT-31 spike passes) | Default profile is mix-with-others; with the option on, each cue calls `duckOthersDuring(cue length + 150 ms)` | 1.0 |
| F12 | **Voice cues** (device text-to-speech, pre-rendered at workout start): "Work", "Rest", "Get ready", "Round N of M", "Halfway", "Last round", "Done", localized | With FakeSpeechRenderer, starting a Tabata renders the phrase set once and schedules "Rest" at each rest boundary; with no TTS engine available the voice switch shows "No voice installed on this phone" and beeps continue | 1.0 |
| F13 | **Halfway and last-round cues** (optional, off by default) | With halfway on, a 40 s segment schedules the halfway cue at 20 s | 1.0 |
| F14 | **Saved workouts**: save, rename, duplicate, reorder, delete with Undo; Home lists them, last used first by default | Save → kill app → relaunch shows the workout with identical segments; delete shows Undo 5 s | MVP (save/delete), 1.0 (reorder, duplicate) |
| F15 | **Quick cards** on Home for Tabata, EMOM, AMRAP, Custom that open the form prefilled with last-used values | Tap Tabata card → form shows last-used Tabata values | MVP |
| F16 | **Keep screen on** during a run (setting, default on) | `ScreenAwake` is held from Start until stop or finish (also while paused) and released after; with the setting off it is never held | MVP |
| F17 | **Process-death safe**: an interrupted run restores to the right phase and time, paused, after the app is killed | Kill during round 3 at 0:12 left → relaunch shows Run screen paused at round 3, 0:12 ± 1 s (wall-clock based restore) | MVP |
| F18 | **Interruptions**: incoming call or another app taking audio focus pauses the run with "Paused: call"; unplugging headphones does not pause | FakeAudioEngine emits `interruption(began)` → state Paused with reason; `becomingNoisy` → still running | 1.0 |
| F19 | **End summary**: total time, rounds (AMRAP count), "Again" and "Done" | After finish, summary shows total elapsed; "Again" restarts the same workout | MVP |
| F20 | **Landscape and big-display mode**: run screen reflows to digits filling ≥60% of the short side | Golden at landscape phone and tablet sizes | 1.0 |
| F21 | **Screen reader**: phase changes announced as a live region; tapping the time reads "12 seconds left in Work, round 3 of 8"; no per-second announcements | a11y test: semantics live region updates only at segment change | MVP |
| F22 | **Export/import** of saved workouts (core `ExportEnvelope`, JSON) | Export → wipe → import restores the same workouts; a file from a newer schema shows "Update the app to import this file" | 1.0 |
| F23 | **Vibration on phase change** while the app is visible (setting, default on) | `Haptics.warning()` called at each boundary when foregrounded and the switch is on | 1.0 |

Defaults come from the device (D03): 12/24 h not used; durations always `m:ss`; numbers via `intl`.

## 5. Out of scope / later, and anti-features for this app

**Later (not 1.0):** "For time" (count-up with cap), workout history and stats, nested repeat blocks deeper than one
level, per-interval custom sounds or recorded voice packs, Apple Watch / Wear OS, Health Connect / HealthKit,
home-screen widget, iOS Live Activity (needs a widget extension, PLATFORM Q4), heart-rate, music player controls.

**Anti-features specific to this app:**
- No calorie estimates, body metrics or "you burned X" (outside the job, needs data we don't have).
- No streaks, badges or workout reminders (ANTI-FEATURES 24, 25).
- No sound before the user presses Start (ANTI-FEATURES 26); the test-sound button is user-triggered.
- No supporter card during a run or on the summary screen; only on Home after the summary is dismissed and the app
  is idle (ANTI-FEATURES 13, PLATFORM §7.5 `isIdle` = no run active and Home shown ≥2 s).
- No silent-audio trick when cues are off: if every sound cue is off, background running is not offered; the run
  screen says "Sounds are off, so the timer needs the screen on" and keeps the screen awake.

## 6. Screens

| Screen | Main elements | States |
| --- | --- | --- |
| **Home** | Last-used workout card (name, structure summary "8 × 20 s / 10 s", total, primary **Start**); quick cards Tabata · EMOM · AMRAP · Custom (`SerenityListTile` grid); "Saved" list; Settings icon | Empty saved list: `EmptyState` "Save a workout to find it here" + "New custom workout"; first launch shows default Tabata as last-used so Start works at once (D01) |
| **Workout form** (Tabata / EMOM / AMRAP) | `DurationPicker` and `Stepper` rows per field; live total; Start (primary); Save (secondary) | Invalid (e.g. 0 rounds): inline error under the field, Start disabled with reason; unsaved changes kept on rotation/process death |
| **Custom builder** | Name field; `ReorderList` of interval rows (kind swatch + name + duration) with move up/down buttons; block header "Repeat ×N" with `Stepper`; Add interval; total; Save (primary), Start | Empty: one default "Work 0:30" row; delete row → Undo toast |
| **Run** | `TimerRing` with `TimerReadout` (giant `m:ss`), phase label (Work/Rest/Get ready/Cool down/custom name) on phase colour, round "3/8", "Next: Rest 0:10", total left; `TransportControls` (back, pause/resume primary, skip, stop); AMRAP: large "+1 round" button and count | Paused (dimmed ring + "Paused" label + reason if interrupted); Sounds-off notice; landscape layout; restore-after-kill shows Paused with "Resumed where you left off" inline tip |
| **Summary** | Workout name, total time, rounds/sets done, AMRAP rounds; Again (primary), Done | — |
| **Settings** (core `SettingsScreen` + app section) | App section: Cue volume (`VolumeSlider` + Test), Beeps (countdown 3-2-1, work, rest, finish switches), Voice (switch + voice row showing device voice name), Halfway cue, Last-round cue, Lower music during cues (Android only unless spike passes), Vibrate on phase change, Keep screen on; core sections (Appearance, Haptics, Support/Rate/Restore, Help, About, Licences, Privacy, Diagnostics), Export/Import workouts | Voice unavailable: row disabled with "No voice installed on this phone" + Help text; ≤12 items in the app section (D15) |

All screens: light/dark/high-contrast, 2× text, RTL goldens; one primary action per screen (D12).

## 7. Permissions and privacy

| Permission | Why | When | If refused / absent |
| --- | --- | --- | --- |
| Android `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `WAKE_LOCK` (install-time) | Keep cues playing with the screen off (audio_service `mediaPlayback` FGS) | Service starts only when a run starts while visible | n/a (install-time) |
| Android `POST_NOTIFICATIONS` | **Not requested.** Media-session notifications are exempt from the Android 13 notification permission ([Android docs](https://developer.android.com/develop/ui/views/notifications/notification-permission), "Media sessions … are exempt") | — | — |
| Android `<queries>` for `android.intent.action.TTS_SERVICE` (manifest, not a permission) | Bind the device TTS engine for voice cues (package visibility, Android 11+) | — | No engine → voice off, beeps continue |
| iOS `UIBackgroundModes: audio` | Cues while locked | — | — |

- `network: false`. No mic, no location, no health data, no contacts.
- Store privacy: Play Data safety "No data collected, no data shared"; App Store "Data Not Collected";
  `PrivacyInfo.xcprivacy` from sync (UserDefaults CA92.1 via shared_preferences; file timestamp reason only if sqflite
  needs it, checked in PLT-33).
- Play Console: foreground-service declaration for `mediaPlayback` with a short video (maintainer, at store setup).
- Logs never contain workout names (user content, ENGINEERING §7).

## 8. Implementation plan

### 8.1 Architecture (ENGINEERING §3–§9)

```
lib/
  domain/models/      workout.dart (Workout, Block, IntervalSpec, IntervalKind, WorkoutKind), cue_settings.dart, run_state.dart (sealed)
  domain/compiler/    workout_compiler.dart   Workout → Timeline (List<Segment>) + cue plan; pure Dart
  domain/cues/        cue_planner.dart        Segment list + CueSettings → List<PlannedCue>(offset, CueId, volume)
  data/services/      (none app-specific; uses kit services)
  data/repositories/  workout_repository.dart (serenity_db), settings_repository.dart (KeyValueStore),
                      run_session_repository.dart (snapshot of SegmentClock in KeyValueStore)
  ui/home/ ui/form/ ui/builder/ ui/run/ ui/summary/ ui/settings/   one ChangeNotifier VM each, Commands for save/delete/start
  ui/run/run_controller.dart   orchestrates SegmentClock + CueScheduler + BackgroundPlayback + ScreenAwake (lives in
                               AppDependencies so a run survives navigation; RunViewModel only observes it)
```

- **WorkoutCompiler** (pure): Tabata/EMOM/AMRAP forms are thin builders producing the same `Workout` model; the
  compiler flattens blocks into `Segment(kind, label, duration, round, roundsTotal, set)`. 100% branch coverage,
  round-trip tests (compile → total equals sum of durations; segment count formulas per kind).
- **CuePlanner** (pure): maps segments + settings to cue offsets relative to timeline start. Countdown beeps skipped
  for segments shorter than 4 s; voice phrase scheduled at the boundary, beep 3-2-1 before it.
- **RunController**: on Start: `SegmentClock.start()`, `AudioEngine.keepAlive(true)`, `BackgroundPlayback.start(...)`,
  `CueScheduler.schedule(plan from now, horizon 2 s, refill every 500 ms)`. On pause: `CueScheduler.cancelPending()`,
  clock pause, media notification shows Paused. On resume: re-plan from the clock's position. Snapshot written on
  every state change (start/pause/resume/skip/stop) and every 10 s.
- Updates to the lock-screen info at segment boundaries plus once per second of remaining time (title "Work · Round 3/8",
  subtitle "0:12 left").

### 8.2 Kit packages and components used

| Package | What this app uses |
| --- | --- |
| `serenity_core` | Shell, Settings, About, supporter, `KeyValueStore`, `ExportService`/`ImportService`, `ScreenAwake`, `Haptics` |
| `serenity_time` | `Clock`, **`SegmentClock` (new, §8.3)** |
| `serenity_audio` | `AudioEngine` (profile `cues`, mix with others), `BackgroundPlayback`, **`CueScheduler`, `keepAlive`, `duckOthersDuring`, `SpeechRenderer`, `SerenitySounds` (new, §8.3)** |
| `serenity_db` | `workouts` table, migrations, export/replace |
| `serenity_ui` | W1 basics; W5 `TimerRing`, `PhaseList`, `Stepper`, `DurationPicker`, `TransportControls`; W5 `VolumeSlider`; **`ReorderList`, `SwatchPicker`, `TimerReadout` (new, §8.3)** |
| `serenity_permissions` | **Not used** (PLATFORM §2.1 agrees, round 2: the media-session notification needs no permission) |

### 8.3 New shared pieces this app introduces (put in kit, not the app)

These were proposed as A1…A4; PLATFORM round 2 numbered them PLT-32 (A1, A4), PLT-31 (A2; engine-level additions in
PLT-30) and PLT-34 (A3). focus-timer, metronome and white-noise specs use the new ids.

**PLT-32 (was A1) · `serenity_time`: `SegmentClock`** (replaces PLATFORM's round-1 `Countdown`; a `Countdown` is a one-segment
clock; pure Dart, so streams instead of `ChangeNotifier`). Users: interval-timer, focus-timer, white-noise (sleep timer). Pure Dart.
```dart
@immutable class Segment { const Segment({required this.duration, required this.tag}); final Duration duration; final Object tag; }
@immutable class ClockPosition { final int index; final Duration elapsedInSegment; final Duration remainingInSegment;
  final Duration elapsedTotal; final bool finished; }
sealed class ClockState { } // Idle | Running(anchorWall, anchorElapsed) | Paused(elapsed) | Finished
class SegmentClock {                       // pure Dart (PLATFORM §2.3): ticks/states streams, no ChangeNotifier
  SegmentClock({required Clock clock, required List<Segment> segments, Duration tick = const Duration(milliseconds: 250)});
  void start(); void pause(); void resume(); void stop();
  void skip(); void back();                 // back: to start of segment, or previous if < 2 s in
  void extend(Duration d);                  // adds to the current segment (focus-timer "+1 min")
  ClockPosition get position;               // from monotonic Stopwatch while alive
  ClockPosition positionAt(DateTime wall);  // pure; used for restore and for planning
  Iterable<Boundary> boundariesFrom(ClockPosition p); // (offsetFromNow, fromIndex, toIndex) for cues and notifications
  Stream<ClockPosition> get ticks;          // UI only; never drives audio
  Stream<int> get segmentChanges;
  ClockSnapshot snapshot();                 // JSON-able: segments' durations, state, wall anchor, elapsed
  static SegmentClock restore(ClockSnapshot s, {required Clock clock, required List<Segment> segments});
}
```
Rules: elapsed time comes from a monotonic stopwatch while the process lives; the wall-clock anchor is used only to
restore after process death (a manual clock change while killed shifts the restore; documented). Tests: every
transition, skip/back edges, extend, restore across several boundaries, FakeClock only.

**PLT-31 (was A2) · `serenity_audio` additions.** Users: interval-timer, metronome (scheduler, keepAlive, latency), focus-timer
(sounds), white-noise (keepAlive).
```dart
// on AudioEngine
void keepAlive(bool on);                           // SoLoud setAudioDeviceIdleTimeout(null) while a session runs;
                                                   // default idle stop ~500 ms otherwise (read in flutter_soloud 5.6.1 source)
Future<void> duckOthersDuring(Duration d);         // Android: transient MAY_DUCK focus for d; iOS: see risk R3
Duration get outputLatency;                        // getHardwareOutputLatency(); Duration.zero if unknown
// new
class CueScheduler {                               // look-ahead scheduler on playScheduled (engine clock, sample accurate)
  CueScheduler(AudioEngine e, {Duration horizon = const Duration(seconds: 2), int maxPending = 24,
      Duration refill = const Duration(milliseconds: 500)});   // pending voices count against SoLoud's active-voice
                                                               // limit (default 16): init raises it to 64, cap keeps headroom
  void start(Duration engineAnchor, CueSource source); // source yields (offsetFromAnchor, Sound, volume) lazily, in order
  void cancelPending();                             // stops voices not yet started
  void replace(CueSource source, {Duration fromOffset}); // tempo change / skip
}
abstract final class SerenitySounds { static const click = …; accent; sub; woodblock; beepShort; beepLong; workStart;
  restStart; finish; chime; }                       // tiny WAVs generated by a deterministic kit script (our own, Apache-2.0)
```
`playScheduled` pins sounds to absolute engine time with sample accuracy and no window limit (flutter_soloud 5.6.1
source, `soloud.dart` `playScheduled` doc). The engine clock only advances while the device mixes, hence `keepAlive`.
Offsets are computed from the anchor every time (never by adding intervals), so no drift accumulates.

**PLT-34 (was A3) · `serenity_audio`: `SpeechRenderer`.** Users: interval-timer (voice cues), metronome (voice count).
Native, ~150 lines per platform, no plugin: Android `TextToSpeech.synthesizeToFile`, iOS
`AVSpeechSynthesizer.write(_:toBufferCallback:)` (iOS 13+). Renders phrases to WAV in the cache dir, trims leading
and trailing silence (so a scheduled phrase starts on time), returns `Sound`s.
```dart
abstract interface class SpeechRenderer {
  Future<SpeechAvailability> availability(Locale l);   // available | noEngine | noVoiceForLocale
  Future<Result<Map<String, Sound>>> render(Map<String, String> phrases, Locale l); // key → Sound, cached by text+voice hash
}
```
`serenity.yaml` gets `audio: {speech: true}` so sync adds the `<queries>` TTS intent. Rejected `flutter_tts` 4.2.5
(publisher eyedeadevelopment.com, MIT, last release 2026-01-05): fine licence, but under 200 lines of our own code
covers the one call we need, and that release turns 12 months old in Jan 2027 (ENGINEERING §13.1).

**PLT-32 (was A4) · `serenity_ui` additions.** `ReorderList` (drag handle **and** move up/down buttons, D30; users:
interval-timer builder, metronome setlists, focus-timer labels), `SwatchPicker` (pick from `chartSeries1..4` +
neutral, always paired with a text label; users: interval kinds, focus labels), `TimerReadout` (tabular giant
`m:ss`/`h:mm:ss`, auto-fits to box, semantics "12 seconds left"; users: interval-timer, focus-timer, white-noise
sleep timer).

### 8.4 Third-party packages

None app-direct. Everything comes through kit (flutter_soloud 5.6.1, audio_session 0.2.4, audio_service 0.18.19,
sqflite 2.4.8, wakelock_plus 1.8.2: all already vetted in PLATFORM §2.2: no GMS/ML Kit/Firebase, no network).

### 8.5 Platform-specific code

None in the app. Managed by sync from `serenity.yaml`:
```yaml
id: org.serenityapps.intervaltimer
capabilities: [audio, db, time]
android: {foreground_services: [mediaPlayback], exact_alarm: none}
ios: {background_modes: [audio]}
audio: {background: true, speech: true}
permissions: {android: [FOREGROUND_SERVICE, FOREGROUND_SERVICE_MEDIA_PLAYBACK, WAKE_LOCK], ios: []}
size_budget_kb: {apk_arm64: 11000}   # first measured size + 10% replaces this at INT-1
```

### 8.6 Data model and migrations

SQLite (`serenity_db`, schema v1):
```sql
CREATE TABLE workouts (
  id TEXT PRIMARY KEY,             -- uuid v4
  name TEXT NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('tabata','emom','amrap','custom')),
  spec_json TEXT NOT NULL,         -- {"v":1, prep, cooldown, blocks:[{repeat, restBetween, intervals:[{label,kind,sec}]}]}
  sort_index INTEGER NOT NULL,
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, last_used_at INTEGER
);
```
`spec_json` carries its own `v` so the structure can evolve without table migrations; the `MigrationHarness`
fixture for schema 1 is committed with the first release. KeyValueStore keys: `intervaltimer.v1.cue_settings`,
`intervaltimer.v1.last_form.<kind>`, `intervaltimer.v1.run_snapshot`, `intervaltimer.v1.last_workout_id`.
Export: `data: {workouts: [...]}` (rows, ids not objects), CSV not offered (not a table people analyse).

## 9. Risks and unknowns

| # | Risk | Mitigation / spike |
| --- | --- | --- |
| R1 | **iOS background:** cues need the audio session alive between cues; keeping the device rendering silence between cues can look like the "silent audio" trick to App Review (guideline 2.5.4 allows background audio for its intended purpose) | Only while a run with at least one sound cue is active; review notes explain "audible workout cues while the phone is locked"; if rejected, fallback is local notifications with sounds per boundary (≤64 pending) and a foreground-only voice. **Spike INT-0** on a real iPhone |
| R2 | Android OEM battery killers stopping the FGS mid-workout | `mediaPlayback` FGS with a media session is the most protected kind; Help text for the few OEMs; *device* soak test 60 min |
| R3 | iOS per-cue ducking: `duckOthers` applies while the session is active, so toggling it per cue may need deactivate/reactivate, which risks suspension | Spike in PLT-31; if it fails, iOS hides the option and always mixes (cue volume slider still independent) |
| R4 | TTS quality and latency vary; some phones have no engine | Pre-render at Start during the prep segment; missing phrases fall back to beeps; availability shown in Settings |
| R5 | `audio_service` requires `MainActivity extends AudioServiceActivity` and one handler per app | Managed by sync (`audio.background: true`), proven first in this app |
| R6 | Integration tests can't hear audio | Cue timing asserted on the fake's schedule log; real timing measured once per release on device (`docs/perf.md`: cue onset error vs. expected, target ≤10 ms) |
| R7 | PLATFORM §7.2 wording ("never a silent-audio keep-alive trick") vs. what any interval timer must do between cues | Ask the architect to reword: "device keeps rendering only while a run with audible cues is active" (done, PLATFORM §7.2 round 2) |

## 10. Plan items

Prerequisites (kit): PLT-30 (audio engine), PLT-31 (BackgroundPlayback, CueScheduler, keepAlive), PLT-32 (SegmentClock + W5 incl.
`ReorderList`, `VolumeSlider`), PLT-33 (serenity_db) before INT-7, PLT-34 (SpeechRenderer) before INT-10.

| Id | Item | Done when |
| --- | --- | --- |
| INT-0 | Spike (no merge to main): background cues on iPhone + Android with `keepAlive`, `playScheduled`, audio_service; measure onset error | Note in `docs/decisions/0002-background-cues.md` with results; go/no-go for R1/R3 |
| INT-1 | Repo from template, `new-app`, `serenity.yaml`, size budget measured | CI green; test-build APK installs |
| INT-2 | Domain: models, `WorkoutCompiler` (Tabata/EMOM/AMRAP/custom), `CuePlanner` | 100% domain coverage; compiler rules F6 tested |
| INT-3 | `RunController` on fakes: clock + scheduler + snapshot/restore; Run VM | VM tests running→paused→resumed→finished; restore test F17 |
| INT-4 | Run screen UI (F5, F7, F19, F21) + Summary | Goldens ×8 + tablet; a11y suite; live-region test |
| INT-5 | Home + Tabata/EMOM/AMRAP forms + quick cards (F1–F3, F15), default Tabata on first launch | Integration test: cold start → Start in 1 tap → cues on fake |
| INT-6 | Background playback + lock-screen info and controls (F10), keep screen on (F16) | Integration test asserts BackgroundPlayback calls; *device* 20 min locked run logged |
| INT-7 | Saved workouts in serenity_db: save/delete/undo (F14 MVP); migration fixture v1 | Survives restart; harness green |
| INT-8 | Settings: cue volume + test, beep switches, vibrate, keep screen on (F8, F9, F23) | Widget + integration tests |
| — | **MVP done**: test build to maintainer | |
| INT-9 | Custom builder with `ReorderList` and repeat block (F4), duplicate/reorder (F14) | Builder integration test compiles expected segments |
| INT-10 | Voice cues with `SpeechRenderer` (F12), halfway/last-round (F13) | Fake-renderer tests; *device* check in en/pt/es |
| INT-11 | Interruptions (F18), mix/duck option (F11) | Fake interruption tests |
| INT-12 | Landscape/big display (F20), export/import (F22) | Goldens landscape; export round-trip test |
| INT-13 | Store: listing en/pt/es, screenshots, `store-answers.md`, icon, DELIGHT pass, 1.0.0 RC | `test-build` at 1.0.0; DELIGHT ✅/N/A list in PR |

## 11. Questions for the maintainer

1. **Voice cues use the phone's own text-to-speech voice (rendered at Start), not recorded voice packs?**
   Recommended: yes. Recorded packs need a voice actor per language and licences; TTS is free, offline and already
   localized. Quality varies by phone; beeps always work.
2. **No workout history or stats in 1.0?** Recommended: yes, keep it a timer. History adds a database of personal
   activity, export duties and a stats screen; Tabata Timer's 5M+ installs show the timer alone is the job.
3. **Interval timer asks for no notification permission and has no "workout finished" notification beyond the media
   controls?** Recommended: yes. The media notification is exempt from the permission on Android 13+, so the app
   asks for nothing at all.
