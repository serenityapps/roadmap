# Software-architect review · round 4 (final)

Reviewer: software-architect (agents/software-architect.md). This is the final round, a read-only re-review under
agents/README.md. It covers only this lane's open items (ARC-74 and the three round-3 wording notes) and anything the
round-3 fixes broke in this lane. No new minors. Anything I still can't approve goes under "Questions for the
maintainer" with a recommended answer, not into the findings.

Inputs: `reviews/round3/software-architect.md`, `reviews/round3/resolution.md`, and `specs/PLATFORM.md` as it stands now.
In PLATFORM I read §1 tree, §3.1 `platform.yaml`, §3.2 the check and kit-ancestry, §3.3 rollout, native-deps and Play
Billing, §4 `ci.yml`/`build-android.yml`/`kit.yml`, §6 derivations and managed files, §7.11, PLT-14e/15b/15c/49c/39b and
"Change log, round-3 review fixes". I also read the app specs the round-3 fixes touched (interval-timer, pdf-tools). I
checked each status in the spec text, not only in the log.

## Summary

| Spec | Open from round 3 | Resolved | Not resolved | New findings | Questions | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
| PLATFORM | ARC-74 + 3 notes | 4 | 0 | 0 | 2 (round-4 rule) | approve |
| units, compass, level, magnifier, qr, sound-meter, interval-timer, focus-timer, metronome, tuner, white-noise, voice-recorder, image-resizer, habits, steps, water, bill-split, pdf-tools, meds, doc-scanner | none | n/a | 0 | 0 | 0 | approve |

ARC-74 is fixed as proposed. The three round-3 notes are applied. The round-3 fixes changed no package boundary and
dependency direction is unchanged. They added no per-app library version and copied no CI step. Two round-3 fixes
leave a gap in this lane. SE-119 records the tree-shake baseline in `workflows` keyed to a single Flutter version,
which reverses the upgrade order for that one file. SE-118 doesn't say how `native-probe` resolves its packages or
gets its Android/iOS project. Under the final-round rule, both go below as maintainer questions, each with a
one-paragraph recommended answer. PLATFORM's mechanical verdict is approve. Answering yes to Q1 and Q2 is what makes
that approval clean.

---

## Architecture review: PLATFORM · round 4
Spec: specs/PLATFORM.md

### Findings
None. Final round: residual items are under Questions.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-74 | resolved | §3.1: every `android_app_dependencies` entry is `{dep, when, compile_options?}`, and `when` is one of `{plugin}` (over the app's resolved dependency closure), `{serenity_yaml}` or `{apps}`. The desugaring entry is `when: {plugin: flutter_local_notifications}` with `compile_options: {isCoreLibraryDesugaringEnabled: true}`, and junit is `when: {serenity_yaml: tests.android_unit}`. The `apps: [steps]` shape is shown commented out. §3.2: `check` fails, in kit and in every app, on a missing or unknown `when`. §6: the derivation table has the notify and `android_unit` rows, and the managed block holds only matching entries. PLT-14e done-when has all three cases (units gets junit only, the notify fixture gets the line and flag and the non-notify one gets neither, `apps: [steps]` isn't written into units) plus the missing-`when` failure. Scoping now matches `app_direct_dependencies` and `network_dependency_exceptions`. |
| Note 1 (merge ref) | resolved | §3.3 diagram: `sync --candidate --kit <merge SHA of refs/pull/N/merge>`, with the reason. Rule 1a adds the "rebase this PR on main" failure for an app whose `ref` is newer than the merge SHA. |
| Note 2 (`state: released`) | resolved | §3.3 rule 1: a kit PR opened with the app's RC sets `released`, and `state` is documentation-grade with nothing gating on it. |
| Note 3 (types live in `serenity_ui`) | resolved | §2.3 (core *builds* the labels), §5 W7 and PLT-39b all say `TrashRow`, `RecentlyDeletedLabels` and `MissingMediaLabels` are defined in `serenity_ui`. The plural-function change (UX note) doesn't move the seam. |

### Side effects of the round-3 fixes (checked; no finding unless under Questions)
- **SEC-31 `kit-ancestry`:** it lives once, in the shared `ci.yml` (`kind: app`), so no app copies it. It is the
  only online step: anonymous and blobless, no token. Fan-out PRs pin release SHAs on `main`, so they pass.
  `downstream` uses `--candidate` and never pushes, so it can't leak a non-main pin. "Main only" was already the
  model ("any green kit `main` SHA", rollback = revert and release, no kit release branches), so released apps lose
  no hotfix path. The cost is that a GitHub outage now turns app CI red, which is acceptable for a public read.
- **SE-116 / ARC-74:** the `{plugin}` selector and the §6 "capabilities contain `notify`" row describe one rule from
  two sides. Today they agree because only `serenity_notify` brings `flutter_local_notifications`. If another package
  ever brings it, the `{plugin}` form is the one that stays correct. No change needed.
- **SE-117 (pbxproj check-only):** iOS stays data-checked, not hand-scripted, and the gate-path list shrinks after
  PLT-14e. That's the right direction.
