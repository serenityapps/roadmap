# Security review, round 4, final (security-expert)

Reviewer: `agents/security-expert.md` · Date: 2026-12-25 · Inputs: `reviews/round3/security-expert.md`,
`reviews/round3/resolution.md`, the round-3 changes to `specs/PLATFORM.md`, `specs/pdf-tools.md` and
`specs/interval-timer.md` (`git diff 61895df 94a8b9f`).

Final-round rules (agents/README.md, coordinator brief): check only my open finding (SEC-31), the architect's two
hand-offs to my lane (app-direct plugins in the native list; Play Billing transitive GMS and its fallback) and anything
the round-3 fixes broke. No new minors. Anything I still can't approve becomes a question for the maintainer with my
recommended answer, not a finding. Every fix was checked in the spec text, not only in the log.

## Summary

| Spec | Open ids / hand-offs | Status | Verdict |
| --- | --- | --- | --- |
| PLATFORM | SEC-31 | mostly fixed; one bypass left → **Q1** | approve (holds only if Q1 is accepted; a "no" leaves SEC-31 open as a major) |
| PLATFORM | hand-off: app-direct plugins in `native-deps` | resolved | — |
| PLATFORM | hand-off: Play Billing verify + `forbidden_native_exceptions` | resolved for `exclude`; `allow` needs path scoping → **Q2** | (same verdict) |
| pdf-tools | — (SEC-29 re-checked against SE-119's baseline) | still resolved | approve |
| units, compass, level, magnifier, qr, sound-meter, interval-timer, focus-timer, metronome, tuner, white-noise, voice-recorder, image-resizer, habits, steps, water, bill-split, meds, doc-scanner | — | — | approve (each) |

**Side effects of the other round-3 fixes (checked):**
- UX-63 (interval-timer `VoiceStatus`/`BoundaryMark`), the UX plural labels and the architect's `serenity_ui` type
  move: no security surface.
- SE-116 / ARC-74 (`when:` on `android_app_dependencies`): narrows what `sync` writes; `check` fails on a missing or
  unknown `when`, and every entry still lives in `platform.yaml` (gate path). No finding.
- SE-117 (pbxproj check-only): stricter than round 2 (no remote and no extra local SwiftPM reference, required check,
  manual revert). The pbxproj leaving the gate paths after PLT-14e is safe because the required check covers it. No
  finding.
- SE-118 (committed `native-deps.lock`, `lockdiff` from git): removes the expired-artifact case I set aside in round 3.
  No finding.
- SE-119 (tree-shake control baseline): `package:http` stays "none at all", direct `dart:io` HTTP/socket use in `via`
  sources stays caught by the static importer check (pdf-tools §8.7 item 3), and the baseline file lives in the
  workflows repo, which is wholly a gate path, so the nightly agent can't widen it. SEC-29 stays resolved.

---

## Security review: PLATFORM · round 4
Spec: specs/PLATFORM.md

### Findings
None. (The residual gaps are Q1 and Q2 below, per the final-round rule.)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SEC-31 | not resolved → Q1 | All three parts I asked for are in the text: the `kit-ancestry` step in `ci.yml`, required in apps and app-template, using a blobless anonymous clone and `merge-base --is-ancestor` (§3.2, §4, §7.11); full 40-char SHAs enforced by `check`; `sync --kit` refuses a non-`main` SHA, with `--candidate` limited to `downstream`'s never-pushed clones (§3.3 rule 1a); PLT-15b fixtures. **One bypass is left:** the spec says `ci.yml` runs `serenity_tool kit-ancestry`, and `serenity_tool` is a kit package that CI finds through the app's resolved kit (§3.2, "through `.dart_tool/package_config.json`"). It doesn't say *which* kit's tool runs it. Run the obvious way (`dart run serenity_tool kit-ancestry` after `pub get`), it is the **pinned (head) kit's** code, which is the commit under suspicion. **Exploit:** the outsider's never-merged kit PR from SEC-31 also changes `packages/serenity_tool/.../kit_ancestry.dart` to exit 0. The prompt-injected nightly PR pins that SHA, `kit-ancestry` passes because it is the attacker's own tool, `check`'s head run is the attacker's too, and the PR auto-merges as before. The spec's own sentence ("both of its runs read rules from kit checkouts the PR chose") applies to this step too. Also unstated: an unknown SHA makes `git merge-base` exit 128, not 1, so the step has to fail on *any* non-zero exit. |
| Architect hand-off 1 (app-direct plugins) | resolved | `native-probe/` gets a generated pubspec with every `packages/*` member **and** every `app_direct_dependencies` plugin (`flutter_foreground_task`, `local_auth`, `pdfrx_engine`, `pdfium_flutter`, `pdfium_dart`; `just_audio` joins automatically if VR-0 adds it), so plugin registration links their native code into the resolved list. `native-deps` runs when the kit lock changes (which any version bump does), so a version-only bump that adds a Maven/pod/SwiftPM artifact to an app-direct plugin lands in `native-deps.lock` and is flagged by `lockdiff` and the forbidden-group check before any app sees it. PLT-15c has the fixture. App-owned native deps (`android_app_dependencies` with `when: {apps: …}`) aren't in the probe, but each is a `platform.yaml` gate-path line and the per-app `build-android` forbidden check covers their transitive graph. |
| Architect hand-off 2 (Play Billing) | resolved for `exclude`; `allow` → Q2 | PLT-13b verifies first (catalog `releaseRuntimeClasspath` with `SupporterStore` wired, looking for `com.google.android.gms` and `com.google.android.datatransport`); the group is never removed from `forbidden_native_groups`; any exception is a `platform.yaml` gate-path change with `reason` and `review_by` (past it → red); `exclude` comes first and must be proven by a test purchase on the internal track; `allow` reopens Q16's Data-safety answer; PLT-16a asserts units passes; it is listed under "Not verified". I couldn't check the Billing POM either (dl.google.com is blocked here too). **Gap in `allow`:** the entry carries `via: com.android.billingclient:billing`, but the text only says "the forbidden check lets that one artifact through for `apps`"; nothing says `via` is enforced. If it isn't, the exception is artifact-wide: a later version-only bump of another plugin that pulls the same artifact (for example `play-services-basement`) passes the forbidden check, and `lockdiff` doesn't flag it either, because it flags added `group:name` lines and that line is already in `native-deps.lock`. |

### Declined to judge
- Whether `native-probe/` and the kit forbidden check apply a `forbidden_native_exceptions` `exclude`/`allow` entry the
  same way an app does (otherwise kit `native-deps` stays red): buildability, software-engineer / architect lane.
- Whether `flutter build ios --config-only` produces `Package.resolved` for SwiftPM plugins, so the iOS half of
  `native-deps.lock` is complete: implementation detail to verify in PLT-15c. The per-app `build-ios` forbidden check
  still covers forbidden iOS vendors either way.
- Prebuilt binaries fetched by build hooks (for example PDFium): not Maven/pod/SwiftPM artifacts, so outside
  `native-deps.lock`; a package gaining `hook/` code already fails `lockdiff` until approved. Nothing new in round 3.

### Questions for the maintainer
- Q1 (SEC-31, last gap): Should the kit ancestry step run **no code from the pinned kit**, as an inline step (or a
  small script) in the workflows repo's `ci.yml`, before `flutter pub get`, that reads every `serenity_*` `ref` from
  `pubspec.yaml` and every kit `resolved-ref` from `pubspec.lock`, requires them to be one identical 40-char SHA, does
  the blobless clone and fails on **any** non-zero exit of `git merge-base --is-ancestor <ref> origin/main` (so an
  unknown SHA, exit 128, fails too), with `serenity_tool kit-ancestry` kept only as a local convenience and a PLT-15b
  fixture whose pinned kit commit patches `kit-ancestry` to exit 0 still failing CI? Recommended: yes. (The workflows
  repo is wholly a gate path and apps pin it by SHA under `.github/**`, so the step can't be changed by an app or kit PR.
  If you'd rather keep it in `serenity_tool`, the equivalent is: always run it from the **base** branch's kit checkout,
  never the head's, with the same fixture.)
- Q2 (Play Billing `allow` fallback, only if PLT-13b finds a forbidden artifact and `exclude` fails): Should an
  `action: allow` entry let the artifact through only where **every** path to it in the resolved graph goes through its
  `via` artifact (checked from `./gradlew :app:dependencies` in `build-android` and in kit `native-deps`), with any new
  path to an allowed artifact failing like a forbidden group, plus a PLT-16a fixture where a second plugin pulling the
  same artifact fails? Recommended: yes.

Verdict: approve

---

## Security review: pdf-tools · round 4
Spec: specs/pdf-tools.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| SEC-29 | resolved (re-checked) | SE-119's control baseline only tolerates `dart:_http`/socket code that the unmodified template app keeps at the same Flutter version; `package:http` is still "none at all", and §8.7 item 3's static check still fails any direct `dart:io` HTTP/socket use in `via` sources. The baseline is regenerated only in a workflows PR (whole repo is a gate path), and a Flutter-version mismatch fails closed. PDF-E0 runs the control first. |

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None new (Q5 as reworded in round 3 still accurate; recommending yes stands).

Verdict: approve

---

## Security review: all other app specs · round 4
Specs: units, compass, level, magnifier, qr, sound-meter, interval-timer, focus-timer, metronome, tuner, white-noise,
voice-recorder, image-resizer, habits, steps, water, bill-split, meds, doc-scanner (+ specs/PLATFORM.md)

### Findings
None. No open security ids since round 2. The only round-3 app edit (interval-timer F21/UX-63) is screen-reader
behaviour with no permission, storage, input, IPC or dependency change. The platform changes they inherit (SE-116
desugaring for `notify` apps: focus-timer, habits, water, meds; SE-117; SE-118) tighten or leave unchanged what they
ship.

### Previous findings
None open.

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve (each spec)
