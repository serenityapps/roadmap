# white-noise: White noise and sleep sounds mixer

Status: draft v2, 2026-12-25, spec writer. Round-1 findings resolved (log: `reviews/round1/resolution-audio.md`);
DECISIONS-round1 applied. Follows `specs/_BRIEF.md` and `specs/PLATFORM.md`. Reuses `serenity_audio` (`AudioEngine`,
**PLT-31** `AudibleSession`) and **PLT-32** `SegmentClock`/`TimerReadout` from `specs/interval-timer.md` §8.3, and
PLATFORM W5 `VolumeSlider`. The mixer tile is app-local (one user, ARC-19).

## 1. Summary

Calm sounds to sleep, focus or mask noise: generated white, pink and brown noise plus about a dozen nature and
ambient recordings with clear open licences, mixed together, looping without gaps all night, with a sleep timer
that fades out gently. Every sound is free; nothing streams; no account.

- Repo: `white-noise` · app id `org.serenityapps.whitenoise`
- Display name: en **White Noise** · pt **Ruído Branco** · es **Ruido Blanco**
- Store title (≤30): en "White Noise & Sleep Sounds" · pt "Ruído Branco e Sons p/ Dormir" · es "Ruido Blanco y Sonidos"
- Stores: Google Play, then the App Store as the 10th and last iOS submission (PLATFORM §7.12: iOS Background Sounds
  exists but has no mixing, sleep timer with fade or saved mixes)

## 2. Who it's for and the job

People falling asleep in noisy places, parents settling a baby, people with tinnitus, people focusing in open
offices or cafés.

**Job:** start a soothing sound (or mix) in one tap and have it play steadily, with no gaps, until I stop it or the
timer fades it out.

**Path from launch:** 0 taps to see the last mix (on a fresh install the starter mix "Deep brown noise" is
preselected); **1 tap** (Play). A different saved mix: 2 taps.

## 3. Why ours beats the built-in app, and incumbents

