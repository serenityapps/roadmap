# interval-timer: Interval, HIIT and Tabata timer

Status: draft v2, 2026-12-25, spec writer. Round-1 review findings resolved (log:
`reviews/round1/resolution-audio.md`); cross-app decisions from `reviews/round1/DECISIONS-round1.md` applied. Follows
`specs/_BRIEF.md` format and `specs/PLATFORM.md` (package names, version set, design-system waves). This spec is the
**first user of the shared timer engine, the cue-scheduling parts of `serenity_audio` and `AudibleSession`**, so it
records what they must do (§8.3); PLATFORM owns their final APIs. focus-timer, metronome and white-noise reuse them.

## 1. Summary

A workout interval timer that you can hear and read from across the room: Tabata, EMOM, AMRAP and custom interval
workouts, with beep and voice cues that keep going with the screen off, under your music, from the lock screen. No
ads in the middle of a set, no account, no workout tracking.

- Repo: `interval-timer` · app id `org.serenityapps.intervaltimer`
- Display name: en **Interval Timer** · pt **Timer de Intervalos** · es **Temporizador de Intervalos**
- Store title (≤30): en "Interval Timer: HIIT & Tabata" · pt "Timer de Intervalos: HIIT" · es "Temporizador HIIT y Tabata"
- Stores: Google Play, then the App Store as the 1st iOS submission (PLATFORM §7.12: iOS Clock has no rounds, phases
  or spoken cues)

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

