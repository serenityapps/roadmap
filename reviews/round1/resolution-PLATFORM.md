# Resolution log: specs/PLATFORM.md, round 1 reviews

Author: PLATFORM author (software-architect role) · 2026-12-25 · Spec version after resolution: draft v3
("Change log, round 3 (review fixes)" at the end of PLATFORM.md).

Scope: every finding in the PLATFORM and cross-app sections of the four round-1 reviews, plus app-section findings
whose fix lives in PLATFORM (marked "platform part"; the app-side edit belongs to that app's author).
`DECISIONS-round1.md` (#1–#15) was applied as written, not relitigated. PLT ids were not renumbered: split items keep
their id with a letter suffix.

Counts: **105 entries**: 94 fixed (some adjusted, noted), 1 disputed (ARC-26, minor), 8 review questions moved to
PLATFORM §9 (as Q9–Q16), 1 not asked (ARC Q1, applied directly), 1 not applicable (SEC-21, app-only); plus 1 new
author question (Q17). Blockers: 1 (UX-01) → fixed. Majors: all fixed; none disputed.

## UX expert

| Finding | Decision | What changed or why |
| --- | --- | --- |
| UX-01 (blocker) | fixed | §2.3 Shell: core contributes at most 4 rows (Appearance; Haptics only if `haptics: true`; Support and rate sub-screen; Help and about sub-screen); apps ≤8 rows, asserted in `SettingsScreen` and a widget test; Backup is one app row (DECISIONS #1). §6 Shell, PLT-13a. The per-app row table stays in ux-expert.md for app authors. |
| UX-02 | fixed | §7.5 rules (a)–(e): `isIdle` + slot per app spec, one session only (ignored = No thanks), slot in layout flow never over live views, polite announcement without focus, `serenity.yaml supporter.card: false` option; core `SupportPromptSlot`; PLT-13b (DECISIONS #3). |
| UX-03 | fixed | §5 cross-app rule: Settings is the labelled gear in the app bar on every top-level screen; `SerenityNavigationBar` holds 2–4 content destinations, none for single-screen apps; W2 row updated. |
| UX-04 | fixed | §2.3 Device: core Haptics is the only switch for in-app haptics; separate rows only for features that are vibration (metronome beat, focus-timer block alerts). |
| UX-05 | fixed | §5 choices rule: `SegmentedControl` 2–3 options with measured radio-list fallback (goldens at 2× text and pseudo-locale); >3 options → wrapping chips or a sheet; chip rows always wrap. W1 row, PLT-12b…h done-when. |
| UX-06 | fixed | §5 undo-toast rule (max(6 s, platform accessibility timeout), stays while a screen reader is on, polite announcement); new §7.9 "Recently deleted" 30 days via `serenity_db` `SoftDelete` (DECISIONS #4); PLT-33. |
| UX-07 | fixed | §5 spoken-values rule for `BigReadout`/`TimerReadout`/`Dial`/`ArcGauge`: one focusable node, Announce button while a screen reader is on, optional band-change announcements ≤1 per 2 s, never live region + manual. Apps name only their band. |
| UX-08 | fixed | §7.4: restored rows with missing media go to "Not on this phone (N)" with "Remove from list"; damaged-file error never shown for them; one-time `InlineTip` before loss; strings in `CoreLocalizations` (DECISIONS #5). |
| UX-09 | fixed | §2.3 `serenity_files`: `WorkDir`/`WorkSession` with a v-tagged manifest; interrupted restorable sessions offered as "Continue where you left off?"; deleted only on explicit end or after 24 h; stored in backup-excluded `<app support>/work/`, not the purgeable cache. PLT-23. |
| UX-10 | fixed | `serenity.yaml haptics: true/false`; Haptics row only when true. |
| UX-11 | fixed | `HoldButton` → `FreezeToggle` (tap toggle, Hold/Release label, not colour-only, announced value). §5 rule, W2, PLT-19. |
| UX Q1 | question | PLATFORM Q9 (supporter-prompt fixes as default), already built in §7.5. |
| UX Q2 | question | PLATFORM Q10 (no unrequested card in meds); `supporter.card: false`. |
| UX Q3 | question | PLATFORM Q11 (pt = pt-BR, es = es-419; locale data for the rest); §7.10. |
| UX-26 / UX-60 (platform part) | fixed | §7.3 step 1: no permission dialog before a start-control tap, first launch included; non-permission paths stay usable (DECISIONS #2). PLT-21 `PermissionCard` with start control. |
| UX-43 (platform part) | fixed | `FileSaver.saveAllTo(List<ShareFile>)` with one folder picker and progress; `OutputPanel` Save menu gains "folder"; PLT-26. |

## Software engineer

| Finding | Decision | What changed or why |
| --- | --- | --- |
| SE-01 | fixed | §2 testability rules; `CameraService`, `AudioEngineFactory`, `DatabaseOpener` replace statics, fakes in `testing.dart`; entrypoint registration stays static (DECISIONS #7). |
| SE-02 | fixed | Renamed `Orientation` → `TiltReading` (ARC-17's name, avoids `DeviceOrientation`), text `Precision` → `DigitPrecision`, notify `Precision` → `DeliveryTiming`; §1 name-clash policy + "import everything" compile test (PLT-4b). |
| SE-03 | fixed | `Clock.timer`/`periodic`; `FakeClock.elapse` drives wall time, stopwatches and timers (dev-only `fake_async`); policy bans direct `Timer`/`DateTime.now()`/`Stopwatch()` outside `SystemClock`. PLT-8. |
| SE-04 | fixed | New PLT-55 kit integration job (catalog `integration_test` host, path-filtered `integration` job + every release, Gradle JVM tests, iOS simulator job, `docs/device-checks.md`); §8 rule that native done-whens prove it there; PLT-17b/20/26/37/44/45/52 done-whens point to it. |
| SE-05 | fixed | §2 adapter + `lib/src/native/` port rule (≤20 lines, no branches), only exclusion from the unit gate, and only when PLT-55 covers it; `check` verifies the list and cap. Maintainer question Q12 (DECISIONS #7). |
| SE-06 | fixed | §2 rule: each spike verifies host availability on `ubuntu-latest` first; host binaries pinned by checksum and cached; otherwise the test moves to PLT-55 and the done-when says so. PLT-27 done-when updated. |
| SE-07 | fixed | Split with suffixes (ids unchanged): PLT-4a–c, 9a–d, 12a–h, 13a–b, 14a–c, 16a–f, 17a–b, 22a–b, 31a–b, 32a–e, 35a–d, 42a–b, 43a–c; rule "one component (or up to three small ones) per PR with its goldens". PLT-30 kept whole after moving `AudioSessionPolicy` to PLT-28a and `AudibleSession` to PLT-31b. |
| SE-08 | fixed | `serenity_test` `relaunch()` (file-backed stores and db, `FakeClock` advance, re-pump composition root); manual "Don't keep activities" row; PLT-11. |
| SE-09 | fixed | `BackgroundHarness.fireNotificationAction/fireWidgetAction` in `serenity_notify/testing.dart`; `integration-test.yml` `system-events` two-phase host step (broadcasts, force-idle, `bmgr`); reboot stays manual. PLT-44/45/52. |
| SE-10 | fixed | Core `AudioSessionPolicy` (data only) as the single owner; audio applies it, mic asks for `measure`/`measureAndPlay`; record's "leave session alone" option marked (verify); catalog iOS-simulator mic + tone test. PLT-28a/30. |
| SE-11 | fixed (adjusted) | ARC-10 removes PDFium from kit, so no `PdfDoc.pageText` in kit. meds' oracle is `PdfReport.pages` (text the builder placed per page) plus a PLT-49 fixture that `pdf` writes ToUnicode for embedded TTF (real readers can extract it); pdf-tools' F16 uses its own engine's page text. |
| SE-12 | fixed | `serenity_text` `stableHash` (FNV-1a-64 hex, fixed vectors); `SpeechRenderer` cache key uses it; PR-template line bans `hashCode`/`Object.hash` in persisted data. |
| SE-13 | fixed | `NumberParse.ok(value, {readAs, ignoredSuffix})`; "5 km", "1 1/2" in PLT-10's table. |
| SE-14 | fixed | Picked one: CSV strictly tabular; metadata goes in the JSON envelope shared alongside (§7.8, `CsvWriter` comment). |
| SE-15 | fixed | `FreeSpace.bytesAvailable` interface + `FakeFreeSpace` (was static `Storage.freeBytes`); PLT-38. |
| SE-16 | fixed | `PreviewQuality {standard720, high1080, max}` on `CameraService.open`. |
| SE-17 | fixed | `ci.yml` row: kit gate measures `packages/*/lib`; `catalog/` runs tests outside the gate; `serenity_versions` has no code. |
| SE Q1 | question | PLATFORM Q12. |
| SE X1 | fixed | §7.10 + §8 rules + template/PR checklist: strings in en, pt, es in the same PR; no "translate later" items (DECISIONS #6). App specs edit their own plans. |
| SE X2 | fixed | §7.10 and PR checklist: each feature item writes its AC integration test; polish item does screenshots and pseudo-locale only. |
| SE X3 | fixed | Same fix as SE-08. |
| SE X4 | fixed | Same fix as SE-09. |
| SE X5 | fixed | §6 layout: long-lived orchestrators are `domain/use_cases/<name>_session.dart`, never in `ui/`. |
| SE X6 | fixed (platform part) | SE-04/05/06 fixes; app-level native code stays with app authors. |
| SE X7 | fixed (platform part) | Same as SE-07. |
| SE X8 | fixed | Same as SE-12. |
| SE X9 | fixed | `serenity_text` `RegionDefaults` (first weekday from `intl` `DateSymbols`, measurement system, paper size); `PageSizeDefaults` and PLT-42a week start use it. |
| SE-111 | fixed | `lib/background_entrypoints.dart` beside `main.dart`, generated by sync, treated like `main.dart` by policy (§6); ARC-09's generator writes this path. |
| SE-112 | fixed | §2.3 `Clock` rule: every VM/use case with time behaviour takes `Clock`; PR-checklist line. |
| SE-54 (platform part) | fixed | `FakeAudioEngine.engineTime` = `FakeClock` stopwatch since init (§2.3 audio testing note). |
| SE-68 (platform part) | fixed | `serenity_tool assets` does YAML + sha256 in the kit tool (no app dev deps); audio decode via `ffmpeg` from `ci.yml` `apt-packages` (data, not an app-specific step). |
| SE-78 (platform part) | fixed | §2.3 image decode rule: header first, >100 MP refused, resize decodes natively downsampled, `image` full-decodes only ≤12 MP or downscaled buffers. |
| SE-79 (platform part) | fixed | `ci.yml` `apt-packages` input (allowlisted `ffmpeg`, `libimage-exiftool-perl`); PLT-40 exiftool oracle uses it. |
| SE-100 (platform part) | fixed | PLT-27 done-when: 4,200-char base45 encodes at v40-L, else `encode` gets a mode hint. |
| SE-105 | fixed | `integration-test.yml` `runner` input; Patrol not adopted by default (kit ADR 0007, see ARC-04). |

## Security expert

| Finding | Decision | What changed or why |
| --- | --- | --- |
| SEC-01 | fixed (adjusted) | §7.11 gate paths with the maintainer as required code owner, §3.6 rulesets with no bypass, nightly never merges gate-path PRs, dual-SHA `check` (§3.2), `lockdiff` required check for new packages/native code; Q13; §10 batch-approve command (DECISIONS #11). Adjusted: app `pubspec.yaml` is **not** a gate path, because every fan-out bumps its kit ref and the dual-SHA check already fails any non-allowlisted direct dependency; kit package pubspecs, `serenity_versions`, `platform.yaml`, `apps.yaml`, the tool, all of `workflows` and app `serenity.yaml`/`.github/**`/`CODEOWNERS` are gate paths. |
| SEC-02 | fixed | Publish secrets only as `release` environment secrets per app (main only, maintainer required reviewer for every publish incl. internal/TestFlight); called jobs declare `environment: release`, callers pass no secrets (no `secrets: inherit`; env-secret behaviour marked verify in PLT-16e); bot key as `platform-bot` environment secret in kit/workflows; Play SA testing tracks only (§3.5, §3.6, §4, Q8 reworded, Q14). |
| SEC-03 | fixed | Bot installed on selected repos only (not `.github`, `roadmap`); fan-out split into tokenless `fan-out-sync` (patch artifacts) and `fan-out-push` (per-repo token, runs no project code); `release` builds nothing (§3.3, §3.5 step 6, PLT-15a). |
| SEC-04 | fixed | `bump_min_age_days: 7` and scheduled `serenity_tool outdated --min-age 7d`; Dependabot actions-only with `cooldown: 7`; `lockdiff` table in every lock-changing PR, required check fails on new package or new native/hook code until approved; forbidden/licence checks over the whole lock (§3.2, §3.3, PLT-15c). |
| SEC-05 | fixed | §2.3 intake hardening: `content:` only, generated names from sniffed type, sanitized `DISPLAY_NAME` label, per-type size caps from `serenity.yaml files.incoming`; same naming for pickers and output namers; fixture-intent tests; native replacement if the plugin can't comply (PLT-23). |
| SEC-06 | fixed | §6: sync generates `PrivacyInfo.xcprivacy` from a per-capability table (UserDefaults CA92.1, DiskSpace E174.1, FileTimestamp C617.1, …, tracking false); `build-ios.yml` fails when a required-reason symbol in the binary lacks a reason (PLT-16b). |
| SEC-07 | fixed | `Recurrence.fromJson` → `Result` with range checks and an occurrence cap; §7.7 value-range rule for every `EnvelopeMigrator` with app-listed ranges; semantic fuzz mutations (PLT-42b). |
| SEC-08 | fixed | §6 exported-components rule (sync writes `exported="false"`; true only for MainActivity, TileService, AppWidgetProvider) with an APK check in `build-android.yml`; §7.1: payloads and widget URIs only navigate, ids looked up in the DB. |
| SEC-09 | fixed | `serenity_tool policy` scans for `HttpClient`/`Socket`/`WebSocket`/`package:http` and `banned_entry_points` unless `network: true`; `network_dependency_exceptions` for transitives (pdf-tools ADR fills or leaves empty) (§3.1, §3.2, §7.7). |
| SEC-10 | fixed | PLT-54 compares pdf-tools' PDFium pin with the newest pdfium-binaries release monthly, asserts no `-v8` archives, and triggers an out-of-band release on Chrome PDFium security fixes (PDFium now lives in pdf-tools, ARC-10). |
| SEC-11 | fixed | `ClipboardService.copy(text, {sensitive})`: Android 13+ `EXTRA_IS_SENSITIVE`, iOS local-only with 2-minute expiry (PLT-9c). |
| SEC-12 | fixed | `KeyValueStore.session()` (backup-excluded, cleared at cold start after 1 h); §7.4 rule "session and restore state never in backed-up storage"; work sessions in backup-excluded `work/` (PLT-9a, PLT-20). |
| SEC-13 | fixed | `test-release.yml` adds `actions/attest-build-provenance` and the APK SHA-256; `app.yml` grants `id-token`/`attestations` write to that job only; README `gh attestation verify` line (PLT-16d). |
| SEC-14 | fixed | Header-first 100 MP refusal in `serenity_image` and `BarcodeReader.decodeImage`; barcode downsample to ≤4,096 px (§2.3, §7.7, PLT-27/40). |
| SEC Q1 | question | PLATFORM Q13. |
| SEC Q2 | question | PLATFORM Q14 (with Q8 reworded). |
| SEC Q3 | question | PLATFORM Q16. |
| SEC-15 (platform part) | fixed | §7.7 + PLT-9c: `SafeLauncher` refuses `tel:`/`sms:` targets with `* # , ; p w` whatever `allowedSchemes` says; caller shows danger `WarningLine` + Copy only (DECISIONS #14). |
| SEC-16, SEC-17 (platform part) | fixed | Provided by SEC-12 (`session()` store) and SEC-11 (`sensitive` copy); qr's author applies them. |
| SEC-18, SEC-19 | fixed | Core `AppLockGate` above the Navigator: queued routes, Back leaves the app, monotonic timeout, injected `DeviceAuthenticator`, fail-closed on cancel/lockout/errors (DECISIONS #15; reverses round 2 #101). New PLT-52b. |
| SEC-20 (platform part) | fixed | `NotifyContent` `authenticationRequired` maps to Android 12+ `setAuthenticationRequired` as well as iOS (plugin support marked verify, fallback in the kit receiver); §7.1 rule for data-changing actions. |
| SEC-21 | n/a (app) | meds-only; compatible with the new `WorkSession` (session ends on return; cleaned at next launch). No PLATFORM change needed. |
| SEC-23, SEC-28 (platform part) | fixed | Covered by SEC-08's sync rule (`exported="false"` for `HomeWidgetBackgroundReceiver` and app-owned `android.components`; PLT-47). |

## Software architect

| Finding | Decision | What changed or why |
| --- | --- | --- |
| ARC-01 | fixed | Required `downstream` job on kit PRs (sync + analyze + test per app in `apps.yaml` + template); `breaking` PRs ship a `migrate` codemod (§3.3, PLT-15b; DECISIONS #10). |
| ARC-02 | fixed | §3.3 cadence: app under construction syncs to any green kit `main`; releases batched (weekly / RC / released-app fix); `serenity_tool affected` → `platform-noop` label skips iOS and integration; §1 step 6 reworded. Q15. |
| ARC-03 | fixed | PLT-3a ships the converter test APK from today's repos first; PLT-1 split into 1a (kit repo) and 1b (bot, needed only by PLT-15a) (DECISIONS #9). Not turned into a question: it is the maintainer's own Dec 24 request. |
| ARC-04 | fixed (adjusted) | `app_direct_dev_dependencies` (`very_good_analysis`, `integration_test`); `serenity_test` depends on `integration_test` so its transitives are in the kit lock; PLT-4a fixture. Adjusted: one org decision, kit ADR 0007, is to **not** adopt Patrol (DECISIONS #7's harness + host `adb` phases + pre-granted permissions cover the planned tests); `runner` input exists for a later ADR. |
| ARC-05 | fixed | §2.3 "Versioned formats": `"v"` in every kit JSON type, `fromJson` → `Result` accepting all earlier versions, frozen fixtures forever, "Format changes" CHANGELOG heading; PLT-32a/42b done-whens (DECISIONS #13). |
| ARC-06 | fixed (adjusted) | Core `PrefKey<T>` with codecs, fallback + log, `expectPrefKeyContract`, policy against literal keys (PLT-9a). Key format follows DECISIONS #12, `<app>.v<N>.<name>`, not the review's `<name>.v<N>`. |
| ARC-07 | fixed | Core `StreamWorker<I, O>` + `WorkerStep` + `InlineStreamWorker`, PLT-28b before sound-meter. |
| ARC-08 | fixed | `serenity_audio` `AudibleSession`, the only caller of `keepAlive`/`BackgroundPlayback`; §7.2 updated; PLT-31b. |
| ARC-09 | fixed | Core `BackgroundTask.run`; notify/homewidget handlers run inside it; sync generates `lib/background_entrypoints.dart` (path per SE-111); PLT-44. |
| ARC-10 | fixed | `serenity_pdf` = writer on `pdf` (imagesToPdf passthrough, PageLayout, PageSizeDefaults, PdfReportBuilder) for pdf-tools, meds, doc-scanner; PDFium engine app-direct in pdf-tools; `pdf` removed from meds' allowlist; matrix, §2.2 tables, `platform.yaml`, PLT-49 reshaped, PLT-51 retired (DECISIONS #8). The `http` transitive is left to pdf-tools' ADR via `network_dependency_exceptions`. |
| ARC-11 | fixed | §2.2.1 risk register (apps, owner, 12-month date, exit plan); `serenity_tool deps-health` weekly (PLT-15c). `file_selector` dates verified on pub.dev (app-facing 2025-11-21, android impl 2026-12-21, ios impl 2026-10-17) → Q17 to amend §13.1, else native `DocumentPicker` in PLT-26. |
| ARC-12 | fixed | §6 derived-permission table; `permissions` lists only non-derived ones; `check` fails on duplicates; aapt2 diff and store answers use the effective set. |
| ARC-13 | fixed | §6 iOS compile switches derived from usage keys (`AUDIO_SESSION_MICROPHONE=0`, `gal` unlinked), written into managed Podfile/SwiftPM; `build-ios.yml` checks linked frameworks (PLT-16b, PLT-30). |
| ARC-14 | fixed | `assets/ASSETS.yaml` schema + `serenity_tool assets` in `check` + managed NOTICE block; kit uses it for Lucide and `SerenitySounds` (PLT-12a). |
| ARC-15 | fixed | Same as SE-04 (PLT-55); `device-checks.md` run once per kit minor and with PLT-54. |
| ARC-16 | fixed | PLT-42 split: 42a (days) lands before FOC-2 under focus-timer; 42b (`Recurrence`) before habits; HistoryView optional for FOC-7. |
| ARC-17 | fixed | Same as SE-02. |
| ARC-18 | fixed | `SupportCard` presentational in `serenity_ui`; core owns `SupportPromptPolicy` + `SupportPromptSlot`. |
| ARC-19 | fixed | §5 rule: 2+ named users; `CentsMeter`, `MixerTile`, `TapTempoButton`, `WaveformView`, `RecordButton`, `QuadEditor`, `MoneyField`, `PersonChip` move to their apps' `lib/ui/core/`; primitives stay; W6–W9 rows updated. |
| ARC-20 | fixed | §1 layer 3.5 "platform services" for `serenity_permissions`; policy enforces it. |
| ARC-21 | fixed | `needs: [ci, android, ios, integration]` on both publish jobs in `app.yml`. |
| ARC-22 | fixed | `integration-test.yml` `pseudo-locales` input (default `[en-XA, ar-XB]`), artifacts only. |
| ARC-23 | fixed | §10: create each repo when its app starts; `apps.yaml` lists a repo only after `new-app` merges (added by `new-app` through the bot). |
| ARC-24 | fixed | Dependabot only for github-actions; pub updates via the scheduled `outdated` job gated by `downstream` (merged with SEC-04). |
| ARC-25 | fixed | PLT-2 creates kit ADRs 0001–0007; DECISIONS lines link them (PLT-6). |
| ARC-26 (minor) | disputed | Kept `serenity_time` and `serenity_text` separate and `UndoableList` in core: different users (7 vs 12) and dependencies (`timezone` vs `intl`); a second lockstep pubspec costs one file (the review's own §7 says package count isn't the cost); `UndoableList` is view-model plumbing used next to `Command`/`ViewModelHost` by two apps, wrapping no plugin. |
| ARC Q1 | not asked | Applied directly as PLT-3a (DECISIONS #9; the maintainer already asked for it on Dec 24). |
| ARC Q2 | question | PLATFORM Q15 (batching + app under construction on kit `main`). |
| ARC-34, ARC-41 (platform part) | fixed | PLT-20 now lands before LVL-2, MAG-9 and SND-4, so per-device keys are written to `deviceLocal` from the start. |
| ARC-58 (platform part) | fixed | `Recurrence.isDue(DayKey)`, times optional (habits stores day rules), v-tagged (PLT-42b). |
| ARC-40, 42, 43, 44, 45, 46, 47, 48, 49, 51, 57, 64, 66, 67, 68, 70 (platform parts) | fixed | Provided by ARC-07 (`StreamWorker`), ARC-08 (`AudibleSession`), ARC-05 (formats), ARC-12 (derived permissions), ARC-16 (PLT-42a), ARC-14 (assets), ARC-09 (`BackgroundTask`), ARC-19 (composites to apps), ARC-10 (pdf writer), ARC-04 (no per-app Patrol). App-side edits are the app authors'. |

## New maintainer questions in PLATFORM §9

Q9 supporter defaults (UX Q1, DECISIONS #3) · Q10 no card in meds (UX Q2) · Q11 pt-BR / es-419 (UX Q3, DECISIONS #6) ·
Q12 native-adapter coverage exclusion (SE Q1, DECISIONS #7) · Q13 gate paths and no nightly merge of them (SEC Q1,
DECISIONS #11) · Q14 release environments + Play account testing-only (SEC Q2, DECISIONS #11) · Q15 batched releases,
app under construction on kit `main` (ARC Q2, DECISIONS #10) · Q16 Play Billing data disclosure (SEC Q3) · Q17
federated-plugin 12-month rule for `file_selector` (author, from ARC-11). Q3 and Q8 reworded to fit the gates.
