# Software-engineer review · round 4 (final)

Reviewer: `software-engineer` (agents/software-engineer.md). This is the final round under agents/README.md. I checked
only my open findings (SE-116 to SE-119) and whether the round-3 fixes broke anything in my lane. No new minors. If I
couldn't approve something, it would go to "Questions for the maintainer" instead of the findings table. Nothing did.

Inputs: `reviews/round3/software-engineer.md`, `reviews/round3/resolution.md`, and the changed parts of
`specs/PLATFORM.md`: §1 tree, §3.1 `android_app_dependencies` / `forbidden_native_exceptions`, §3.2 check list and
kit-ancestry step, §3.3 native artifacts and Play Billing, §4 `ci.yml` / `build-android.yml` / kit jobs, §6 derivation
table and managed files, §7.11, PLT-14e, PLT-15b, PLT-15c, PLT-16a, PLT-35a, PLT-49c, "Not verified", and the round-3
change log. From `specs/pdf-tools.md` I read §8.7 items 4–5, PDF-E0, PDF-1 and Q5. For side effects of the other
round-3 fixes I read `specs/interval-timer.md` (F21, §8.1 `CuePlanner`/`WorkoutSession`, R4, INT-4, INT-10).

Method: I checked each id against the **current spec text**, not just the resolution log.

Counts: **4 of 4** open findings resolved. **New: 0 blockers, 0 majors.**

| Spec | Verdict |
| --- | --- |
| PLATFORM | approve |
| units | approve |
| pdf-tools | approve |
| compass | approve |
| level | approve |
| magnifier | approve |
| qr | approve |
| sound-meter | approve |
| interval-timer | approve |
| focus-timer | approve |
| metronome | approve |
| tuner | approve |
| white-noise | approve |
| voice-recorder | approve |
| image-resizer | approve |
| habits | approve |
| steps | approve |
| water | approve |
| bill-split | approve |
| meds | approve |
| doc-scanner | approve |

---

## Engineering review: PLATFORM · round 4
Spec: specs/PLATFORM.md

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-116 | resolved | The desugaring entry now comes from data, not judgement. §3.1 has `when: {plugin: flutter_local_notifications}` plus `compile_options: {isCoreLibraryDesugaringEnabled: true}`, and junit has `when: {serenity_yaml: tests.android_unit}`. §6 has derivation rows for both. The managed-files list covers the SDK block's `compileOptions` and the whole `dependencies {}` block. §3.2 `check` compares both and fails on an entry with no `when` or an unknown one. PLT-14e's done-when covers: notify vs non-notify fixtures, units getting only junit, an `apps: [steps]` entry not written into units, and the missing-`when` failure. PLT-35a's done-when requires the catalog release build with `serenity_notify` to succeed. Because `plugin` is evaluated over the resolved closure, the rule stays correct if another kit package ever pulls `flutter_local_notifications`. FOC-4 no longer needs an app-local Gradle edit, so focus-timer can't stall on a gate path. |
| SE-117 | resolved | The pbxproj side is check-only. It is out of the §6 managed list, with a "Not managed, check-only" note. §3.2 fails on any `XCRemoteSwiftPackageReference` and on any `XCLocalSwiftPackageReference` other than Flutter's generated plugin package. `sync` never writes the file. PLT-14e's done-when matches the wording I proposed. The exact generated path string is in "Not verified", and PLT-14e reads it from the template first. pdf-tools' iOS PDFium XCFramework comes in through the plugin's own `Package.swift` inside the generated package, not through a Runner reference, so the rule doesn't trip on it. §7.11 dropping the pbxproj from gate paths after PLT-14e is sound: the required dual-SHA check guards it. |
| SE-118 | resolved | Kit commits `native-deps.lock`, built from `native-probe/` (every `packages/*` member and every `app_direct_dependencies` plugin). The `native-deps` job regenerates the file and fails when it is stale. `lockdiff` diffs the base and head versions from git, so no artifacts are needed (§1 tree, §3.3, §4 kit jobs, §7.11). PLT-15c's done-when has the stale-lock failure, "`lockdiff` passes with no artifacts present", and an app-direct-plugin fixture. The required check now behaves the same on every run. |
| SE-119 | resolved | A control baseline is in place. PLT-49c first records what the unmodified template retains, in `workflows/tree-shake-baseline.json` as `{flutter, retained}`. The rule is now "no `package:http/` at all, and no `dart:_http`/socket code beyond the baseline". If the baseline is empty, the original rule stands. PLT-49c's done-when starts with "the unmodified template app passes the step". A Flutter-version mismatch fails with "regenerate the baseline" instead of passing silently. The baseline is listed under "Not verified". |