**Built in:** iOS **Background Sounds** (Settings › Accessibility › Audio & Visual, or Control Center) has 8 sounds
in iOS 18: Balanced, Bright and Dark Noise, Ocean, Rain, Stream, and the new Night and Fire
([MacRumors](https://www.macrumors.com/2024/07/10/ios-18-new-background-sounds/)); you choose one at a time, and a
timer arrived only in iOS 26 ([Apple Support](https://support.apple.com/en-mt/109346)). Android has no system
equivalent on most phones *(OEM skins not verified)*.

| Why ours is better than iOS Background Sounds | |
| --- | --- |
| Mixing | Layer up to 5 sounds with their own volumes (rain + distant thunder + brown noise). Background Sounds plays one. |
| More sounds | 3 generated noises + ~12 recordings vs 8. |
| Sleep timer with a fade | Any iOS version (Background Sounds' timer needs iOS 26), with a gentle fade you choose (10 s to 10 min). |
| Saved mixes | Name and recall mixes in one tap. |
| Findable | An app on the home screen, not a setting inside Accessibility. Same app on Android, where there's nothing built in. |
| Lock screen | Play/pause and "Stops in 23 min" on the lock screen. |

**Incumbents** (research R28): [BetterSleep 10M+](https://play.google.com/store/apps/details?id=ipnossoft.rma.free),
[White Noise Lite 5M+](https://play.google.com/store/apps/details?id=com.tmsoft.whitenoise.lite). Complaints: most
sounds paid; overnight crashes. Our answers: every sound free; an 8-hour overnight soak (F14) is a maintainer
protocol row that must pass once before the first store release of each platform (critic CR-02).

## 4. Feature list v1.0

ACs checkable with `FakeAudioEngineFactory` (its engines record loads, plays, loop regions, volumes, fades),
`FakeAudibleSession` and `FakeClock` injected through `AppDependencies` (DECISIONS-round1 #7), unless marked *device*:
a *device* row is a maintainer protocol row (§10), never a done-when (critic CR-02). "Relaunch" means `serenity_test` `relaunch()`; real process death is the manual "Don't keep activities" row.

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | **Generated noises**: White, Pink, Brown; 60 s loops synthesized on device on first use (fixed seed, equal-power crossfaded seam), held in memory | Generator tests with the fixed seed: Welch PSD (4096-point Hann, 50% overlap over the 60 s loop), averaged per octave band 125 Hz–8 kHz, least-squares slope 0 / −3 / −6 dB per octave ± 1 dB/octave; seam: no sample-to-sample jump above the signal's own 99.9th-percentile step. The test FFT lives in `test/` | MVP |
| F2 | **Recorded sounds** (~12, see §8.6): each a seamless loop with exact loop frames from the catalog; all CC0 (or CC-BY-4.0 if Q1 says yes), logged | Every file in `assets/sounds/` has an `assets/ASSETS.yaml` entry (source URL, author, licence, checked_on, original sha256, processing) and a `sounds.json` entry; `serenity_tool check` (assets) fails otherwise | MVP (6 sounds), 1.0 (all) |
| F3 | **Gapless looping**: loop playback uses the catalog's `loopStartFrame`/`loopEndFrame` (skips MP3 encoder padding) | FakeAudioEngine receives the frame offsets for each sound; unit test: for every entry 0 ≤ start < end ≤ `frames`; *device* (protocol row WNZ-P2): 10 loop seams per sound reviewed by ear by the maintainer (Q3) and listed in `docs/sounds.md` | MVP |
| F4 | **Mixer**: up to 5 sounds at once, each on/off and volume 0–100%, plus a master volume. While playing, toggling a tile adds or removes that layer live (150 ms fade); while stopped, toggling only selects | Enabling a 6th sound shows "Up to 5 sounds at a time" and changes nothing; volume change ramps over 150 ms (no zipper noise); stopped + toggle → no `play` call; playing + toggle → one `play(fadeIn: 150 ms)` or a 150 ms fade-out then stop | MVP |
| F5 | **Play / pause / stop** with a 2 s fade-in on play and 1 s fade-out on stop | Play schedules each layer with `fadeIn: 2 s`; stop fades over 1 s then stops voices | MVP |
| F6 | **Background and lock screen**: keeps playing with the screen off; lock screen shows mix name, "Stops in 23 min" when a timer runs, Play/Pause | Integration test asserts `FakeAudibleSession.start/update` with that info and controls {play, pause}; *device*: protocol row WNZ-P1 (F14) | MVP |
| F7 | **Sleep timer**: Off, 15, 30, 45, 60, 90 min, or custom (5 min–12 h), as wrapping `SerenityChip`s (PLATFORM §5); "+15 min"; remaining time on screen and lock screen. "+15 min" or Play during the fade cancels it and ramps layers back to their volumes over 2 s | Timer 30 min with FakeClock: fade starts at 25:00 (default fade 5 min) and playback stops at 30:00; +15 at 20:00 moves stop to 45:00; +15 at 27:00 (mid-fade) restores volumes over 2 s and moves stop to 45:00 | MVP |
| F8 | **Fade length**: 10 s, 1 min, 5 min (default), 10 min (never longer than the timer); set only in the timer sheet, not in Settings (one home per value, UX-40) | 10 min fade with a 5 min timer → fade starts at 0:00 and lasts 5 min | 1.0 |
| F9 | **Saved mixes**: save current as a named mix (≤30), rename, delete with Undo, reorder; 4 starter mixes (Rain & thunder, Ocean night, Campfire, Deep brown noise) that can be edited or removed | Saved mix restores identical layers and volumes after `relaunch()`; delete → Undo toast (platform accessible timeout, DECISIONS-round1 #4) | MVP (save/load/delete, starter "Deep brown noise"), 1.0 (reorder, other starters) |
| F10 | **Resume last**: opening the app shows the last mix ready (first launch: "Deep brown noise" preselected, so Play works in one tap, D02); nothing plays until Play (ANTI-FEATURES 26) | Cold start → no `play` call until the user taps Play; fresh install → Brown selected, Play enabled | MVP |
| F11 | **Interruptions**: pause on a call or alarm; resume automatically when the system says playback may resume; headphones unplugged → pause | `FakeAudibleSession` emits `interrupted` → paused; `resumable` → playing; `becomingNoisy` → paused | MVP |
| F12 | **Play with other apps' audio** option (default off: starting a mix pauses other media like any player) | With it on, `AudioEngineFactory.init(AudioProfile.mixWithOthers)` | 1.0 |
| F13 | **Process-death and reboot safety**: mix, volumes and timer settings persist; a killed app doesn't restart playback by itself | `relaunch()` while playing → the mix shows paused, ready, no `play` call | MVP |
| F14 | **Overnight stability**: 8 h playback with 3 layers and the screen off without a crash, dropout or memory growth > 10% | *device* (protocol row WNZ-P1): overnight soak on an Android phone (and an iPhone before the iOS submission), logged in `docs/perf.md` (memory at 0/4/8 h, battery used); must pass once before that platform's first store release. Emulator: a 1 h screen-off run with 3 layers shows no crash and memory growth ≤10% | 1.0 |
| F15 | **Screen reader**: each sound tile announces name, on/off and volume; volume adjustable with increase/decrease actions; timer and play state announced | a11y suite; semantics actions test | MVP |
| F16 | **Export/import** saved mixes (JSON envelope) via the single "Back up mixes" row (sheet: Export / Import); value ranges (§8.7) validated before the preview | Round-trip test; a mix referencing an unknown sound id imports without that layer and says "1 sound isn't in this version"; fuzz cases (volume −1 or 50, 6+ layers, 31+ mixes, name of 10 000 chars) refused whole | 1.0 |

## 5. Out of scope / later, and anti-features for this app

**Later:** alarm / wake-up sound (needs exact alarms and a reliability promise), binaural beats (claims we can't
back), per-sound EQ, more sounds via optional download (would need network), sleep tracking, widget, lock-screen
next/previous to cycle mixes, Wear OS/Watch, Chromecast/AirPlay controls beyond what the OS offers.

**Out of scope:** streaming, meditation courses, stories, accounts.

**Anti-features specific to this app:**
- No health claims ("cures insomnia", "for tinnitus treatment"); copy says "may help you relax" at most.
- No autoplay at launch, no sound previews without a tap.
- No sleep tracking, microphone use or "sleep score".
- No paid or locked sounds, no "premium" badge on any tile (ANTI-FEATURES 3).
- No supporter card while playing or with a timer pending; only when stopped and idle ≥2 s on Sounds (PLATFORM §7.5
  rules per DECISIONS-round1 #3), and never at night (critic CR-16): `isIdle` is false between 21:00 and 08:00
  local time on the injected `Clock`, and within 10 min after a sleep timer ended. Slot: below the Play control, in the layout flow, never over the tile grid.
- Never removes a sound id in an update (saved mixes would silently change); a sound pulled for licence reasons is
  replaced by the closest one and the release notes say so.

## 6. Screens

| Screen | Main elements | States |
| --- | --- | --- |
| **Sounds** (home) | Current mix name; grid of mixer tiles (app-local `ui/core/mixer_tile.dart` from `serenity_ui` primitives: icon + name + on/off; `VolumeSlider` shown for active tiles) grouped Noise · Rain & water · Nature · Indoor; master `VolumeSlider`; primary Play/Pause; timer chip ("Timer off" / "Stops in 23 min"); Save mix; Settings gear at the trailing end of the app bar | Nothing selected (user turned every tile off): Play disabled with hint "Pick a sound"; playing (active tiles highlighted with check icon + text "On", not colour only); paused by interruption ("Paused: call"); limit reached toast; generating noise (first use, ≤300 ms; spinner on the tile if longer) |
| **Timer** (`SerenitySheet`) | Presets as wrapping `SerenityChip`s (7 options; nothing scrolls sideways); custom `DurationPicker`; fade length row (its only home); "+15 min" when running; `TimerReadout` | Timer running; fade in progress ("Fading out", "+15 min" cancels the fade) |
| **Mixes** | `ReorderList` of mixes with layer summary ("Rain, Thunder, Brown noise"); tap to load; menu Rename / Delete | Empty: `EmptyState` "Save a mix to find it here" |
| **Settings** | 2 app rows: **Play with other apps' audio**, **Back up mixes** (sheet: Export / Import). Core adds Appearance, Support and rate, Help and about (no Haptics row: `haptics: false`), DECISIONS-round1 #1 | — |
| **Sound credits** (section of core "Help and about" → Open-source licences; PLATFORM round 3b, no app screen) | Per sound: name, author, licence (CC0 1.0 / CC-BY 4.0), source; generated sounds marked "Made by this app"; from `assets/third_party_assets.json`, which sync generates from `assets/ASSETS.yaml` | — |

Top-level destinations: Sounds · Mixes (2, `SerenityNavigationBar`); Settings is the app-bar gear on both (UX-03).
Dark theme follows the system (D41); all goldens in both.

## 7. Permissions and privacy

| Permission | Why | When | If refused |
| --- | --- | --- | --- |
| Android `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `WAKE_LOCK` (derived by sync from `audio.background: true`) | Play all night with the screen off | Install-time; service starts on Play while visible | — |
| `POST_NOTIFICATIONS` | **Not requested**: media-session notifications are exempt ([Android docs](https://developer.android.com/develop/ui/views/notifications/notification-permission)) | — | — |
| iOS `UIBackgroundModes: audio` | Same | — | — |

`network: false`; no microphone (sync builds `audio_session` without microphone code, ARC-13). Store privacy: no data
collected. Play Console FGS `mediaPlayback` declaration by
the maintainer. Sound credits satisfy CC-BY attribution if any CC-BY sound ships; CC0 sounds are credited anyway.

## 8. Implementation plan

### 8.1 Architecture

```
lib/
  domain/models/    sound.dart (id, category, nameKey, iconKey, source: generated|asset, loopFrames), layer.dart,
                    mix.dart, timer_settings.dart
  domain/noise/     noise_generator.dart   white (xorshift + Box–Muller), pink (Paul Kellet's filter), brown (leaky
                                           integrator, normalized); equal-power seam crossfade; returns WAV bytes;
                                           runs in Isolate.run (≈2.6 M samples, well under 300 ms; emulator-measured)
  domain/catalog/   sound_catalog.dart     SoundCatalog.fromJson(String) → Result<SoundCatalog>, parsed with
                                           dart:convert from assets/sounds/sounds.json (id, category, nameKey,
                                           iconKey, file, frames, loopStartFrame, loopEndFrame); no codegen, no yaml
  domain/use_cases/ mix_session.dart       layers → AudioEngine voices; AudibleSession; SegmentClock (1 segment) for
                                           the timer; held by AppDependencies, streams out, VMs observe (was
                                           ui/sounds/player_controller.dart)
  data/repositories/ mix_repository.dart (PrefKey JSON, ≤30 items: capped, so not a growing collection;
                     ADR 0002 records this), settings_repository.dart (PrefKey)
  ui/core/          mixer_tile.dart        single-app composite from serenity_ui primitives (ARC-19)
  ui/sounds/ ui/timer/ ui/mixes/ ui/settings/
```
- **Playback:** each active layer is one looping voice (`play(sound, loop: true, loopFrames: (start, end), fadeIn)`),
  marked protected so it is never stolen. Volume changes use the engine's fades (150 ms). The background session is
  `AudibleSession.start(info, controls: {play, pause})` (ARC-08); user Stop is `session.stop(fade: 1 s)`, which keeps
  the engine alive until the fade completes (only `AudibleSession` calls `keepAlive`/`BackgroundPlayback`).
- **Timer:** `SegmentClock([Segment(duration)])` (PLT-32) on the injected `Clock`; at `duration − fade` the use case
  calls `setVolume(voice, 0, fade: fadeLength)` on every layer, then `session.stop()` at the end. The long sleep fade
  stays in the app, not in `AudibleSession.stop(fade:)`, because "+15 min" or Play must be able to cancel it mid-way
  and ramp the layers back (F7). Dart runs in the background on both platforms while audio plays, so a Dart timer is
  enough; a second guard re-checks `positionAt(now)` on every lock-screen update.
- **Memory:** sounds decoded in memory only when their tile is on (MP3 decode of a 40 s mono loop ≈ 7 MB float32);
  unloaded 10 s after being turned off; ≤5 layers keeps peak below ~40 MB.

### 8.2 Kit packages and components used

| Package | Use |
| --- | --- |
| `serenity_core` | shell, settings, supporter, `KeyValueStore` + `PrefKey<T>`, export/import |
| `serenity_time` | `Clock`, **`SegmentClock` (PLT-32)** |
| `serenity_audio` | `AudioEngineFactory` (profiles `playback` / `mixWithOthers`), **PLT-31 `AudibleSession`** (media controls, interruptions with `resumable`, `becomingNoisy`, stop fade), **API additions below** |
| `serenity_ui` | W1; W5 `VolumeSlider`; W5 `DurationPicker`; `SerenityChip`, `SerenitySheet`; **PLT-32** `ReorderList`, `TimerReadout` (the mixer tile is app-local, ARC-19) |

**`serenity_audio` additions requested (accepted in PLATFORM round 2 as part of PLT-30):** `loadBytes(Uint8List wav)` (generated noise; SoLoud
`loadMem`), `play(..., loopFrames: (int start, int end))` (SoLoud `loopingStartOffsetAt`/`loopingEndOffsetAt`,
present in flutter_soloud 5.6.1), `protect(Voice)` (`setProtectVoice`), and `AudioInterruption.shouldResume`.

### 8.3 Third-party packages

None app-direct. flutter_soloud 5.6.1 with `no_xiph_libs: true` (PLATFORM): **Ogg/Vorbis files don't load in that
mode; MP3, WAV and FLAC do** (flutter_soloud setup guide in the package, `skills/flutter-soloud-setup/SKILL.md`).
So recorded loops ship as **MP3** (mono, 44.1 kHz, ~80 kbps, 30–45 s), with exact loop frames in the catalog to
step over encoder delay and padding. FLAC was rejected for size (noise-like audio compresses poorly; ~3× MP3).

### 8.4 Platform-specific code

None in the app. `serenity.yaml` (FGS, `WAKE_LOCK` and iOS `audio` derived from `audio.background`, ARC-12):
```yaml
id: org.serenityapps.whitenoise
capabilities: [audio, time]
audio: {background: true}
haptics: false
permissions: {android: [], ios: []}
size_budget_kb: {apk_arm64: 13500}   # ~4–5 MB of sounds; D11 ceiling 15 MB; DECISIONS line if exceeded
```

### 8.5 Sound sourcing and licence log

- **Sources, in order:** Wikimedia Commons files marked CC0 (downloadable without an account), Freesound sounds
  marked CC0 (download needs a Freesound account, so the maintainer downloads the shortlisted files, see Q3),
  then our own recordings (maintainer, optional). CC-BY-4.0 only if Q1 says yes (ENGINEERING §13.3 allows it for art
  with credit); CC-BY-SA, NC and "royalty-free" licences (Pixabay, Sonniss, BBC RemArc) are not allowed.
- **Licence log, shared schema (ARC-14, ARC-51):** each file has an entry in the app's `assets/ASSETS.yaml` (the
  kit-wide schema): `path`, `sha256` of the shipped file, `licence` (`CC0-1.0` | `CC-BY-4.0`), `author`,
  `source_url`, `checked_on` (date the source page showed that licence), plus app extras `title`,
  `original_sha256`, `processing` (trim, mono, high-pass 30 Hz, loudness to −23 LUFS, seam crossfade length, encoder
  settings). `serenity_tool assets` (run by `serenity_tool check`, no app CI step, no app dev dependency) verifies
  every file has an entry, hashes match, licences are allowed, and regenerates the managed NOTICE "Third-party
  assets" block (SE-68).
- **Runtime catalog:** `assets/sounds/sounds.json` (read with `dart:convert`; our own data file, listed in
  `ASSETS.yaml` as Apache-2.0) carries ids, categories, `frames`, `loopStartFrame`, `loopEndFrame`. A unit test loads
  the real file: every entry parses, every `file` exists, 0 ≤ start < end ≤ frames, ids unique and never removed
  (compared with `test/fixtures/sound_ids_v1.json`).
- **Processing and seam checks** are done offline with ffmpeg/sox (dev tools, not shipped) following
  `tool/sounds/README.md`; results (frame counts, boundary-sample comparison) recorded in `docs/sounds.md`. No
  app-specific CI step (PLATFORM §4): the only CI checks are the catalog unit test above and `serenity_tool assets`
  (which may decode with ffmpeg when `ci.yml` lists it in `apt-packages`, PLATFORM §6). The ear check stays human
  (R1).
- Generated noises are our own code (Apache-2.0), listed as "Made by this app".

### 8.6 Sound list (v1.0 target)

| Group | Sounds | Source |
| --- | --- | --- |
| Noise | White, Pink, Brown | generated |
| Rain & water | Rain, Heavy rain, Rain on a window, Ocean waves, Stream | recorded |
| Nature | Distant thunder, Wind, Forest birds, Night crickets, Campfire | recorded |
| Indoor | Fan, Café murmur | recorded |

MVP subset: White, Pink, Brown, Rain, Ocean waves, Stream, Campfire, Fan, Distant thunder.

### 8.7 Data model

KeyValueStore through `PrefKey<T>` (DECISIONS-round1 #12, `<app>.v1.<name>`): `whitenoise.v1.mixes` (JSON list ≤30:
`{id, name, layers: [{sound, volume}], createdAt}`), `whitenoise.v1.current` (layers + master volume + mix id),
`whitenoise.v1.timer` (last preset, fade length), `whitenoise.v1.prefs`. Sound ids are permanent strings. Corrupt
JSON → fallback + log from `PrefKey`; each key covered by `expectPrefKeyContract`. Export envelope `data: {mixes}`.

**Value ranges** (UI, codecs and import `EnvelopeMigrator`, checked before the preview; SEC-07): mixes ≤30; name 1–30
chars; layers 1–5 per mix, no duplicate sound in a mix; volumes and master 0–1; timer 5 min–12 h; fade one of 10 s,
1, 5, 10 min. Unknown sound ids are dropped with the F16 message; any other value outside → refused whole.

## 9. Risks and unknowns

| # | Risk | Mitigation |
| --- | --- | --- |
| R1 | **The nightly agent can't listen.** Loop seams, sound quality and "is this calming?" need human ears | Agent shortlists 2–3 candidates per sound with links and licence proof in a `needs-vitor` issue; maintainer picks and downloads (Freesound needs an account); test APK has every sound for a listening pass before 1.0 (Q3) |
| R2 | A "CC0" upload that isn't really the uploader's | Prefer Commons / established field recordists; log the licence check date; replace on any takedown (anti-feature above) |
| R3 | MP3 loop clicks if loop frames are off | Seam crossfade baked in offline + exact frames; offline ffmpeg seam check per `tool/sounds/README.md`, results in `docs/sounds.md`; CI checks frames are inside the file length; ears in R1 |
| R4 | APK size with ~12 recordings | 80 kbps mono, ≤45 s loops; budget 13.5 MB; if over, drop to 30 s loops before dropping sounds |
| R5 | Overnight kills by OEM battery managers | `mediaPlayback` FGS + media session; soak test F14; Help text for affected OEMs |
| R6 | Memory if many layers stay decoded | Unload 10 s after a layer is turned off; cap 5 layers |
| R7 | Health-claim wording in store text rejected or misleading | Store text reviewed against the anti-feature above |

## 10. Plan items

Prerequisites: PLT-30 (audio engine + the additions in §8.2), PLT-31 (`AudibleSession`), PLT-32 (SegmentClock, W5
incl. `TimerReadout`, `ReorderList`, `VolumeSlider`, `DurationPicker`), PLT-12 (`serenity_tool assets` + `ASSETS.yaml`
schema), `PrefKey` (PLT-9), `serenity_test` `relaunch()`.

Every item adds its strings in en, pt (Brazilian) and es (Latin American) in the same PR and writes the integration
tests for its own ACs (DECISIONS-round1 #6); WNZ-13 reviews wording, takes screenshots and carries
the `isIdle` tests (§5, CR-16).

| Id | Item | Done when |
| --- | --- | --- |
| WNZ-1 | Repo from template; `serenity.yaml`; size budget | CI green; test build |
| WNZ-2 | Sound shortlist: 2–3 CC0 candidates per slot with licence proof; `needs-vitor` issue with links and steps for listening/downloading (no code) | Issue open; MVP sounds can proceed with generated noises meanwhile |
| WNZ-3 | Domain: noise generator (F1, Welch-PSD slope test), `SoundCatalog.fromJson` + `sounds.json`, mix model | Spectral-slope and seam tests green; catalog test on the real file |
| WNZ-4 | `assets/ASSETS.yaml` entries for the generated catalog file + `tool/sounds/README.md` (offline processing and seam steps) | `serenity_tool check` (assets) green; a missing entry or a disallowed licence turns it red |
| WNZ-5 | `MixSession` use case on fakes: layers, loop frames, live toggle vs select, fades, limit, interruptions via `FakeAudibleSession`, resume last (F3–F5, F10, F11, F13) | Use-case tests per AC incl. `relaunch()` |
| WNZ-6 | Sounds screen with app-local mixer tile and generated noises; first-launch "Deep brown noise" preselected (F4, F10, F15) | Goldens ×4 + tablet; a11y; integration test fresh install → Play in 1 tap |
| WNZ-7 | Background playback through `AudibleSession` + lock screen + sleep timer with cancellable fade, chip presets (F6, F7) | Integration test on fakes incl. +15 mid-fade; emulator 1 h screen-off run (real phone overnight: protocol row WNZ-P1) |
| WNZ-8 | MVP recorded sounds processed and logged (needs WNZ-2 answer) (F2 MVP) | `serenity_tool check` green; `docs/sounds.md` seam results (listening by ear is protocol row WNZ-P2) |
| WNZ-9 | Saved mixes: save/load/delete (F9 MVP) | `relaunch()` persistence test |
| — | **MVP done**: test build to maintainer | |
| WNZ-10 | Remaining sounds, starter mixes, reorder, fade length, mix-with-others (F2, F8, F9, F12) | Tests; the core licences page lists every sound |
| WNZ-11 | Export/import with value-range validation (F16), sound credits on the core licences page | Round-trip test incl. unknown sound id and semantic fuzz cases |
| WNZ-12 | Emulator 1 h screen-off run with 3 layers (F14 emulator part) + `docs/device-protocol.md` with the overnight steps | memory log in `docs/perf.md`; growth ≤10% (the overnight soak is protocol row WNZ-P1) |
| WNZ-13 | Store listing (no health claims), screenshots, `store-answers.md`, icon, supporter slot with the night rule (§5), DELIGHT pass, 1.0.0 RC | `test-build` at 1.0.0; `isIdle` tests: false at 21:00, 02:00 and 07:59, true at 08:00 when stopped ≥2 s, false 9 min after a sleep timer ended |

### Maintainer protocol (critic CR-02: not done-whens; on the test build whenever you choose)

| Row | What | How | Minutes |
| --- | --- | --- | --- |
| WNZ-P1 | Overnight soak (F14), **release gate** for each platform's first store release | Play a 3-layer mix overnight, screen off, charger off; in the morning it still plays; note battery used | 5 (+ overnight) |
| WNZ-P2 | Loop seams (F3, Q3) | Listen through each recorded sound's loop point, headphones on; note any click | 20 |
| WNZ-P3 | Cold start and "Don't keep activities" (D06, D22) | As in units' protocol | 5 |

## 11. Questions for the maintainer

1. **Allow CC-BY-4.0 recordings (credited in the app) besides CC0, as ENGINEERING §13.3 already allows for art?**
   Recommended: yes. It roughly doubles the pool of good field recordings; the credits screen handles attribution.
   If no, we ship CC0 and generated sounds only, possibly fewer than 12.
2. **No alarm or wake-up sound in 1.0?** Recommended: yes. A wake-up alarm needs exact alarms and a reliability
   promise (you ruled out the alarm clock idea); the sleep timer covers falling asleep.
3. **You pick the final recordings by ear from the agent's shortlist, and download the Freesound ones (it needs an
   account)?** Recommended: yes. The agent can check licences and loop math but can't hear; about 30 minutes of
   listening once, with links and steps in a `needs-vitor` issue.
