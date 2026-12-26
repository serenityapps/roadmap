# Round 1 resolution: audio and timer apps

Author: spec writer for `specs/interval-timer.md`, `focus-timer.md`, `metronome.md`, `tuner.md`, `white-noise.md`
(all now draft v2, 2026-12-25). Inputs: the four round-1 reviews (`ux-expert.md`, `software-engineer.md`,
`security-expert.md`, `software-architect.md`), `DECISIONS-round1.md` and `specs/PLATFORM.md` as updated in round 3
(names used: `AudibleSession`, `StreamWorker`, `PrefKey`/`PrefStore`, `DeliveryTiming`, `stableHash`,
`RegionDefaults`, `relaunch()`, `AudioEngineFactory`, `ASSETS.yaml`, `haptics:` key).

Each finding was checked against the spec text before acting. Every blocker and major is fixed or disputed; no
maintainer questions were added (the cross-app (Q) items are the lead's and stay in DECISIONS-round1).

Counts: 69 rows (40 app, 29 cross-app) · fixed 67 · disputed 1 (ARC-50) · fixed with a partial dispute 1 (ARC-52) · questions 0.

## App findings

| finding id | spec | decision | what changed or why |
| --- | --- | --- | --- |
| UX-31 (minor) | interval-timer | fixed | F23: `Haptics.tick()` per phase change, `Haptics.success()` at workout end, foreground only. |
| UX-32 (minor) | interval-timer | fixed | F12 AC covers `noVoiceForLocale`: "No Portuguese voice on this phone. Beeps will play.", voice stays off. |
| SE-52 (major) | interval-timer | fixed | §10: INT-5 split into INT-5a (Home, quick cards, default Tabata), INT-5b (generic `WorkoutFormViewModel` + Tabata), INT-5c (EMOM, AMRAP). |
| SE-53 (minor) | interval-timer | fixed | §8.1: `RunController` became use case `domain/use_cases/workout_session.dart` (streams out, VMs observe). |
| SE-54 (minor) | interval-timer | fixed | §8.3 states `FakeAudioEngine.engineTime` = FakeClock stopwatch since init (now also in PLATFORM); INT-3 adds a 20-minute run test, cue offsets vs displayed boundaries within 1 ms. |
| SE-55 (minor) | interval-timer | fixed | F12 + §8.1: phrases render when Start is tapped (spinner ≤2 s, Cancel = beeps only); AC with a 1 s fake delay and no prep keeps the first phrase at 0:00. R4 updated. |
| SE-56 (minor) | interval-timer | fixed | §10: INT-12a (landscape, F20) and INT-12b (export/import, F22). |
| ARC-42 (major) | interval-timer | fixed | Background session goes through `serenity_audio` `AudibleSession` (start/update/events/stop); added to §8.3 as PLT-31 with the PLATFORM signature; `WorkoutSession` keeps clock, cue plan and snapshots; F10/F18 ACs use `FakeAudibleSession`. |
| ARC-43 (minor) | interval-timer | fixed | §8.6: snapshot is `{"v":1,"clock":<ClockSnapshot v-tagged>,"workoutId",…}` with a v1 fixture in the `MigrationHarness` set. |
| ARC-44 (minor) | interval-timer | fixed | §8.5 `serenity.yaml`: FGS/WAKE_LOCK/`background_modes` removed (derived from `audio.background`); §7 notes the derivation. |
| SEC-07 (declined-to-judge note) | interval-timer | fixed | §8.6 "Value ranges": name, durations 0–5999 s, intervals/block 1–50, blocks 1–20, ≤200 intervals, `repeat` 1–99, ≤5000 segments / 24 h, ≤500 workouts per file; F22 fuzz AC. |
| UX-33 (major) | focus-timer | fixed | F11: week start from `RegionDefaults.of(locale).firstWeekday` (CLDR via `intl`) into `DayKey.weekStart`; AC pt-BR Sun, pt-PT Mon, es-ES Mon, es-MX Sun, en-US Sun, en-GB Mon. |
| UX-34 (minor) | focus-timer | fixed | F2 + Timer screen: when stopped, tapping the readout opens a `DurationPicker` for the selected phase and saves it; §2 path updated. |
| SE-57 (major) | focus-timer | fixed | §8.1: `timelineId` UUID v4 generated at Start and kept in the snapshot; session key `"$timelineId:$segmentIndex"` with `INSERT OR IGNORE`; F10 AC adds log-at-boundary-then-restore = one row. |
| SE-58 (major) | focus-timer | fixed | Same change as UX-33 (one fix for both). |
| SE-59 (major) | focus-timer | fixed | F5: ongoing chronometer notification carries `timeoutAfter` = remaining ms; *device* AC: no stale chronometer after a kill. Needs a `NotifyContent` field (Requests #2); R2 updated. |
| SE-60 (minor) | focus-timer | fixed | `StatsCalculator` replaced by a thin `FocusStats` mapping onto `DayKey`/`DailySeries`/`SeriesStats`/`PeriodWindow`; PLT-42a is a prerequisite of FOC-2. |
| SE-61 (minor) | focus-timer | fixed | `ui/timer/timer_controller.dart` → `domain/use_cases/focus_session.dart`. |
| ARC-45 (major) | focus-timer | fixed | §8.5: `sessions.day TEXT` (`DayKey.toIso()` at start) replaces `utc_offset_min`; index on `day`; stats use `serenity_time` days (same day rule as habits, steps, water). |
| ARC-46 (minor) | focus-timer | fixed | §8.4: `USE_EXACT_ALARM`/`SCHEDULE_EXACT_ALARM` removed from `permissions` (derived from `exact_alarm: use`); `POST_NOTIFICATIONS` and `VIBRATE` stay (not derived). |
| UX-35 (minor) | metronome | fixed | F5/F9: accent = large dot with bar, normal = filled, soft = small filled, mute = hollow ring; current beat = ring outline + scale; semantics "Beat 3 of 4, muted"; greyscale/high-contrast goldens. |
| SE-62 (major) | metronome | fixed | §10: MET-4a (readout, stepper, tap, Play, beat indicator) and MET-4b (meter/subdivision sheet, accent editor, a11y menu). |
| SE-63 (minor) | metronome | fixed | §8.5: `setlist_items.id TEXT PRIMARY KEY`, `position` non-unique with an index; repository test reorders 1↔3. |
| SE-64 (minor) | metronome | fixed | `player_controller.dart` → `domain/use_cases/click_session.dart`. |
| ARC-47 (minor) | metronome | fixed | Background session through `AudibleSession` (`keepAlive: true` for gap-trainer bars, next/previous with a setlist); F12–F14 ACs on `FakeAudibleSession`. |
| ARC-48 (minor) | metronome | fixed | §8.4: derived permissions and `background_modes` removed. |
| SEC-07 (declined-to-judge note) | metronome | fixed | §8.5 "Value ranges" (bpm, beats, unit, accents length, trainer, ≤2000 songs, ≤200 setlists × 200 items, items must reference songs in the file); F22 fuzz AC. |
| UX-36 (major) | tuner | fixed | F8: visible "Play reference" button (icon + label) beside the string row / note; long-press kept as shortcut; custom semantics action "Play A2". |
| UX-37 (major) | tuner | fixed | F16: readout is one focusable node with no live region; F10 Eyes-free mode is the only thing that speaks on its own (BigReadout "Announce changes"). No doubled speech. |
| UX-38 (minor) | tuner | fixed | F6: pt label "Violão / guitarra"; F12 + editor: semitone `Stepper` with note name text instead of a 12-option segmented control. |
| SE-65 (major) | tuner | fixed | F8 + §8.1: `MicInput.stop()` before the tone, restart 150 ms after it stops, `PcmWindow.reset()`; AC asserts stop/start on `FakeMicInput` and the tone call. Independent of `AudioSessionPolicy` (Requests #6). |
| SE-66 (minor) | tuner | fixed | Superseded by DECISIONS #12: `StreamWorker<Float32List, PitchReading>` with a pure `PitchStep`; VM receives the worker in its constructor, tests use `InlineStreamWorker` (synchronous, deterministic). |
| ARC-49 (minor) | tuner | fixed | Same change: no app isolate code; `analysis_isolate.dart` removed. |
| ARC-50 (minor) | tuner | disputed | Asked for `tuner.settings.v1`. DECISIONS-round1 #12 and PLATFORM round 3 fix the shape as `<appKey>.v<version>.<name>`, which is what the spec already had (`tuner.v1.settings`). Keys now go through `PrefKey`, so the shape is produced in one place either way. |
| UX-39 (minor) | white-noise | fixed | F4: while playing, toggling a tile adds/removes the layer live (150 ms fade); while stopped it only selects. F10/F9: first launch preselects starter "Deep brown noise" (generated, so MVP), Play works in one tap. |
| UX-40 (minor) | white-noise | fixed | F8 + Settings: fade length lives only in the timer sheet. |
| SE-68 (major) | white-noise | fixed | `SOUNDS.yaml` + `tool/sounds/check.dart` + build-time const removed. Licence data in the shared `assets/ASSETS.yaml`, checked by `serenity_tool assets` inside `serenity_tool check` (no app dev deps, no app CI step). Runtime catalog `assets/sounds/sounds.json` parsed with `dart:convert` (`SoundCatalog.fromJson` → `Result`); unit test on the real file checks ids, files, 0 ≤ start < end ≤ frames, ids never removed. Variant of the suggested fix: reading the JSON at runtime instead of committing a generated Dart const avoids two sources of truth. Seam checks offline, results in `docs/sounds.md`. |
| SE-69 (minor) | white-noise | fixed | F1 AC: fixed seed; Welch PSD (4096 Hann, 50% overlap over the 60 s loop), octave bands 125 Hz–8 kHz, least-squares slope ±1 dB/octave; test FFT in `test/`. |
| ARC-51 (minor) | white-noise | fixed | Same change as SE-68: shared `ASSETS.yaml` schema with app extras (`title`, `original_sha256`, `processing`); `tool/sounds/README.md` kept for processing steps. |
| ARC-52 (minor) | white-noise | fixed (partial dispute) | Background session, interruptions and the 1 s user-Stop fade go through `AudibleSession` (`stop(fade: 1 s)`); derived permissions removed. Disputed part: the long sleep-timer fade stays in the app (`setVolume(fade:)` per layer), because F7 requires "+15 min" or Play to cancel it mid-way and ramp back, which a one-shot `AudibleSession.stop(fade:)` can't do. |

## Cross-app findings and decisions applied to these five specs

| finding id | spec | decision | what changed or why |
| --- | --- | --- | --- |
| UX-01 / DECISIONS #1 (major at app level) | all five | fixed | App rows cut to ≤8, core rows not listed: interval-timer 6 (cue volume, countdown beeps, voice cues + sub-rows, lower music, keep screen on, back up); focus-timer 7 (durations sheet, auto-start sheet, end sound, vibrate with block alerts, keep screen on, labels, back up); metronome 6 (default sound cut); tuner 7 (note names + accidentals merged into one choice); white-noise 2 (fade length moved, sound credits → Help and about). Export/Import is one "Back up" row opening a sheet. |
| UX-02 / DECISIONS #3 | all five | fixed | Each spec states its `isIdle` rule and card slot (below the primary control, main screen only, in the layout flow, never over a ring, meter or tile grid) and points to PLATFORM §7.5 rules. |
| UX-03 | focus-timer, metronome, white-noise (+ gear placement in all) | fixed | Settings left the navigation bar: focus-timer Timer · Stats; metronome Metronome · Songs (no bar until MET-8); white-noise Sounds · Mixes. Gear at the trailing end of the app bar everywhere; interval-timer and tuner have one content screen, no bar. |
| UX-04 | interval-timer, focus-timer, metronome | fixed | interval-timer's "Vibrate on phase change" removed (core Haptics); focus-timer's switch renamed "Vibrate with block alerts" (notification vibration only; in-app haptics follow core Haptics; one Android channel per sound/vibrate combination since channel settings are fixed); metronome keeps "Vibrate on each beat" as a feature that is vibration. |
| UX-05 | focus-timer, tuner, white-noise, metronome | fixed | Focus phase control relies on PLATFORM's radio-list fallback (golden at 2× pt); tuner 12-note control → Stepper, note names → 4-option sheet; white-noise timer presets → wrapping chips; metronome beat unit/subdivision/presets (4–6 options) → wrapping chips. |
| UX-06 / DECISIONS #4 | all five | fixed | Every "Undo 5 s" became the `SerenityToast` Undo with the platform's accessible timeout (stays while a screen reader is on). No "Recently deleted": none of these apps holds data DECISIONS #4 lists. |
| UX-07 | tuner (+ interval/focus readouts) | fixed | Tuner names only its band (note or 5-cent band) and adopts the platform's 2 s minimum gap (was 1.5 s; one standard beats a 0.5 s gain). interval-timer F21 makes explicit that the time readout is never a live region (only the phase label is). |
| UX-10 | all five | fixed | `haptics: true` in interval-timer, focus-timer, metronome, tuner; `haptics: false` in white-noise (it fires no haptics). |
| SE-01 / DECISIONS #7 | all five | fixed | ACs inject `FakeAudioEngineFactory`, `FakeAudibleSession`, in-memory `DatabaseOpener`, `FakeClock`, `InlineStreamWorker` through `AppDependencies`. |
| SE-02 | focus-timer | fixed | `Precision.exact` → `DeliveryTiming.exact` (PLATFORM round-3 name). |
| SE-03 / SE-112 | interval-timer §8.3, tuner, all use cases | fixed | `SegmentClock` ticks come from `clock.periodic`; tuner's idle stop, in-tune hold, mic restart and rate limits take the injected `Clock`; every use case with time behaviour takes `Clock`. |
| SE-08 / X3 | all five | fixed | Kill/relaunch ACs say `serenity_test` `relaunch()`; real process death is the manual "Don't keep activities" release row. |
| SE-10 | tuner | fixed (by avoidance) | Tuner never plays while the mic is open (SE-65), so it needs no `measureAndPlay` session. |
| SE-12 / X8 | interval-timer §8.3, focus-timer | fixed | `SpeechRenderer` cache key = `stableHash(locale + voiceId + text)`; focus-timer's persisted ids use a UUID, never `hashCode`/`Object.hash`. |
| X1 / DECISIONS #6 | all five | fixed | Each §10 header: every item ships en, pt (Brazilian), es (Latin American) in the same PR and its own AC integration tests; the store item only reviews wording. |
| X5 | interval-timer, focus-timer, metronome, white-noise | fixed | Orchestrators moved to `domain/use_cases/` (`workout_session`, `focus_session`, `click_session`, `mix_session`). |
| X9 | focus-timer | fixed | Week start from `RegionDefaults`. |
| ARC-05 / DECISIONS #13 | interval-timer, focus-timer | fixed | Snapshots wrap the v-tagged `ClockSnapshot` with their own `"v"`; v1 fixtures kept; §8.3 `SegmentClock.restore` returns `Result` as in PLATFORM. |
| ARC-06 / DECISIONS #12 (`PrefKey`) | all five | fixed | Every preference is a `PrefKey<T>` (`<app>.v1.<name>`, matching existing names); per-key tests via `expectPrefKeyContract`. |
| ARC-07 / DECISIONS #12 (`StreamWorker`) | tuner | fixed | See SE-66/ARC-49. |
| ARC-08 / DECISIONS #12 (`AudibleSession`) | interval-timer, metronome, white-noise | fixed | See ARC-42/47/52; only `AudibleSession` calls `keepAlive`/`BackgroundPlayback`. |
| ARC-12 | interval-timer, focus-timer, metronome, white-noise | fixed | Derived permissions and background modes removed from every `serenity.yaml`. |
| ARC-13 | interval-timer, focus-timer, metronome, white-noise | fixed | §7 notes that, with no mic usage string, sync builds `audio_session` without its microphone code. |
| ARC-14 | tuner, white-noise | fixed | tuner's CC0 fixtures and white-noise's recordings are logged in `assets/ASSETS.yaml`, checked by `serenity_tool assets`; no per-app SOURCES.md or check script. |
| ARC-16 | focus-timer | fixed | PLT-42a listed as a prerequisite before FOC-2. |
| ARC-19 | metronome, tuner, white-noise | fixed | `TapTempoButton`, `CentsMeter`, `MixerTile` are app-local in `lib/ui/core/`, built from `serenity_ui` primitives (matches PLATFORM round 3). white-noise no longer depends on PLT-36. |
| SEC-07 | interval-timer, focus-timer, metronome, tuner, white-noise | fixed | Each spec lists value ranges its `EnvelopeMigrator` checks before the preview, with semantic fuzz ACs (zero, negative, huge, oversized lists). |
| SEC-12 | interval-timer, focus-timer | fixed | interval-timer's run snapshot in `PrefStore.session` (1-hour restore state, not backed up). focus-timer's snapshot in `PrefStore.deviceLocal`: not backed up, but kept past one hour because it also drives exactly-once logging of blocks that ended while the app was dead. |
| DECISIONS #2 | tuner | fixed | §2 states no system dialog on launch; the mic dialog follows "Start tuning"; a revoked permission returns the app to "Start tuning". |

## Requests for PLATFORM

1. **`AudibleSession` `SessionEvent.becomingNoisy`.** The round-3 event list (play, pause, next, previous, stop,
   interrupted, resumable) has no headphone-unplug event. interval-timer F18 ignores it (keeps running), metronome F14
   stops and white-noise F11 pauses. Please add `becomingNoisy` (from `audio_session`'s becoming-noisy stream) and
   have `FakeAudibleSession` emit it.
2. **`NotifyContent.timeoutAfter` (Android).** focus-timer F5 (SE-59) needs the ongoing chronometer notification to
   remove itself at the segment end after a kill; flutter_local_notifications exposes
   `AndroidNotificationDetails.timeoutAfter`. Add an optional `Duration? timeoutAfter` beside `chronometer` in PLT-35.
3. **Core UUID v4 generator.** Workouts, setlist items, mixes, custom tunings and focus-timer's `timelineId` need
   UUIDs, and the version set lists no `uuid` package. Proposal: `abstract interface class IdGenerator
   { String uuidV4(); }` in core (`Random.secure()`, ~15 lines), injected through `AppDependencies`, with a seeded
   fake in `testing.dart`.
4. **App entry in "Help and about".** white-noise must show "Sound credits" (CC-BY attribution if Q1 is yes) but
   the core sub-screen has a fixed list and white-noise now has only 2 app rows. Either let `SettingsScreen` take an
   optional `helpAndAboutExtras` (one or two app links), or have the core Licences page list the `ASSETS.yaml`
   "Third-party assets" (title, author, licence, source) so white-noise needs no screen of its own.
5. **`ASSETS.yaml` app extras example.** PLATFORM §6 names "white-noise loop frames" as an `ASSETS.yaml` extra.
   white-noise keeps loop frames in its runtime catalog `assets/sounds/sounds.json` (the app reads it with
   `dart:convert`; it can't parse YAML without a non-allowlisted dev dependency, SE-68). Please change the example
   to `processing`, or note that runtime data stays in app JSON. Optional: `serenity_tool assets` could check
   declared loop frames against the ffmpeg-decoded length if given the JSON path.
6. **`AudioSessionPolicy.measureAndPlay` user.** PLATFORM §2.3 says tuner plays its reference tone while listening.
   Tuner now stops the mic during the tone (SE-65), so it uses `measure` only. Drop the tuner mention (and the
   catalog "mic on, tone plays" test if no other app needs it), or keep the policy for a future user.
7. **Plan table rows.** The PLT table (as read at 22:28) still lists PLT-31 without `AudibleSession` and has no PLT-42a
   row, though §2.3 text has both. interval-timer, metronome and white-noise list `AudibleSession` under PLT-31;
   focus-timer lists PLT-42a before FOC-2. Please add them to the table's "done when" and order.
8. **`PrefStore` values.** Specs assume `PrefStore.backedUp`, `PrefStore.deviceLocal` and `PrefStore.session`
   (mapping to the three `KeyValueStore`s). Please confirm the enum names.
9. **`StreamWorker.spawn` is static.** DECISIONS #7 bans static factories on interfaces; tuner works with it as is
   (the composition root spawns, the VM receives the instance, tests pass `InlineStreamWorker`). No change needed
   for tuner; noted only in case PLATFORM wants a `StreamWorkerFactory` for consistency.
