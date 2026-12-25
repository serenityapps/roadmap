# Software-engineer review · round 3

Reviewer: `software-engineer` (agents/software-engineer.md). Round 3 under agents/README.md: I checked only my open
findings (SE-113, SE-114, SE-115) and what the round-2 fixes broke in my lane. No new minors. Inputs:
`reviews/round2/software-engineer.md`, `reviews/round2/resolution.md`, the current `specs/PLATFORM.md` (§3.1, §3.2,
§3.3, §4, §6, §7.11, §8, round-2 fix change log) and `specs/units.md` (§4, §10). For engineering side effects I also
read the specs the other round-2 fixes touched: `pdf-tools.md` (§8.7 item 4, PDF-E0, PDF-1), `focus-timer.md`
(§8.1, FOC-3) and `interval-timer.md` (F21, INT-4, INT-10).

Method: each id was checked against the **current spec text**, not just the log.

Counts: open round-2 findings **3 of 3 resolved**. **New: 0 blockers, 4 majors** (SE-116 to SE-119). All four come
from the SEC-30 and SEC-29 fixes. ARC-72, ARC-73, UX-62 and the focus-timer rename added no plan cycle and no
untestable done-when.

| Spec | Verdict |
| --- | --- |
| PLATFORM | approve with changes (SE-116, SE-117, SE-118, SE-119) |
| pdf-tools | approve with changes (SE-119: PDF-E0 done-when) |
| units | approve |
| compass, level, magnifier, qr, sound-meter, interval-timer, focus-timer, metronome, tuner, white-noise, voice-recorder, image-resizer, habits, steps, water, bill-split, meds, doc-scanner | approve |

---

