# Round 1 resolution: units, compass, level, magnifier, sound-meter

Author: spec writer · 2026-12-25 · Specs now at draft v2: `specs/units.md`, `specs/compass.md`, `specs/level.md`,
`specs/magnifier.md`, `specs/sound-meter.md`.

Inputs: the four round-1 reviews (ux-expert, software-engineer, security-expert, software-architect),
`reviews/round1/DECISIONS-round1.md` (applied, not relitigated) and `specs/PLATFORM.md` as updated in parallel
(names followed: `TiltReading`, `DigitPrecision`, `PrefKey` with `<app>.v<n>.<name>` and `store: PrefStore.deviceLocal`,
`CameraService.open(preview: PreviewQuality…)`, `StreamWorker`/`InlineStreamWorker`, `SupportPromptSlot`,
`FreezeToggle`, `RegionDefaults`, `relaunch`, `Clock.timer`).

Security-expert raised no findings on these five specs (all `approve`); nothing to resolve in that lane.

Blockers on these specs: none. Majors: all fixed (two partly by a different route, explained).

## Per-app findings

| finding id | spec | decision | what changed or why |
| --- | --- | --- | --- |
| UX-12 (major) | units | fixed | F3: `UnitInputSplitter` switches the from unit (and category) when the trailing text matches a unit symbol/alias, announced "Converting from kilometres"; no match, or several matches outside the current category → unit kept and hint 'Read as 5 (ignored "kmh")'. Evaluated once input settles. §8.1 tree, UNT-4 splitter table. |
| UX-13 (major) | units | fixed | §6.1 chips row: `Wrap` of ≤2 lines, overflow into a "More (n)" chip opening a `SerenitySheet`; ≥1.5× text → vertical list of 3 + More. UNT-11 adds a 2× text golden. |
| UX-14 | units | fixed | F7: turning recents off clears with a "Recents cleared" toast + Undo; Undo restores the list, switch stays off. |
| UX-15 | units | fixed | F8 + §6.1: long-press on the result or the ⋮ "More copy options" button offers "Copy 212" / "Copy 212 °F". |
| UX-16 | units | fixed | §6.3: back with text in search clears it and refocuses the converter; second back leaves (D38). |
| UX-17 | units | fixed | F9: rows show value + symbol, name as separate label; ICU plural if a name is ever next to a value. pt = pt-BR, es = LatAm (decision 6) in §1 and F16. |
| UX-01 (app, major) | units | fixed | F14/§6.5: core's 4 rows + Precision, Remember recent conversions, Clear recents = 7 rows. |
| UX-07 (app, major) | units | fixed | F16: `BigReadout` standard; units keeps "announce changes" on with no setting, band = settled result (500 ms without a keystroke), within the 2 s limit. Trailing announcement requested from PLATFORM (R6). |
| SE-18 (major) | units | fixed | §10 header: every UNT item writes the integration tests for its ACs; emulator workflow (PLT-16c) before UNT-3 (added to UNT-3 "Needs"); UNT-17 is screenshots + pseudo-locale only; §8.8 row updated. |
| SE-19 | units | fixed | `domain/models/precision.dart` deleted; kit `DigitPrecision` used, persisted by `data/codecs/precision_codec.dart`. |
| SE-20 | units | disputed (in part) | Agreed that silent conversion is wrong and the "ignored" hint is kept for unmatched suffixes. Disputed only "unit switch is a 1.1 option": UX-12 (major) asks for it now, and it's cheap because F5's folded search index already resolves exact symbols/aliases; ambiguity rule stated in F3. |
| SE-21 | units | fixed | `RegionSource` interface in `data/services` + `fake_region_source`; F13/UNT-13 use a fake region. Region → system from `serenity_text` `RegionDefaults` (SE X9). |
| SE-22 | units | fixed | §8.1: `ConverterViewModel` takes `Clock` (debounce via `Clock.timer`); VM tests for 300 ms save and flush-on-paused. |
| SE-23 | units | fixed | §8.3: `resolveLegacy` dropped; the first PR that removes a unit adds the map and its test. |
| SE-24 | units | question | New §12 Q5 "No export for favorites/recents; Auto Backup covers them?" (recommended: yes); ADR 0004 cites the answer. |
| ARC-27 | units | fixed | `number_parser.dart`/`number_formatter.dart` removed from the tree; `unit_input_splitter.dart` delegates the number to `LocaleNumberParser`. |
| ARC-28 | units | fixed | Same change as SE-19 (kit type used directly; no app type, so no clash and no `PrecisionSetting` needed). |
| ARC-29 | units | fixed | §8.2/§8.5: `BigReadout` is W1; `SupportCard` in `serenity_ui`, `SupportPromptSlot` in core; B5 folding in `serenity_text`. |
| UX-18 (major) | compass | fixed | F6: "Set bearing…" (always visible, also long-press on Lock) opens a 0–359 field via `LocaleNumberParser`; AC enter 247 → marker at 247°. §5 Qibla line and §6.1 updated; CMP-5. |
| UX-19 | compass | fixed | F7: with a lock, deviation announced on 5° band changes ("Turn left 10 degrees", "On course"), same 2 s limit. |
| UX-20 | compass | fixed | F9: one ICU message per reference, translated whole; "(true north)" wording. |
| UX-01 (app, major) | compass | fixed | F13: core's 4 rows + North reference, Keep screen on, Announce direction changes = 7. |
| UX-02 (app) | compass | fixed | F14/§6.1: `SupportPromptSlot` below the action row, never over the dial. |
| UX-07 (app) | compass | fixed | F7: `BigReadout` standard, band = 8-point cardinal; the overflow "Announce heading" item removed (button shows while a screen reader is on). |
| SE-25 (major) | compass | fixed | F2 rewritten: tilt accuracy is a kit integration-job check (PLT-55) + device row, not an app unit test; the app tests the pure-Dart `PointingAxisSelector` (65°/55°). §8.4 and §8.7 rewritten. Needs PLATFORM (R2). |
| SE-26 (major) | compass | fixed | §10 header: tests per item; CMP-11 = screenshots + pseudo-locale. |
| SE-27 | compass | fixed | CMP-2 needs PLT-17 only; PLT-18 now gates CMP-12's iOS heading check. |
| SE-28 | compass | fixed | §8.1: `CompassViewModel`, `TrueNorthViewModel`, `InterferenceDetector` take `Clock`; interference windowed by sample timestamps (needs R2). |
| SE-29 | compass | fixed | §8.1 tree: committed `wmm2025_coefficients.dart` + `tool/wmm/generate.dart` + `WMM.COF`; regenerate-and-diff test in CMP-7. |
| ARC-30 | compass | fixed | `BigReadout` listed under W1. |
| ARC-31 | compass | fixed | §9: `WmmModel.validUntil` + test that fails within 6 months of expiry; CMP-7's roadmap PR adds BACKLOG line "2029-06: ship WMM2030". |
| ARC-32 | compass | fixed | §8.4 location row: sync derives permission_handler's iOS location switch from `serenity.yaml` (ARC-13). |
| UX-21 | level | fixed | F2: "Roof pitch (x/12)", listed last outside en-US; all numbers via `intl`; F7/F10 dual readouts are one ICU message. |
| UX-22 | level | fixed | F7/F9: handles and arms are adjustable semantics nodes with increase/decrease = nudge step. |
| UX-01 (app, major) | level | fixed | F13: core's 4 rows + Unit, Level threshold, Keep screen on, Reset calibration, Announce changes = 9 (≤12). One row more than UX's table because UX-07's standard makes "Announce changes" an app setting; still within ≤8 app rows. |
| UX-02 (app) | level | fixed | F14/§6.1: slot below the Level tab's action row; never on Ruler/Protractor. |
| UX-07 (app) | level | fixed | F15: `BigReadout` standard, band 0.5° on the larger axis, "Level" announced once. |
| UX-11 (app) | level | fixed | `HoldButton` → `FreezeToggle` everywhere (F6, §6, §8.2, LVL-6); label/announcement per PLATFORM. |
| SE-30 (major) | level | fixed | F6/§8.1/§8.4: Hold averages `rawGravity` samples by sensor timestamp (`GravitySample`); LVL-1 tests irregular spacing. Needs PLATFORM (R1). |
| SE-31 (major) | level | fixed | §10 header: tests per item; LVL-12 = screenshots + pseudo-locale. |
| SE-32 | level | fixed | LVL-3 folded into LVL-4; calibration and ruler-scale repos on `deviceLocal` from LVL-5/LVL-8 with their restore tests; LVL-11 dropped (ids kept as folded rows). |
| SE-33 | level | fixed | §6 + §8.1: `OrientationLock` service with a fake; widget test in LVL-4. |
| SE-34 | level | fixed | LVL-2 needs PLT-17 only; PLT-18 gates LVL-13's iOS check. |
| ARC-33 | level | fixed | Stale "Not in PLATFORM §5 today" row removed; `SerenityNavigationBar` cited as W2. |
| ARC-34 | level | fixed | Same as SE-32; keys are `PrefKey(store: PrefStore.deviceLocal)` from the first write. |
| UX-23 (major) | magnifier | fixed | F4/F9/§6: in frozen and photo views Zoom −/+ act on the image, a "Move" `NudgePad` pans 20%/tap, double-tap zooms 2×, scroll actions for screen readers; AC: corner readable at 4× with no gestures. MAG-3. Needs `NudgePad` earlier (R3). |
| UX-24 | magnifier | fixed | "Remember zoom" and "Default filter" settings cut; last zoom and filter always remembered (F2, F6, F14, §8.6 keys). |
| UX-25 | magnifier | fixed | F15: card only on the photo view after a picker opened from "Choose another photo" closes; otherwise no unrequested card. |
| UX-01 (app, major) | magnifier | fixed | F14: core's 4 rows + Light on when opening, Keep screen on = 6. |
| UX-03 (cross-app) | magnifier | fixed | Settings moved out of the overflow to the labelled gear; overflow removed ("Magnify a photo" is a labelled icon button; Help lives under Help and about). |
| SE-35 (major) | magnifier | fixed | F10/§8.1: share renders through `ColorFilter.matrix` into a `PictureRecorder` (≤4096 px) and shares a **PNG**; no `image` dependency, no pixel loop. AC checks PNG chunks. Q2 withdrawn. |
| SE-36 (major) | magnifier | fixed | §10 header: tests per item; MAG-10 = screenshots + pseudo-locale. |
| SE-37 | magnifier | fixed | F12: widget test at 2.0× text, 320×640 asserts control bar ≤35% of view height; goldens for looks. |
| SE-38 | magnifier | fixed | F4/§7/§8.6: still deleted on unfreeze, on `paused` and at the next start, each tested. |
| SE-39 | magnifier | fixed | §8.1/§8.7: `PreviewQuality.high1080` via `CameraService.open(preview: …)`. |
| ARC-35 | magnifier | fixed (other route) | Agreed: no later move to `serenity_image`. With SE-35 there is no pixel loop at all (GPU filter + PNG), which meets ARC-35's goal more simply. |
| ARC-36 | magnifier | fixed | §8.2: `ShareService.shareFile(ShareFile(bytes:, mime:, name:))`; old signature row removed from §8.4. |
| UX-29 | sound-meter | fixed | F5/F9/§6.1: unit line always "dB(A) · fast · phone estimate"; CSV `note` column on the first data row; the tip is no longer the only notice. |
| UX-30 | sound-meter | fixed | F8: row 1 is the header; weighting, response, offset, start time are constant columns on every row. |
| UX-01 (app, major) | sound-meter | fixed | F14: core's 3 rows (no Haptics) + Weighting, Response, Calibration, Keep screen on = 7. |
| UX-07 (app) | sound-meter | fixed | F2: `BigReadout` standard (focus reading + Announce button). No "Announce changes" setting and so no band: levels move constantly, reading on request is the mode; stated in F2. |
| UX-10 (app) | sound-meter | fixed | `serenity.yaml` `haptics: false`; Haptics removed from §8.2 and F14. |
| UX-11 (app) | sound-meter | fixed | F12/§6.1/SND-5: `FreezeToggle`. |
| SE-47 (major) | sound-meter | fixed | §10 header: tests per item; SND-12 = screenshots + pseudo-locale. |
| SE-48 | sound-meter | fixed (other route) | Isolate kept, as decision 12/ARC-40 require, but on kit `StreamWorker`; the pipeline is a pure `MeterPipeline` `WorkerStep`, and VM tests use `InlineStreamWorker` (synchronous, deterministic), which is what SE-48 asked for. |
| SE-49 | sound-meter | fixed | F5/SND-1: oracle = IEC 61672-1 Annex E analytic A/C expressions at 16, 44.1 and 48 kHz; bands above 0.8 × Nyquist "not measurable", excluded and noted in Help/Diagnostics. |
| SE-50 | sound-meter | fixed | Same as UX-30 (constant columns; `CsvWriter` stays strictly tabular as PLATFORM §2.3 says). |
| SE-51 | sound-meter | fixed | Offset written with `PrefKey(store: PrefStore.deviceLocal)` in SND-4 with its restore test; SND-11 dropped (id kept). |
| ARC-40 (major) | sound-meter | fixed | §8.1: pipeline on `StreamWorker<PcmFrame, LevelReading>`; app supplies `MeterPipeline`; §8.2/§8.4/SND-2 updated. |
| ARC-41 | sound-meter | fixed | Same as SE-51. |

