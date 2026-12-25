# white-noise: White noise and sleep sounds mixer

Status: draft v1, 2026-12-25, spec writer. Follows `specs/_BRIEF.md` and `specs/PLATFORM.md`. Reuses
`serenity_audio` (`AudioEngine`, `BackgroundPlayback`, **PLT-31** `keepAlive`) and **PLT-32** `SegmentClock`/
**PLT-32** `TimerReadout` from `specs/interval-timer.md` §8.3, and PLATFORM W6 `MixerTile` and W5 `VolumeSlider`.

## 1. Summary

Calm sounds to sleep, focus or mask noise: generated white, pink and brown noise plus about a dozen nature and
ambient recordings with clear open licences, mixed together, looping without gaps all night, with a sleep timer
that fades out gently. Every sound is free; nothing streams; no account.

- Repo: `white-noise` · app id `org.serenityapps.whitenoise`
- Display name: en **White Noise** · pt **Ruído Branco** · es **Ruido Blanco**
- Store title (≤30): en "White Noise & Sleep Sounds" · pt "Ruído Branco e Sons p/ Dormir" · es "Ruido Blanco y Sonidos"

## 2. Who it's for and the job

People falling asleep in noisy places, parents settling a baby, people with tinnitus, people focusing in open
offices or cafés.

**Job:** start a soothing sound (or mix) in one tap and have it play steadily, with no gaps, until I stop it or the
timer fades it out.

**Path from launch:** 0 taps to see the last mix; **1 tap** (Play). A different saved mix: 2 taps.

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
sounds paid; overnight crashes. Our answers: every sound free; an 8-hour soak test on the reference devices is a
release gate (F14).

## 4. Feature list v1.0

ACs checkable with `FakeAudioEngine` (records loads, plays, loop regions, volumes, fades), `FakeClock` and
`FakeBackgroundPlayback`, unless marked *device*.

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | **Generated noises**: White, Pink, Brown; 60 s loops synthesized on device on first use (deterministic seed, equal-power crossfaded seam), held in memory | Generator tests: spectral slope 0 / −3 / −6 dB per octave ± 1 dB across 100 Hz–8 kHz; seam: no sample-to-sample jump above the signal's own 99.9th-percentile step | MVP |
| F2 | **Recorded sounds** (~12, see §8.6): each a seamless loop with exact loop frames from the manifest; all CC0 (or CC-BY-4.0 if Q1 says yes), logged | Every asset in `assets/sounds/` has a `SOUNDS.yaml` entry with source URL, author, licence, original sha256, processing; test fails otherwise | MVP (6 sounds), 1.0 (all) |
| F3 | **Gapless looping**: loop playback uses the manifest's `loopStartFrame`/`loopEndFrame` (skips MP3 encoder padding) | FakeAudioEngine receives the frame offsets for each sound; *device*: 10 loop seams per sound reviewed by ear by the maintainer (Q3) and listed in `docs/sounds.md` | MVP |
| F4 | **Mixer**: up to 5 sounds at once, each on/off and volume 0–100%, plus a master volume | Enabling a 6th sound shows "Up to 5 sounds at a time" and changes nothing; volume change ramps over 150 ms (no zipper noise) | MVP |
| F5 | **Play / pause / stop** with a 2 s fade-in on play and 1 s fade-out on stop | Play schedules each layer with `fadeIn: 2 s`; stop fades over 1 s then stops voices | MVP |
| F6 | **Background and lock screen**: keeps playing with the screen off; lock screen shows mix name, "Stops in 23 min" when a timer runs, Play/Pause | Integration test asserts `BackgroundPlayback.start/update` with that info; *device* see F14 | MVP |
| F7 | **Sleep timer**: Off, 15, 30, 45, 60, 90 min, or custom (5 min–12 h); "+15 min"; remaining time on screen and lock screen | Timer 30 min with FakeClock: fade starts at 25:00 (default fade 5 min) and playback stops at 30:00; +15 at 20:00 moves stop to 45:00 | MVP |
| F8 | **Fade length**: 10 s, 1 min, 5 min (default), 10 min (never longer than the timer) | 10 min fade with a 5 min timer → fade starts at 0:00 and lasts 5 min | 1.0 |
| F9 | **Saved mixes**: save current as a named mix (≤30), rename, delete with Undo, reorder; 4 starter mixes (Rain & thunder, Ocean night, Campfire, Deep brown noise) that can be edited or removed | Saved mix restores identical layers and volumes after restart; delete → Undo 5 s | MVP (save/load/delete), 1.0 (reorder, starters) |
| F10 | **Resume last**: opening the app shows the last mix ready; nothing plays until Play (ANTI-FEATURES 26) | Cold start → no `play` call until the user taps Play | MVP |
| F11 | **Interruptions**: pause on a call or alarm; resume automatically when the system says playback may resume; headphones unplugged → pause | Fake interruption began → paused; ended with `shouldResume` → playing; becomingNoisy → paused | MVP |
| F12 | **Play with other apps' audio** option (default off: starting a mix pauses other media like any player) | With it on, `AudioEngine.init(AudioProfile.mixWithOthers)` | 1.0 |
| F13 | **Process-death and reboot safety**: mix, volumes and timer settings persist; a killed app doesn't restart playback by itself | Kill while playing → relaunch shows the mix paused, ready | MVP |
| F14 | **Overnight stability**: 8 h playback with 3 layers and the screen off without a crash, dropout or memory growth > 10% | *device* soak on the reference Android phone and iPhone, logged in `docs/perf.md` (memory at 0/4/8 h, battery used) — release gate | 1.0 |
| F15 | **Screen reader**: each sound tile announces name, on/off and volume; volume adjustable with increase/decrease actions; timer and play state announced | a11y suite; semantics actions test | MVP |
| F16 | **Export/import** saved mixes (JSON envelope) | Round-trip test; a mix referencing an unknown sound id imports without that layer and says "1 sound isn't in this version" | 1.0 |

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
- No supporter card while playing or with a timer pending; only when stopped and idle ≥2 s.
- Never removes a sound id in an update (saved mixes would silently change); a sound pulled for licence reasons is
  replaced by the closest one and the release notes say so.

