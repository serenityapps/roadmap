# voice-recorder: simple voice recorder

Status: draft v2 (round-1 review resolved, see [resolution-camera.md](../reviews/round1/resolution-camera.md)), 2026-12-25, spec writer. Build order #12. Follows `specs/PLATFORM.md` (kit 0.3.x package names) and [DECISIONS-round1.md](../reviews/round1/DECISIONS-round1.md).

## 1. Summary

One big button that records, keeps recording with the screen off, survives a crash or a dead battery without
losing what was already said, and gives you a clean list of recordings to play, bookmark, trim, rename and
share. Files are standard `.m4a` (AAC) or `.wav`, kept only on the phone. No ads, no account, no cloud, no
transcription service.

| | |
| --- | --- |
| Repo | `serenityapps/voice-recorder` |
| App id | `org.serenityapps.voicerecorder` |
| Launcher name | en "Recorder" · pt "Gravador" · es "Grabadora" |
| Store title (≤30) | en "Voice Recorder" · pt "Gravador de Voz" · es "Grabadora de Voz" |
| Short description | en "Record voice notes and meetings. Background, bookmarks, trim. No ads, no tracking." |
| Stores | Google Play only for now (PLATFORM §7.12, critic CR-03: Voice Memos does this job well on iPhone); iOS code keeps compiling |

## 2. Who it's for and the job

**Job:** "Capture what's being said right now, reliably, and find it again later."

People: students recording lectures, people recording meetings or interviews (with consent, their
responsibility), musicians capturing an idea, anyone leaving themselves a voice note.

