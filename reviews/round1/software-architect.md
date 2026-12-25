# Software-architect review · round 1

Reviewer: software-architect (agents/software-architect.md). Read-only review of `specs/PLATFORM.md` (draft v2) and
the 20 app specs, against ENGINEERING.md, DECISIONS.md, DELIGHT.md (D23, D24, D33) and the maintainer's requirements
in `specs/_BRIEF.md` (maximum reuse; one library version set; easy roll-out of core updates). PLATFORM.md was
reviewed on its own merits, not as the authority.

Ids are numbered across this whole file (ARC-01 … ARC-71) so every id is unique for round 2.

Summary of counts

| Spec | blocker | major | minor | Verdict |
| --- | --- | --- | --- | --- |
| PLATFORM | 0 | 16 | 10 | approve with changes |
| units | 0 | 0 | 3 | approve |
| compass | 0 | 0 | 3 | approve |
| level | 0 | 0 | 2 | approve |
| magnifier | 0 | 0 | 2 | approve |
| qr | 0 | 0 | 3 | approve |
| sound-meter | 0 | 1 | 1 | approve with changes |
| interval-timer | 0 | 1 | 2 | approve with changes |
| focus-timer | 0 | 1 | 1 | approve with changes |
| metronome | 0 | 0 | 2 | approve |
| tuner | 0 | 0 | 2 | approve |
| white-noise | 0 | 0 | 2 | approve |
| voice-recorder | 0 | 0 | 2 | approve |
| image-resizer | 0 | 0 | 2 | approve |
| habits | 0 | 1 | 2 | approve with changes |
| steps | 0 | 0 | 2 | approve |
| water | 0 | 0 | 2 | approve |
| bill-split | 0 | 0 | 2 | approve |
| pdf-tools | 0 | 0 | 1 | approve |
| meds | 0 | 0 | 3 | approve |
| doc-scanner | 0 | 0 | 2 | approve |

Overall: the platform design is strong. One `kit` SHA per app, the workspace lock as the org version set, the
lock-copy check, managed files and a single caller workflow genuinely meet the maintainer's "same library versions,
easy roll-out" goal, and the layer rules are sound. What's missing is mostly the *operational* side of that design
(how a kit change is proven safe before it reaches 20 apps, how often it fans out, what the agent's dev tooling
versions are) and five shared seams that several app specs are about to build separately.

---

