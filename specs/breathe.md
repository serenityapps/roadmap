# breathe: Breathing timer (box breathing first)

Status: draft v1, 2026-12-27, spec writer. The maintainer picked this app on 2026-12-27: "I want to build the
breathing app next, want something that can do box breathing". Follows `specs/_BRIEF.md` and `specs/PLATFORM.md`.
Reuses the shared timer engine and audio pieces defined in `specs/interval-timer.md` §8.3 (**PLT-32a**
`SegmentClock`, **PLT-31a** `CueScheduler` + `keepAlive`, **PLT-31b** `AudibleSession`, **PLT-32b…e** W5
components) and the supporter setup of `specs/units.md` (`SupporterStore` through `serenity_billing`, Play data line
reworded per DECISIONS 2026-12-27). Research: `research/IDEAS-RESEARCH.md` row 40.

## 1. Summary

A calm breathing timer that does one thing: guide a breathing pattern with an expanding and shrinking shape, soft
sounds and a gentle haptic tick, and keep guiding by sound with the screen locked. Box breathing (4 s in, 4 s hold,
4 s out, 4 s hold) is the default and starts in one tap. Three more presets and your own patterns. No streaks, no
reminders nobody asked for, no health claims, no account.

- Repo: `breathe` · app id `org.serenityapps.breathe`
- Display name: en **Breathe** · pt **Respirar** · es **Respirar**
- Store title (≤30): en "Breathe: Box Breathing Timer" (28) · pt "Respirar: Respiração Quadrada" (29) · es
  "Respirar: Respiración Cuadrada" (30). No promotional words (PLATFORM §7.6 title lint).
- Stores: Google Play first. iOS is not on PLATFORM §7.12's list of ten; see Q3.
- `serenity.yaml`: `network: false`, `capabilities: [audio, time]`, `haptics: true`, `locales: [en, pt, es]`;
  `serenity_billing` in the pubspec, as in units.

## 2. Who it's for and the job

Anyone who wants a few minutes of paced breathing: before a meeting or a match, to wind down at night, during a
break. Many will have their eyes closed or the phone face down.

**Job:** follow a breathing pattern for a set time without counting in your head.

**Path from launch:** 0 taps to see box breathing, 4 min, ready on Home (first launch, D01); later launches show the
last-used pattern and length. **1 tap** (Start). Another preset: 2 taps (preset chip, Start). Custom pattern: 3 taps
(Custom chip, pick it, Start).

## 3. Why ours beats the built-in app, and incumbents

**Built in:** iPhone has no breathing guide; Apple's **Mindfulness** app (formerly Breathe) runs only on Apple Watch,
and the iPhone's Health app only logs mindful minutes. Stock Android has nothing built in; some OEM or wearable apps
(Samsung Health on Galaxy phones, the Fitbit app with a tracker) include a breathing exercise. (Platform knowledge, not
re-verified today.)

| Why ours is better | |
| --- | --- |
| Box breathing and holds | Apple Watch's Mindfulness paces in/out only, no holds. We do 4 phases, with 0 allowed for holds, and 0.5 s steps. |
| On the phone, any phone | No watch or OEM account needed; same app on Android and iPhone. |
| Works with the screen off | Soft in/hold/out sounds keep pacing with the phone locked and mix over your music. |
| Calm by design | No streaks, badges, daily nags or sign-up; nothing to unlock. |