ACs are written so an `integration_test` can check them with `FakeAudioEngineFactory` (its engines record a
scheduled-play log), `FakeAudibleSession`, `FakeClock` and an in-memory `DatabaseOpener` injected through
`AppDependencies` (DECISIONS-round1 #7), unless marked *device*: a *device* row is a maintainer protocol row (§10),
never a done-when, and store-ready excludes it (critic CR-02). "Relaunch" means `serenity_test` `relaunch()`
(unmount, dispose dependencies, reopen stores from the same test directory, advance `FakeClock`); real process death
is the manual "Don't keep activities" row of the release checklist.

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | **Tabata** form: prep, work, rest, rounds, sets, rest between sets (defaults 10 s / 20 s / 10 s / 8 / 1 / 60 s) | Default Tabata compiles to 16 segments (prep + 8 work + 7 rest; no rest after the last work, F6) and the form shows total 4:00 before start | MVP |
| F2 | **EMOM** form: interval length (default 1:00), rounds (default 10) | 10 × 1:00 EMOM runs 10 segments; a start cue at every interval boundary | MVP |
| F3 | **AMRAP** form: one countdown (default 12:00) with a large "+1 round" button | Tapping +1 three times during the run shows "3 rounds" on screen and in the end summary | MVP |
| F4 | **Custom** builder: ordered intervals (name, work/rest/other kind, duration), one repeat level (block × N with optional rest between repeats), optional prep and cool-down | A custom workout of 2 blocks (3 × [40 s work, 20 s rest]) + 5 min cool-down compiles to the exact segment list and total | 1.0 |
| F5 | **Run screen**: phase name + colour, giant remaining time, round "3/8", next phase preview, total remaining, progress ring | Each segment change updates phase label, colour token and round text within one frame of the boundary on FakeClock | MVP |
| F6 | **Compiler rules**: no trailing rest after the final work interval; sets insert "rest between sets"; zero-length phases are dropped | Compiler unit tests cover each rule; Tabata 8 rounds ends on work, not rest | MVP |
| F7 | **Transport**: pause/resume, skip to next phase, back to start of phase (or previous if <2 s in), stop with confirm-by-undo | Skip during work moves to the following rest; Stop shows a `SerenityToast` with Undo (platform accessible timeout; stays until acted on while a screen reader is on, DECISIONS-round1 #4) that restores the exact position | MVP |
| F8 | **Beep cues**: distinct start-of-work, start-of-rest and end-of-workout sounds (always on while cue volume > 0); 3-2-1 countdown beeps before each phase change (one switch, default on) | With FakeAudioEngine, a 20 s work segment schedules countdown beeps at 17, 18, 19 s and the rest sound at 20 s, each within ±1 ms of engine time; with countdown off only the rest sound is scheduled | MVP |
| F9 | **Cue volume** independent of media volume (app slider 0–100%), with a test-sound button; 0% means sounds off (see §5, no background without sound) | Slider change alters the volume of the next scheduled cue; test button plays the work cue once | MVP |
| F10 | **Background and lock screen**: cues keep playing with the screen off or the app in background; lock-screen/notification shows phase, time left, Pause/Skip | *device* (protocol row INT-P1): 20-minute workout with screen locked plays every cue on an Android phone and an iPhone (logged in `docs/perf.md`); integration test asserts `FakeAudibleSession.start` with phase info, controls {pause, play, next} and `keepAlive: true` | MVP |
| F11 | **Mix with music**: cues play over other apps' audio; option "Lower music during cues" (Android; iOS if PLT-31 spike passes) | Default profile is mix-with-others; with the option on, each cue calls `duckOthersDuring(cue length + 150 ms)` | 1.0 |
| F12 | **Voice cues** (device text-to-speech, pre-rendered when Start is tapped): "Work", "Rest", "Get ready", "Round N of M", "Halfway", "Last round", "Done", localized | With FakeSpeechRenderer, starting a Tabata renders the phrase set once and schedules "Rest" at each rest boundary. With a 1 s fake render delay and no prep segment, Start shows a spinner, the run begins when rendering ends (≤2 s; Cancel starts with beeps only) and the first phrase is still scheduled at 0:00. `availability(appLocale)` = `noEngine` → Voice row reads "No voice installed on this phone. Beeps will play."; = `noVoiceForLocale` → "No Portuguese voice on this phone. Beeps will play." (language name localized); in both cases voice cues stay off and beeps continue | 1.0 |
| F13 | **Halfway and last-round cues** (optional, off by default) | With halfway on, a 40 s segment schedules the halfway cue at 20 s | 1.0 |
| F14 | **Saved workouts**: save, rename, duplicate, reorder, delete with Undo; Home lists them, last used first by default | Save → relaunch shows the workout with identical segments; delete shows an Undo toast (DECISIONS-round1 #4) | MVP (save/delete), 1.0 (reorder, duplicate) |
| F15 | **Quick cards** on Home for Tabata, EMOM, AMRAP, Custom that open the form prefilled with last-used values | Tap Tabata card → form shows last-used Tabata values | MVP |
| F16 | **Keep screen on** during a run (setting, default on) | `ScreenAwake` is held from Start until stop or finish (also while paused) and released after; with the setting off it is never held | MVP |
| F17 | **Process-death safe**: an interrupted run restores to the right phase and time, paused, after the app is killed | Relaunch during round 3 at 0:12 left → Run screen paused at round 3, 0:12 ± 1 s (wall-clock based restore); the snapshot lives in the session store (not in backups, dropped after 1 h), so a restore onto a new phone, or a relaunch more than an hour later, opens on Home | MVP |
| F18 | **Interruptions**: incoming call or another app taking audio focus pauses the run with "Paused: call"; unplugging headphones does not pause | `FakeAudibleSession` emits `interrupted` → state Paused with reason; `becomingNoisy` → still running | 1.0 |
| F19 | **End summary**: total time, rounds (AMRAP count), "Again" and "Done" | After finish, summary shows total elapsed; "Again" restarts the same workout | MVP |
| F20 | **Landscape and big-display mode**: run screen reflows to digits filling ≥60% of the short side | Golden at landscape phone and tablet sizes | 1.0 |
| F21 | **Screen reader**: phase changes are announced by exactly one mechanism per boundary, never zero and never two (PLATFORM §5 spoken-values rule; UX-62, UX-63). The phase label is a polite live region for a boundary **unless a voice phrase will actually play at that boundary**. `CuePlanner` marks each boundary `voiceSpoken: true` only when Voice cues is on, `availability` = `available`, cue volume > 0%, rendering finished (not cancelled with F12's Cancel), and that boundary's phrase rendered (R4: a phrase that failed to render falls back to beeps, so its boundary is not voiced); `WorkoutSession` sets the label's live-region flag from that mark at each segment change. A voiced boundary → plain focusable label, the F12 phrase is the announcement; an unvoiced one → live region updated only at that segment change. The time readout is always a plain focusable value, never a live region (PLATFORM `BigReadout`/`TimerReadout` rule); focusing the time reads "12 seconds left in Work, round 3 of 8"; no per-second announcements | a11y tests: (1) with a screen reader and voice cues on (all phrases rendered, volume > 0%), the phase label node has no live-region flag; (2) with voice cues off, and with `availability` = `noEngine`, it has the live-region flag and its semantics update only at segment change; (3) the readout node never has a live-region flag; (4) Voice cues on and cue volume 0% → the label has the live-region flag; (5) Voice cues on and render cancelled (Cancel → beeps only) → it has the flag; (6) with a `FakeSpeechRenderer` that fails the "Rest" phrase only, the label has the flag at rest boundaries and not at work boundaries | MVP |
| F22 | **Export/import** of saved workouts (core `ExportEnvelope`, JSON) via the single "Back up workouts" row (sheet with Export / Import); import validates value ranges (§8.6) before the preview | Export → wipe → import restores the same workouts; a file from a newer schema shows "Update the app to import this file"; fuzz cases `repeat: 0`, `repeat: 100000`, negative seconds, 10 000 intervals are rejected with "This file has values the app can't use" and nothing is replaced | 1.0 |
| F23 | **Haptic on phase change** while the app is visible; follows the core Haptics switch (no app switch, DECISIONS-round1 / UX-04) | `Haptics.tick()` at each boundary and `Haptics.success()` at workout end when foregrounded and core Haptics is on; never in background | 1.0 |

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
  is idle (ANTI-FEATURES 13, PLATFORM §7.5 rules per DECISIONS-round1 #3; `isIdle` = no run active (none paused
  either) and Home shown ≥2 s; slot: below the last-used card's Start button, in the layout flow).
- No silent-audio trick when cues are off: if cue volume is 0% (or every cue is otherwise silent), background running
  is not offered; the run screen says "Sounds are off, so the timer needs the screen on" and keeps the screen awake.

## 6. Screens

| Screen | Main elements | States |
| --- | --- | --- |
| **Home** | Last-used workout card (name, structure summary "8 × 20 s / 10 s", total, primary **Start**); quick cards Tabata · EMOM · AMRAP · Custom (`SerenityListTile` grid); "Saved" list; Settings gear at the trailing end of the app bar (no bottom navigation: one content screen) | Empty saved list: `EmptyState` "Save a workout to find it here" + "New custom workout"; first launch shows default Tabata as last-used so Start works at once (D01) |
| **Workout form** (Tabata / EMOM / AMRAP) | `DurationPicker` and `Stepper` rows per field; live total; Start (primary); Save (secondary) | Invalid (e.g. 0 rounds): inline error under the field, Start disabled with reason; unsaved changes kept on rotation/process death |
| **Custom builder** | Name field; `ReorderList` of interval rows (kind swatch + name + duration) with move up/down buttons; block header "Repeat ×N" with `Stepper`; Add interval; total; Save (primary), Start | Empty: one default "Work 0:30" row; delete row → Undo toast |
| **Run** | `TimerRing` with `TimerReadout` (giant `m:ss`), phase label (Work/Rest/Get ready/Cool down/custom name) on phase colour, round "3/8", "Next: Rest 0:10", total left; `TransportControls` (back, pause/resume primary, skip, stop); AMRAP: large "+1 round" button and count | Paused (dimmed ring + "Paused" label + reason if interrupted); Sounds-off notice; landscape layout; restore-after-kill shows Paused with "Resumed where you left off" inline tip |
| **Summary** | Workout name, total time, rounds/sets done, AMRAP rounds; Again (primary), Done | — |
| **Settings** (core `SettingsScreen` + app rows) | 6 app rows: **Cue volume** (`VolumeSlider` + Test); **Countdown beeps**; **Voice cues** (switch; sub-rows Halfway and Last round, shown when on; voice name as subtitle); **Lower music during cues** (Android only unless the PLT-31 spike passes); **Keep screen on**; **Back up workouts** (sheet: Export / Import). Core adds Appearance, Haptics, Support and rate, Help and about (DECISIONS-round1 #1), so the screen has 10 rows (D15 ≤12) | Voice unavailable: row disabled with the F12 reason + Help text |

All screens: light/dark/high-contrast, 2× text, RTL goldens; one primary action per screen (D12).

## 7. Permissions and privacy

| Permission | Why | When | If refused / absent |
| --- | --- | --- | --- |
| Android `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `WAKE_LOCK` (install-time; derived by sync from `audio.background: true`, not listed in `serenity.yaml`) | Keep cues playing with the screen off (audio_service `mediaPlayback` FGS) | Service starts only when a run starts while visible | n/a (install-time) |
| Android `POST_NOTIFICATIONS` | **Not requested.** Media-session notifications are exempt from the Android 13 notification permission ([Android docs](https://developer.android.com/develop/ui/views/notifications/notification-permission), "Media sessions … are exempt") | — | — |
| Android `<queries>` for `android.intent.action.TTS_SERVICE` (manifest, not a permission) | Bind the device TTS engine for voice cues (package visibility, Android 11+) | — | No engine → voice off, beeps continue |
| iOS `UIBackgroundModes: audio` (derived from `audio.background: true`) | Cues while locked | — | — |

- `network: false`. No mic, no location, no health data, no contacts. With no `NSMicrophoneUsageDescription`, sync
  builds `audio_session` without its microphone code (PLATFORM ARC-13).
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
  domain/use_cases/   workout_session.dart    SegmentClock + CuePlanner/CueScheduler + AudibleSession + snapshots;
                                              held by AppDependencies so a run survives navigation; streams out,
                                              RunViewModel only observes it (ENGINEERING §3 use case)
  data/repositories/  workout_repository.dart (serenity_db), settings_repository.dart (PrefKey),
                      run_session_repository.dart (PrefKey snapshot in the session store)
  ui/home/ ui/form/ ui/builder/ ui/run/ ui/summary/ ui/settings/   one ChangeNotifier VM each, Commands for save/delete/start
```
Every class with time behaviour (session, refill, debounces) takes the injected `Clock`; no `Timer`/`DateTime.now()`
outside `SystemClock`.

- **WorkoutCompiler** (pure): Tabata/EMOM/AMRAP forms are thin builders producing the same `Workout` model; the
  compiler flattens blocks into `Segment(kind, label, duration, round, roundsTotal, set)`. 100% branch coverage,
  round-trip tests (compile → total equals sum of durations; segment count formulas per kind).
- **CuePlanner** (pure): maps segments + settings to cue offsets relative to timeline start. Countdown beeps skipped
  for segments shorter than 4 s; voice phrase scheduled at the boundary, beep 3-2-1 before it. Its input includes a
  `VoiceStatus` (availability, set of rendered phrase ids, `cancelled`) and it returns a `CuePlan(cues, boundaries)`,
  where each `BoundaryMark(segmentIndex, voiceSpoken)` is true only when Voice cues is on, availability is `available`,
  cue volume > 0%, rendering finished uncancelled and that boundary's phrase rendered (F21, UX-63). Re-planned whenever
  the plan is (start, resume, a cue-settings change), so the mark follows a volume change.
- **WorkoutSession** (was `RunController`): on Start: if voice is on, await `SpeechRenderer.render` (F12), then
  `SegmentClock.start()`, `AudibleSession.start(info, controls: {pause, play, next}, keepAlive: true,
  keepScreenOnWhile: <setting && running-or-paused>)`, `CueScheduler.start(plan from now, horizon 2 s, refill every
  500 ms)`. `AudibleSession` is the only caller of `keepAlive`/`BackgroundPlayback` (PLATFORM §7.2 rule enforced once,
  ARC-08). In the sounds-off case (§5) no session starts and the use case holds `ScreenAwake` itself. On pause:
  `CueScheduler.cancelPending()`, clock pause, `session.update` shows Paused. On resume: re-plan from the clock's position. `session.events` maps play/pause/next to the transport; `interrupted`
  pauses with a reason. At each segment change it publishes the current `BoundaryMark.voiceSpoken`, and the run view model sets the phase label's live-region flag to its inverse (F21). Snapshot written on every state change (start/pause/resume/skip/stop) and every 10 s.
- `session.update` at segment boundaries plus once per second of remaining time (title "Work · Round 3/8",
  subtitle "0:12 left").

### 8.2 Kit packages and components used

| Package | What this app uses |
| --- | --- |
| `serenity_core` | Shell, Settings, About, supporter, `KeyValueStore` + `PrefKey<T>` (DECISIONS-round1 #12), `ExportService`/`ImportService`, `Haptics` |
| `serenity_time` | `Clock` (with timers, SE-03), **`SegmentClock` (§8.3)** |
| `serenity_audio` | `AudioEngineFactory` (profile `cues`, mix with others), **`AudibleSession`, `CueScheduler`, `duckOthersDuring`, `SpeechRenderer`, `SerenitySounds` (§8.3)**; `keepAlive` and `BackgroundPlayback` only through `AudibleSession`; `ScreenAwake` (core) through `AudibleSession` or directly in the sounds-off case |
| `serenity_db` | `workouts` table, migrations, export/replace |
| `serenity_ui` | W1 basics (`SerenityToast` with accessible Undo timeout); W5 `TimerRing`, `PhaseList`, `Stepper`, `DurationPicker`, `TransportControls`; W5 `VolumeSlider`; **`ReorderList`, `SwatchPicker`, `TimerReadout` (§8.3)** |
| `serenity_permissions` | **Not used** (PLATFORM §2.1 agrees, round 2: the media-session notification needs no permission) |

### 8.3 New shared pieces this app introduces (put in kit, not the app)

These were proposed as A1…A4; PLATFORM round 2 numbered them PLT-32 (A1, A4), PLT-31 (A2 and `AudibleSession`;
engine-level additions in PLT-30) and PLT-34 (A3). focus-timer, metronome and white-noise specs use the new ids.
PLATFORM is authoritative for the final signatures; this section lists what this app relies on.

**PLT-32 (was A1) · `serenity_time`: `SegmentClock`** (replaces PLATFORM's round-1 `Countdown`; a `Countdown` is a one-segment
clock; pure Dart, so streams instead of `ChangeNotifier`). Users: interval-timer, focus-timer, white-noise (sleep timer). Pure Dart.
```dart
@immutable class Segment { const Segment({required this.duration, required this.tag}); final Duration duration; final Object tag; }
@immutable class ClockPosition { final int index; final Duration elapsedInSegment; final Duration remainingInSegment;
  final Duration elapsedTotal; final bool finished; }
sealed class ClockState { } // Idle | Running(anchorWall, anchorElapsed) | Paused(elapsed) | Finished
class SegmentClock {                       // pure Dart (PLATFORM §2.3): ticks/states streams, no ChangeNotifier
  SegmentClock({required Clock clock, required List<Segment> segments, Duration tick = const Duration(milliseconds: 250)});
                                            // ticks come from clock.periodic (SE-03), so FakeClock.elapse drives them
  void start(); void pause(); void resume(); void stop();
  void skip(); void back();                 // back: to start of segment, or previous if < 2 s in
  void extend(Duration d);                  // adds to the current segment (focus-timer "+1 min")
  ClockPosition get position;               // from monotonic Stopwatch while alive
  ClockPosition positionAt(DateTime wall);  // pure; used for restore and for planning
  Iterable<Boundary> boundariesFrom(ClockPosition p); // (offsetFromNow, fromIndex, toIndex) for cues and notifications
  Stream<ClockPosition> get ticks;          // UI only; never drives audio
  Stream<int> get segmentChanges;
  ClockSnapshot snapshot();                 // JSON {"v":1, …}: segments' durations, state, wall anchor, elapsed;
                                            // fromJson returns Result and reads every earlier v (ARC-05, frozen fixtures)
  static Result<SegmentClock> restore(ClockSnapshot s, {required Clock clock, required List<Segment> segments});
}
```
Rules: elapsed time comes from a monotonic stopwatch while the process lives; the wall-clock anchor is used only to
restore after process death (a manual clock change while killed shifts the restore; documented). Tests: every
transition, skip/back edges, extend, restore across several boundaries, FakeClock only.

**PLT-31 · `serenity_audio`: `AudibleSession`** (DECISIONS-round1 #12, ARC-08). Users: interval-timer, metronome,
white-noise. It owns the audible background session: `keepAlive`, `BackgroundPlayback.start/update/stop`, mapping media
controls, interruptions (`interrupted`, `resumable`), `becomingNoisy`, `ScreenAwake` while a listenable is true, and a
stop fade. Injected through `AppDependencies` (no static factory, DECISIONS-round1 #7); `FakeAudibleSession` in
`testing.dart` records `start`/`update`/`stop` calls and lets tests emit events. Apps keep only domain planning (cue
plan, click plan, layers).
```dart
abstract interface class AudibleSession {   // as in PLATFORM §2.3 (round 3)
  Future<Result<void>> start(MediaInfo info, {required Set<MediaControl> controls, bool keepAlive = false,
      Listenable? keepScreenOnWhile});
  Future<void> update(MediaInfo info);
  Stream<SessionEvent> get events;          // play | pause | next | previous | stop | interrupted | resumable
                                            // + becomingNoisy: requested from PLATFORM (F18 ignores it; metronome
                                            //   and white-noise stop/pause on it)
  Future<void> stop({Duration fade = Duration.zero});
}
```

**PLT-31 (was A2) · `serenity_audio` additions.** Users: interval-timer, metronome (scheduler, latency), focus-timer
(sounds); `keepAlive` is called only by `AudibleSession`.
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
`FakeAudioEngine.engineTime` is derived from the `FakeClock` stopwatch since `init`, so cue tests and display tests
share one time source (SE-54); INT-3 includes a 20-minute run asserting cue offsets and displayed boundaries agree
within 1 ms.

**PLT-34 (was A3) · `serenity_audio`: `SpeechRenderer`.** Users: interval-timer (voice cues), metronome (voice count).
Native, ~150 lines per platform, no plugin: Android `TextToSpeech.synthesizeToFile`, iOS
`AVSpeechSynthesizer.write(_:toBufferCallback:)` (iOS 13+). Renders phrases to WAV in the cache dir, trims leading
and trailing silence (so a scheduled phrase starts on time), returns `Sound`s.
```dart
abstract interface class SpeechRenderer {
  Future<SpeechAvailability> availability(Locale l);   // available | noEngine | noVoiceForLocale
  Future<Result<Map<String, Sound>>> render(Map<String, String> phrases, Locale l); // key → Sound, cached on disk
}
// cache file name: serenity_text stableHash(locale + voiceId + text), lowercase hex FNV-1a-64 (SE-12); never
// hashCode/Object.hash, which change between runs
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

None in the app. Managed by sync from `serenity.yaml`; FGS, `WAKE_LOCK` and the iOS `audio` background mode are
derived from `audio.background: true` and not repeated (PLATFORM ARC-12):
```yaml
id: org.serenityapps.intervaltimer
capabilities: [audio, db, time]
android: {exact_alarm: none}
audio: {background: true, speech: true}
haptics: true
permissions: {android: [], ios: []}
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
fixture for schema 1 is committed with the first release. Preferences are `PrefKey<T>`s (DECISIONS-round1 #12,
`<app>.v1.<name>`): `intervaltimer.v1.cueSettings`, `intervaltimer.v1.lastForms` (JSON map by workout kind),
`intervaltimer.v1.lastWorkoutId` (backed up) and `intervaltimer.v1.runSnapshot` in `PrefStore.session`
(PLATFORM `KeyValueStore.session()`, SEC-12: backup-excluded, cleared at cold start when older than 1 hour; a run
killed more than an hour ago opens on Home). The snapshot is `{"v":1,"clock":<ClockSnapshot v-tagged JSON>,
"workoutId":…,"amrapRounds":…}`; its v1 fixture joins the `MigrationHarness` fixtures (ARC-05, DECISIONS-round1 #13).
Export: `data: {workouts: [...]}` (rows, ids not objects), CSV not offered (not a table people analyse).

**Value ranges** (enforced by the form, the compiler and the import `EnvelopeMigrator` before the preview; SEC-07):
name ≤60 chars; prep, cool-down and each interval 0–5999 s (0 = dropped, F6); intervals per block 1–50; blocks 1–20;
intervals per workout ≤200; `repeat` 1–99; rest between repeats/sets 0–5999 s; Tabata rounds 1–99, sets 1–20; EMOM
rounds 1–99; AMRAP 1 s–5999 s; compiled timeline ≤5000 segments and ≤24 h; workouts per file ≤500. Anything outside
→ the import is refused whole with "This file has values the app can't use".

## 9. Risks and unknowns

| # | Risk | Mitigation / spike |
| --- | --- | --- |
| R1 | **iOS background:** cues need the audio session alive between cues; keeping the device rendering silence between cues can look like the "silent audio" trick to App Review (guideline 2.5.4 allows background audio for its intended purpose) | Only while a run with at least one sound cue is active; review notes explain "audible workout cues while the phone is locked"; if rejected, fallback is local notifications with sounds per boundary (≤64 pending) and a foreground-only voice. **Spike INT-0** on the emulator and iOS simulator; real iPhone in protocol row INT-P1 |
| R2 | Android OEM battery killers stopping the FGS mid-workout | `mediaPlayback` FGS with a media session is the most protected kind; Help text for the few OEMs; 60 min soak is protocol row INT-P2 |
| R3 | iOS per-cue ducking: `duckOthers` applies while the session is active, so toggling it per cue may need deactivate/reactivate, which risks suspension | Spike in PLT-31; if it fails, iOS hides the option and always mixes (cue volume slider still independent) |
| R4 | TTS quality and latency vary; some phones have no engine or no voice for the app language | Pre-render when Start is tapped (spinner ≤2 s, Cancel = beeps only, F12); missing phrases fall back to beeps and their boundaries are not marked `voiceSpoken`, so the phase label announces them (F21); availability per locale shown in Settings |
| R5 | `audio_service` requires `MainActivity extends AudioServiceActivity` and one handler per app | Managed by sync (`audio.background: true`), proven first in this app |
| R6 | Integration tests can't hear audio | Cue timing asserted on the fake's schedule log; onset error measured on the emulator per release as a trend, and on a phone in protocol row INT-P3 (`docs/perf.md`, target ≤10 ms) |
| R7 | PLATFORM §7.2 wording ("never a silent-audio keep-alive trick") vs. what any interval timer must do between cues | Ask the architect to reword: "device keeps rendering only while a run with audible cues is active" (done, PLATFORM §7.2 round 2) |

## 10. Plan items

Prerequisites (kit): PLT-30 (audio engine), PLT-31 (`AudibleSession`, BackgroundPlayback, CueScheduler, keepAlive), PLT-32
(SegmentClock + W5 incl. `ReorderList`, `VolumeSlider`), PLT-33 (serenity_db) before INT-7, PLT-34 (SpeechRenderer)
before INT-10; `PrefKey` (PLT-9) and `serenity_test` `relaunch()` before INT-3.

Every item adds its strings in en, pt (Brazilian) and es (Latin American) in the same PR and writes the integration
tests for its own ACs (DECISIONS-round1 #6); INT-13 only reviews wording and takes screenshots.

| Id | Item | Done when |
| --- | --- | --- |
| INT-0 | Spike (no merge to main): background cues on the Android emulator (screen off via `adb shell input keyevent 26`) and iOS simulator with `keepAlive`, `playScheduled`, audio_service; measure onset error there; conservative defaults until protocol rows INT-P1/P3 | Note in `docs/decisions/0002-background-cues.md` with results; go/no-go for R1/R3 |
| INT-1 | Repo from template, `new-app`, `serenity.yaml`, size budget measured | CI green; test-build APK installs |
| INT-2 | Domain: models, `WorkoutCompiler` (Tabata/EMOM/AMRAP/custom), `CuePlanner` | 100% domain coverage; compiler rules F6 tested |
| INT-3 | `WorkoutSession` use case on fakes: clock + scheduler + `FakeAudibleSession` + snapshot/restore; Run VM | VM tests running→paused→resumed→finished; restore test F17 via `relaunch()`; 20-minute FakeClock run: cue offsets and displayed boundaries agree within 1 ms |
| INT-4 | Run screen UI (F5, F7, F19, F21) + Summary | Goldens ×4 + tablet; a11y suite; live-region tests for voice off (F21 tests 2–3) |
| INT-5a | Home + quick cards + last-used card + default Tabata on first launch (F15, D01) | Integration test: cold start → Start in 1 tap → cues on fake |
| INT-5b | One generic `WorkoutFormViewModel` + Tabata form (F1) | Form tests incl. invalid input and live total 4:00 |
| INT-5c | EMOM + AMRAP forms on the same VM (F2, F3) | Form + AMRAP "+1 round" tests |
| INT-6 | Background playback + lock-screen info and controls through `AudibleSession` (F10), keep screen on (F16) | Integration test asserts `FakeAudibleSession` calls; emulator 5 min screen-off run keeps cues scheduled (20 min on a phone: protocol row INT-P1) |
| INT-7 | Saved workouts in serenity_db: save/delete/undo (F14 MVP); migration fixture v1 | Survives restart; harness green |
| INT-8 | Settings (6 app rows): cue volume + test, countdown beeps, keep screen on; phase haptics on core Haptics (F8, F9, F16, F23) | Widget + integration tests |
| — | **MVP done**: test build to maintainer | |
| INT-9 | Custom builder with `ReorderList` and repeat block (F4), duplicate/reorder (F14) | Builder integration test compiles expected segments |
| INT-10 | Voice cues with `SpeechRenderer` incl. render-before-start and no-voice-for-locale (F12), halfway/last-round (F13) | Fake-renderer tests (1 s delay, `noVoiceForLocale`); F21 test 1 (voice on → phase label has no live region), test 2 with `noEngine` (UX-62), and tests 4–6 (volume 0%, render cancelled, one failed phrase → live region at exactly the unvoiced boundaries; UX-63), all driven by `CuePlanner`'s `voiceSpoken` marks; voices en/pt/es are protocol row INT-P4 |
| INT-11 | Interruptions (F18), mix/duck option (F11) | Fake interruption tests |
| INT-12a | Landscape/big display (F20) | Goldens landscape phone and tablet |
| INT-12b | Export/import with value-range validation (F22, §8.6) | Round-trip test; semantic fuzz cases rejected |
| INT-13 | Store: listing en/pt/es, screenshots, `store-answers.md`, `store/review-note.md` (background-audio line, PLATFORM §7.12), `docs/device-protocol.md`, icon, DELIGHT pass, 1.0.0 RC | `test-build` at 1.0.0; DELIGHT ✅/N/A/protocol list in PR |

### Maintainer protocol (critic CR-02: not done-whens; on the test build whenever you choose)

| Row | What | How | Minutes |
| --- | --- | --- | --- |
| INT-P1 | Locked-screen cues (F10) | Start a 20-min workout, lock the phone, put it away: every beep heard; lock-screen controls work. Android first; iPhone before the iOS submission | 20 (passive) |
| INT-P2 | 60-min soak | One long custom workout with the screen off; no stop, no drift you can hear | 60 (passive) |
| INT-P3 | Cue timing | Record a Tabata on another phone, check beep spacing in any audio editor (≤10 ms off) | 15 |
| INT-P4 | Voices en/pt/es (F12) | Turn on voice cues in each language: phrases spoken, missing voice falls back to beeps | 5 |
| INT-P5 | Cold start and "Don't keep activities" (D06, D22) | As in units' protocol | 5 |

## 11. Questions for the maintainer

1. **Voice cues use the phone's own text-to-speech voice (rendered at Start), not recorded voice packs?**
   Recommended: yes. Recorded packs need a voice actor per language and licences; TTS is free, offline and already
   localized. Quality varies by phone; beeps always work.
2. **No workout history or stats in 1.0?** Recommended: yes, keep it a timer. History adds a database of personal
   activity, export duties and a stats screen; Tabata Timer's 5M+ installs show the timer alone is the job.
3. **Interval timer asks for no notification permission and has no "workout finished" notification beyond the media
   controls?** Recommended: yes. The media notification is exempt from the permission on Android 13+, so the app
   asks for nothing at all.