## Architecture review: PLATFORM · round 1
Spec: specs/PLATFORM.md

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-01 | major | §3.3 Rolling out an update | A kit change is only exercised against apps *after* it is released, by the fan-out PRs. A breaking or subtly wrong kit release therefore turns every built app's bump PR red at once, and "red → first item of the night" becomes several nights of repair while the current app stalls. Nothing checks consumers before merge (the profile's "upgrade path that needs manual work in every repo"). | Add a `downstream` job to `kit/.github/workflows/kit.yml`, required on kit PRs: matrix over `apps.yaml` + `app-template`; per entry `git clone` (read-only), `serenity_tool sync --kit $PR_SHA`, `flutter pub get`, `flutter analyze`, `flutter test` (no iOS, no emulator: ~3–5 min per app on ubuntu). A PR labelled `breaking` must ship the `serenity_tool migrate` codemod that makes this job green. Add it to PLT-15's "done when": "a kit PR that renames a used core API fails `downstream` until a codemod is added". |
| ARC-02 | major | §3.3, §8, §1 step 6 | Release cadence and the in-progress app are unspecified. 54 PLT items mostly land *during* app builds; ENGINEERING §11 says "add to serenity_ui first, then bump the pin". If each needed component means a kit release, every release fans out to every built app (including apps that don't use the changed package), each PR running ci + macOS build + emulator tests. By app 15 that is ~15 PRs × several releases a week, and GitHub Free orgs cap concurrent macOS jobs **(verify the current limit)**. §1 step 6 ("latest kit release") also conflicts with an app tracking unreleased kit main. | State three rules in §3.3 and ENGINEERING §13.2 (PLT-6): (1) the app under construction may `sync` to any green kit `main` SHA; it needs no release. (2) Kit releases (and fan-out) are batched: at most weekly, or when an app reaches RC, or for a fix a released app needs. (3) `serenity_tool affected --from <old> --to <new>` labels a fan-out PR `platform-noop` when the app's resolved lock entries, its dependency closure's `packages/*` paths and its managed files are unchanged; `app.yml` then skips `ios` and `integration` for that PR (`if: !contains(github.event.pull_request.labels.*.name, 'platform-noop')`). Replace "latest kit release" in step 6 with "the kit SHA in `apps.yaml` state, released or main for the in-progress app". |
| ARC-03 | major | §8 order of play; BACKLOG A4/A8 | The maintainer asked on Dec 24 for a test APK of the converter (BACKLOG A4, A8). In this plan the first `test-build` APK arrives at PLT-16, after the kit migration (PLT-1…PLT-15) and two maintainer steps (kit repo *and* the GitHub App). The App is only needed by PLT-15's fan-out. | Insert **PLT-3a** right after PLT-3: `build-android.yml` (throwaway signing) + `test-release.yml`, called from today's units on its current pins; done when units has a `test-build` APK. Split PLT-1 into PLT-1a (create `kit`, needed by PLT-2) and PLT-1b (GitHub App, needed by PLT-15). PLT-16 keeps the rest (size budget, iOS, integration, publish skeletons). Units Q1 then loses its urgency. |
| ARC-04 | major | §3.1–§3.2, §4 `integration-test.yml`, §6 | The version set covers runtime packages but not the dev tooling every app needs, so `serenity_tool check` as written goes red on day one: (a) ENGINEERING §2 has `very_good_analysis` "pinned in dev_dependencies" of each app, but the direct-dependency rule allows only Flutter SDK, `serenity_*` and `app_direct_dependencies`; (b) `integration_test` (SDK) brings hosted transitive packages through `flutter_driver` (e.g. `webdriver`, `sync_http`) that are absent from the kit lock unless some kit member depends on `integration_test` (none is listed) **(verify with a fixture app in PLT-4)**; (c) `patrol` is "per app with an ADR", yet notification-shade and permission-dialog tests are planned in habits (HAB-9), water (WTR-7), meds (MED-0/7) and the 13 permission apps, so it would be N separate ADRs and an unlisted package. | In §3.1: `serenity_test` depends on `integration_test` (and on `patrol` if adopted), so the kit lock resolves them. In `platform.yaml` add `app_direct_dev_dependencies: {very_good_analysis: all, integration_test: all, patrol: all}` and make the check read it. Record one org ADR for Patrol in kit (`docs/decisions/`), not per app; `integration-test.yml` gets input `runner: flutter \| patrol` (default from `serenity.yaml` `tests.runner`). PLT-4 fixture: a template-shaped app with `very_good_analysis` + `integration_test` passes `check`. |
| ARC-05 | major | §2.3 `serenity_time`, `serenity_notify`; §7.4 | Kit owns serialized formats that apps persist across process death and app updates, with no version field: `ClockSnapshot` (stored by interval-timer `intervaltimer.v1.run_snapshot`, focus-timer `focustimer.v1.snapshot`, white-noise timer) and `Recurrence.toJson` (stored in meds' `schedules.recurrence` column, water's reminder plan). A kit refactor of either silently breaks stored data in several apps, and app-level `MigrationHarness` fixtures can't see it (D23). | Every kit type with `toJson` writes `{"v": N, …}`; `fromJson` returns `Result<T>` and accepts every earlier `v`. Kit keeps frozen fixtures `packages/<pkg>/test/fixtures/formats/<Type>/v<N>.json` with a test that decodes all of them forever; a reader is never removed. CHANGELOG gets a "Format changes" heading. Add to PLT-32 and PLT-42 "done when". |
| ARC-06 | major | §2.3 core Storage; ENGINEERING §9 | `KeyValueStore` exposes raw get/set, so all 20 apps re-implement the same per-key work ENGINEERING §9 demands (prefix, version, parse, corrupt → default + log, one test per key), and the specs already diverge: `units.state.v1`, `tuner.v1.settings`, `intervaltimer.v1.*`, `vr.quality` (unversioned, not the app id), `ir.lastSpec` (version inside the JSON), `ds.*`, `pdf.stripInfo`, `qr.history.enabled`. | Add to core (PLT-9): `PrefKey<T>(String name, {required int version, required T fallback, required PrefCodec<T> codec, bool deviceLocal = false})` producing `<appKey>.<name>.v<version>` (`appKey` from `serenity.yaml` id), `T read(PrefKey<T>)` (corrupt/missing → fallback + `Log.warn`), `Future<Result<void>> write(PrefKey<T>, T)`; codecs `bool/int/double/string/enumByName/json(fromJson,toJson)`. `serenity_test`: `expectPrefKeyContract(key, samples, corrupt: […])` replaces hand-written per-key tests. `serenity_tool policy`: no string-literal keys passed to `KeyValueStore` in app `lib/`. |
| ARC-07 | major | §2.3 (missing seam) | Three apps design their own long-lived worker isolate over a frame stream: sound-meter (measurement isolate, `SendPort`), tuner (`analysis_isolate.dart`, `TransferableTypedData`), doc-scanner (`EdgeWorker`, drops frames when busy). Same spawn/handshake/transfer/back-pressure/dispose/error code three times (copy-paste of non-trivial code between app repos). | Add to core (pure Dart, `dart:isolate`), landing with PLT-28 before sound-meter: `StreamWorker<I, O>` — `static Future<Result<StreamWorker<I, O>>> spawn(WorkerStep<I, O> Function() factory, {Backpressure policy = Backpressure.dropWhileBusy})`, `void push(I input)` (transfers `TypedData` with `TransferableTypedData`), `Stream<O> get results`, `Stream<WorkerError> get errors`, `void reset()`, `Future<void> dispose()`; `abstract interface class WorkerStep<I, O> { O? process(I input); void reset(); }`. `testing.dart`: `InlineStreamWorker` runs the step synchronously for VM tests. |
| ARC-08 | major | §2.3 `serenity_audio`, §7.2 | interval-timer (`RunController`), metronome (`PlayerController`) and white-noise (`PlayerController`) each orchestrate the same audible background session: `keepAlive`, `BackgroundPlayback.start/update/stop`, mapping `controlEvents`, pausing/resuming on `AudioInterruption.shouldResume`, `ScreenAwake`, a stop fade. The §7.2 rule "renders only while a session with audible output runs" is store-review-sensitive (App Review 2.5.4) and would live in three copies. | Add to `serenity_audio` in PLT-31: `AudibleSession` — `Future<Result<void>> start(MediaInfo info, {required Set<MediaControl> controls, bool keepAlive = false, Listenable? keepScreenOnWhile})`, `Future<void> update(MediaInfo)`, `Stream<SessionEvent> get events` (`play`, `pause`, `next`, `previous`, `stop`, `interrupted`, `resumable`), `Future<void> stop({Duration fade = Duration.zero})`. It is the only caller of `keepAlive` and `BackgroundPlayback`, so §7.2 is enforced in one place. App controllers keep only domain planning (cue plan, click plan, layers). |
| ARC-09 | major | §2.3 "Background write path" | habits, water and meds each write `background/entrypoints.dart`: `@pragma('vm:entry-point')`, binding and plugin-registrant init, `installErrorHandlers`, building dependencies, `open(background: true)`, the write use case, `reconcile`, widget refresh, close. Getting the init order wrong fails silently in a headless engine, which is exactly the bug class to fix once. | Add to core in PLT-44: `BackgroundTask.run<D>({required Future<D> Function() buildDeps, required Future<void> Function(D deps) body, Duration timeout = const Duration(seconds: 20)})` (ensures `DartPluginRegistrant.ensureInitialized()`, error handlers, `Log`, timeout, disposal). `serenity_notify.registerBackgroundHandler` / `registerSystemChangeHandler` and `HomeWidgetBridge.registerActionHandler` take a callback that runs inside it. `serenity_tool sync` generates `lib/background/entrypoints.dart` when `notify.system_changes` or `homewidget` is set, so each app only supplies `buildDeps` and the use case. |
| ARC-10 | major | §2.2, §2.3 `serenity_pdf`, `app_direct_dependencies` | Two PDF stacks: PDFium (`pdfrx_engine` + `pdfium_flutter`, native binaries downloaded at build time) in `serenity_pdf`, and `pdf` (nfet.net, pure Dart) app-direct in meds. doc-scanner depends on `serenity_pdf` only to build PDFs from its own JPEGs, so it inherits the PDFium native library per ABI and the build-time download (native code can't be tree-shaken) against the D11 15 MB ceiling **(measure PDFium .so size in PLT-49)**. | Reshape: `serenity_pdf` = writer on `pdf` (pure Dart): `imagesToPdf` (JPEG bytes embedded as-is, no re-encode **(verify in PLT-49)**), `PageLayout`, `PageSizeDefaults`, `PdfReportBuilder`. Users: doc-scanner, meds, pdf-tools (images → PDF) = 3. The PDFium engine (`open`, `render`, `composeToFile`, `stampStrokes`, `rasterCompress`) has one user, so per §2's own rule it lives in pdf-tools behind the same `PdfEngine` interface (moves to a `serenity_pdfium` package only when a second reader appears). Remove `pdf: [meds]` from `app_direct_dependencies`. doc-scanner reorders by rebuilding from page JPEGs. |
| ARC-11 | major | §2.2 | No plugin risk register. Kit wraps plugins that most apps depend on without naming bus factor or an exit plan: `flutter_soloud` (6 apps, one maintainer, C++ via FFI), `audio_service` + `audio_session` (last release 2026-06-29, so they fail §13.1's 12-month rule in June 2027 — the spec flags this only for `just_audio`), `receive_sharing_intent` (2026-06-24, same), `record`, `flutter_zxing` (exit plan only in qr's spec), `home_widget`, `gal`, `flutter_timezone`, `pdfrx_engine`. And `file_selector` 1.1.0 (2025-11-21) already fails the 12-month rule today, although §2.2's header says "all checked against ENGINEERING §13.1". | Add columns to §2.2: `maintainers`, `12-month date`, `exit plan` (fork into the org / replace with X / write natively, ~N lines). Add `serenity_tool deps-health` (reads pub.dev metadata in a scheduled kit workflow, warns at 10 months, opens an issue at 11) to PLT-54. For `file_selector`: either amend §13.1 in PLT-6 ("for federated first-party plugins, a release of the implementation package in use counts") with the dates of `file_selector_android/ios`, or implement `DocumentPicker` natively alongside `FileSaver`'s planned ~120 lines (same platform APIs). |
| ARC-12 | major | §6 `serenity.yaml`, §3.2, ENGINEERING §13.4 | `serenity.yaml` is meant to be the single contract, but permissions are both declared and derived. App specs list `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `WAKE_LOCK` (interval-timer, metronome, white-noise), `RECEIVE_BOOT_COMPLETED` (habits, water, meds, steps), `USE_EXACT_ALARM`/`SCHEDULE_EXACT_ALARM` (focus-timer, meds) *and* set the keys that generate them (`audio.background`, `foreground_services`, `notify.system_changes`, `exact_alarm`); `ios.background_modes: [audio]` repeats `audio.background: true`. focus-timer's flat list can't express the `max_sdk: 32` that `exact_alarm: use` needs. With "release permissions = serenity.yaml exactly", two sources drift. | Define in §6: `permissions.android/ios` list only permissions not implied by other keys. Add a derivation table (`audio.background` → FGS + FGS_MEDIA_PLAYBACK + WAKE_LOCK + iOS `audio`; `foreground_services: [x]` → FGS + FGS_X; `notify.system_changes` → RECEIVE_BOOT_COMPLETED; `exact_alarm: use` → USE_EXACT_ALARM + SCHEDULE_EXACT_ALARM max_sdk 32; `schedule` → SCHEDULE_EXACT_ALARM; `local_auth` allowlisted → USE_BIOMETRIC). `serenity_tool check` computes the effective set, compares it with aapt2 output, and fails when a derived permission is also declared or `background_modes` duplicates `audio.background`. `docs/store-answers.md` permission table is generated from the effective set. |
| ARC-13 | major | §2.3, §6 managed iOS files | Capability packages bundle several plugins, so apps compile iOS code for protected APIs they don't use: `audio_session`'s microphone code in interval-timer, metronome, white-noise and focus-timer (its README tells apps without a mic to set `AUDIO_SESSION_MICROPHONE=0` to avoid App Store rejection **(verify for 0.2.4 and under SwiftPM)**); `gal` (Photos add) in every `serenity_files` app, including magnifier which only picks photos. A missing purpose string for a linked API can fail App Store processing (ITMS-90683) **(verify)**. | Express per-plugin iOS compile switches as data: `serenity_tool sync` derives them from `serenity.yaml` permissions (no `NSMicrophoneUsageDescription` → `AUDIO_SESSION_MICROPHONE=0`; no `NSPhotoLibraryAddUsageDescription` → `gal` excluded or its usage key required), writes them into the managed Podfile/SwiftPM settings, and `build-ios.yml` checks the built binary's linked frameworks against Info.plist usage keys. Add to PLT-30/PLT-31 and PLT-26 "done when"; final confirmation is the first TestFlight upload after the Apple account (Q4). |
| ARC-14 | major | §6, §7 (missing), ENGINEERING §13.3 | Third-party assets with licences ship in at least five places, each with its own log: kit (Lucide, generated `SerenitySounds`), tuner (`testing/fixtures/SOURCES.md`), white-noise (`SOUNDS.yaml` + `tool/sounds/check.dart`), pdf-tools (3 OFL fonts), meds (Noto Sans). ENGINEERING §13.3's licence check covers packages only, and NOTICE credits are hand-edited. | One schema and one check: `assets/ASSETS.yaml` (`path`, `sha256`, `licence` (§13.3 allowlist), `author`, `source_url`, `checked_on`, optional `processing`) and `serenity_tool assets` run by `serenity_tool check`: every file under `assets/` and `testing/fixtures/` that isn't generated has an entry, hashes match, licences are allowed, and the NOTICE "Third-party assets" block is a managed section regenerated from the manifest. white-noise keeps only its processing README. Lands with PLT-12 (Lucide is the first user). |
| ARC-15 | major | §4 `ci.yml kind: kit`, §8 done-when columns | Kit carries native Kotlin/Swift in about nine packages (sensors, mic remux/trim, files SAF and free space, notify receivers + headless engine, core `deviceLocal`, homewidget, audio TTS, camera glue, permissions), but kit CI runs only `flutter test`. PLT done-whens rely on manual device checks or one-off emulator tests that nobody re-runs, so each monthly Flutter/AGP/Kotlin bump (PLT-54) re-risks code that 3–10 apps share, with no regression signal. | `kit/catalog` gets `integration_test/` suites run through `integration-test.yml` on kit PRs that touch `packages/*/android/**` or `packages/*/ios/**` (path filter) and in every PLT-54 release: ADTS remux and WAV repair fixtures, tz-change and reboot reconcile (adb), background-isolate DB write, `deviceLocal` backup exclusion (`bmgr`), SAF save (Patrol, per ARC-04). Add an iOS simulator job for the Swift parts that can run there. What stays manual (heading accuracy, mic level) is listed in `kit/docs/device-checks.md` and run once per kit minor. |
| ARC-16 | major | §8 PLT-42 placement | `DayKey`/`DailySeries`/`SeriesStats`/`PeriodWindow` land at PLT-42 (before habits, app 14), but focus-timer (app 8) needs per-day and per-week stats and so specs its own `StatsCalculator` with a different day rule (`utc_offset_min` at start, versus `DayKey` local date in habits, steps and water): the duplication the brief forbids, caused by build order. | Split PLT-42: **PLT-42a** (days: `DayKey`, `DailySeries`, `SeriesStats`, `PeriodWindow`) moves next to PLT-35, before FOC-2; **PLT-42b** (`Recurrence`) stays before habits. Optionally move `HistoryView` (PLT-46) to before FOC-7 too, if focus-timer's Week view adopts it. |
| ARC-17 | minor | §2.3 names | Public-name clashes that force import prefixes in apps: `Precision` exists in `serenity_text` (`SignificantFormatter`) and in `serenity_notify` (`scheduleAt`); focus-timer, habits, water and meds import both. `Orientation` in `serenity_sensors` clashes with Flutter's widgets `Orientation`, which compass and level also import. | Rename to `DisplayPrecision` and `DeliveryPrecision`, and `Orientation` → `TiltReading` (not `DeviceOrientation`, which Flutter services also exports). PLT-4 adds a policy check: no kit public type name equals one exported by `package:flutter/widgets.dart` or by another kit package. |
| ARC-18 | minor | §2.3 core "Supporter", §5 W1 | `SupportCard` is listed in core ("`SupportCard` UI") and in `serenity_ui` W1. Unclear owner. | `serenity_ui` owns the presentational `SupportCard({required String price, required VoidCallback onSupport, onRate, onDismiss})`; core owns `SupportPromptPolicy` and a `SupportPromptSlot` widget that decides when to show it. |
| ARC-19 | minor | §5 waves vs "single-app visuals stay in the app" | Several design-system components have one named user, contradicting §5's own rule and costing 8 goldens + tablet + RTL each in kit CI plus kit-release coupling for app tweaks: `CentsMeter` (tuner), `MixerTile` (white-noise), `TapTempoButton` (metronome), `RecordButton` and `WaveformView` (voice-recorder), `QuadEditor` (doc-scanner), `MoneyField` and `PersonChip` (bill-split). | State the rule: `serenity_ui` holds domain-free primitives and components with 2+ named users; a single-app composite lives in the app's `lib/ui/core/`, built only from `serenity_ui` primitives (ENGINEERING §3 already allows `ui/core/`). Move the eight to their apps unless a second user is named; keep their primitives (`ArcGauge`, `DraggableHandle`, `NudgePad`, `SerenityChip`, `LevelBars`) in kit. Clarify ENGINEERING §11's "missing component" wording in PLT-6. |
| ARC-20 | minor | §1 dependency layers | `serenity_permissions` is listed as a capability package, yet layer 4 lets every capability package import it. It's really its own layer. | Make it layer 3.5 "platform services" in §1 and in `serenity_tool policy`: imports core/ui/foundation only; capability packages may import it; it imports no capability. |
| ARC-21 | minor | §4 `app.yml` | `publish-play` and `publish-ios` have no `needs:`, so a manual publish can start without CI and builds having passed in that run. | Add `needs: [ci, android, ios, integration]` to both publish jobs. |
| ARC-22 | minor | §4 `integration-test.yml` | Inputs take `locales` from `serenity.yaml`, but D33 (pseudo-locale run with +40% text and RTL mirror) is planned in every app spec (units §8.8, CMP-11, LVL-12, …) and has no workflow input. | Add input `pseudo-locales` (default `[en-XA, ar-XB]`) run on every app; screenshots for them are artifacts but not store screenshots. |
| ARC-23 | minor | §10 gh commands, §3.3 `apps.yaml` | §10 says it's "safe to run" all 19 `gh repo create` commands now. Repos from today's template then receive fan-out PRs and run CI for months before any work starts. | `apps.yaml` lists only repos where `new-app` has merged (`serenity.yaml` present, `kind: app`); `serenity_tool new-app` adds the line in kit through the bot. Recommend creating each repo when its app starts. |
| ARC-24 | minor | §3.3 Dependabot | Dependabot on a pub workspace is unverified, and an upgrade the nightly agent can't gate through `downstream` (ARC-01) is risky anyway. | Make the scheduled kit job (`dart pub outdated --json` → one grouped PR with the bot token, gated by ARC-01's `downstream`) the plan; Dependabot only for `github-actions` in kit and workflows. |
| ARC-25 | minor | §1, PLT-2, PLT-6 | Hard-to-reverse platform decisions (kit monorepo, lockstep version, lock-copy versioning, foundation layer, native sensors, background engine path) get one-line DECISIONS entries but no ADRs in kit, so a fresh agent can't see the alternatives and reasons. | PLT-2 creates `kit/docs/decisions/0001…0006` for those six; DECISIONS lines link to them. |
| ARC-26 | minor | §1 foundation | `serenity_time` and `serenity_text` are both pure Dart on the same layer and move in lockstep; two packages add a pubspec, CHANGELOG section and coverage job for no dependency benefit, while other pure helpers (`UndoableList`, the pure parts of `JobRunner`) are placed in core, against §2's own "keep core lean" rule. | Optional: merge into one `serenity_base` with `src/time`, `src/text`, `src/collections` (`UndoableList`), exported from one library. If kept separate, move `UndoableList` to a foundation package anyway. |

### Declined to judge
- GitHub App permission scope (Contents/PRs/Workflows write on all repos) — security lane.
- Whether `SegmentClock` should be streams or `ChangeNotifier`, and `Command` shapes — software-engineer lane.
- Supporter prompt rules and wording — ux-expert and maintainer.
- Exact-alarm and FGS Play policy readings (§7.1, §7.2) — security/critic lanes; the architecture (data in `serenity.yaml`) is fine.
- Lockstep versioning making a breaking change in one package a minor bump for all apps — accepted trade-off: one SHA, no skew, and ARC-01/ARC-02 contain the cost.
- `KeyValueStore.deviceLocal` adding ~15 lines of Swift to core (core becomes a native plugin for every app) — small and justified; no cheaper backup-excluded store exists on iOS.

### Questions for the maintainer
- Q1: Ship the converter test APK from the current repos first (ARC-03), before the `kit` migration and the GitHub App are done? Recommended: yes; it is your Dec 24 request and costs one workflow PR that the migration reuses.
- Q2: Batch shared-platform releases (at most weekly, or when an app reaches its release candidate) instead of releasing after every platform change (ARC-02)? Recommended: yes; it keeps bump PRs and CI runs across 20 apps manageable, and the app being built can still use the newest shared code.

Verdict: approve with changes

---

## Architecture review: units · round 1
Spec: specs/units.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-27 | minor | §8.1 tree | `domain/conversion/number_parser.dart` and `number_formatter.dart` are still in the app tree, although §8.5, UNT-4 and UNT-8 use `serenity_text` `LocaleNumberParser`/`SignificantFormatter`. An agent following the tree writes a second parser. | Remove both from the tree; if units needs unit-suffix handling ("5 km"), call it `unit_input_splitter.dart` and have it delegate the number to `LocaleNumberParser`. |
| ARC-28 | minor | §8.1 `domain/models/precision.dart` | Clashes with kit's `Precision` (see ARC-17) and duplicates the setting's value type. | Use the kit type (renamed `DisplayPrecision`) for the formatter, and call the app's persisted choice `PrecisionSetting`. |
| ARC-29 | minor | §8.2, §8.5, backlog mapping | Stale references: `BigReadout` listed under W2 (now W1), `SupportCard` listed under both core and ui (ARC-18), B5 "accent folding in core" (now `serenity_text`). | Update the three references in round 2. |

### Declined to judge
- Unit catalog factors and the "Read as" hint — software-engineer/ux lanes.
- Q1 (ship on old pins) — superseded by PLATFORM ARC-03.

### Questions for the maintainer
- none

Verdict: approve

---

## Architecture review: compass · round 1
Spec: specs/compass.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-30 | minor | §8.2 | `BigReadout` listed in W2; it moved to W1. | Fix the reference. |
| ARC-31 | minor | §9 WMM expiry | WMM2025 expires 2029-12-31 and the refresh is only "a plan item in the 2029 roadmap": a forgettable, years-away manual task. | Add `WmmModel.validUntil` and a unit test that fails when `DateTime.now()` is within 6 months of it (CI turns red in mid-2029 on its own); add a dated BACKLOG line "2029-06: ship WMM2030". |
| ARC-32 | minor | §8.4, §8.5 | `SerenityPermission.locationApproximate` is "compiled in only for compass", but the spec doesn't say how other apps avoid linking location code (permission_handler iOS switches). | Rely on PLATFORM ARC-13: sync derives the permission_handler location switch from `serenity.yaml` `ios: [NSLocationWhenInUseUsageDescription]`; say so in §8.4. |

### Declined to judge
- Location-once product choice (Q1) — maintainer/ux.
- WMM port correctness — software-engineer lane.

### Questions for the maintainer
- none

Verdict: approve

---

## Architecture review: level · round 1
Spec: specs/level.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-33 | minor | §8.4 | Says `SerenityNavigationBar` is "Not in PLATFORM §5 today"; it is (W2, PLT-19). | Remove the stale line. |
| ARC-34 | minor | §10 LVL-2 / LVL-11 | Calibration keys are first written to the normal store, then moved to `KeyValueStore.deviceLocal` in LVL-11: a pre-release key migration for no reason. PLT-20 has no dependency on level work. | Schedule PLT-20 before LVL-2, write calibration and ruler scale through `PrefKey(deviceLocal: true)` (ARC-06) from the start, drop LVL-11 and keep its restore test in LVL-5. |

### Declined to judge
- "Three apps in a trench coat" scope question — critic/ux.

### Questions for the maintainer
- none

Verdict: approve

---

## Architecture review: magnifier · round 1
Spec: specs/magnifier.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-35 | minor | §8.1, Q2 | Plan is to write the colour-matrix loop in the app now and switch to `serenity_image` later. That switch would add `flutter_image_compress` (native) and `image` to magnifier for a ~60-line pure loop. | Answer Q2 as "keep it in the app permanently"; no later migration item. (A tiny pure function doesn't justify a capability dependency.) |
| ARC-36 | minor | §8.4 | `ShareService.shareFile(bytes, mimeType, name)` differs from PLATFORM's `shareFile(ShareFile)`. | Use `ShareFile(bytes: …, mime: …, name: …)`. |

### Declined to judge
- iOS 4.2 risk and Android-first (Q1) — critic/maintainer.

### Questions for the maintainer
- none

Verdict: approve

---

## Architecture review: qr · round 1
Spec: specs/qr.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-37 | minor | §8.1 `BarcodeEngine` | Wraps kit `BarcodeReader`/`BarcodeWriter`, which are already interfaces with fakes in `testing.dart`: a pass-through layer. | Delete `BarcodeEngine`; `ScanRepository` and `CodeImageRepository` take the kit interfaces directly. |
| ARC-38 | minor | §8.1 `Payload` | Re-declares 10 of kit's `BarcodeContent` sealed types plus Pix and Product, so the two hierarchies will drift as kit evolves. | `sealed class Payload` = `KitPayload(BarcodeContent content)` \| `PixPayload` \| `ProductPayload`; `PayloadClassifier` only upgrades `Text`/`Url` content to Pix or Product. |
| ARC-39 | minor | §8.1, §8.7 | Keys `qr.pendingResult`, `qr.history.enabled`, `qr.beep`, `qr.vibrate`, `qr.rareFormats` are unversioned (ENGINEERING §9); `BarcodeEngine.read(PixelBuffer.luminance)` uses a pre-round-2 type name. | Use `PrefKey` (ARC-06) with `v1`; replace `PixelBuffer` with `LumaFrame`. |

### Declined to judge
- Link-warning rules and copy — security/ux lanes.
- First-launch camera dialog (Q1) — ux/maintainer.

### Questions for the maintainer
- none

Verdict: approve

---

## Architecture review: sound-meter · round 1
Spec: specs/sound-meter.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-40 | major | §8.1 pipeline | sound-meter is the first of three apps (with tuner and doc-scanner) to design a long-lived worker isolate with `SendPort` plumbing; as written each app writes its own. | Specify the meter on kit `StreamWorker<PcmFrame, LevelReading>` (PLATFORM ARC-07), landing with PLT-28; the app supplies a `WorkerStep` holding the weighting filter, time weighting and Leq accumulator. |
| ARC-41 | minor | §10 SND-11 | Offset is written to the normal store and moved to `deviceLocal` later (same as level). | Write `sound.offset.v1` with `PrefKey(deviceLocal: true)` in SND-4; drop SND-11 (PLT-20 lands long before). |

### Declined to judge
- CDD-based default offset and iOS measurement — software-engineer/critic lanes.

### Questions for the maintainer
- none

Verdict: approve with changes

---

## Architecture review: interval-timer · round 1
Spec: specs/interval-timer.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-42 | major | §8.1 `RunController` | It orchestrates `keepAlive`, `BackgroundPlayback`, control events, interruptions and `ScreenAwake`: exactly what metronome and white-noise also do. As the first user, this spec should define the shared piece in kit (as it did for `SegmentClock` and `CueScheduler`), not in the app. | Move that part to `serenity_audio` `AudibleSession` (PLATFORM ARC-08) in PLT-31; `RunController` keeps clock, cue planning and snapshots, and calls `session.start/update/stop`. Add `AudibleSession` to §8.3. |
| ARC-43 | minor | §8.6 | `intervaltimer.v1.run_snapshot` stores kit `ClockSnapshot` JSON raw. | Store `{"v":1,"clock":<ClockSnapshot v-tagged JSON>,"workoutId":…}` and add the snapshot to the `MigrationHarness` fixtures (PLATFORM ARC-05). |
| ARC-44 | minor | §8.5 `serenity.yaml` | Lists FGS/WAKE_LOCK permissions and `ios.background_modes` that `audio.background: true` already implies. | Keep `audio: {background: true, speech: true}` and drop the derived entries (PLATFORM ARC-12). |

### Declined to judge
- iOS background-audio review risk (R1) — critic/security lanes.

### Questions for the maintainer
- none

Verdict: approve with changes

---

## Architecture review: focus-timer · round 1
Spec: specs/focus-timer.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-45 | major | §8.1 `StatsCalculator`, §8.5 `sessions.utc_offset_min` | Re-implements local-day bucketing that `serenity_time` provides, with a different rule (UTC offset at start) from habits, steps and water (`DayKey` local date): two definitions of "a day" in one portfolio, and stats code that HistoryView-based apps won't share. | Add `day TEXT NOT NULL` (`DayKey.toIso()` at start) to `sessions`, drop `utc_offset_min`, compute Today/Week/by-label with `DailySeries`/`SeriesStats`/`PeriodWindow`; depend on PLT-42a before FOC-2 (PLATFORM ARC-16). Consider `HistoryView` for the Week view. |
| ARC-46 | minor | §8.4 `serenity.yaml` | Lists `USE_EXACT_ALARM`, `SCHEDULE_EXACT_ALARM` flat, while `exact_alarm: use` derives them with `max_sdk: 32`. | Drop them from `permissions.android` (PLATFORM ARC-12). |

### Declined to judge
- Alert planner staying in the app — agreed (one user).

### Questions for the maintainer
- none

Verdict: approve with changes

---

## Architecture review: metronome · round 1
Spec: specs/metronome.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-47 | minor | §8.1 `PlayerController` | Re-does the background-session orchestration. | Use `AudibleSession` (PLATFORM ARC-08); keep `ClickPlanner`/`TempoMap`/`CueScheduler` wiring in the app. |
| ARC-48 | minor | §8.4 `serenity.yaml` | Derived permissions declared (as interval-timer). | Drop them (PLATFORM ARC-12). |

### Declined to judge
- Timing design and drift tests — software-engineer lane.

### Questions for the maintainer
- none

Verdict: approve

---

## Architecture review: tuner · round 1
Spec: specs/tuner.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-49 | minor | §8.1 `analysis_isolate.dart` | Second app with its own long-lived worker isolate. | Use kit `StreamWorker<Float32List, PitchReading>` (PLATFORM ARC-07, ARC-40). |
| ARC-50 | minor | §8.6 | Keys `tuner.v1.settings` put the version before the name, unlike ENGINEERING §9's examples and units (`units.state.v1`). | Use `PrefKey('settings', version: 1)` → `tuner.settings.v1` (ARC-06). |

### Declined to judge
- FFT staying in the app — agreed until a second user.

### Questions for the maintainer
- none

Verdict: approve

---

## Architecture review: white-noise · round 1
Spec: specs/white-noise.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-51 | minor | §8.5 `tool/sounds/check.dart` | An app-specific licence/hash check for assets that four other repos also need. | Express `SOUNDS.yaml` in the shared `assets/ASSETS.yaml` schema with `processing` and loop-frame fields as app extras, checked by `serenity_tool assets` (PLATFORM ARC-14); keep `tool/sounds/README.md` for processing steps. |
| ARC-52 | minor | §8.1 `PlayerController`, §8.4 `serenity.yaml` | Background-session orchestration and derived permissions, as metronome. | Use `AudibleSession.stop(fade:)` for the sleep-timer fade (ARC-08); drop derived permissions (ARC-12). |

### Declined to judge
- Sound sourcing and licence policy — security/critic lanes.

### Questions for the maintainer
- none

Verdict: approve

---

## Architecture review: voice-recorder · round 1
Spec: specs/voice-recorder.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-53 | minor | §8.6 | Keys `vr.quality`, `vr.noiseReduction`, … use an abbreviation instead of the app id and no version (ENGINEERING §9). | `PrefKey` (ARC-06) → `voicerecorder.quality.v1`. |
| ARC-54 | minor | §8.3, §8.5 | The portfolio ends up with three Android FGS mechanisms (audio_service for media, `flutter_foreground_task` for the mic, native Kotlin for steps' `health` type); the spec doesn't record why, or the exit plan for the single-maintainer app-direct plugin. | ADR `0003-microphone-fgs.md`: why not native like steps, and the fallback (a ~150-line native `microphone` FGS following steps' service pattern). Add the plugin to PLATFORM's risk register (ARC-11). |

### Declined to judge
- Crash-safe ADTS design and VR-0 outcome — software-engineer lane.

### Questions for the maintainer
- none

Verdict: approve

---

## Architecture review: image-resizer · round 1
Spec: specs/image-resizer.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-55 | minor | §8.1 `planning/TargetSizeSearch` | Listed in the app's domain, contradicting §8.4 and PLT-41 (kit `serenity_image`). | Remove it from the app tree; `SizePlanner` calls kit `estimateSize`/`resize(targetBytes:)`. |
| ARC-56 | minor | §8.6 | Keys `ir.*` abbreviate the app id and put the version inside the JSON. | `PrefKey` (ARC-06) → `imageresizer.lastSpec.v1`, etc. |

### Declined to judge
- Metadata strip completeness — security lane.

### Questions for the maintainer
- none

Verdict: approve

---

## Architecture review: habits · round 1
Spec: specs/habits.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-57 | major | §8.1 `background/entrypoints.dart`, §8.3 item 4 | First of three apps (water, meds) to write the headless-engine bootstrap; as specified each app writes it. | Specify kit `BackgroundTask.run` (PLATFORM ARC-09) in HAB-0/PLT-44 and a sync-generated `lib/background/entrypoints.dart`; habits supplies only `buildDeps` and `ToggleToday`/`LogValue`. |
| ARC-58 | minor | §8.5 `habits.schedule` JSON | Duplicates kit `Recurrence` shapes (daily/weekdays/perWeek/everyN) in an app-owned JSON with no `v`; water and meds will need "is due on day d" too. | Store kit `Recurrence` JSON (v-tagged per ARC-05) without times, and add `bool isDue(DayKey d)` to `Recurrence` in PLT-42b so `DueCalculator` is a thin app rule. If you keep app JSON, add `"v":1`. |
| ARC-59 | minor | §8.8 `serenity.yaml` | `RECEIVE_BOOT_COMPLETED` declared while `notify.system_changes: true` derives it. | Drop it (ARC-12). |

### Declined to judge
- Streak rule and guilt-free copy — ux lane.

### Questions for the maintainer
- none

Verdict: approve with changes

---

## Architecture review: steps · round 1
Spec: specs/steps.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-60 | minor | §8.6 `serenity.yaml` | `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_HEALTH` and `RECEIVE_BOOT_COMPLETED` declared while `foreground_services: [health]` and `components` derive them. | Keep only `ACTIVITY_RECOGNITION`, `POST_NOTIFICATIONS` and `NSMotionUsageDescription` (ARC-12). |
| ARC-61 | minor | §8.2 native journal | `files/step_hours.jsonl` is a format written by Kotlin and read by Dart across app updates, with no version. | Add `"v":1` to each line (or a header line), and a Dart fixture test per version (D23). |

### Declined to judge
- The `health` FGS exception and Play declarations — critic/security lanes; architecturally it's expressed as data, which is right.

### Questions for the maintainer
- none

Verdict: approve

---

## Architecture review: water · round 1
Spec: specs/water.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-62 | minor | §8.1 `background/` | Headless bootstrap again. | Use `BackgroundTask.run` (ARC-09, ARC-57). |
| ARC-63 | minor | §8.6 `serenity.yaml` | `RECEIVE_BOOT_COMPLETED` derived and declared. | Drop it (ARC-12). |

### Declined to judge
- Reminder horizon on iOS — software-engineer lane.

### Questions for the maintainer
- none

Verdict: approve

---

## Architecture review: bill-split · round 1
Spec: specs/bill-split.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-64 | minor | §8.2, PLT-48 | `MoneyField` and `PersonChip` have one user but go into `serenity_ui`. | Build them in `lib/ui/core/` from `SerenityChip`/`NumberField` (ARC-19); keep `QuickAddChips` in kit (water also uses it). |
| ARC-65 | minor | §8.2, §8.7 | Live QR scanning of group codes pulls `serenity_camera`, `serenity_barcode` and `serenity_permissions` (CameraX + zxing-cpp native, CAMERA permission) into a bill splitter for a secondary feature: the app's biggest size and permission cost. | Consider scan-from-photo only for 1.0 (`PhotoPicker` + `BarcodeReader.decodeImage`, no camera, no permission), keeping live scan for 1.1 if asked; measure the size difference in BSP-1. (Product call stays with ux/critic.) |

### Declined to judge
- Group code format, merge rule, decoder limits — security/software-engineer lanes.

### Questions for the maintainer
- none

Verdict: approve

---

## Architecture review: pdf-tools · round 1
Spec: specs/pdf-tools.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-66 | minor | §8.2, §8.4 | Uses the round-1 name `fromJpegs`; and under PLATFORM ARC-10 the PDFium engine (open/render/compose/stamp/compress) has one user and belongs to this app. | Rename to `imagesToPdf` from kit's `serenity_pdf` writer; host `PdfiumEngine implements PdfEngine` in `lib/data/services/` with the PLT-49/51 work as app items, still never importing pdfrx types outside that file. |

### Declined to judge
- Signature honesty notices — ux/critic lanes.

### Questions for the maintainer
- none

Verdict: approve

---

## Architecture review: meds · round 1
Spec: specs/meds.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-67 | minor | §8.5, §8.6 | `pdf` is app-direct here and wanted by doc-scanner and pdf-tools too (PLATFORM ARC-10). | Use kit `serenity_pdf` `PdfReportBuilder`; remove the `pdf: [meds]` allowlist line. |
| ARC-68 | minor | §8.2 Tests | Proposes a meds-only Patrol ADR, though habits and water need the same notification-shade tests. | Use the org-wide Patrol decision and `runner: patrol` input (PLATFORM ARC-04). |
| ARC-69 | minor | §8.1 `background/` | Headless bootstrap again. | Use `BackgroundTask.run` (ARC-09). |

### Declined to judge
- Reliability protocol, exact alarms, app lock — software-engineer/security lanes.

### Questions for the maintainer
- none

Verdict: approve

---

## Architecture review: doc-scanner · round 1
Spec: specs/doc-scanner.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-70 | minor | §8.1 `EdgeWorker` | Third long-lived worker isolate. | Use kit `StreamWorker<LumaFrame, QuadCandidate?>` with `Backpressure.dropWhileBusy` (ARC-07). |
| ARC-71 | minor | §8.1 PDF, §8.2 `composeToFile` | Pulls PDFium only to build PDFs from its own JPEGs (and to reorder them). | Use the `pdf`-based `serenity_pdf.imagesToPdf` (ARC-10); reorder rebuilds from the page JPEGs, which are embedded without re-encoding. doc-scanner then ships no PDFium binary. |

### Declined to judge
- Dart edge detector vs OpenCV — software-engineer lane; the fallback ADR is right.

### Questions for the maintainer
- none

Verdict: approve

---

## Cross-app review · round 1

### 1. Duplication that should move to kit (or stay put)

| Need | Apps | Decision | Finding |
| --- | --- | --- | --- |
| Long-lived worker isolate over a stream | sound-meter, tuner, doc-scanner | → core `StreamWorker<I, O>` (PLT-28) | ARC-07, ARC-40, ARC-49, ARC-70 |
| Audible background session (keepAlive, media session, interruptions, wake) | interval-timer, metronome, white-noise | → `serenity_audio` `AudibleSession` (PLT-31) | ARC-08, ARC-42, ARC-47, ARC-52 |
| Headless background entrypoint bootstrap | habits, water, meds | → core `BackgroundTask.run` + generated entrypoints file (PLT-44) | ARC-09, ARC-57, ARC-62, ARC-69 |
| Typed, versioned preference keys with fallback | all 20 | → core `PrefKey<T>` (PLT-9) | ARC-06 |
| Asset licence manifest and NOTICE block | kit, tuner, white-noise, pdf-tools, meds | → `serenity_tool assets` (PLT-12) | ARC-14, ARC-51 |
| Local-day statistics | focus-timer + habits, steps, water, meds | → `serenity_time` days, moved earlier (PLT-42a) | ARC-16, ARC-45 |
| Text/image PDF writing | meds, doc-scanner, pdf-tools | → `serenity_pdf` on `pdf`; PDFium to pdf-tools | ARC-10, ARC-66, ARC-67, ARC-71 |
| Schedule "is due on day" | habits (water, meds similar) | → `Recurrence.isDue` (PLT-42b) | ARC-58 |
| Org-wide Patrol runner | habits, water, meds, permission apps | → one kit ADR + workflow input | ARC-04, ARC-68 |

Correctly kept in the app (one user, small, or domain): WMM model (compass), screen-density channel (level), Quick
Settings tile (magnifier), native Wi-Fi/contact/event actions and Pix parser (qr), weighting filters (sound-meter),
FFT and MPM (tuner), noise generator (white-noise), click/tempo planning (metronome), timeline alert plan
(focus-timer), base45 and money math (bill-split), signature pad (pdf-tools), app lock and recents hiding (meds), edge
detector (doc-scanner), step counter service (steps), colour-matrix loop (magnifier, ARC-35). Pass-through layers to
remove: qr's `BarcodeEngine` (ARC-37) and its parallel `Payload` hierarchy (ARC-38).

### 2. Package boundaries

| Package | Users | Verdict |
| --- | --- | --- |
| `serenity_time`, `serenity_text` | 7, 12 + core | Keep; optional merge into `serenity_base` (ARC-26). Add v-tagged formats (ARC-05). |
| `serenity_ui` | all | Keep; move eight single-app composites back to apps (ARC-19). |
| `serenity_core` | all | Keep; gains `PrefKey`, `StreamWorker`, `BackgroundTask`. It stays plumbing: none of these pull a plugin. |
| `serenity_permissions` | 13 | Keep as its own layer 3.5 (ARC-20). |
| `serenity_sensors`, `serenity_barcode` | 2, 2 | Keep (deep: native fusion and FFI hidden behind small interfaces). |
| `serenity_camera`, `serenity_mic`, `serenity_notify`, `serenity_db`, `serenity_files`, `serenity_image` | 4, 3, 4, 10, 7, 3 | Keep; iOS compile switches as data for fat packages (ARC-13). |
| `serenity_audio` | 6 | Keep; add `AudibleSession`; `audio_session` mic switch (ARC-13). |
| `serenity_pdf` | 2 → 3 | Reshape: writer on `pdf` in kit, PDFium engine in pdf-tools (ARC-10). |
| `serenity_homewidget` | 3 | Keep (Android-only until the Apple account). |
| `serenity_test`, `serenity_tool`, `serenity_versions` | dev | Keep; `serenity_test` also pins `integration_test`/`patrol` (ARC-04). |

### 3. Dependency direction
Foundation → ui → core → (permissions) → capability → app holds in every spec I checked; no app imports another
app, no shared package imports an app, and cross-capability types (`LumaFrame`, `PickedFile`) correctly sit in core.
`serenity_ui` depending on `serenity_time` domain types (`HistoryView`, `ScheduleEditor`) is acceptable because the
foundation is pure Dart and lockstep. The only fix is naming `serenity_permissions`' layer (ARC-20) and the name
clashes that cut across layers (ARC-17).

### 4. Version set and bump mechanism
The design is right: one kit SHA, one workspace lock including app-only plugins via `serenity_versions`, lock-copy
plus an offline check, overrides only with expiry, codemods for breaking changes. Gaps: dev tooling isn't in the set
(ARC-04); kit changes aren't proven against consumers before release (ARC-01); release cadence and the in-progress
app's flow are undefined, so fan-out volume grows with every built app (ARC-02); plugin ageing will force
replacements across many apps with no warning (ARC-11).

### 5. Workflows
One managed `app.yml` calling SHA-pinned reusable workflows, with app differences as `serenity.yaml` data, is
exactly the target. Fix: `serenity.yaml` derived vs declared permissions (ARC-12), publish `needs:` (ARC-21),
pseudo-locales (ARC-22), `platform-noop` path for unchanged apps (ARC-02), asset check (ARC-14), and a kit
integration job for native code (ARC-15).

### 6. Build order vs platform readiness
- The converter test APK should not wait for the kit migration (ARC-03).
- PLT-42 days must land before focus-timer (ARC-16).
- PLT-20 (`deviceLocal`) already lands before level and sound-meter; write per-device keys there from the start
  (ARC-34, ARC-41).
- New seams land with their first user: `PrefKey` in PLT-9, `StreamWorker` in PLT-28, `AudibleSession` in PLT-31,
  `BackgroundTask` in PLT-44, assets manifest in PLT-12.
- Interval-timer, metronome and white-noise all need `serenity_db` and `serenity_audio`; their order is fine.

### 7. Cost of 19 kit packages for one nightly agent
Package count is not the main cost: with lockstep versions, one lock and one CI, a 19th package adds a pubspec, a
CHANGELOG section and a coverage job. The real recurring costs, and how this review reduces them:
1. **Native surface** in about nine packages, re-risked by every monthly Flutter/AGP/Xcode bump → automate what can
   run on an emulator/simulator (ARC-15); move PDFium out of kit (ARC-10).
2. **Fan-out volume** (releases × built apps × macOS + emulator runs) → batch releases, `platform-noop` PRs,
   `downstream` gating (ARC-01, ARC-02).
3. **Kit CI time** (~150 components × 9 golden images, 19 test suites) → fewer single-app components (ARC-19) and
   `serenity_tool each --changed` (members whose files or dependencies changed) on PRs, full run on `main`.
4. **Plugin churn** → risk register with dates and exit plans (ARC-11).
Unmeasured estimate, to check after five apps exist: a routine monthly platform bump should take one night; if it
regularly takes more, revisit the release cadence before adding packages.