## 6. Screens

| Screen | Main elements | States |
| --- | --- | --- |
| **Sounds** (home) | Current mix name; grid of `MixerTile`s (icon + name + on/off; volume slider shown for active tiles) grouped Noise · Rain & water · Nature · Indoor; master `VolumeSlider`; primary Play/Pause; timer chip ("Timer off" / "Stops in 23 min"); Save mix | Nothing selected: Play disabled with hint "Pick a sound"; playing (active tiles highlighted with check icon + text "On", not colour only); paused by interruption ("Paused: call"); limit reached toast; generating noise (first use, ≤300 ms; spinner on the tile if longer) |
| **Timer** (`SerenitySheet`) | Presets as `SegmentedControl`/chips; custom `DurationPicker`; fade length row; "+15 min" when running; `TimerReadout` | Timer running; fade in progress ("Fading out") |
| **Mixes** | `ReorderList` of mixes with layer summary ("Rain, Thunder, Brown noise"); tap to load; menu Rename / Delete | Empty: `EmptyState` "Save a mix to find it here" |
| **Settings** | App section: Fade length, Play with other apps' audio, Export/Import mixes, Sound credits (opens the licence list); core sections | — |
| **Sound credits** | Per sound: name, author, licence (CC0 1.0 / CC-BY 4.0), source; generated sounds marked "Made by this app" | — |

Top-level destinations: Sounds, Mixes, Settings (3). Dark theme follows the system (D41); all goldens in both.

## 7. Permissions and privacy

| Permission | Why | When | If refused |
| --- | --- | --- | --- |
| Android `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `WAKE_LOCK` | Play all night with the screen off | Install-time; service starts on Play while visible | — |
| `POST_NOTIFICATIONS` | **Not requested**: media-session notifications are exempt ([Android docs](https://developer.android.com/develop/ui/views/notifications/notification-permission)) | — | — |
| iOS `UIBackgroundModes: audio` | Same | — | — |

`network: false`; no microphone. Store privacy: no data collected. Play Console FGS `mediaPlayback` declaration by
the maintainer. Sound credits satisfy CC-BY attribution if any CC-BY sound ships; CC0 sounds are credited anyway.

## 8. Implementation plan

### 8.1 Architecture

```
lib/
  domain/models/    sound.dart (id, category, nameKey, iconKey, source: generated|asset, loopFrames), layer.dart,
                    mix.dart, timer_settings.dart
  domain/noise/     noise_generator.dart   white (xorshift + Box–Muller), pink (Paul Kellet's filter), brown (leaky
                                           integrator, normalized); equal-power seam crossfade; returns WAV bytes;
                                           runs in Isolate.run (≈2.6 M samples, well under 300 ms on the reference phone)
  domain/catalog/   sound_catalog.dart     const list built from SOUNDS.yaml at build time (a generated Dart const,
                                           checked by a test that re-reads the yaml)
  data/repositories/ mix_repository.dart (KeyValueStore JSON, ≤30 items: capped, so not a growing collection;
                     ADR 0002 records this), settings_repository.dart
  ui/sounds/ ui/timer/ ui/mixes/ ui/settings/ ui/credits/
  ui/sounds/player_controller.dart   layers → AudioEngine voices; BackgroundPlayback; SegmentClock (1 segment) for the timer