**Path from launch:** 1 tap. The app opens on the recorder with the Record button as the one primary action
(D12). Nothing is asked at launch; the first tap on Record shows the system microphone dialog once
(DECISIONS-round1 #2: the Record button is the clear start control) and recording starts the moment it's granted.

## 3. Why ours beats the built-in app, and the incumbents

**Built in:** iPhone has **Voice Memos** (free, no ads, iCloud sync). On Android it depends on the phone: Pixel
has Google's Recorder, Samsung has Samsung Voice Recorder, and many other phones ship a basic recorder or none.

Honest positioning: on iPhone, Voice Memos already does this job well, so 1.0 ships on Google Play only
(PLATFORM §7.12). We're built for Android users who don't have a good recorder. Where we're better:
1. **The same app and file format on every phone**, including Android phones whose maker ships nothing good.
2. **Crash-safe recording:** audio is written in a format that stays playable if the app is killed or the battery
   dies mid-recording; the next launch recovers it (most recorders write MP4, which is unplayable until the
   recording is stopped properly).
3. **Bookmarks while recording** ("mark this moment") and jump to them when playing back; Voice Memos has none.
4. **Choice of quality, including lossless WAV**, and standard files you can share to any app.
5. **No account, no cloud.** Nothing leaves the phone unless you share it; no iCloud or Google account needed.

**Incumbents** (research R2, [IDEAS-RESEARCH.md](../research/IDEAS-RESEARCH.md)): Easy Voice Recorder
(~100.6M installs, [chrome-stats](https://chrome-stats.com/d/com.coffeebeanventures.easyvoicerecorder)),
first75 Voice Recorder (~31M, [chrome-stats](https://chrome-stats.com/d/com.first75.voicerecorder2)). Complaints:
ads before editing; the iRecorder app added code in an update that recorded and uploaded audio
([ESET](https://eset.com/blog/en/research/android-app-breaking-bad-legitimate-screen-recording-file-exfiltration/)),
which is exactly the trust problem an open-source recorder with no `INTERNET` permission answers.

## 4. Feature list v1.0

ACs run against `FakeRecorder`/`FakeFilePlayer` (kit `testing.dart`) unless marked *device*, which is a maintainer
protocol row (§10) logged in `docs/perf.md`, never a done-when (critic CR-02).

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | One-tap record | From cold launch, one tap on Record starts recording (after the permission dialog the first time); the elapsed time starts at 00:00 and the button becomes Stop; a new row appears in the list on stop with a localized date-time name | MVP |
| F2 | Pause and resume | Pause stops time and level; Resume continues the same file; the stored duration excludes paused time | MVP |
| F3 | Live level and timer | While recording, `LevelBars` scroll with the amplitude stream (~20 Hz) and the timer updates each second. Screen readers (kit `BigReadout` standard, UX-07): the timer is one focusable node that reads "Recording, 1 minute 5 seconds" on focus; a visible "Announce" button appears while a screen reader is on; state changes (started, paused, stopped, saved) are each announced once, politely; the time is never a live region. No "Announce changes" setting in this app | MVP |
| F4 | Recording continues with screen off / app in background | *device* (protocol row VR-P1): a 30-minute recording with the screen locked on an Android phone has no gap; Android shows the ongoing "Recording" notification with Pause and Stop actions; the system mic indicator is visible | MVP |
| F5 | Crash-safe recording and recovery | Killing the process mid-recording (integration test with a fake that leaves a partial ADTS file; *device:* `adb shell am kill`) then relaunching shows "Recovered a recording that was interrupted" and a playable row with the audio up to the last 2 s | MVP |
| F6 | Recordings list | Rows show name, date, duration, size; newest first; tapping opens the player; with 1,000 fixture rows only the visible rows are built (widget test on the lazy builder, SE-73); 60 fps scrolling is protocol row VR-P3 | MVP |
| F7 | Playback | Play/pause, scrub bar, elapsed/remaining, skip back 10 s / forward 10 s; playback stops at end and resets; only one recording plays at a time; playback is disabled while recording | MVP |
| F8 | Rename | Inline rename from the row menu or player title; empty name reverts to the date name; name ≤100 chars; file on disk keeps its id-based name (renames never move files) | MVP |
| F9 | Delete, Undo and Recently deleted | Delete moves the recording to **Recently deleted** and shows a `SerenityToast` with Undo (duration = the platform's recommended accessibility timeout, ≥6 s; stays until acted on while a screen reader is on, DECISIONS-round1 #4); Undo restores it. Recently deleted (a row at the end of the list, "Recently deleted · 3") lists items with days left, Restore and "Delete now" (confirm "Delete permanently?" / "Delete permanently" / "Keep"); files are removed only 30 days after deletion (on `Clock` time, checked at launch) or on Delete now. Multi-select delete confirms "Delete 4 recordings?" / "Delete" / "Keep" and also goes to Recently deleted. Storage estimates count Recently deleted files and say so | MVP |
| F10 | Share | Share sends the `.m4a`/`.wav` through the system share sheet with the recording's name as the file name (sanitized); multi-select shares several files | MVP |
| F11 | Interruptions | A phone call or another app taking the mic pauses the recording and shows "Paused: the microphone was needed by another app" with Resume; recording never resumes by itself; unplugging headphones during playback pauses playback | MVP |
| F12 | Quality presets | Settings → Quality: Voice (AAC-LC, mono, 44.1 kHz, 64 kbps, ≈29 MB/hour, default), High (AAC-LC, 128 kbps, stereo where the mic supports it), Lossless (WAV 16-bit 48 kHz mono, ≈330 MB/hour); the chosen preset shows its size per hour | MVP |
| F13 | Storage awareness | Before recording, the screen shows "About N hours left" from free space (`FreeSpace.bytesAvailable`, injected) and bitrate; while recording, free space is checked every 10 s of `Clock` time (SE-75); below 200 MB free a warning shows; below 50 MB the recording stops cleanly and says "Stopped: your phone is almost out of space. The recording is saved." (view-model test crossing 200 MB and 50 MB on `FakeFreeSpace` + `FakeClock`) | MVP |
| F14 | Bookmarks | During recording a "Mark" button adds a bookmark at the current time (haptic + toast "Marked 12:31"); in the player bookmarks show as ticks on the scrub bar and as a list; tapping one seeks there; bookmarks can be renamed and deleted | 1.0 |
| F15 | Waveform overview | The player shows a `WaveformView` of the whole recording built from peaks saved during recording; tapping or dragging seeks; recovered recordings without peaks show a plain scrub bar | 1.0 |
| F16 | Trim | Trim screen with start/end handles plus nudge buttons (±0.1 s, ±1 s) and preview of the selection; "Save as new recording" (default) or "Replace original" (confirm "Replace the original recording?" with "Replace original" / "Keep original", UX-41); AAC trims losslessly at frame boundaries (≤23 ms accuracy, stated), WAV at sample accuracy; the trimmed file plays and has the expected duration ±50 ms | 1.0 |
| F17 | Playback speed | 0.75×, 1×, 1.25×, 1.5×, 2× with pitch kept natural (*device:* voice at 1.5× doesn't sound high-pitched); speed is remembered per app, not per file | 1.0 |
| F18 | Search | Search field filters by name (case/diacritic-insensitive: "reuniao" finds "Reunião") | 1.0 |
| F19 | Save as file | "Save to device" uses `FileSaver.saveAs` (system save dialog) for one recording, so it can go to Downloads or any folder; with several selected, one folder picker (`FileSaver.saveAllTo`) and all files written there with progress | 1.0 |
| F20 | Keep screen on (option) | Settings switch, off by default; when on, the screen stays awake only while recording | 1.0 |
| F21 | Settings | App rows (5, UX-01): **Quality**, **Reduce background noise** (on: platform noise suppression + auto gain; off: raw mic), **Keep screen on**, **Recording controls in notifications** (off; switching on asks for the notification permission, Q2, UX-42), **Storage** (total size of recordings incl. Recently deleted; opens a sheet with "Empty Recently deleted"). Core adds Appearance, Haptics, Support and rate, Help and about (DECISIONS-round1 #1): 9 rows | 1.0 |
| F22 | Restored list without files | After a restore to a new phone (rows present, files absent: Android Auto Backup excludes recordings), those rows appear in a collapsed group "Not on this phone (6)" with the text "Android backups don't include recordings. Items you shared or saved elsewhere are safe." and one action "Remove from list"; they never show the damaged-file error. A present-but-unreadable file still shows the damaged-file state. Before any loss, a one-time `InlineTip` above the list once the first recording exists: "Android backups don't include recordings. Share or save the ones you want to keep." (closes forever, D04; DECISIONS-round1 #5, UX-08). Widget tests for both states | MVP |

## 5. Out of scope, later, and anti-features

**Later:** home-screen widget and quick tile "Start recording" (kit `serenity_homewidget` exists; needs a careful
"starts recording from the background" design because Android forbids starting a mic foreground service from
the background); playback that continues with the app in the background (v1.0 pauses playback when you leave
the app; recording is what runs in the background); external/Bluetooth mic picker; folders/tags; Opus format
(`record` writes Opus on iOS only in a CAF container, which other platforms can't play, per its README); markers
exported as chapters; skip-silence playback; iOS Shortcuts/Action button.

**Not doing:** transcription (on-device speech engines would need large models or Play Services; cloud is off
the table), cloud sync, call recording (Android blocks it and the legal rules vary), "AI summaries",
spy/hidden recording modes (no recording without a visible indicator, ever), editing beyond trim (no
multitrack, effects or cutting out the middle).

**App-specific anti-features:**
- Never record without a visible in-app state and the OS indicator; never start recording on launch.
- Never auto-resume after an interruption (could capture something private the user didn't expect).
- Never upload, never declare `INTERNET` in release.
- Never put a recording's name in a notification on the lock screen; the notification says "Recording" and the time.
- **Supporter card (DECISIONS-round1 #3, UX-02):** `isIdle` is true only when not recording, not paused with an
  open recording, not playing, no sheet open, and the Home list has been idle ≥2 s. Slot: above the recordings list,
  below the recorder controls, in the normal layout flow; never on the Player or Trim screens. Shown in one session
  only.
- No "storage almost full, buy cloud" style prompts; the low-space message names the fix (delete or share older recordings).

## 6. Screens

| Screen | Main elements | States |
| --- | --- | --- |
| **Recorder / Home** | App bar: Settings gear (trailing, UX-03). Middle: timer (`BigReadout`, tabular), `LevelBars`, hint "About 41 hours left". Bottom: `RecordButton` (primary), Pause (while recording), Mark (while recording, 1.0). Below: one-time backup tip (F22), recordings list (search field in 1.0), "Not on this phone (N)" group when present, "Recently deleted · N" row, multi-select via long-press or "Select" | *Empty:* "Your recordings will appear here." *Idle*, *Recording*, *Paused*, *Paused by interruption* (banner with Resume), *Permission denied:* `PermissionCard` "The microphone is off, so the app can't record." (Open settings on next tap). *Recovered:* banner "Recovered a recording that was interrupted" with "Open". *Low space* warning line. *Error starting* (mic busy): "The microphone is in use by another app." + Retry |
| **Player** (full screen, from a row) | Title (tap to rename), date, app-local `WaveformView` or scrub bar with bookmark ticks, elapsed/remaining, `TransportControls` (−10 s, play/pause, +10 s), speed chip (1.0), Bookmarks list (1.0), actions: Share, Trim, Save to device, Delete | *Loading* (decoding header, <400 ms or spinner), *File missing/corrupt:* `ErrorState` "This recording can't be played. The file may be damaged." + "Delete" / "Share anyway" |
| **Trim** (1.0) | `WaveformView` with two kit `DraggableHandle`s, a kit `NudgePad` for each, selected duration, Preview play, "Save as new" (primary) / "Replace original" (secondary, confirm "Replace the original recording?" / "Replace original" / "Keep original") | *Processing:* `ProgressPanel` (cancellable); *Failed:* error with cause, original untouched |
| **Notification** (Android) | "Recording · 12:31", actions Pause/Resume and Stop; tapping opens the app | Notifications denied: recording still works; the FGS still appears in the system's active-apps list |
| **Recently deleted** | List of deleted recordings with days left, Restore, Delete now; "Empty Recently deleted" | *Empty:* "Nothing here. Deleted recordings stay for 30 days." |
| **Settings** | `SettingsScreen`: app rows Quality, Reduce background noise, Keep screen on, Recording controls in notifications, Storage; core rows Appearance, Haptics, Support and rate, Help and about (9, D15); Help includes "Backups and your recordings" | — |

## 7. Permissions and privacy

| Permission | When asked | If refused |
| --- | --- | --- |
| Microphone (`RECORD_AUDIO`; iOS `NSMicrophoneUsageDescription`: "Used to record audio when you tap Record. Recordings stay on your phone.") | First tap on Record | Recording unavailable; playback, sharing and the list still work; `PermissionCard` with Open settings on the next tap |
| Android foreground service: `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MICROPHONE` (both **derived** from `serenity.yaml` `android.foreground_services: [microphone]`, not declared again, ARC-12); `WAKE_LOCK` (declared by `flutter_foreground_task`'s manifest; kept and listed in `permissions.android` because no key implies it) | Install-time; service started only from a visible tap (Android 14 requires `microphone` FGS to start while the app is visible, [Android docs](https://developer.android.com/develop/background-work/services/fgs/service-types)) | — |
| Notifications (`POST_NOTIFICATIONS`, Android 13+; declared by the plugin, listed in `permissions.android`) | **Not asked by default** (see Q2). Settings row "Recording controls in notifications" asks when switched on | Recording still runs; controls are in the app |
| iOS background mode `audio` (`ios.background_modes: [audio]`; not implied by any other key here because the app doesn't use `audio.background`, which would add a `mediaPlayback` FGS) | — | — |
| Removed | `flutter_foreground_task` 11.0.3's manifest (read) adds `RECEIVE_BOOT_COMPLETED`, an exported `RebootReceiver` (BOOT_COMPLETED, MY_PACKAGE_REPLACED, QUICKBOOT_POWERON) and `RestartReceiver`; the managed manifest removes the permission and both receivers (`tools:node="remove"`, `serenity.yaml` `android.remove: {permissions: [RECEIVE_BOOT_COMPLETED], components: [...]}`). We never auto-start after boot or after an update | — |

- `network: false`; no `INTERNET` in release.
- Recordings: app documents `recordings/<uuid>.m4a`; partial files `recordings/<uuid>.part.aac` until finalized.
  Nothing in caches except trim/remux temp files in a `WorkDir` session, deleted after use.
- **Backups:** the database (names, bookmarks) is in Android Auto Backup and iCloud. Recording files are
  **excluded from Android Auto Backup** because it's capped at 25 MB per app (one hour of Voice quality is
  ~29 MB); the one-time tip and Help say so and point to Share/Save to device, and restored rows without files go to
  "Not on this phone" (F22). On iOS they're in the device/iCloud backup like Voice Memos' local files. This is a
  stated exception to D24 (the export path is the standard audio file itself).
- Logs never contain recording names (ENGINEERING §7).
- **Store answers:** Play Data safety: no data collected or shared (audio stays on device; Google's definition
  of "collected" is data transmitted off the device). App Store: Data Not Collected. `PrivacyInfo.xcprivacy`
  generated by sync (PLATFORM SEC-06): UserDefaults CA92.1, DiskSpace E174.1 (`FreeSpace`), FileTimestamp C617.1.
  Play foreground-service declaration for `microphone` with a video of the recording flow (maintainer, at store
  setup).

## 8. Implementation plan

### 8.1 Architecture

```
lib/
  domain/
    models/  Recording (id, title, createdAt, duration, sizeBytes, format, sampleRate, channels, status:
             recording|ready|recovered, deletedAt?, fileState: present|missing|unreadable), Bookmark (id,
             recordingId, at, label), QualityPreset (enum + specs),
             RecorderState (sealed: Idle, Recording(startedAt, elapsed), Paused(reason: user|interruption),
             Stopping), PlayerState
    naming/  DefaultTitle (locale-aware date-time via intl), FileNameSanitizer (share names)
    peaks/   PeakAccumulator (amplitude → 10 peaks/s, Uint8 0..255), TrimRange (snap to AAC frame 1024/sr)
    storage/ TimeLeftEstimator (free bytes, bitrate → duration), RetentionPolicy (30-day purge on Clock time)
    use_cases/ recording_session.dart: RecordingSession orchestrates Recorder + BackgroundRecordingService +
               PeakAccumulator + free-space checks (every 10 s of Clock time) + interruption handling; streams
               state out, view models observe (SE-74, SE X5); recover_interrupted.dart; purge_deleted.dart
  data/
    services/  RecordingsDatabaseService (serenity_db via injected DatabaseOpener), RecordingFiles (paths,
               delete, sizes, exists), BackgroundRecordingService (flutter_foreground_task behind a one-method
               port: start/stop/update notification, actions)
    repositories/  RecordingsRepository (list, rename, soft delete/restore, Recently deleted, bookmarks,
                   search, missing-file grouping), PlaybackRepository (FilePlayer)
  ui/ core/ (WaveformView, RecordButton: app-local composites built from kit primitives, ARC-19)
      recorder/ player/ trim/ deleted/ settings/
```

- **Recording flow:** `RecorderViewModel.start` (Command) → `PermissionService.request(microphone)` →
  `RecordingSession.start()` → `BackgroundRecordingService.start()` (Android FGS `microphone`; no-op on iOS) →
  `Recorder.start(path, RecordFormat.aacLc, crashSafe: true)` → amplitude stream feeds `LevelBars` and
  `PeakAccumulator`, peaks flushed to the DB every 10 s of `Clock` time → `stop()` finalizes the file (kit remux,
  §8.4), writes duration/size, ends FGS.
- **Recovery:** on launch `RecoverInterrupted` finds rows with `status = recording` (or orphan `.part.aac`
  files), calls `Recorder.recover(path)`, updates the row to `recovered`, then the banner.
- **Delete:** sets `deleted_at` (row moves to Recently deleted, Undo clears it); `PurgeDeleted` removes files and
  rows whose `deleted_at` is ≥30 days old at launch, and immediately on Delete now / Empty.
- **Missing files:** at launch and on list load, rows whose file doesn't exist and that aren't `recording` are
  grouped as "Not on this phone" (F22); "Remove from list" deletes the row only.
- **Activity destruction vs process death (SE-71):** on Android the microphone FGS keeps the *process* alive, but
  the default `FlutterActivity` engine (where `record` and our Dart writer run) is destroyed with the activity.
  `flutter_foreground_task` doesn't keep the main engine's Dart code running. So VR-0 tests activity destruction
  ("Don't keep activities" on, background for 2 min, return: the `.part.aac` keeps growing). If it fails, the ADR
  picks one: (a) MainActivity uses a cached `FlutterEngine` (`FlutterEngineCache`) that outlives the activity
  (managed MainActivity from sync), or (b) native ADTS writing inside `serenity_mic` (Kotlin `MediaCodec` AAC +
  ADTS framing, ~150 lines) so Dart isn't on the write path. If the whole process dies, recovery applies. Player
  position is restored from the `PrefKey` `voicerecorder.v1.lastPlayback`.

### 8.2 Shared packages used

| Package | What it uses |
| --- | --- |
| `serenity_core` | Shell, settings, supporter (`isIdle` rule in §5), `Result`/Commands, `PrefKey<T>`, `ScreenAwake.keepOnWhile(recording)`, `Haptics`, `ShareService.shareFiles`, `Clock` (with timers, PLATFORM SE-03) |
| `serenity_permissions` | `PermissionGate(microphone)`, notifications opt-in |
| `serenity_mic` | `Recorder` with the crash-safe additions in §8.4, amplitude stream, `MicInterruption` stream |
| `serenity_audio` | `FilePlayer` (§8.4) for playback, created through the injected `AudioEngineFactory` (DECISIONS-round1 #7); `AudioInterruption` (headphones unplugged); the iOS audio-session owner (PLATFORM SE-10) applies `record` during recording and `playback` in the player; recording and playback never overlap (F7) |
| `serenity_db` | recordings + bookmarks tables through the injected `DatabaseOpener`, migrations harness |
| `serenity_files` | `FileSaver` (one file) and `FileSaver.saveAllTo` (multi-select, folder picker; requested of PLATFORM with image-resizer UX-43), `FreeSpace.bytesAvailable` (injected, PLATFORM SE-15); core `WorkDir` (trim temp files; PLATFORM round 3b) |
| `serenity_ui` | W1 set, `BigReadout`, `LevelBars` (W4), `TransportControls` (W5), `DraggableHandle` + `ProgressPanel` (W7), `NudgePad` (W3), `RecentlyDeletedList` + `MissingMediaGroup` (W7, PLT-39b), `EmptyState`, `ErrorState`, `SerenityToast`, `InlineTip`, `PermissionCard`, `SerenitySearchField`. `WaveformView` and `RecordButton` have one user, so they live in this app's `lib/ui/core/` built from those primitives (ARC-19; they move to kit if a second app needs them) |

### 8.3 Third-party packages

| Package | Publisher | Licence | GMS/ML Kit/Firebase | Network | Notes |
| --- | --- | --- | --- | --- | --- |
| `flutter_foreground_task` 11.0.3 (app-direct, already in `policy.yaml`) | pravera.me (verified) | MIT | no | no | Manifest adds `RECEIVE_BOOT_COMPLETED` + `RebootReceiver` + `RestartReceiver` → removed; `WAKE_LOCK`, `POST_NOTIFICATIONS` kept. Supports Android 14 `microphone` type. One maintainer: ADR `0003-microphone-fgs.md` (VR-1) records why the plugin and not native code like steps' `health` service, and the fallback: a ~150-line native `microphone` FGS following steps' service pattern (ARC-54); listed in PLATFORM's risk register (ARC-11) |
| `record` 7.2.0 via `serenity_mic` | cow-level.ovh (verified) | BSD-3 | no | no | AAC-LC **streaming** writes raw AAC with ADTS headers on Android and iOS ("directly readable through a file", README table "Stream"), which is what makes crash-safe recording possible |
| `flutter_soloud` 5.6.1 via `serenity_audio` | marcobavagnoli.com (verified) | MIT | no | no | README: native decoding for M4A/MP4/AAC in file loading. Memory and pitch-preserving speed **unverified** → VR-0 |
| `just_audio` 0.10.6 — **only if VR-0 rejects SoLoud for file playback** (app-direct; PLATFORM round 2 pre-agreed the conditional allowlist entry) | ryanheise.com (verified) | Apache-2.0 / MIT | no (media3/ExoPlayer on Android, AVPlayer on iOS) | only if given a URL (we pass files); its plugin manifest declares no permissions (checked 0.10.6) | Released 2026-06-29: inside the 12-month rule until 2027-06-29, so it goes in the risk register with that date if chosen. Streams from disk, seeks, speed with pitch preserved by the platform players. Same author as `audio_session` already in kit |

### 8.4 New shared code (kit), because the recorder needs it and it's generic

| Where | What | Why shared |
| --- | --- | --- |
| `serenity_mic` `Recorder` | `start(path, format, {bool crashSafe = true, RecordQuality q})`: for AAC, records with `record.startStream(aacLc)` and appends the ADTS bytes to `<name>.part.aac` with an fsync every 2 s; `stop()` remuxes ADTS → MP4 (`.m4a`) losslessly; `recover(partPath) → Result<Recording>` does the same for an interrupted file; WAV: `record`'s WAV file mode, header repaired on recover from the file length (pure Dart). Native remux: Android `MediaExtractor` + `MediaMuxer` (~80 lines Kotlin), iOS `AVAssetExportSession` with `AVAssetExportPresetPassthrough` (~50 lines Swift). Also `trim(src, dst, start, end)` on the same native code (time range) and pure Dart for WAV | `record_android` 2.3.0 file mode always writes MP4 through `MediaMuxer` (read in `AacFormat.kt`), which is unplayable if the process dies before `stop()`. Any future app that records (a dictation or interview feature, a tuner "record a take") needs the same guarantee; PLATFORM puts `Recorder` in `serenity_mic` already |
| `serenity_audio` | `FilePlayer`: `open(path) → Result<Duration>`, `play/pause/seek`, `position` stream, `setSpeed(double)` (pitch preserved), `completed` stream, `dispose`. Kit ships the interface + `SoloudFilePlayer`; if VR-0 picks `just_audio`, that implementation lives in this app (PLATFORM round 2) | One playback interface for any app that plays a user file; keeps the engine choice in kit, not in an app |
| `serenity_files` | `FreeSpace.bytesAvailable(Directory)` interface + `FakeFreeSpace` (Android `StatFs`, iOS `volumeAvailableCapacityForImportantUsage`, ~30 lines native; replaces the static `Storage.freeBytes`, PLATFORM SE-15) | doc-scanner, image-resizer, pdf-tools need the same pre-check |
| app `lib/ui/core/` (not kit) | `WaveformView` (peaks `Uint8List`, position, bookmark ticks, optional trim handles from kit `DraggableHandle` + `NudgePad`; semantics: slider with value "12 minutes 31 seconds of 45 minutes"), `RecordButton` (record/stop morph, ≥64 dp, label changes, not colour-only) | One user (ARC-19); goldens ×4 + RTL in the app |

### 8.5 Platform-specific code

- Android: `BackgroundRecordingService` configuration through `flutter_foreground_task`
  (`foregroundServiceTypes: [microphone]`, notification channel "Recording", low importance, ongoing, actions);
  managed manifest entries from `serenity.yaml` (`android.foreground_services: [microphone]`).
- iOS: `UIBackgroundModes: [audio]` from `serenity.yaml`; the audio session has one owner in kit (PLATFORM SE-10,
  requested): `AudioSessionPolicy.record` during recording (`record` told to leave the session alone; PLATFORM round 3b),
  `.playback` for the player. VR-0 confirms the call order on the simulator (a real iPhone only if voice-recorder ever ships on iOS, §7.12) and the ADR pins it.
- Kit native code listed in §8.4 (remux, free space).

### 8.6 Data model and migrations

`serenity_db` database `recorder.db`, schema 1:
```sql
CREATE TABLE recording (id TEXT PRIMARY KEY, title TEXT NOT NULL, file_name TEXT NOT NULL,
  created_at INTEGER NOT NULL, duration_ms INTEGER NOT NULL DEFAULT 0, size_bytes INTEGER NOT NULL DEFAULT 0,
  format TEXT NOT NULL, sample_rate INTEGER NOT NULL, channels INTEGER NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('recording','ready','recovered')),
  deleted_at INTEGER, peaks BLOB);          -- deleted_at set = in Recently deleted (purged after 30 days)
CREATE TABLE bookmark (id INTEGER PRIMARY KEY, recording_id TEXT NOT NULL REFERENCES recording(id) ON DELETE CASCADE,
  at_ms INTEGER NOT NULL, label TEXT);
CREATE INDEX recording_created ON recording(created_at DESC);
CREATE INDEX recording_deleted ON recording(deleted_at) WHERE deleted_at IS NOT NULL;
```
Search uses a normalized `title_folded` column added in schema 2 if `LIKE` with Dart-side folding proves slow (not
expected under ~5,000 rows; listed as an option, not planned). Settings are `PrefKey`s (DECISIONS-round1 #12,
ARC-53): `voicerecorder.v1.quality`, `voicerecorder.v1.noiseReduction`, `voicerecorder.v1.keepScreenOn`,
`voicerecorder.v1.speed`, `voicerecorder.v1.notifyControls`, `voicerecorder.v1.lastPlayback`,
`voicerecorder.v1.backupTipClosed`; each has a contract test with corrupt values. Export (D24): the audio files
themselves via Share/Save; metadata JSON export is not offered in v1 (Q3).

## 9. Risks and unknowns

1. **Crash-safe AAC pipeline (VR-0, spike first):** confirm on the Android emulator (and the iOS simulator where
   it applies), with real phones confirming in protocol row VR-P2, that (a) `record` AAC stream
   + pause/resume works and amplitude still updates in stream mode, (b) a killed recording's `.part.aac` remuxes
   to a playable `.m4a`, (c) remux of a 2-hour file takes <5 s, (d) with "Don't keep activities" on, a recording
   that is backgrounded for 2 minutes keeps growing (SE-71; fallbacks in §8.1). Fallback if (a) fails: WAV-via-PCM
   stream with on-stop AAC encode (more native code), decided in an ADR.
2. **Playback engine (VR-0):** SoLoud may decode a whole M4A into memory (2 h ≈ 1.2 GB as float PCM) and its
   speed change shifts pitch. If either fails, use `just_audio` behind `FilePlayer` (conditional allowlist entry
   pre-agreed in PLATFORM round 2; the just_audio implementation lives in this app).
3. **OEM background killers** (Xiaomi, Huawei, some Samsung modes) may kill even a foreground service. Crash-safe
   recording limits the loss to ~2 s; Help links to the OEM-neutral advice (we never request
   `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, PLATFORM §7.2).
4. **Play policy:** `FOREGROUND_SERVICE_MICROPHONE` needs a Play Console declaration with a demo video; the use
   (user-started recording) is the textbook case. Recording-apps policy: the app must not record covertly;
   our UI and notification satisfy that.
5. **iOS audio session conflicts** (recording while another app plays music): recording takes the session;
   music stops. Stated in Help.
6. **Legal/consent:** recording others may need consent depending on the place. One line in Help, no modal.
7. **Storage growth on iOS backups:** large recordings inflate iCloud backups; Help explains; no app-side
   exclusion (users expect Voice Memos-like behaviour).
8. **Recently deleted keeps files for 30 days**, so freeing space takes Delete now or Empty; the Storage row and
   the low-space warning say how much Recently deleted holds and link to it.

## 10. Plan items

Prerequisites: PLT-21 (permissions), PLT-28 (mic), PLT-30 (audio), PLT-33 (db), PLT-39 (ds W7: `DraggableHandle`, `ProgressPanel`), PLT-22c (`NudgePad`, moved to W3 in PLATFORM round 3b), PLT-39b (`RecentlyDeletedList`, `MissingMediaGroup`), PLT-23/PLT-26 (files), plus VR-K1 = PLT-37
and VR-K2 = PLT-38 (PLATFORM round 2 ids; PLT-38 ships `FreeSpace` instead of `Storage.freeBytes`).

Rules for every item (SE-72, X1): each item adds its strings in en, pt (Brazilian) and es (neutral Latin American)
in the same PR (DECISIONS-round1 #6); each feature item's "done when" includes the AC tests for its features. The
repo already exists (README only, from `scripts/create-repos.sh`); `new-app` fills it from the template in VR-1's PR (ARC-77).

| Id | Item | Done when |
| --- | --- | --- |
| VR-0 | Spike on the emulator/simulator (emulator launched without `-noaudio`, PLATFORM §4; real phones: protocol row VR-P2): AAC stream + ADTS file + kill (`adb shell am kill`) + remux; activity destruction with "Don't keep activities"; amplitude in stream mode; SoLoud M4A memory and speed vs `just_audio`; iOS session call order | ADR `0002-recording-and-playback.md` with numbers, the chosen player and (if needed) the activity-destruction fallback |
| VR-K1 | (= PLATFORM PLT-37) kit `serenity_mic`: crash-safe `Recorder.start/stop/recover`, native remux, WAV header repair (+ native ADTS writer if VR-0 picks fallback b) | fake tests + fixture partial ADTS file remuxes in the kit emulator job (PLATFORM SE-04) |
| VR-K2 | (= PLATFORM PLT-38) kit `serenity_audio` `FilePlayer` (per VR-0) + `serenity_files` `FreeSpace` | fakes; emulator test for `FreeSpace`; long-file playback on the emulator |
| VR-1 | App from template, `serenity.yaml` (mic, `foreground_services: [microphone]`, `ios.background_modes: [audio]`, `haptics: true`, removal of the plugin's boot/restart receivers); ADR `0003-microphone-fgs.md` | green CI; release permission diff exactly as §7 (derived + declared) |
| VR-2 | Domain: models, presets, DefaultTitle, PeakAccumulator, TimeLeftEstimator, RetentionPolicy | 100% domain coverage |
| VR-3 | DB schema 1 + RecordingsRepository (list, rename, soft delete/restore, purge after 30 days, missing-file grouping) | migration harness fixture; repo tests incl. failures and `FakeClock` purge |
| VR-4 | `RecordingSession` use case + Recorder screen: record/pause/stop, level, timer, BigReadout announce, permission states, interruption banner (F1–F3, F11) | F1–F3/F11 AC tests; widget tests per state; integration test with FakeRecorder |
| VR-5 | Background recording service + notification actions (F4) | Dart side tested through the port fake; emulator 5 min screen-off recording has no gap: frames arrive at the reported rate (silence is fine; emulator launched without `-noaudio`, PLATFORM §4, SE-C4) (30 min on a phone: protocol row VR-P1) |
| VR-6 | Recovery on launch (F5) + low-storage guard (F13) | F5/F13 AC tests; integration test with partial file fixture |
| VR-7 | List + player with scrub/skip (F6, F7) + rename/delete/Undo/Recently deleted/share (F8–F10) + restored rows without files and the backup tip (F22) | F6–F10/F22 AC tests; goldens incl. app-local `RecordButton`; lazy-list widget test (60 fps is protocol row VR-P3) |
| VR-8 | Quality presets + settings rows (F12, F21 part) + supporter slot (`isIdle`) + MVP polish (a11y pass, pt/es wording machine-checked, pt review is protocol row VR-P5, store listing, pseudo-locale screenshots) | F12 AC test; DELIGHT pass; `test-build` APK |
| VR-9 | Bookmarks (F14) | F14 AC tests for add/seek/rename/delete |
| VR-10 | Waveform overview (F15), app-local `WaveformView` | F15 AC test; goldens ×4 + RTL |
| VR-11 | Trim (F16) on kit trim | F16 AC tests; duration tests on fixtures (AAC, WAV); "Keep original" confirm |
| VR-12 | Speed (F17), search (F18), save as file / save all to a folder (F19), keep screen on (F20) | F17–F20 AC tests; pitch at 1.5× is protocol row VR-P4 |
| VR-13 | 1.0 release PR | DELIGHT/ANTI checklists, emulator perf numbers, store answers, FGS declaration notes for the maintainer, `docs/device-protocol.md` |

### Maintainer protocol (critic CR-02: not done-whens; on the test build whenever you choose)

| Row | What | How | Minutes |
| --- | --- | --- | --- |
| VR-P1 | 30 min locked recording (F4) | Record, lock the phone, talk now and then for 30 min: no gap on playback; the notification has Pause and Stop | 30 (passive) |
| VR-P2 | Crash recovery (F5) | Record 1 min, force-stop the app from Settings: next launch recovers a playable file | 5 |
| VR-P3 | Smooth list | With 50+ recordings, scroll fast: no stutter | 3 |
| VR-P4 | Speed (F17) | Play at 1.5× and 0.75×: voice pitch unchanged | 3 |
| VR-P5 | pt wording (optional) | Read the pt screens and store text | 10 |
| VR-P6 | Cold start and "Don't keep activities" (D06, D22) | As in units' protocol | 5 |

## 11. Questions for the maintainer

1. ~~Position the store listing for Android first and still ship on iOS?~~ Superseded by PLATFORM Q19 / §7.12
   (critic CR-03): Google Play only, with "a recorder for any Android phone" positioning; iOS only if you ask after
   the first iOS approvals.
2. **Don't ask for notification permission on the first recording; offer it in Settings?** Recommended: yes.
   Two system dialogs back to back on the first tap is a poor first minute, and recording works without the
   notification (Android still lists the running service). The trade-off is no lock-screen Pause/Stop until the
   user turns it on.
3. **Skip a metadata JSON export in v1 (names and bookmarks), since the recordings themselves are the export?**
   Recommended: yes for v1, add "Export all with names" (a zip) later if asked. D24 marked N/A with that reason.
4. **Recording files left out of Android Auto Backup (25 MB cap), names/bookmarks kept in it?** Recommended:
   yes; the cap would silently drop most recordings anyway. The one-time tip and Help tell people to share/save what
   matters, and restored rows without files show as "Not on this phone" (DECISIONS-round1 #5), never as damaged.

Shared questions (supporter prompt, pt/es variants, Recently deleted, thin-adapter coverage) are asked once in
DECISIONS-round1, not here.
