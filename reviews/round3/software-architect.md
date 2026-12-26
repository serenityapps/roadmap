# Software-architect review · round 3

Reviewer: software-architect (agents/software-architect.md). Read-only re-review under agents/README.md's later-round
rules: only this lane's open findings (ARC-72, ARC-73, both PLATFORM) and anything the round-2 fixes broke in this
lane. No new minors.

Inputs: `reviews/round2/software-architect.md`, `reviews/round2/resolution.md`, `specs/PLATFORM.md` (current, with
the "Change log, round-2 review fixes" section) and, for side effects, the app specs those fixes touched (units,
pdf-tools, interval-timer, focus-timer, steps, voice-recorder, doc-scanner). Each status below was checked in the
spec text, not only in the log.

Summary

| Spec | Open from round 2 | Resolved | Not resolved | New (blocker/major) | Verdict |
| --- | --- | --- | --- | --- | --- |
| PLATFORM | ARC-72, ARC-73 | 2 | 0 | 0 / 1 (ARC-74) | approve with changes |
| units, compass, level, magnifier, qr, sound-meter, interval-timer, focus-timer, metronome, tuner, white-noise, voice-recorder, image-resizer, habits, steps, water, bill-split, pdf-tools, meds, doc-scanner | none | n/a | 0 | 0 / 0 | approve |

Both round-2 majors are fixed as proposed. The other round-2 fixes are architecturally sound: SEC-29's tree-shaking
step lives in the shared `build-android.yml` and is switched on from `platform.yaml`, so `app.yml` stays identical;
SE-113 breaks the PLT-55/PLT-20 cycle; SE-114 is a shared-workflow input fed from `serenity.yaml tests.system_events`;
SE-115 removes the last app-local relaunch helper. One new major, caused by SEC-30: the new
`android_app_dependencies` list has no per-app selector, so `sync` can't tell which app gets which native line
(ARC-74). It has a one-paragraph fix, and no app spec has to change.

---