### Declined to judge
- Author notes, non-blocking and not findings (round 4 allows no new minors). Both can be folded in when convenient:
  (a) The §3.3 "Flutter upgrades" bullet doesn't yet say that the monthly bump also regenerates
  `workflows/tree-shake-baseline.json`, in a workflows PR that lands before the kit release. The step's own error
  message already says this, and the bump is maintainer-approved anyway (`platform.yaml` is a gate path), so nothing
  stalls. (b) The `native-deps` job builds the iOS part with `flutter build ios --config-only`, which reliably writes
  `Podfile.lock`. It may not resolve SwiftPM, in which case it won't write `Package.resolved`. PLT-15c is a gate-path
  PR in kit `.github/**`, so the agent can add `xcodebuild -resolvePackageDependencies` in the same PR if its first run
  shows the file missing. Worth adding to "Not verified". Note too that SwiftPM binary targets (the PDFium
  XCFramework) never appear in `Package.resolved`. Whether that coverage gap matters is for `security-expert`.
- `native-deps.lock` drifting on `main` when an upstream plugin uses a dynamic Maven or CocoaPods version: a red
  `native-deps` there is the intended detection, not flakiness. Nothing to raise.
- `kit-ancestry` (SEC-31) adds an online step. `pub get` already clones kit over the network, so this is no new
  flakiness class. A ref that is reachable only from `refs/pull/*` makes `merge-base` exit 128, which still fails
  closed. Policy belongs to `security-expert`.
- ARC-74's `when` shapes, the `forbidden_native_exceptions` fallback order and the Play Billing check (PLT-13b,
  PLT-16a): all testable as written. The internal-track test purchase is marked "before any release", so it doesn't
  block nights. List content is for `security-expert`, structure for `software-architect`.

### Questions for the maintainer
- None.

Verdict: approve

---

## Engineering review: pdf-tools · round 4
Spec: specs/pdf-tools.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-119 | resolved | §8.7 item 4 now uses the control baseline. Item 5 (fallback B) triggers only on `http` code, or socket code beyond the template baseline. PDF-E0 runs the template control first and then the scratch app. Its done-when reads "no `package:http/` code retained and no `dart:_http`/socket code beyond the template baseline", and the PDF-E0 numbers feed PLT-49c's baseline file. Q5 matches. The order still holds: PDF-E0, then PLT-49c, then PDF-1. A false fork ADR can no longer block PDF-1. |

### Declined to judge
- Accepting the `http` network-dependency exception (option A) is `security-expert`'s call.

### Questions for the maintainer
- None new.

Verdict: approve

---

## Engineering review: units · round 4
Spec: specs/units.md (+ specs/PLATFORM.md)

No open findings since round 3 (SE-115 resolved). The round-3 fixes don't change units' plan. Its managed Gradle
block gets junit only if `tests.android_unit` is set (PLT-14e fixture), and PLT-16a asserts that units passes with
core billing. Findings: none. Questions: none.

Verdict: approve

---

## Other app specs · round 4

No open SE findings. Side-effect checks on the round-3 fixes:
- **interval-timer (UX-63):** `CuePlanner` stays pure. It takes a `VoiceStatus` value and returns
  `CuePlan(cues, boundaries)`, and it is re-planned on start, resume and any cue-settings change. `WorkoutSession`
  publishes the current `BoundaryMark.voiceSpoken`, and the view model sets the flag to its inverse. F21 tests 4–6 are
  observable semantics assertions driven by `FakeSpeechRenderer`, and they run in INT-10 after `SpeechRenderer`
  (PLT-34). No ordering gap, no untestable done-when. Verdict: approve.
- **focus-timer, habits, water, meds** (notify apps): desugaring is derived (SE-116), so their notify items need no
  app Gradle edit. Verdict: approve.
- **steps, compass, level, qr** (app-owned native code): any future Android dependency uses the `when: {apps: [...]}`
  shape, and junit comes from `tests.android_unit`. Verdict: approve.
- **compass, level, magnifier, qr, sound-meter, metronome, tuner, white-noise, voice-recorder, image-resizer, habits,
  steps, water, bill-split, meds, doc-scanner:** the round-3 fixes either didn't touch them or added nothing in this
  lane (the PLT-39b plural labels are `String Function(int)` with locale tests). Verdict: approve.