```
- **Playback:** each active layer is one looping voice (`play(sound, loop: true, loopFrames: (start, end), fadeIn)`),
  marked protected so it is never stolen. Volume changes use the engine's fades (150 ms). `keepAlive(true)` is not
  needed while voices loop but is set during the 1 s stop fade so the fade completes.
- **Timer:** `SegmentClock([Segment(duration)])` (PLT-32); at `duration − fade` the controller calls
  `setVolume(voice, 0, fade: fadeLength)` on every layer, then stops voices and `BackgroundPlayback.stop()` at the
  end. Dart runs in the background on both platforms while audio plays, so a Dart timer is enough; a second guard
  re-checks `positionAt(now)` on every lock-screen update.
- **Memory:** sounds decoded in memory only when their tile is on (MP3 decode of a 40 s mono loop ≈ 7 MB float32);
  unloaded 10 s after being turned off; ≤5 layers keeps peak below ~40 MB.

### 8.2 Kit packages and components used

| Package | Use |
| --- | --- |
| `serenity_core` | shell, settings, supporter, `KeyValueStore`, export/import |
| `serenity_time` | `Clock`, **`SegmentClock` (PLT-32)** |
| `serenity_audio` | `AudioEngine` (profiles `playback` / `mixWithOthers`), `BackgroundPlayback`, interruptions with `shouldResume`, **API additions below** |
| `serenity_ui` | W1; W6 `MixerTile`; W5 `VolumeSlider`; W5 `DurationPicker`; `SegmentedControl`, `SerenitySheet`; **PLT-32** `ReorderList`, `TimerReadout` |

**`serenity_audio` additions requested (accepted in PLATFORM round 2 as part of PLT-30):** `loadBytes(Uint8List wav)` (generated noise; SoLoud
`loadMem`), `play(..., loopFrames: (int start, int end))` (SoLoud `loopingStartOffsetAt`/`loopingEndOffsetAt`,
present in flutter_soloud 5.6.1), `protect(Voice)` (`setProtectVoice`), and `AudioInterruption.shouldResume`.

### 8.3 Third-party packages

None app-direct. flutter_soloud 5.6.1 with `no_xiph_libs: true` (PLATFORM): **Ogg/Vorbis files don't load in that
mode; MP3, WAV and FLAC do** (flutter_soloud setup guide in the package, `skills/flutter-soloud-setup/SKILL.md`).
So recorded loops ship as **MP3** (mono, 44.1 kHz, ~80 kbps, 30–45 s), with exact loop frames in the manifest to
step over encoder delay and padding. FLAC was rejected for size (noise-like audio compresses poorly; ~3× MP3).

### 8.4 Platform-specific code

None in the app. `serenity.yaml`:
```yaml
id: org.serenityapps.whitenoise
capabilities: [audio, time]
android: {foreground_services: [mediaPlayback]}
ios: {background_modes: [audio]}
audio: {background: true}
permissions: {android: [FOREGROUND_SERVICE, FOREGROUND_SERVICE_MEDIA_PLAYBACK, WAKE_LOCK], ios: []}
size_budget_kb: {apk_arm64: 13500}   # ~4–5 MB of sounds; D11 ceiling 15 MB; DECISIONS line if exceeded
```

### 8.5 Sound sourcing and licence log

- **Sources, in order:** Wikimedia Commons files marked CC0 (downloadable without an account), Freesound sounds
  marked CC0 (download needs a Freesound account, so the maintainer downloads the shortlisted files, see Q3),
  then our own recordings (maintainer, optional). CC-BY-4.0 only if Q1 says yes (ENGINEERING §13.3 allows it for art
  with credit); CC-BY-SA, NC and "royalty-free" licences (Pixabay, Sonniss, BBC RemArc) are not allowed.
- **Per file, `assets/sounds/SOUNDS.yaml`:** `id`, `file`, `title`, `author`, `source_url`, `licence`
  (`CC0-1.0` | `CC-BY-4.0`), `licence_checked_on` (date the source page showed that licence), `original_sha256`,
  `processing` (trim, mono, high-pass 30 Hz, loudness to −23 LUFS, seam crossfade length, encoder settings),
  `loop_start_frame`, `loop_end_frame`, `sha256` of the shipped file.
- **Processing** is done offline with ffmpeg/sox (dev tools, not shipped) following `tool/sounds/README.md`; a Dart
  check `tool/sounds/check.dart` (run in CI) verifies every asset has an entry, hashes match, licences are allowed,
  and the NOTICE "Sounds" section lists every non-generated sound.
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

KeyValueStore: `whitenoise.v1.mixes` (JSON list ≤30: `{id, name, layers: [{sound, volume}], createdAt}`),
`whitenoise.v1.current` (layers + master volume + mix id), `whitenoise.v1.timer` (last preset, fade length),
`whitenoise.v1.prefs`. Sound ids are permanent strings. Corrupt JSON → defaults + log; one test per key. Export
envelope `data: {mixes}`.

## 9. Risks and unknowns

| # | Risk | Mitigation |
| --- | --- | --- |
| R1 | **The nightly agent can't listen.** Loop seams, sound quality and "is this calming?" need human ears | Agent shortlists 2–3 candidates per sound with links and licence proof in a `needs-vitor` issue; maintainer picks and downloads (Freesound needs an account); test APK has every sound for a listening pass before 1.0 (Q3) |
| R2 | A "CC0" upload that isn't really the uploader's | Prefer Commons / established field recordists; log the licence check date; replace on any takedown (anti-feature above) |
| R3 | MP3 loop clicks if loop frames are off | Seam crossfade baked in offline + exact frames; automated seam check in `tool/sounds/check.dart` (decode with ffmpeg in CI's tool step, compare boundary samples); ears in R1 |
| R4 | APK size with ~12 recordings | 80 kbps mono, ≤45 s loops; budget 13.5 MB; if over, drop to 30 s loops before dropping sounds |
| R5 | Overnight kills by OEM battery managers | `mediaPlayback` FGS + media session; soak test F14; Help text for affected OEMs |
| R6 | Memory if many layers stay decoded | Unload 10 s after a layer is turned off; cap 5 layers |
| R7 | Health-claim wording in store text rejected or misleading | Store text reviewed against the anti-feature above |

## 10. Plan items

Prerequisites: PLT-30 (audio engine + the additions in §8.2), PLT-31 (BackgroundPlayback, keepAlive), PLT-36 (W6),
PLT-32 (SegmentClock, W5 incl. `TimerReadout`, `ReorderList`, `VolumeSlider`, `DurationPicker`).

| Id | Item | Done when |
| --- | --- | --- |
| WNZ-1 | Repo from template; `serenity.yaml`; size budget | CI green; test build |
| WNZ-2 | Sound shortlist: 2–3 CC0 candidates per slot with licence proof; `needs-vitor` issue with links and steps for listening/downloading (no code) | Issue open; MVP sounds can proceed with generated noises meanwhile |
| WNZ-3 | Domain: noise generator (F1), catalog from SOUNDS.yaml, mix model | Spectral-slope and seam tests green |
| WNZ-4 | `tool/sounds/` README + `check.dart` (manifest, hashes, licences, NOTICE) in CI | A missing entry or a disallowed licence turns CI red |
| WNZ-5 | `PlayerController` on fakes: layers, loop frames, fades, limit, interruptions, resume last (F3–F5, F10, F11, F13) | Controller tests per AC |
| WNZ-6 | Sounds screen (F4, F15) with generated noises | Goldens light/dark ×8 + tablet; a11y; integration test cold start → Play in 1 tap |
| WNZ-7 | Background playback + lock screen + sleep timer with fade (F6, F7) | Integration test on fakes; *device* 1 h locked run |
| WNZ-8 | MVP recorded sounds processed and logged (needs WNZ-2 answer) (F2 MVP) | `check.dart` green; maintainer listening note |
| WNZ-9 | Saved mixes: save/load/delete (F9 MVP) | Restart persistence test |
| — | **MVP done**: test build to maintainer | |
| WNZ-10 | Remaining sounds, starter mixes, reorder, fade length, mix-with-others (F2, F8, F9, F12) | Tests; credits screen lists all |
| WNZ-11 | Export/import (F16), sound credits screen | Round-trip test incl. unknown sound id |
| WNZ-12 | 8 h soak on both reference devices (F14) | Results in `docs/perf.md` |
| WNZ-13 | Store listing (no health claims), screenshots, `store-answers.md`, icon, DELIGHT pass, 1.0.0 RC | `test-build` at 1.0.0 |

## 11. Questions for the maintainer

1. **Allow CC-BY-4.0 recordings (credited in the app) besides CC0, as ENGINEERING §13.3 already allows for art?**
   Recommended: yes. It roughly doubles the pool of good field recordings; the credits screen handles attribution.
   If no, we ship CC0 and generated sounds only, possibly fewer than 12.
2. **No alarm or wake-up sound in 1.0?** Recommended: yes. A wake-up alarm needs exact alarms and a reliability
   promise (you ruled out the alarm clock idea); the sleep timer covers falling asleep.
3. **You pick the final recordings by ear from the agent's shortlist, and download the Freesound ones (it needs an
   account)?** Recommended: yes. The agent can check licences and loop math but can't hear; about 30 minutes of
   listening once, with links and steps in a `needs-vitor` issue.