## Cross-app findings and decisions applied to these five specs

| finding / decision | specs | decision | what changed |
| --- | --- | --- | --- |
| Decision 1 / UX-01 | all five | fixed | Settings feature rows list core's 4 rows (3 in sound-meter) + ≤5 app rows; counts 6–9. |
| Decision 2 / UX-26, UX-60 pattern | magnifier, sound-meter, compass (Q1) | already met | Camera, mic and location are asked only on "Start magnifier", Start and "Use my location once"; photo path (magnifier) and reference scale/Help (sound-meter) work without permission. No change. |
| Decision 3 / UX-02 | all five | fixed | Each spec states its `isIdle` rule and `SupportPromptSlot` position, platform rules, one-session-only. Units' sheet presenter removed (§8.6, B4 mapping, UNT-15). |
| Decision 4 / UX-06 | units, level, sound-meter | fixed | Undo mentions now name `SerenityToast` with the accessible timeout. No "Recently deleted" needed (no data that matters). |
| Decision 6 / SE X1 | all five | fixed | Each §10 header: strings in en, pt, es in the same PR. `locales` added to `serenity.yaml` lines where missing. |
| Decision 7 / SE-01 | magnifier, sound-meter | fixed | `CameraService` injected + `FakeCameraService` (magnifier §8.1, §8.4, MAG-1); `MicInput` + `StreamWorker` factory injected (sound-meter §8.1). |
| Decision 9 / ARC-03 | units | fixed | §9 and Q1: test APK from today's repos (PLT-3a); old-pins question withdrawn. |
| Decision 12 / ARC-06, ARC-07 | all five; sound-meter | fixed | Every key is a `PrefKey` named `<app>.v1.<name>` with `expectPrefKeyContract`; per-device keys use `PrefStore.deviceLocal`. Sound-meter on `StreamWorker`. |
| Decision 13 / ARC-05 | sound-meter | fixed (in spirit) | The crash-recovery journal (the only file read back) has a frozen v1 header with a fixture test. Export CSV is output-only and not read back. |
| UX-03 | all five | fixed | Settings is the labelled gear at the app bar's trailing end (magnifier moved out of overflow). |
| UX-04 | compass | fixed | F8 refers to core Haptics as the only switch. |
| UX-05 | units, level, sound-meter | fixed | Chips wrap (units); level's 3-option `SegmentedControl` notes the radio fallback; sound-meter chart toggle is 2 options. |
| UX-10 | all five | fixed | `haptics: true` for units, compass, level, magnifier (magnifier adds a `success` haptic when the frozen still is ready, useful for low vision); `false` for sound-meter. |
| SE-02 / ARC-17 | units, compass, level | fixed | `DigitPrecision`, `TiltReading` (PLATFORM's chosen names). |
| SE-03 / SE-112 | units, compass, level, sound-meter | fixed | VMs with time behaviour take `Clock`; timers through `Clock.timer`. |
| SE-08 / X3 | units, compass, level, sound-meter | fixed | Kill/relaunch ACs use `serenity_test` `relaunch`; real process death stays the manual release row. |
| SE X2 | all five | fixed | Integration tests per item (see SE-18/26/31/36/47). |
| SE X6 | compass, level, magnifier | fixed | App native code is a thin channel; logic (timeouts, plausibility, error mapping) in Dart with fakes; native part is a logged device check. Magnifier's tile was already a device check. |
| SE X9 | units | fixed | Region → measurement system from `serenity_text` `RegionDefaults`. |

## Questions added or withdrawn

- units Q5 (new, SE-24): no export for favorites/recents, Auto Backup covers them? Recommended: yes.
- units Q1 withdrawn (decision 9). magnifier Q2 withdrawn (SE-35: GPU filter + PNG).
- Unchanged: units Q2–Q4, compass Q1–Q2, level Q1–Q2, magnifier Q1, sound-meter Q1–Q2.

## Requests for PLATFORM

| # | Request | Why (finding) |
| --- | --- | --- |
| R1 | `OrientationSource.rawGravity` → `Stream<GravitySample>` (`Vector3 g`, `Duration timestamp` from the sensor event). Today it's `Stream<Vector3>`. | Level Hold averages by time, not count (SE-30). |
| R2 | `Heading` carries `headingScreenTop`, `headingBackCamera`, `pitch`, `roll`, accuracy, `fieldMicroTesla` and the sensor `timestamp`; native no longer picks the axis. Add a pure-Dart `PointingAxisSelector` (on `Hysteresis`, 65°/55°) to `serenity_sensors`; PLT-17 done-when gains selector fixture tests and a PLT-55 `adb emu sensor set` tilt check. | Testable axis switch (SE-25); interference windowed on sample time (SE-28). |
| R3 | Move `NudgePad` from W7 (PLT-39) to W3 (PLT-22). Fallback if refused: magnifier builds a temporary 4-arrow pad in `ui/core` and swaps it later (not preferred: a migration item). | Magnifier's gesture-free pan is now its first user (UX-23). |
| R4 | `CsvWriter`: formula-injection escaping applies to `String` cells only; `num` cells are written locale-free and never prefixed (a `-2.5` offset must stay numeric). Reword §2.3 comment and §7.8. | Sound-meter `offset_db` column (UX-30, SE-50). |
| R5 | §7.4: an app with no import (sound-meter) may share a CSV alone through `ShareService` instead of envelope + CSV; the JSON envelope is for backup data. | People send the CSV to a landlord or council; two files would confuse them. |
| R6 | `BigReadout` announcements: trailing throttle (when a band change is suppressed by the 2 s limit, announce the latest value when the window closes), and an `announceChanges: always` option that needs no settings row. | Units must announce the final settled result, not drop it (UX-07 for units). |
| R7 | Split PLT-16 as SE-07 proposes and schedule the `integration-test` sub-item (called PLT-16c in the specs) before UNT-3. | Per-item AC tests from UNT-3 onward (SE-18). |
| R8 | "Needed by" updates in §8: PLT-17 → CMP-2, LVL-2 (fakes only); PLT-18 → CMP-12, LVL-13 (iOS device checks); PLT-19 → LVL-4 (LVL-3 folded); PLT-20 → LVL-5, LVL-8, SND-4 (LVL-11 and SND-11 dropped). | SE-27, SE-32, SE-34, SE-51, ARC-34, ARC-41. |
| R9 | Add `StreamWorker` + `InlineStreamWorker` to PLT-28's scope and done-when (it's in §2.3 but not in the PLT-28 row). | ARC-07/ARC-40: lands with its first user. |
| R10 | Add `RegionDefaults` to PLT-10's scope (units UNT-13 is its first user). | SE X9, SE-21. |
| R11 | `CaptureQuality` should list `max` (magnifier freeze/share); §2.3 shows only the default `high`. | Magnifier F4 full-resolution still. |
