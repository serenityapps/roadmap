# Software-architect review · round 2

Reviewer: software-architect (agents/software-architect.md). Read-only re-review under agents/README.md's round-2
rules: each round-1 id is marked `resolved`, `not resolved` or `dispute accepted`. New findings are raised only where
the round-3/3b changes caused them or a blocker/major was clearly missed. No new minors.

Inputs: `reviews/round1/software-architect.md`; `reviews/round1/resolution-PLATFORM.md`,
`resolution-PLATFORM-3b.md`, `resolution-sensors.md`, `resolution-camera.md`, `resolution-audio.md`,
`resolution-data.md`; `reviews/round1/DECISIONS-round1.md`; `specs/PLATFORM.md` (draft v3b) and the 20 app specs
(draft v2). Every "resolved" below was checked in the spec text, not only in the logs.

Summary

| Spec | Round-1 ids | Resolved | Dispute accepted | Not resolved | New (blocker/major) | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
| PLATFORM | ARC-01…26 | 25 | 1 (ARC-26) | 0 | 0 / 2 (ARC-72, ARC-73) | approve with changes |
| units | ARC-27…29 | 3 | 0 | 0 | 0 / 0 | approve |
| compass | ARC-30…32 | 3 | 0 | 0 | 0 / 0 | approve |
| level | ARC-33…34 | 2 | 0 | 0 | 0 / 0 | approve |
| magnifier | ARC-35…36 | 2 | 0 | 0 | 0 / 0 | approve |
| qr | ARC-37…39 | 3 | 0 | 0 | 0 / 0 | approve |
| sound-meter | ARC-40…41 | 2 | 0 | 0 | 0 / 0 | approve |
| interval-timer | ARC-42…44 | 3 | 0 | 0 | 0 / 0 | approve |
| focus-timer | ARC-45…46 | 2 | 0 | 0 | 0 / 0 | approve |
| metronome | ARC-47…48 | 2 | 0 | 0 | 0 / 0 | approve |
| tuner | ARC-49…50 | 1 | 1 (ARC-50) | 0 | 0 / 0 | approve |
| white-noise | ARC-51…52 | 1 | 1 (ARC-52, partial) | 0 | 0 / 0 | approve |
| voice-recorder | ARC-53…54 | 2 | 0 | 0 | 0 / 0 | approve |
| image-resizer | ARC-55…56 | 2 | 0 | 0 | 0 / 0 | approve |
| habits | ARC-57…59 | 3 | 0 | 0 | 0 / 0 | approve |
| steps | ARC-60…61 | 2 | 0 | 0 | 0 / 0 | approve |
| water | ARC-62…63 | 2 | 0 | 0 | 0 / 0 | approve |
| bill-split | ARC-64…65 | 1 | 1 (ARC-65) | 0 | 0 / 0 | approve |
| pdf-tools | ARC-66 | 1 | 0 | 0 | 0 / 0 | approve |
| meds | ARC-67…69 | 3 | 0 | 0 | 0 / 0 | approve |
| doc-scanner | ARC-70…71 | 2 | 0 | 0 | 0 / 0 | approve |

Overall: the round-1 gaps are closed in the text, not just the logs. `downstream` gating, batched releases with
`platform-noop`, dev tooling in the version set, v-tagged kit formats, the four shared seams (`PrefKey`,
`StreamWorker`, `AudibleSession`, `BackgroundTask`), the PDF reshape, the risk register, derived permissions, iOS
compile switches, the assets manifest and the kit integration job are all specified and planned. All 20 app specs use
them. Two new majors, both caused by round-3/3b edits, sit in PLATFORM only: the app-under-construction rule clashes
with the gate paths and with fan-out (ARC-72), and the shared "Recently deleted" components are specified across the
ui → core boundary (ARC-73). Both have one-paragraph fixes, and no app spec has to change.

---