- **SE-118 (`native-deps.lock`, `native-probe/`):** one committed file that `lockdiff` reads from git. This is
  simpler than the artifact handoff it replaces. See Q2 for the one gap.
- **SE-119 (tree-shake baseline):** the check stays in shared `build-android.yml` and is triggered by data. Where the
  baseline lives is Q1.
- **Play Billing hand-off (`forbidden_native_exceptions`):** it is data in `platform.yaml` (a gate path), applied
  by `sync`, and the group is never deleted from the forbidden list. It's in the right home. Q2's answer also covers
  `native-probe` getting the same exclude.
- **interval-timer UX-63 (`CuePlanner`/`VoiceStatus`/`BoundaryMark`):** app-local pure domain over
  `serenity_audio`'s availability. No new shared seam and no copy.
- **pdf-tools SEC-29/SE-119 rewording:** it only points at the PLATFORM baseline and has no app-local CI.

### Declined to judge
- Whether the template's release build retains any `dart:_http`/socket code at all (SE-119 premise). That's
  software-engineer/security; PLT-49c measures it.
- Whether the Play Billing Library pulls `gms`/`datatransport`. That's security; PLT-13b checks it.
- The leftover round-3 minors (voice-recorder `RetentionPolicy` and doc-scanner purge → `TrashRetention`, the §2.1
  `serenity_time` users count). These are minors, and none are allowed now. The author can still fold them in.

### Questions for the maintainer
(Numbered for this review. The author renumbers after Q17.)
- **Q1: should the tree-shake baseline live in kit and be regenerated in the same kit PR that bumps Flutter,
  instead of in `workflows`?** Recommended: **yes.** Today `workflows/tree-shake-baseline.json` holds one
  `{flutter, retained}` pair (§4 `build-android.yml`, PLT-49c) and fails on a version mismatch. The change log says
  "keyed by Flutter version", but §4 holds one pair. A Flutter bump (monthly, §3.3) happens in kit `platform.yaml`.
  So the sequence is: fan-out reaches pdf-tools, pdf-tools goes red, then a `workflows` PR re-records the baseline
  (it needs app-template already on the new Flutter), then a bot PR bumps `workflows_sha` in kit, then a second kit
  release and fan-out. That reverses the workflows → kit order (ENGINEERING §1 as amended) for one data file and
  costs an extra release every month. Fix: move the file next to `platform.yaml` (e.g. `kit/tree-shake-baseline.json`,
  a gate path). `serenity_tool tree-shake-baseline --write` regenerates it on a synced template clone, the same way
  `native-deps.lock` is regenerated, and a kit job fails when it is stale against `platform.flutter`.
  `build-android.yml` reads it from the kit checkout through `package_config.json`, as `check` reads `platform.yaml`.
  PLT-49c's done-when gains: "a kit PR that bumps `platform.flutter` without regenerating the baseline fails." Then
  a Flutter bump stays one kit PR, and pdf-tools never goes red for bookkeeping.
- **Q2: should `native-probe/` be a kit workspace member (`resolution: workspace`, its generated pubspec committed
  and staleness-checked like `native-deps.lock`), with its `android/`/`ios/` produced by `sync` as a synthetic app
  that has every capability, every `{plugin}`/`{serenity_yaml}` entry and every `forbidden_native_exceptions`
  exclude?** Recommended: **yes.** The spec says what goes in its pubspec (§1, §3.3) but not where it resolves or who
  maintains its native project. Outside the workspace, `pub get` would pick its own versions, so `native-deps.lock`
  could describe native code that differs from what apps ship from the kit lock. With a hand-kept Gradle project, a
  PLT-13b `action: exclude` written into apps but not into the probe would turn `native-deps` permanently red. And
  every Flutter/AGP bump would need a manual edit in a third app project. Add to PLT-15c's done-when: "`native-probe`
  resolves from the kit lock (no separate lock), `serenity_tool check` passes on it, and a fixture
  `forbidden_native_exceptions` exclude reaches its Gradle block."

Verdict: approve

---

## Architecture review: app specs · round 4 (final)
Specs: specs/{units, compass, level, magnifier, qr, sound-meter, interval-timer, focus-timer, metronome, tuner,
white-noise, voice-recorder, image-resizer, habits, steps, water, bill-split, pdf-tools, meds, doc-scanner}.md
(+ specs/PLATFORM.md)

### Findings
None. The round-3 edits to app specs, interval-timer (UX-63) and pdf-tools (SE-119 wording), add no app-local copy
of shared code, no per-app library version and no per-app CI step. Q1 and Q2 change only PLATFORM, and pdf-tools
§8.7/PDF-E0 need only their path reference updated if Q1 is accepted.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-27 … ARC-71 | resolved / dispute accepted (unchanged since round 2) | nothing in the round-3 fixes reopens them |

### Declined to judge
- interval-timer live-region logic and test design: ux-expert and software-engineer lanes.

### Questions for the maintainer
- none.

## Final verdicts (all 21 specs)

| Spec | Verdict |
| --- | --- |
| PLATFORM | approve (Q1, Q2 carried, recommended yes) |
| units | approve |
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
| pdf-tools | approve |
| meds | approve |
| doc-scanner | approve |