## Architecture review: PLATFORM · round 3
Spec: specs/PLATFORM.md

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-74 | major | §3.1 `platform.yaml` `android_app_dependencies`; §6 managed files; §7.11 app gate paths; PLT-14e | Caused by the SEC-30 fix. `sync` now writes an app's whole `android/app/build.gradle.kts` `dependencies {}` block from one org-wide list. But the list's entries say only in comments which apps they're for ("only where a plugin requires it", "apps with tests.android_unit"), and §7.11 sends app-owned Kotlin/Swift native deps (steps, compass, level, qr) through the same list. With no data saying which app gets which entry, `sync` either writes every entry into all 20 apps, so an app inherits native code and size it doesn't use (this profile's "don't make apps inherit what they don't use"; ENGINEERING §13), or the PLT-14e implementer has to make up a selection rule at night. The desugaring line is the concrete case. The notify apps (focus-timer, habits, water, meds) need it plus `isCoreLibraryDesugaringEnabled` in the managed SDK block, and the other 16 apps don't. Every other per-app list in `platform.yaml` (`app_direct_dependencies`, `network_dependency_exceptions`) already scopes by app, so this one is the odd one out. | In §3.1, give each entry a required selector that `sync` evaluates from data: `- {dep: 'coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:<pinned>")', when: {plugin: flutter_local_notifications}}` (matched on the app's resolved dependency closure); `- {dep: 'testImplementation("junit:junit:<pinned>")', when: {serenity_yaml: tests.android_unit}}`; app-owned entries use `when: {apps: [steps]}`, the same shape as `app_direct_dependencies`. The same `when` on the desugaring entry drives `compileOptions.isCoreLibraryDesugaringEnabled` in the managed SDK block. `serenity_tool check` fails on an entry with no `when`. Add to PLT-14e's done-when: "units' generated block is empty except junit if `android_unit`; a fixture notify app gets the desugaring line and flag; an `apps: [steps]` entry isn't written into units." |

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-72 | resolved | §1 tree and step 6, §3.3 rule 1: `apps.yaml` is `{repo, state: building \| released}` with no SHA, and the pubspec `ref` is the single kit-SHA record. PLT-6 amends ENGINEERING §13.2 to match. Rule 1a: `sync` refuses an ancestor of the current `ref`, `affected` reports `ahead`, and `fan-out-sync` skips it with a summary line. `downstream` still tests every entry. PLT-14c, 15a and 15b done-whens are as proposed. Two wording notes for the author, not findings. (1) The §3.3 diagram says `sync --kit $PR_SHA`, while rule 1a talks about the PR's *merge* SHA. `downstream` must use the merge ref (`refs/pull/N/merge`), so that an app synced to a newer `main` is tested against a kit that contains its components. With a stale head SHA, the ancestor rule doesn't fire (the commits have diverged), and the job goes red for the wrong reason. (2) `apps.yaml` lives in kit, so "the app's RC release PR sets `released`" means a kit PR opened alongside the app's RC. Nothing reads `state` yet beyond intent ("latest kit release for released apps", §1 step 6); that's fine as long as it stays documentation-grade. |
| ARC-73 | resolved | `TrashRetention` is in `serenity_time` (§2 intro, §2.3 signature). The ds `RecentlyDeletedList({rows: List<TrashRow>, labels: RecentlyDeletedLabels, onRestore, onDeleteNow})` and `MissingMediaGroup({count, labels: MissingMediaLabels, onRemove})` are presentational (§5 W7). Core supplies `CoreLocalizations.recentlyDeletedLabels`/`missingMediaLabels` and `RecentlyDeletedSection` (§2.3 core). §7.9 points at `serenity_time`. PLT-39b's done-when has "no `serenity_core` import under `packages/serenity_ui`". No stale "core `TrashRetention`" reference is left in any spec. Note for PLT-39b: `TrashRow`, `RecentlyDeletedLabels` and `MissingMediaLabels` are *defined* in `serenity_ui`, and core only *builds* them. PLT-39b's "core `RecentlyDeletedLabels`" wording could be read the other way, but the policy done-when forces the right answer. |

### Side effects of the other round-2 fixes (checked, no finding unless listed above)
- **SEC-30 / PLT-14e (native deps):** this brings native-dependency control into the managed files and `platform.yaml`, which is the right home ("native setup as data the shared policy check can verify"). The interim gate paths (app Gradle/Xcode files until PLT-14e) are temporary and named. The one architectural gap is ARC-74.
- **SEC-29 (pdf-tools tree-shaking):** implemented once in `build-android.yml` and triggered by a `network_dependency_exceptions` entry, so nothing is copied into an app's CI. It is one Linux step for both platforms. The fallback-B fork ADR is already covered by the pdfrx row of the risk register.
- **SE-113 (PLT-55 / PLT-20):** dependency order only, with no boundary change.
- **SE-114 (system events):** stays a shared `integration-test.yml` input driven by `serenity.yaml tests.system_events`, with no per-app script.
- **SE-115 (units PLT-11 first):** removes a would-be app-local copy of the relaunch harness, which is the direction this lane wants.

### Declined to judge
- Whether `in_app_purchase`'s Play Billing Library pulls any `com.google.android.gms` or `com.google.android.datatransport` artifact transitively. If it does, `forbidden_native_groups` turns all 20 apps red at PLT-16a, and the exception would be a `platform.yaml` gate-path edit. I couldn't check the Maven POM from here. This is security-expert's lane; I suggest PLT-16a's done-when state that units, with core's billing, passes the forbidden-groups check.
- For security-expert: kit's `native-deps` job builds the catalog, which imports kit packages but not the `app_direct_dependencies` plugins (`flutter_foreground_task`, `local_auth`, `pdfium_flutter`). Those are resolved in the kit lock through `serenity_versions` but aren't in the catalog's classpath or Podfile. So a version-only bump that adds a non-forbidden Maven or SwiftPM artifact inside one of them isn't flagged by `lockdiff`. App `build-android`/`build-ios` catch only *forbidden* groups. A possible fix is for the catalog (or a small `native-probe` app) to list every `app_direct_dependencies` plugin in its pubspec. Plugin registration links the native code even if no Dart calls it.
- voice-recorder's app-local `RetentionPolicy` and doc-scanner's purge in `ScanRepository` both predate round 2 and could call `serenity_time` `TrashRetention`. That would be a minor, and no new minors are allowed. Mentioned so the author can fold it in while editing those specs.
- §2.1's "time 7" count and the `serenity_time` users line don't yet list the `TrashRetention` users. That's a documentation minor, not raised.

### Questions for the maintainer
- none new (Q15 and Q17 still carry this lane's open decisions).

Verdict: approve with changes

---

## Architecture review: app specs · round 3
Specs: specs/{units, compass, level, magnifier, qr, sound-meter, interval-timer, focus-timer, metronome, tuner,
white-noise, voice-recorder, image-resizer, habits, steps, water, bill-split, pdf-tools, meds, doc-scanner}.md
(+ specs/PLATFORM.md)

### Findings
None. This lane had no open findings on any app spec after round 2. The round-2 edits that touched app specs (units
SE-115, pdf-tools SEC-29, interval-timer UX-62, focus-timer SE-61 rename) add no app-local copy of shared code, no
per-app library version and no per-app CI step. ARC-74's fix lives in PLATFORM only; steps' Kotlin keeps
`androidx.core` from the embedding and needs no app edit.

### Previous findings
| id | status | note |
| --- | --- | --- |
| ARC-27 … ARC-71 | resolved / dispute accepted (unchanged from round 2) | nothing in the round-2 fixes reopens them |

### Declined to judge
- In-app code design of the touched features (interval-timer live regions, focus-timer naming): ux-expert and software-engineer lanes.

### Questions for the maintainer
- none.

Verdict (each of the 20 app specs): approve