## Architecture review: PLATFORM · round 2
Spec: specs/PLATFORM.md (draft v3b)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-72 | major | §3.3 "Cadence and the app under construction" rule 1; §7.11 gate paths; §3.3 fan-out | Caused by combining the ARC-02 fix with the SEC-01 gates. (a) Rule 1 records the building app's SHA in kit's `apps.yaml` (`kit: main@<sha>`), but `apps.yaml` is a gate path that the nightly agent may never merge. So every time the app under construction syncs to a newer kit `main` (several times a night while it adds components), either a kit PR waits for the maintainer or the record goes stale. It also duplicates the real record, the `ref` in the app's own pubspec, so there are two sources of truth. (b) `fan-out-sync` runs "for repo in apps.yaml" with no rule for an app that is *ahead* of the release. A weekly release cut from an older kit SHA would open a PR moving the building app back to that release, without the components it already uses. That PR goes red, and "red → first item of the night" then costs a night every week (ENGINEERING §13.2 intent; the profile's "upgrade path that needs manual work"). | In §3.3: `apps.yaml` entries carry membership and state only, `{repo, state: building \| released}`, with no SHA. The app's pubspec `ref` stays the single record of its kit SHA (amend §1 step 6 and the PLT-6 wording for ENGINEERING §13.2 to match). `serenity_tool sync --kit X` refuses to move a repo to a SHA that is an ancestor of its current `ref` (no downgrade). `serenity_tool affected` reports `ahead`, and `fan-out-sync` skips such repos. `downstream` still tests every entry, so building apps keep protecting kit PRs. `state` changes twice in an app's life: `new-app` adds `building`, and the RC release sets `released`. Each is one gate-path PR the maintainer expects. Add to the PLT-15a/15b done-when: "a `building` app on a newer `main` SHA gets no fan-out PR; `sync` to an ancestor SHA fails". |
| ARC-73 | major | §5 W7 (PLT-39b), §2.3 core `TrashRetention`, §1 layers | Introduced in round 3b. The ds components `RecentlyDeletedList` ("rows 'Deleted 3 days ago' from core `TrashRetention`") and `MissingMediaGroup` ("strings in `CoreLocalizations`") are specified as depending on `serenity_core`. But §1 makes `serenity_ui` (layer 2) import foundation only, and `serenity_tool policy` enforces that. As written, PLT-39b either fails policy on the night it's built, or forces the agent to make a seam decision at night. Five apps wait on it (voice-recorder, doc-scanner, habits, bill-split, meds). | Use the same pattern as ARC-18's `SupportCard`/`SupportPromptSlot`. (1) Move `TrashRetention` to `serenity_time`: it is pure date arithmetic on `Clock`, and ds, core, `serenity_db` and doc-scanner can all import foundation. (2) The ds widgets are presentational and take their text as data: `RecentlyDeletedList({required List<TrashRow> rows, required RecentlyDeletedLabels labels, …})`, where `TrashRow` carries `daysAgo`, and `MissingMediaGroup({required int count, required MissingMediaLabels labels, onRemove})`. (3) Core provides `CoreLocalizations.recentlyDeletedLabels` / `missingMediaLabels`, or a thin core `RecentlyDeletedSection` that binds labels and retention. PLT-39b's done-when adds "policy green: no `serenity_core` import under `packages/serenity_ui`". App specs keep naming the ds components; no app edit needed. |

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-01 | resolved | §3.3 required `downstream` job (sync + analyze + test per `apps.yaml` entry + template); `breaking` needs a `migrate` codemod; PLT-15b done-when as proposed. |
| ARC-02 | resolved | §3.3 cadence rules 1–3, `serenity_tool affected` → `platform-noop`, `app.yml` skips `ios`/`integration`; §1 step 6 reworded; Q15. (The `apps.yaml` record introduced here is ARC-72.) |
| ARC-03 | resolved | PLT-3a first (migration step 0), PLT-1 split into 1a/1b/1c; DECISIONS #9. |
| ARC-04 | resolved | `app_direct_dev_dependencies`, `very_good_analysis` in `serenity_versions`, `serenity_test` → `integration_test`, PLT-4a fixture. One org decision (kit ADR 0007: Patrol not adopted, `runner` input kept) replaces per-app ADRs, which was the architectural point. |
| ARC-05 | resolved | §2.3 "Versioned formats" (`ClockSnapshot`, `Recurrence`, `ExportEnvelope`, `SessionManifest`), `Result` readers, frozen fixtures, "Format changes" heading; apps wrap kit formats in their own v-tagged records. |
| ARC-06 | resolved | `PrefKey<T>` + codecs + `PrefStore` + `expectPrefKeyContract` + literal-key policy (PLT-9a). The key shape `<app>.v<N>.<name>` follows DECISIONS #12 and fits ENGINEERING §9 ("prefixed `<app>.` and versioned"). The shape is produced in one place, so my `<name>.v<N>` preference is moot. |
| ARC-07 | resolved | Core `StreamWorkerFactory`/`StreamWorker`/`WorkerStep` + inline fakes (PLT-28b, before SND-0). The factory replaces my static `spawn` (DECISIONS #7), which is better. |
| ARC-08 | resolved | `AudibleSession` in `serenity_audio`, the only caller of `keepAlive`/`BackgroundPlayback`; §7.2 enforced once; `becomingNoisy` added (PLT-31b). |
| ARC-09 | resolved | Core `BackgroundTask.run`; notify/homewidget handlers run inside it; sync generates `lib/background_entrypoints.dart` (PLT-44). |
| ARC-10 | resolved | `serenity_pdf` = writer on `pdf` (3 users); PDFium app-direct in pdf-tools behind its own `PdfEngine`; `pdf: [meds]` removed; `PdfTextOracle` replaces the PDFium text check (PLT-49a/b/c). |
| ARC-11 | resolved | §2.2.1 register with owner, 12-month date and exit plan (incl. app-direct rows); `deps-health` weekly (PLT-15c). `file_selector` moved to Q17 with a native fallback in PLT-26. |
| ARC-12 | resolved | §6 derived-permission table, `check` fails on duplicates, effective set drives aapt2 diff and store answers. All 20 `serenity.yaml` blocks checked: no derived entry is repeated. |
| ARC-13 | resolved | §6 iOS compile switches derived from usage keys; `build-ios.yml` links-vs-keys check; (verify) kept for TestFlight. |
| ARC-14 | resolved | `ASSETS.yaml` + `serenity_tool assets` in `check` + generated NOTICE block and `third_party_assets.json` (PLT-12a, PLT-14d). |
| ARC-15 | resolved | PLT-55 kit integration job (path-filtered + every release), Gradle JVM tests, iOS simulator job, `device-checks.md`; native done-whens point to it. |
| ARC-16 | resolved | PLT-42a (days) before FOC-2; PLT-42b (`Recurrence`) before HAB-3. |
| ARC-17 | resolved | `TiltReading`, `DigitPrecision`, `DeliveryTiming`; name-clash policy + compile-everything test (PLT-4b). |
| ARC-18 | resolved | `SupportCard` presentational in ds; `SupportPromptPolicy` + `SupportPromptSlot` in core. |
| ARC-19 | resolved | §5 "2+ named users" rule; eight composites (plus `BeforeAfterCompare`, `MetadataList` in 3b) moved to apps' `lib/ui/core/`. |
| ARC-20 | resolved | §1 layer 3.5 "platform services" for `serenity_permissions`, enforced by policy. |
| ARC-21 | resolved | `needs: [ci, android, ios, integration]` on both publish jobs. |
| ARC-22 | resolved | `integration-test.yml` `pseudo-locales` input (default `[en-XA, ar-XB]`), artifacts only. |
| ARC-23 | resolved | §10: create each repo when its app starts; `apps.yaml` membership only after `new-app` merges. |
| ARC-24 | resolved | Dependabot actions-only with cooldown; pub updates via scheduled `outdated --min-age 7d` gated by `downstream`. |
| ARC-25 | resolved | PLT-2 creates kit ADRs 0001–0007; PLT-6 links them from DECISIONS. |
| ARC-26 | dispute accepted | Different users and dependencies (`timezone` vs `intl`), and a lockstep pubspec costs one file. Keeping `UndoableList` beside `Command`/`ViewModelHost` is defensible. It was a minor and optional. |

### Declined to judge
- Every kit release needing a maintainer approval: lockstep version bumps touch `packages/*/pubspec.yaml` and `platform.yaml`, both gate paths. That's about one click a week with batching, and it matches "production releases wait for his click". Gate scope is the security lane's (SEC-01).
- `downstream` cost growing with built apps (one matrix entry per app on every small kit PR): it runs in parallel on free public-repo runners. Filtering it by `affected` would be an optimisation, and as a minor it's out of scope after round 2.
- PLT-54 watching pdf-tools' PDFium pin from kit: an app-owned native pin monitored by a kit job. Acceptable for a single app; it moves with `PdfiumEngine` if a `serenity_pdfium` package ever appears.
- Over-declared `C617.1` for every app now that `WorkDir` sits in core: privacy-manifest accuracy is the security lane.
- `BackgroundTask.run` as a static helper: entrypoint code with nothing to inject, which matches DECISIONS #7's carve-out. Software-engineer lane.

### Questions for the maintainer
- none new (Q15 and Q17 already carry this lane's open decisions).

Verdict: approve with changes

---

## Architecture review: units · round 2
Spec: specs/units.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-27 | resolved | §8.1 tree has no `number_parser`/`number_formatter`; `unit_input_splitter.dart` delegates to `LocaleNumberParser`. |
| ARC-28 | resolved | No app precision type; kit `DigitPrecision` with an app `PrefCodec`. |
| ARC-29 | resolved | `BigReadout` W1, `SupportCard` ds / `SupportPromptSlot` core, B5 folding in `serenity_text`. |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: compass · round 2
Spec: specs/compass.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-30 | resolved | `BigReadout` cited under W1. |
| ARC-31 | resolved | §9 `WmmModel.validUntil` + 6-month test; BACKLOG "2029-06: ship WMM2030" in CMP-7. |
| ARC-32 | resolved | §8.4: location switch derived by sync from `serenity.yaml` (ARC-13). |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: level · round 2
Spec: specs/level.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-33 | resolved | Stale row removed; `SerenityNavigationBar` cited as W2. |
| ARC-34 | resolved | `level.v1.calibration`/`rulerScale` on `PrefStore.deviceLocal` from first write (LVL-5/LVL-8, PLT-20 first); LVL-11 dropped. |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: magnifier · round 2
Spec: specs/magnifier.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-35 | resolved | Other route (GPU filter + PNG, no pixel loop), same goal: no later `serenity_image` dependency; Q2 withdrawn. |
| ARC-36 | resolved | `ShareService.shareFile(ShareFile(bytes:, mime:, name:))`. |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: qr · round 2
Spec: specs/qr.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-37 | resolved | No `BarcodeEngine`; repositories take the kit interfaces. |
| ARC-38 | resolved | `Payload` = `KitPayload(BarcodeContent)` \| `PixPayload` \| `ProductPayload`. |
| ARC-39 | resolved | `qr.v1.historyEnabled`, `qr.v1.beep` via `PrefKey`; `LumaFrame`; `pendingResult` gone (session store). |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: sound-meter · round 2
Spec: specs/sound-meter.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-40 | resolved | §8.1 pipeline on `StreamWorkerFactory.spawn<PcmFrame, LevelReading>`; app supplies `MeterPipeline` `WorkerStep`; `InlineStreamWorker` in tests. |
| ARC-41 | resolved | `soundmeter.v1.offset` on `PrefStore.deviceLocal` from SND-4; SND-11 dropped. |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: interval-timer · round 2
Spec: specs/interval-timer.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-42 | resolved | `WorkoutSession` uses `AudibleSession` (start/update/events/stop); listed in §8.3 as PLT-31; ACs on `FakeAudibleSession`. |
| ARC-43 | resolved | `runSnapshot` = `{"v":1,"clock":<ClockSnapshot>,…}` in `PrefStore.session`, v1 fixture in `MigrationHarness`. |
| ARC-44 | resolved | `serenity.yaml` keeps `audio: {background: true, speech: true}`; derived entries dropped. |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: focus-timer · round 2
Spec: specs/focus-timer.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-45 | resolved | `sessions.day TEXT NOT NULL` (`DayKey.toIso()`), `utc_offset_min` gone; stats map to `DailySeries`/`SeriesStats`/`PeriodWindow`; PLT-42a before FOC-2. |
| ARC-46 | resolved | `permissions: {android: [], ios: []}`; exact alarms and notification permissions derived. |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: metronome · round 2
Spec: specs/metronome.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-47 | resolved | `click_session.dart` uses `AudibleSession` (keepAlive for trainer bars, next/previous with a setlist). |
| ARC-48 | resolved | Derived permissions and background modes no longer declared. |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: tuner · round 2
Spec: specs/tuner.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-49 | resolved | `StreamWorker<Float32List, PitchReading>` via the injected factory; `analysis_isolate.dart` removed. |
| ARC-50 | dispute accepted | `tuner.v1.settings` matches DECISIONS #12 and PLATFORM's `PrefKey` shape, which ENGINEERING §9 allows. |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: white-noise · round 2
Spec: specs/white-noise.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-51 | resolved | Shared `ASSETS.yaml` schema checked by `serenity_tool assets`; no `tool/sounds/check.dart`; README kept for processing. |
| ARC-52 | dispute accepted (partial) | Session, interruptions and the user-Stop fade go through `AudibleSession`, and derived permissions are gone. The sleep-timer fade stays per layer in the app because F7 needs it cancellable mid-way. That's a real requirement, and `AudibleSession` still owns stop and `keepAlive`, so §7.2 is still enforced in one place. |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: voice-recorder · round 2
Spec: specs/voice-recorder.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-53 | resolved | `voicerecorder.v1.*` `PrefKey`s with contract tests. |
| ARC-54 | resolved | App ADR `0003-microphone-fgs.md` (VR-1) with the native fallback; risk-register row in PLATFORM §2.2.1 (2027-09-07). |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: image-resizer · round 2
Spec: specs/image-resizer.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-55 | resolved | `TargetSizeSearch` only in kit; `SizePlanner` calls `estimateSize`/`resize(targetBytes:)`. |
| ARC-56 | resolved | `imageresizer.v1.*` `PrefKey`s; version in the key. |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: habits · round 2
Spec: specs/habits.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-57 | resolved | Generated `lib/background_entrypoints.dart` calling `BackgroundTask.run(buildDeps: HabitsDeps.background, …)`. |
| ARC-58 | resolved | Reviewer's alternative taken: app JSON with `"v":1`. The three fixed shapes delegate to `Recurrence.isDue`, and `PerWeek` stays app-owned for a stated domain reason. |
| ARC-59 | resolved | `RECEIVE_BOOT_COMPLETED` derived, not declared. |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: steps · round 2
Spec: specs/steps.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-60 | resolved | Only `ACTIVITY_RECOGNITION`, `POST_NOTIFICATIONS`, `NSMotionUsageDescription` declared; FGS/FGS_HEALTH/boot derived. |
| ARC-61 | resolved | Every journal line `{"v":1,…}`, Dart fixture test per version. |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: water · round 2
Spec: specs/water.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-62 | resolved | Generated entrypoints via `BackgroundTask.run` (WTR-7). |
| ARC-63 | resolved | `RECEIVE_BOOT_COMPLETED` derived from `notify.system_changes`. |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: bill-split · round 2
Spec: specs/bill-split.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-64 | resolved | `MoneyField`, `PersonChip` app-local on `NumberField`/`SerenityChip`; `QuickAddChips` stays in kit; PLT-48 trimmed. |
| ARC-65 | dispute accepted | A product reason (live scan is the main import moment) plus a measured gate: BSP-1 measures the APK with and without `serenity_camera`, and live scan moves to 1.1 above 3 MB (Q4). That answers the size/permission cost I raised. |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: pdf-tools · round 2
Spec: specs/pdf-tools.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-66 | resolved | `PdfiumEngine implements PdfEngine` in `lib/data/services/`, the only `pdfrx_engine` importer (policy check); kit `imagesToPdf` for images → PDF; PDF-E0/E1/E2 replace PLT-49 PDFium parts and PLT-51; move-to-`serenity_pdfium` rule stated. |

### Declined to judge
- `http` containment through `network_dependency_exceptions` (option A): security lane. Architecturally it's data in `platform.yaml` with a CI check, which is right.

Verdict: approve

---

## Architecture review: meds · round 2
Spec: specs/meds.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-67 | resolved | Report via kit `serenity_pdf` `PdfReportBuilder` (+ `PdfTextOracle`); `pdf: [meds]` allowlist line removed. |
| ARC-68 | resolved | No meds-only Patrol ADR; follows kit ADR 0007 / `runner` input. |
| ARC-69 | resolved | Generated entrypoints via `BackgroundTask.run` (MED-7). |

### Declined to judge
- none

Verdict: approve

---

## Architecture review: doc-scanner · round 2
Spec: specs/doc-scanner.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-70 | resolved | Kit `StreamWorker<LumaFrame, QuadCandidate?>` with `dropWhileBusy`; `InlineStreamWorker` in tests. |
| ARC-71 | resolved | Kit `imagesToPdf` (JPEG passthrough, verify in PLT-49a); reorder rebuilds from page JPEGs; no PDFium. |

### Declined to judge
- none

Verdict: approve

---

## Cross-app check · round 2

- **Duplication:** each of the round-1 table rows now has one owner (core `PrefKey`/`StreamWorker`/`BackgroundTask`/
  `WorkDir`/`IdGenerator`, `serenity_audio` `AudibleSession`, `serenity_time` days and `Recurrence.isDue`,
  `serenity_pdf` writer, `ASSETS.yaml`, kit ADR 0007). Round 3b added one more correct extraction ("Recently
  deleted", five users), whose seam needs fixing (ARC-73).
- **Dependency direction:** holds in every app spec. The one break is inside kit (ARC-73: ds → core).
- **Version set:** no app spec has an app-direct package outside `platform.yaml`'s allowlist (units `intl`, meds
  `local_auth`, pdf-tools PDFium trio, voice-recorder `flutter_foreground_task`, conditional `just_audio`). No
  `dependency_overrides` and no per-app pins anywhere.
- **Upgrade path:** sound for released apps. The building app's path needs ARC-72 so weekly releases don't push it
  backwards and its SHA isn't recorded behind a gate.