## Engineering review: PLATFORM · round 3
Spec: specs/PLATFORM.md

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-116 | major | §3.1 `android_app_dependencies`, §6 managed files, PLT-14e (caused by SEC-30) | The app's `dependencies {}` block is now managed by `sync`, but the desugaring entry is marked "only where a plugin requires it", and nothing tells `sync` how to decide. `flutter_local_notifications` (serenity_notify) won't build without `coreLibraryDesugaring(...)` plus `isCoreLibraryDesugaringEnabled = true` in `compileOptions`. Before SEC-30 the agent would have added the line in FOC-4. Now the app can't add it, because `check` fails on any line `sync` didn't write. The fix needs a `serenity_tool` change, which is a gate path. So focus-timer, and every later notify app, stalls mid-night waiting for the maintainer (ENGINEERING §17: the plan must be buildable in order). | Add a row to the §6 derivation table: "`capabilities` contains `notify` → `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:<pinned>")` in `dependencies {}` and `isCoreLibraryDesugaringEnabled = true` in the managed SDK block's `compileOptions`". Replace the §3.1 comment "only where a plugin requires it" with "derived: `notify` capability (§6)", and do the same for junit ("derived: `tests.android_unit: true`"). Add to PLT-14e's done-when: "a fixture app with `notify` gets both desugaring lines; one without gets neither". Add to PLT-35a's done-when: "the catalog release build with `serenity_notify` succeeds". |
| SE-117 | major | §6 managed files (pbxproj), §3.2 last bullet, PLT-14e done-when "`sync` restores both" (caused by SEC-30) | `sync` is asked to rewrite the Runner's Swift package references in `project.pbxproj`. Removing one package touches five cross-referenced sections of an OpenStep plist: `XCRemote/LocalSwiftPackageReference`, `XCSwiftPackageProductDependency`, `PBXBuildFile`, the frameworks phase and the project's `packageReferences`/`packageProductDependencies`. Flutter's own SwiftPM migration also edits these. A safe Dart pbxproj editor doesn't fit in the same ≈400-line PR as the Gradle block (ENGINEERING §17). A hand-rolled one risks corrupting the Xcode project in every app it touches, and the corruption only shows in `build-ios` on macOS. Detecting the problem is enough to close the threat. | iOS half becomes **check-only**. `check` fails when `project.pbxproj` has any `XCRemoteSwiftPackageReference`, or any `XCLocalSwiftPackageReference` whose path isn't Flutter's generated `FlutterGeneratedPluginSwiftPackage`. `sync` doesn't write the pbxproj. Fixing a red check is a manual revert. Remove the pbxproj from the §6 managed-file list and keep it in the §3.2 check list. Change PLT-14e's done-when to: "an extra Maven line fails `check` and `sync` restores it; a fixture with an extra remote SwiftPM reference and one with an extra local reference each fail `check`; template app passes; second `sync` run idempotent". The §7.11 plan to drop the pbxproj gate path after PLT-14e can stay, because `check` (dual-SHA, required) now guards it. |
| SE-118 | major | §3.3 "Native artifacts", §4 kit `native-deps` job, §7.11 `lockdiff`, PLT-15c (caused by SEC-30) | `lockdiff` (a required check) compares the PR's resolved native list with "the base's", which is saved as an **artifact on `main`**. A run for the PR's exact base SHA may not exist or may be gone: artifacts expire (90 days by default), and main runs can be path-filtered or cancelled when the nightly agent auto-merges PRs back to back. The spec doesn't say what happens then. Fail closed blocks every lock-changing PR. Pass open silently skips the native-artifact gate. Either way the required check behaves differently from run to run. | Make the list a committed file, like a lockfile. Kit keeps `native-deps.lock` (sorted: Android `group:name:version` from `releaseRuntimeClasspath`, iOS pod and package names with versions). The `native-deps` job regenerates it and fails if it differs from the committed file ("run `serenity_tool native-deps --write`"). `lockdiff` diffs the base and head versions of that file from git, so no artifacts are needed. Add to PLT-15c's done-when: "a PR whose committed `native-deps.lock` is stale fails `native-deps`; `lockdiff` passes with no artifacts present". |
| SE-119 | major (until verified) | §4 `build-android.yml` network tree-shaking step, PLT-49c done-when; pdf-tools §8.7 item 4 and PDF-E0 (caused by SEC-29) | The step fails if the code-size JSON shows **any** retained `dart:_http` or `dart:io` HTTP/socket code. Nobody has checked whether a plain Flutter release build without pdfrx already keeps some `dart:_http` or socket classes, through `dart:io` initialisation or framework code like `NetworkAssetBundle` or `NetworkImage`. If it does, the gate is red for every app it runs on. Worse, PDF-E0's scratch app "fails", and the spec then sends the maintainer a fork ADR (`0003-pdfrx-fork.md`) that nobody needs, with PDF-1 blocked behind it. Neither done-when has a negative control. | Add a control run. In PLT-49c, first run the step on the unmodified template app and record what it retains in `workflows/tree-shake-baseline.json`. The rule becomes: no `package:http/` library at all, and no `dart:_http`/socket library or class beyond the baseline. Add to PLT-49c's done-when: "the unmodified template app passes the step". In pdf-tools, PDF-E0's done-when reads "no `package:http/` code retained and no `dart:_http`/socket code beyond the template baseline". To verify, run `flutter build apk --release --target-platform android-arm64 --analyze-size` on the template and look at the `dart:_http` node in the JSON. If the baseline is empty, the original rule stands and this finding closes. |

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-113 | resolved | PLT-55's done-when now uses a catalog integration test over an existing kit channel (`ScreenAwake`/`Haptics`, PLT-9d). PLT-9d lands before UNT-3, which comes earlier than PLT-55. PLT-20 runs the `bmgr` test in the PLT-55 job and says it needs PLT-55. PLT-55 lands before PLT-17, and PLT-20 comes after PLT-17, so there's no cycle. "Deleting it turns the job red" holds because `flutter test` exits non-zero when no tests run. |
| SE-114 | resolved | §4 `integration-test.yml` now says: non-Play `default`/`google_apis` image, `adb root` before phase 2, real triggers (`install -r`, `cmd alarm set-timezone`, `auto_time 0` + root `date`, root `am broadcast … -p`). Flags are verified on API 34 in PLT-45, and PLT-45's done-when asserts one receiver log line per event on the CI runner image. App ACs (steps F5, meds F9, habits) are unchanged. Reinstalling with `install -r` between the two phases is safe because the phases are separate instrumentation runs. |

### Declined to judge
- A second `dependencies {}` block, or `project.dependencies.add(...)`, elsewhere in `build.gradle.kts` would get past "manage the block". The `releaseRuntimeClasspath` forbidden-group check catches the outcome. Whether `check` should also allow only one block belongs to `security-expert`.
- ARC-72's `downstream` "asks for a rebase when an app is ahead": this may cause rebase churn on open kit PRs while units pins newer `main` SHAs. That's a process cost, not a defect, and belongs to `software-architect`. The done-whens (PLT-15a/b) are testable with fixtures.
- ARC-73 seam (`TrashRetention` in `serenity_time`, presentational ds widgets, core `RecentlyDeletedSection`): there's no new cycle, and PLT-39b's policy check is testable. Nothing to raise.
- Whether `com.google.android.play:core*` in `forbidden_native_groups` also catches the newer split Play libraries (`com.google.android.play:review`, `app-update`) is a list-content question for `security-expert`.

### Questions for the maintainer
- None new.

Verdict: approve with changes

---

## Engineering review: units · round 3
Spec: specs/units.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| SE-115 | resolved | UNT-3's Needs are now UNT-2, PLT-9, PLT-11, PLT-16c. UNT-11's Needs are UNT-9, PLT-11, PLT-12. PLATFORM PLT-11 "Lands before" is UNT-3. The §10 preamble says no app-local relaunch helper. PLT-11 needs only PLT-8 (`FakeClock`), PLT-9a (file-backed stores) and the imported ds components, all of which land before UNT-3, so there's no new cycle. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## Engineering review: pdf-tools · round 3
Spec: specs/pdf-tools.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-119 | major (until verified) | §8.7 item 4, §10 PDF-E0 | Same finding as in PLATFORM above. PDF-E0's done-when ("no `package:http/` or `dart:_http` code retained", else the fork ADR) has no baseline. If a plain Flutter release build already keeps some `dart:_http`, PDF-E0 wrongly ends in a fork question and PDF-1 waits. | PDF-E0's done-when: "no `package:http/` code retained and no `dart:_http`/socket code beyond the template baseline (PLT-49c)". In §8.7 item 4, say the same. PDF-1 is unchanged. |

### Previous findings
- None open in this spec. The SEC-29 additions to PDF-1 (a scratch `Pdfrx.createHttpClient` call turns the policy and tree-shaking checks red) are testable.

### Declined to judge
- Whether `http` really is tree-shaken when only `openFile`/`openData` are called is an engineering spike outcome that PDF-E0 answers. Accepting the network exception is `security-expert`'s call.

### Questions for the maintainer
- None new.

Verdict: approve with changes

---

## Other app specs · round 3

No open SE findings. Side-effect checks:
- **focus-timer:** `FocusRun` in `domain/use_cases/focus_run.dart` (§8.1, FOC-3). The model `focus_session.dart` keeps its name, and no spec still refers to a `FocusSession` use case. FOC-3's `relaunch()` test needs PLT-11, which lands long before it. Verdict: approve.
- **interval-timer (UX-62):** F21's three a11y tests are observable semantics-flag assertions. INT-4 runs tests 2–3 (voice off, no engine needed). INT-10 runs test 1 and test 2 with `noEngine`, after `SpeechRenderer` (PLT-34). No ordering gap. Verdict: approve.
- **steps, compass, level, qr** (app-owned native code, now under managed Gradle blocks): steps says it needs only `SensorManager` and `androidx.core` from the embedding. Any future Android dependency goes through the `android_app_dependencies` allowlist, which is a gate path by design. `testImplementation(junit)` is covered once SE-116's derivation is written. Verdict: approve.
- **magnifier, sound-meter, metronome, tuner, white-noise, voice-recorder, image-resizer, habits, water, bill-split, meds, doc-scanner:** untouched by the round-2 fixes, or touched only by ARC-73 (no app named core `TrashRetention`). Verdict: approve.