**Incumbents** (research row 40): [Pranaria](https://www.appbrain.com/app/melstudio.breathing.prana.meditate).
Complaint: exercises moved to premium. Our answer: every pattern free forever (ANTI-FEATURES 3, 8); the supporter
purchase unlocks nothing.

## 4. Feature list v1.0

ACs are checkable with `FakeClock`, `FakeAudioEngineFactory` (scheduled-play log), `FakeAudibleSession` and core's
fake `Haptics` injected through `AppDependencies` (DECISIONS-round1 #7), unless marked *device*: a *device* row is a
maintainer protocol row (§10), never a done-when (critic CR-02). "Relaunch" means `serenity_test` `relaunch()`.

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | **Presets**: Box 4-4-4-4 (default, 4 min); 4-7-8 (in 4, hold 7, out 8; 4 cycles); Resonant 5.5-5.5 (in 5.5, out 5.5; 5 min); Sigh (in 2, top-up in 1, out 6; 5 min) | Box at 4 min with lead-in off compiles to 15 cycles (16 s each), 59 segments after F3's rule, total 3:56 shown before Start; each preset's card shows its phase text ("In 4 · Hold 4 · Out 4 · Hold 4") | MVP |
| F2 | **Session length** by minutes (1–60) or cycles (1–200), `SegmentedControl` Minutes · Cycles + `Stepper`, saved per pattern | Minutes mode rounds to the nearest whole cycle (at least 1) and shows both: Resonant 5 min → "27 cycles · 4:57"; switching to Cycles keeps 27 | MVP |
| F3 | **Planner rules**: 0 s steps are dropped; the last cycle ends after its exhale (no trailing hold); optional 3 s lead-in "Get ready" (setting, default on) | Box × 2 cycles = 7 segments + lead-in; 4-7-8 has no hold-after-exhale segment at all | MVP |
| F4 | **Animated guide**: one shape that grows during inhale, rests full on hold, shrinks on exhale, rests small on hold; top-up inhale grows the last 20%; phase label ("Breathe in", "Hold", "Breathe out") and whole-second countdown in the phase | At 2.0 s into a 4 s inhale the shape scale is the eased midpoint (golden at t = 0, 2, 4 s); label and countdown change at the segment boundary on `FakeClock`; motion is sampled from `SegmentClock.position` each frame, never accumulated | MVP |
| F5 | **Reduce motion**: with the system setting on (or Settings › Guide = Bar), the shape is replaced by a static ring and a horizontal progress bar filling once per phase, plus the same label and countdown | `MediaQuery.disableAnimations` true → no scale animation; bar value 0.5 at mid-phase; golden of the bar guide | MVP |
| F6 | **Transport**: start, pause/resume, stop with Undo toast (DECISIONS-round1 #4); tapping the guide area pauses too | Stop at 1:10 → toast; Undo restores running at 1:10 in the same phase | MVP |
| F7 | **Sound cues**: soft rising tone at inhale (and top-up), falling tone at exhale, a quiet tick at each hold, a chime at the end; cue volume slider 0–100% (default 60%, 0 = off) with Test; mixes with other audio | Box 4-4-4-4 schedules cues at 0, 4, 8, 12, 16 s… within ±1 ms of engine time; at 0% nothing is scheduled and no `AudibleSession` starts | MVP |
| F8 | **Haptic tick** at every phase change and `success()` at the end, while the app is visible; follows the core Haptics switch (UX-04; Q1) | `Haptics.tick()` at each boundary when foregrounded and core Haptics on; none in background; none with core Haptics off | MVP |
| F9 | **Screen off and lock screen**: with sound cues on, the session keeps going with the screen off or the app in background; lock-screen/notification shows pattern, phase and time left with Pause/Play and Stop | Integration test asserts `FakeAudibleSession.start` with controls {pause, play, stop} and `keepAlive: true`; *device* (protocol row BRE-P1): 10 min locked on an Android phone, every cue heard | MVP |
| F10 | **Sounds off**: no background session is offered; the session screen says "Sounds are off, so the screen stays on" and holds `ScreenAwake` (interval-timer §5 rule, no silent-audio trick) | Volume 0% → `ScreenAwake` held while running, no `AudibleSession.start` | MVP |
| F11 | **Keep screen on** while a session runs (setting, default on) | `ScreenAwake` held from Start to stop/finish; never with the setting off (except F10) | MVP |
| F12 | **End state** inline on the session screen: "Done · 3:56 · 15 cycles", Again (primary), Close; no score, no streak | After the last exhale: chime, haptic, end state; Again restarts the same pattern and length | MVP |
| F13 | **Interruptions**: a call or another app taking audio focus pauses ("Paused: call"); unplugging headphones pauses (so cues don't jump to the speaker) | `FakeAudibleSession` emits `interrupted` → Paused with reason; `becomingNoisy` → Paused | 1.0 |
| F14 | **Process-death safe**: a session killed mid-way restores paused at the same phase and time within 1 h (snapshot in `PrefStore.session`, like interval-timer F17) | Relaunch at cycle 6, 2.5 s into exhale → paused there ± 0.25 s; relaunch after 61 min → Home | MVP |
| F15 | **Custom patterns**: editor with 4 phases (In, Hold, Out, Hold), 0–20 s in 0.5 s steps (In and Out ≥1 s), live cycle text and breaths per minute, optional name; save up to 10; rename, delete with Undo; "Customize" on Box, 4-7-8 and Resonant opens the editor prefilled | Save "6-0-6-0" → relaunch → chip present, compiles to 12 s cycles; delete → Undo restores; Sigh has no Customize (its top-up step is preset-only in 1.0) | 1.0 |
| F16 | **Screen reader**: the phase label is a polite live region updated only at segment changes ("Breathe in, 4 seconds"); the countdown is a plain focusable value ("3 seconds left in Breathe in, cycle 2 of 15"); no per-second announcements | a11y tests: live-region semantics change exactly once per boundary; readout node never a live region | MVP |
| F17 | **Large text and contrast**: label and countdown scale to 2× without clipping; high-contrast scheme keeps the shape outline ≥3:1 against the background | Goldens at 2× text and high-contrast dark; contrast test on the guide colours | MVP |
| F18 | **Help** with a plain safety line: "If you feel dizzy or short of breath, stop and breathe normally. Breathe is a timer, not medical advice." | Help screen shows the line in en/pt/es | 1.0 |

Defaults come from the device (D03): durations shown as `m:ss`, 0.5 s values with the locale's decimal mark ("5,5 s"
in pt and es, via `intl`).

## 5. Out of scope / later, and anti-features for this app

**Later (1.1):** an optional daily reminder (off by default, set up only by the user, `serenity_notify` inexact,
ANTI-FEATURES 24); spoken phase cues ("in", "hold", "out") through PLT-34 `SpeechRenderer`; a top-up step in custom
patterns; a square path guide for box breathing. **Later, unplanned:** home-screen widget, Wear OS / Apple Watch,
iOS Live Activity, Health Connect / HealthKit mindful-minutes write.

**Out of scope:** session history and stats, programmes or "courses", music or ambient sounds (white-noise does that),
heart-rate or camera pulse reading, breath-holding tests or scores.

**Anti-features specific to this app:**
- **No health claims** anywhere (app, store, screenshots): no "reduces anxiety", "lowers blood pressure", "improves
  HRV", "sleep better". Copy describes the pattern only ("Breathe in for 4, hold for 4…"). Store text keeps clear of
  Play's health categories the way habits and steps do.
- No streaks, minutes totals or "you skipped a day" (ANTI-FEATURES 10, 25); stopping early is just "Stopped".
- No notifications in 1.0 at all; the 1.1 reminder only when the user turns it on.
- No sound before Start (ANTI-FEATURES 26); Test in Settings is user-triggered.
- No supporter card while a session runs, is paused or shows its end state; only on Home, idle ≥2 s, after the end
  state is closed (PLATFORM §7.5). Slot: below Start, in the layout flow.

## 6. Screens

| Screen | Main elements | States |
| --- | --- | --- |
| **Home** | Preset chips (Box · 4-7-8 · Resonant · Sigh · Custom) in a wrapping row (PLATFORM §5 choices rule); selected pattern card: name, phase text, breaths per minute; length row (`SegmentedControl` Minutes · Cycles + `Stepper`) with computed "15 cycles · 3:56"; Start (primary); Settings gear (no navigation bar: one content screen) | First launch: Box 4 min selected (D01); Custom chip with no saved pattern opens the editor directly; supporter slot below Start when idle |
| **Session** | Full-screen guide (`BreathGuide` shape or bar, F4/F5), phase label, countdown (`TimerReadout` size S), cycle "2 of 15", time left; `TransportControls` (pause/resume primary, stop); low-luminance background designed dark first (no pure white in dark, soft surfaces in light) | Lead-in "Get ready 3-2-1"; Running; Paused (dimmed shape, "Paused" + reason); Sounds-off notice (F10); Restored after kill ("Picked up where you left off" inline tip); End state (F12) |
| **Pattern editor** (`SerenitySheet`) | Name field; four rows In / Hold / Out / Hold with `Stepper` (0.5 s); live preview line "Cycle 12 s · 5 breaths per minute"; Save (primary), Cancel | Invalid (In or Out 0, cycle <2 s): inline error under the field, Save disabled with the reason; unsaved edits kept on rotation |
| **Custom list** (sheet from the Custom chip) | Saved patterns (name + phase text); New pattern; menu per row: Edit / Rename / Delete | Empty: `EmptyState` "Make your own pattern" + New pattern; delete → Undo toast; at 10 saved, New pattern explains the limit |
| **Settings** | 4 app rows: **Sound cues** (`VolumeSlider` + Test); **Guide** (Shape / Bar; shows "Bar (Reduce Motion is on)" when forced); **Lead-in** (switch); **Keep screen on** (switch). Core adds Appearance, Haptics, Support and rate, Help and about: 8 rows (D15 ≤12) | — |
| **Help** (core) | How each preset works in one line each; screen-off tips; safety line (F18); why there are no streaks | — |

All screens: light, dark, high-contrast, 2× text goldens; pseudo-locale and RTL golden of Home and Session (D33).
Own accent colour and icon motif per PLATFORM §7.12 rule 4 (a soft teal or blue scheme not used by the previous app).

## 7. Permissions and privacy

| Permission | Why | When | If refused / absent |
| --- | --- | --- | --- |
| Android `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `WAKE_LOCK` (derived by sync from `audio.background: true`) | Keep sound cues playing with the screen off | Service starts only when a session with sound starts while visible | n/a (install-time) |
| Android `POST_NOTIFICATIONS` | **Not requested**: the media-session notification is exempt (PLATFORM §7.1, as interval-timer) | — | — |
| `com.android.vending.BILLING`, `INTERNET`, `ACCESS_NETWORK_STATE` (derived from `serenity_billing`, kit ADR 0008) | Optional supporter purchase through Google Play only | — | — |
| iOS `UIBackgroundModes: audio` (derived) | Cues while locked | — | — |

- `network: false` for our code. No mic, camera, location, health data or notifications. Sync builds
  `audio_session` without microphone code (ARC-13).
- Store privacy: Play Data safety answers follow units' billing answers (`docs/store-answers.md` copied and adjusted);
  App Store "Data Not Collected". Play Health apps declaration: answer honestly as a wellness timer with no health
  data **(verify the current form's categories at BRE-13)**. Play Console foreground-service declaration for
  `mediaPlayback` with a short video (maintainer, at store setup).
- Backups: last pattern, lengths, custom patterns and settings are backed-up prefs; the session snapshot is
  session-store only (SEC-12). No export/import: custom patterns are tiny and re-created in seconds, the same
  reasoning as units Q5 (accepted Dec 26, "Defaults OK"); ADR 0002 records it (D24).

## 8. Implementation plan

### 8.1 Architecture (ENGINEERING §3–§9)

```
lib/
  domain/models/     breath_pattern.dart (BreathPattern, BreathStep(kind: inhale|topUp|holdFull|exhale|holdEmpty, duration)),
                     presets.dart, session_length.dart (minutes|cycles), session_state.dart (sealed)
  domain/planner/    session_planner.dart     pattern + length + lead-in → List<Segment> (F2, F3); pure Dart
  domain/cues/       breath_cue_planner.dart  segments + volume → List<PlannedCue>(offset, sound, volume); pure Dart
  domain/use_cases/  breath_session.dart      SegmentClock + CueScheduler + AudibleSession + Haptics + snapshot;
                                              held by AppDependencies, streams out, VMs observe
  data/repositories/ pattern_repository.dart (PrefKey JSON list), settings_repository.dart,
                     session_snapshot_repository.dart (PrefStore.session)
  ui/core/           breath_guide.dart        shape and bar painters (single-app visual, stays in the app, ARC-19)
  ui/home/ ui/session/ ui/editor/ ui/settings/  one ChangeNotifier VM each; Commands for start/save/delete
```

- **SessionPlanner** (pure): flattens the pattern into `Segment(duration, tag: BreathStepTag(kind, cycle, cycles))`.
  Durations are integer milliseconds (0.5 s steps), so 5.5 s cycles never drift. 100% branch coverage; formulas tested
  per preset (segment count, total).
- **BreathCuePlanner** (pure): one cue per boundary by step kind; end chime at the last boundary. Offsets always from
  the anchor, never summed (interval-timer §8.3 rule).
- **BreathSession** (use case, interval-timer's `WorkoutSession` pattern): on Start `SegmentClock.start()`; if volume
  > 0, `AudibleSession.start(info, controls: {pause, play, stop}, keepAlive: true, keepScreenOnWhile: <setting &&
  running-or-paused>)` and `CueScheduler.start(plan, horizon 2 s, refill 500 ms)`; else `ScreenAwake` directly (F10).
  Pause: `cancelPending`, clock pause. Resume: re-plan from position. Interruptions and `becomingNoisy` → pause (F13).
  At each segment change while visible: `Haptics.tick()`; publish the step for the live region (F16).
  `session.update` at boundaries and once per second ("Box breathing · Breathe out", "2:10 left"). Snapshot on every
  state change and every 10 s: `{"v":1,"clock":<ClockSnapshot>,"patternId":…,"length":…}`, v1 fixture kept forever.
- **BreathGuide** draws from `SegmentClock.position` sampled by a `Ticker` (vsync, UI only; the clock stays the only
  time source, DECISIONS 2026-12-26 policy rule). Inhale and exhale use an ease-in-out curve over the whole phase;
  holds are static. `RepaintBoundary` around it; frame budget per D09.
- Every class with time behaviour takes the injected `Clock`.

### 8.2 Kit packages and components used

| Package | Use |
| --- | --- |
| `serenity_core` | shell, settings, Help, supporter (`SupporterStore`, `SupportPromptPolicy.isIdle`, `SupportPromptSlot`), `KeyValueStore` + `PrefKey<T>`, `Haptics`, `ScreenAwake`, `IdGenerator.uuidV4()` |
| `serenity_billing` | Play Billing for the supporter purchase (opt in, kit ADR 0008), as units |
| `serenity_time` | `Clock`, **`SegmentClock` (PLT-32a)** |
| `serenity_audio` | `AudioEngineFactory` (profile `cues`, mix with others), **`CueScheduler`, `keepAlive` (PLT-31a)**, **`AudibleSession` (PLT-31b)**, `SerenitySounds.chime` |
| `serenity_ui` | W1 (`SegmentedControl`, `SerenityChip`, `SerenitySheet`, `SerenityToast`, `EmptyState`, `InlineTip`, `SupportCard`); W5 `Stepper`, `TransportControls`, `TimerReadout`, `VolumeSlider`; `SerenityMotion` |

New shared pieces: none. The in/out/hold tones are generated by kit's deterministic sound script into the app's
`assets/sounds/` (our own, Apache-2.0); they move into `SerenitySounds` if a second app wants them.

### 8.3 Third-party packages

None app-direct. Everything comes through kit at the kit SHA (flutter_soloud, audio_session, audio_service,
in_app_purchase via `serenity_billing`; vetted in PLATFORM §2.2). No GMS, ML Kit or Firebase except the Play Billing
subtree allowed by `policy.yaml` `forbidden_native.allowed_via`.

### 8.4 Platform-specific code

None in the app. `serenity.yaml`:
```yaml
id: org.serenityapps.breathe
capabilities: [audio, time]
android: {exact_alarm: none}
audio: {background: true}          # sync derives FGS mediaPlayback, WAKE_LOCK, iOS audio background mode
haptics: true
network: false
locales: [en, pt, es]
permissions: {android: [], ios: []}
size_budget_kb: {apk_arm64: 11000} # first measured release APK + 10% replaces this at BRE-1
```

### 8.5 Data model

Preferences only, no database. `PrefKey`s (`<app>.v1.<name>`): `breathe.v1.patterns` (list of
`{"v":1,id,name,steps:[{kind,ms}]}`), `breathe.v1.lengths` (map patternId → `{mode, value}`), `breathe.v1.last`,
`breathe.v1.settings` (backed up); `breathe.v1.snapshot` in `PrefStore.session`. Fixtures for every v1 shape are
committed at 1.0 (ARC-05).

**Value ranges** (editor, repository decode): steps 0–20 000 ms in 500 ms steps, In and Out ≥1000 ms, cycle ≥2000 ms;
minutes 1–60, cycles 1–200, timeline ≤2 h; ≤10 custom patterns; name ≤40 chars. A stored value outside the ranges is
dropped with a `Log` warning and the default used (never a crash, ANTI-FEATURES 34).

## 9. Risks and unknowns

| # | Risk | Mitigation |
| --- | --- | --- |
| R1 | **Build order:** breathe now comes before interval-timer, so it is the first user of PLT-30, PLT-31a/b and PLT-32a…e (about 7 kit PRs) | Do those kit items first (BRE prerequisites below); if PLT-31b slips, the MVP ships foreground-only with `ScreenAwake` and F9 lands after it. PLATFORM §8's "first user" column moves from INT-x to BRE-x in the next PLATFORM edit |
| R2 | iOS App Review on background audio between cues (interval-timer R1) | Background only while a session with sound runs; review note "audible breathing cues while the phone is locked" |
| R3 | Play health policies: a breathing app may be read as a health app | No health claims (§5); Health apps declaration answered as a wellness timer; safety line in Help only unless the form requires a store disclaimer **(verify at BRE-13)** |
| R4 | Names: "Coherent Breathing" may be a trademark; "Breathe" was Apple's watch app name | Preset called "Resonant"; app name is a common word in the title "Breathe: Box Breathing Timer" **(verify registrations at BRE-13)** |
| R5 | Smooth animation on low-end phones (D09) | One `CustomPainter`, no blur or shaders; scripted 5-minute profile on the emulator in BRE-6 |
| R6 | OEM battery savers stopping the FGS | `mediaPlayback` FGS with a media session; Help text; protocol row BRE-P2 |

## 10. Plan items

Prerequisites (kit): PLT-14c (`serenity_tool new-app`), PLT-9 (`PrefKey`, `ScreenAwake`, `Haptics`), PLT-11
(`relaunch()`, goldens), PLT-12 (W1), PLT-13a/b (shell, `SupporterStore`, `serenity_billing`), PLT-16a/c/f
(build, emulator tests, store tool), PLT-30, PLT-31a before BRE-3, PLT-31b before BRE-7, PLT-32a before BRE-4,
PLT-32b…e (`Stepper`, `TransportControls`, `TimerReadout`, `VolumeSlider`) before BRE-5.

Each item is one PR (≤ ~400 hand-written lines), adds its strings in en, pt (Brazilian) and es (Latin American) in the
same PR and writes the integration tests for its own ACs (DECISIONS-round1 #6). Done when those are green in CI.

| Id | Item | Done when |
| --- | --- | --- |
| BRE-1 | Scaffold from app-template: `dart run serenity_tool new-app breathe --name-en Breathe --name-pt Respirar --name-es Respirar`; `serenity.yaml` (§8.4); `serenity_billing` dep; managed files via sync | `serenity_tool check` green; CI green; `test-build` APK installs; size budget set from the first measured APK |
| BRE-2 | Domain: models, presets, `SessionPlanner` (F1–F3) | 100% domain coverage; per-preset segment counts and totals; 0.5 s steps exact over 200 cycles |
| BRE-3 | `BreathCuePlanner` + generated tones in `assets/sounds/` with credits (F7) | Cue offsets for every preset on `FakeAudioEngine`; volume 0 schedules nothing |
| BRE-4 | `BreathSession` use case on fakes: SegmentClock, CueScheduler, `FakeAudibleSession`, haptics, snapshot/restore (F6, F8, F10, F14) | Use-case tests running→paused→resumed→finished; `relaunch()` restore; 20-min FakeClock run: cues and displayed boundaries agree within 1 ms |
| BRE-5 | Home: chips, pattern card, length control, Start, first-launch default (F1, F2; D01, D02) | Integration test: cold start → Start in 1 tap → cues on the fake |
| BRE-6 | Session screen: `BreathGuide` shape, label, countdown, transport, end state, reduce-motion bar, live region (F4–F6, F12, F16, F17) | Goldens ×4 + tablet + bar guide; a11y suite; scripted frame profile logged in `docs/perf.md` |
| BRE-7 | Background and lock screen through `AudibleSession`; keep screen on; sounds-off rule (F9–F11) | `FakeAudibleSession` assertions; emulator 5 min screen-off run keeps cues scheduled; 10 min on a phone is BRE-P1 |
| — | **MVP done**: test build to the maintainer | |
| BRE-8 | Custom patterns: editor sheet, list, save/rename/delete with Undo, Customize from presets (F15) | Editor validation tests; `relaunch()` persistence; Undo test |
| BRE-9 | Settings via core shell (4 app rows + Test), Help with the safety line, interruptions (F7 volume, F13, F18) | 8 rows asserted; fake interruption and becoming-noisy tests |
| BRE-10 | Supporter wiring: `isIdle` (Home shown ≥2 s, no session running or paused, no sheet), `SupportPromptSlot` below Start | Policy test with fake clock/store: never during a session or end state; ignored in one session = No thanks |
| BRE-11 | Goldens for every screen and state; pseudo-locale and RTL goldens (D33) | Goldens committed, CI compares |
| BRE-12 | Integration test run per locale (en, pt, es) on the emulator, screenshots per locale into `store/screenshots/` | `integration-test.yml` green; screenshots committed |
| BRE-13 | Store: `store/listing.yaml` en/pt/es (drafts below) → `serenity_tool store` writes `fastlane/metadata/android|ios/<locale>/`; `docs/store-answers.md` (Data safety with billing, Health declaration, FGS declaration text); `store/review-note.md`; `PrivacyInfo.xcprivacy`; trademark check (R4) | `serenity_tool store` length and title-lint checks green |
| BRE-14 | Icon (adaptive + monochrome, iOS light/dark/tinted) from `assets/icon/*.svg`, own motif and accent (§6); localized app name check | Icons in both builds; pt build label "Respirar" |
| BRE-15 | DELIGHT checklist run (D01–D46: ✅, N/A + reason, or "protocol"); `docs/device-protocol.md`; `docs/a11y.md`; size budget confirmed | Checklist in the PR |
| BRE-16 | 1.0.0 RC: CHANGELOG, version `1.0.0+1000000`, test build; mark store-ready | `test-build` APK at 1.0.0 |

**Expected size:** 16 app PRs plus about 7 audio/timer kit PRs pulled forward (R1), on top of what units already
landed.

### Store text drafts (`store/listing.yaml`)

| | en | pt-BR | es |
| --- | --- | --- | --- |
| Title (≤30) | Breathe: Box Breathing Timer | Respirar: Respiração Quadrada | Respirar: Respiración Cuadrada |
| Short (≤80) | Box breathing, 4-7-8 and your own patterns, with soft cues that work locked. (76) | Respiração quadrada, 4-7-8 e seus ritmos, com sons suaves na tela bloqueada. (76) | Respiración cuadrada, 4-7-8 y tus ritmos, con sonidos suaves y pantalla apagada. (80) |

Full description, app part (en; pt and es translate it): "Breathe guides a breathing pattern with a shape that grows
and shrinks, soft sounds and a light vibration. Box breathing (4 in, 4 hold, 4 out, 4 hold) starts in one tap. Also
4-7-8, resonant breathing (5.5 in, 5.5 out), the double-inhale sigh, and patterns you make yourself. Set a length in
minutes or breaths. Lock your phone and keep breathing with the sounds, over your music if you like. Works with
screen readers, large text and Reduce Motion. No streaks, no reminders, no sign-up." `serenity_tool store` then
appends the org block; on Play that is `org_block_billing_play`, whose data line is PLATFORM §7.6's reworded one:
en "We collect no data: no analytics, no account, works offline. The optional purchase goes through Google Play,
whose billing library sends diagnostics to Google." (pt-BR and es as in §7.6), plus open source, ad free and
purchases optional. The App Store block keeps "No data tracking". No health claims in any of it (§5).

### Maintainer protocol (critic CR-02: not done-whens; on the test build whenever you choose)

| Row | What | How | Minutes |
| --- | --- | --- | --- |
| BRE-P1 | Locked-screen cues (F9) | Start box breathing for 10 min, lock the phone: every in/hold/out sound heard; lock-screen Pause and Stop work | 10 (passive) |
| BRE-P2 | 30-min soak | Resonant for 30 min with the screen off and music playing: no stop, cues stay on beat | 30 (passive) |
| BRE-P3 | Feel check | Box breathing with eyes closed, sound and haptics on: cues feel calm, not alarming; note anything harsh | 5 |
| BRE-P4 | pt wording (optional) | Read the pt screens and store text; note anything odd in an issue | 10 |

## 11. Questions for the maintainer

1. **Phase-change haptics follow the core Haptics switch, with no separate app switch?** Recommended: yes. One switch
   for all haptics (UX-04, as interval-timer F23); turning Haptics off in Settings stops the tick too.
2. **Sound cues on by default (60%)?** Recommended: yes. Sound is what keeps the session going with the screen off;
   nothing plays before Start, and 0% turns it off in one step.
3. **Add breathe to the iOS list?** Recommended: yes, as the 11th app after white-noise (PLATFORM §7.12): the iPhone
   has no breathing guide (Watch only), but the category is crowded, so it goes last.
4. **Breathe becomes app 2 in the build list (after units) and the list grows to 21?** Recommended: yes. Meds stayed
   in on Dec 26 ("Defaults OK"), so breathe is added rather than swapped; compass and the rest shift by one.
