## Architecture review: PLATFORM + units + maintainer chores · critic confirmation
Spec: specs/PLATFORM.md (draft v4, 2,006 lines) + specs/units.md, MAINTAINER.md, scripts/create-repos.sh
Read: reviews/critic/critic.md, DECISIONS-critic.md, resolution.md; app specs grepped for retired ids.

### Maintainer requirements after the simplification

| Requirement | Holds? | Why |
| --- | --- | --- |
| One version set for every app | yes | Unchanged core: one kit SHA per app, `kit/pubspec.lock` as the version set, `sync` lock-copy, `check` (dual-SHA) fails on any drift, workflows SHA inside `platform.yaml`. Moving allowlists to `policy.yaml` doesn't touch that. |
| Easy roll-out of core updates | yes | The agent's own kit-bump PR per app (§3.3) replaces the bot fan-out with the same mechanism (`sync --kit` → app CI → merge), plus a weekly sweep and "bump on touch". Main-only/no-downgrade rules kept. Cost grows with built apps (≈19 mechanical PRs a week at full portfolio), which §3.3 rule 4 already says. |
| Maximum reuse | yes | Still one managed `app.yml`, reusable workflows, managed files, capability packages; the store face per app (§7.12 item 4) changes listings, not shared code. |

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| ARC-75 | major | §4 `app.yml`, §8 order of play (CR-06), units §10 UNT-1 | **Units' CI can't start with the trimmed order.** The managed `app.yml` (identical in every app, enforced by `check`'s managed-file diff) calls `build-ios.yml`, `release.yml`, `publish-play.yml` and `publish-appstore.yml`. Those now land in PLT-16b (before compass) and PLT-16d/16e (before the first store upload), after units 1.0. GitHub resolves every `uses:` when a run starts, skipped jobs included, so a missing called workflow fails the whole run for units and app-template. The same applies to `lint-workflows.yml` (16e) if `kit.yml` calls it early. Also, UNT-1 runs `sync` ("managed files via sync") but its Needs names only PLT-5, not PLT-14b. | PLT-3 adds stub `build-ios.yml`, `release.yml`, `publish-play.yml`, `publish-appstore.yml`, `lint-workflows.yml` (`on: workflow_call` with the final inputs, one job that prints "not built yet (PLT-16x)" and succeeds). 16b/16d/16e replace the bodies. No extra PRs, and the caller file is valid from day one. Add PLT-14b to UNT-1's Needs. |
| ARC-76 | major | scripts/create-repos.sh, MAINTAINER §2/§4, §3.6, §10 | **Re-running the script removes required checks.** `apply_ruleset` replaces the whole ruleset with a PUT. MAINTAINER §4's `./scripts/create-repos.sh --gates` sets no check variables, so it deletes every required status check in all 22 repos. MAINTAINER §2 sets only `REQUIRED_CHECKS`, so kit and workflows never get a required check. Yet §7.11 counts the dual-SHA `check` as the guard that replaces a human before the first store release. Also, if `REQUIRED_CHECKS` is set straight after PLT-3, app-template PRs can't report that check until the template has the managed `app.yml` (PLT-5/14a). | PLT-3 writes all three names to a committed `scripts/required-checks.env` (`REQUIRED_CHECKS`, `KIT_REQUIRED_CHECKS`, `WORKFLOWS_REQUIRED_CHECKS`). The script sources that file whenever the variables are unset (the environment still overrides), so every re-run, `--gates` included, keeps the checks. MAINTAINER §2's row becomes "after PLT-5, run `./scripts/create-repos.sh`", or PLT-3 also gives app-template the `app.yml` caller. Update §10's snippet to match. |
| ARC-77 | major | scripts/create-repos.sh (CR-07), §3.3 rule 9, §6 | **Creating 19 repos from today's template turns on Dependabot in idle repos.** Today's `app-template` `main` has `.github/dependabot.yml` (pub + github-actions, weekly) and the old `ci.yml` (checked read-only with `gh api` on Dec 26). Every repo made with `--template` now gets both. Dependabot version updates run on any public repo whose default branch holds that file, so each idle repo collects pub and actions PRs every week. Nobody merges them: the repos aren't in `apps.yaml` and nobody touches them until `new-app`, months away for doc-scanner. Once required checks change they can't merge at all. This breaks "Dependabot off in apps" and fills the maintainer's PR list and notifications. | Create the app repos the way kit is created (`gh repo create "$ORG/$name" --public --add-readme --description …`, no `--template`), and have PLT-14c `new-app` copy the template content into the repo in its PR (§10 already says it rewrites the template content). The alternative, removing `dependabot.yml` from app-template before the script runs, depends on a night running first, and the script is meant to be run now. |

### Previous findings (critic items in this lane)
| id | status | note |
| --- | --- | --- |
| CR-05 | resolved | Bot, fan-out, `platform-pr.yml`, `downstream`/`affected`/`platform-noop`/`migrate`, native-probe/lock/lockdiff, tree-shake baseline all retired with ids kept ("Retired (critic)" status word, §8). The inline kit-ancestry step is kept as the lead decided. No live reference to a retired item remains in PLATFORM, the app specs, MAINTAINER or the script. Bare `PLT-14`/`PLT-16` in later app specs (compass, level, magnifier, sound-meter) resolve, because retired parts count as done. |
| CR-06 | resolved, with ARC-75 | The units list (PLT-1a, 1c, 2, 3, 4a, 4b, 5, 6, 8, 9a, 9c, 9d, 10, 11, 12a–h, 13a, 13b, 14a, 14b, 16a, 16c, 16f) covers every UNT Needs cell, since PLT-12/PLT-13 bare = all parts in the list. The only gaps are the called-workflow stubs and UNT-1 → PLT-14b. |
| CR-07 | resolved, with ARC-76/77 | One script, idempotent creation, ruleset + `release` environment per repo, `--dry-run`, `--gates`; MAINTAINER lists every chore with counts and minutes. |
| CR-03 (store plan, §7.12) | coherent | 10 iOS apps in a stated order with reasons; 10 Android-only. All 20 app specs state the matching store line (checked one by one). Pacing rules (≤1 Play listing a week, ≤1 iOS submission every two weeks, ≥2 weeks after Play) and the 4.2/4.3 "answer once" rule agree with MAINTAINER §6 (10 iOS releases). Per-app store identity leaves the shared design system and code untouched, so reuse holds. |

### Declined to judge
- Leftover stale wording, no breakage (no new minors after round 2; PLT-6 or a one-line sed can tidy it): §7.12 says "Android only for now (nine)" but lists ten; PLT-9b's "Lands before UNT-3" cell disagrees with the order of play ("9b before compass"; UNT-3 doesn't need it, so landing early is harmless); PLT-14a/14b "Lands before: first app repo creation"; "repo is created when X-1 starts (ARC-23)" in qr, voice-recorder, image-resizer, pdf-tools, doc-scanner; qr §8 still says banned entry points live in `platform.yaml` (now `policy.yaml`); meds risk 5 points at "maintainer question 2" (now PLATFORM Q18).
- Kit-ancestry (PLT-15b) lands "before compass", not "before the first store upload": in practice compass's items come first, so units won't be uploaded unchecked. If the maintainer's store accounts arrive early, add 15b to the store-upload list. Security lane.
- Nothing alarms on kit-ref drift if a weekly sweep is skipped. Not breakage; a one-line sweep log in the roadmap would do if it ever matters.
- Q22 (meds swap): the script creates `meds` now, so a swap leaves one empty repo to archive.
- Whether a ruleset's `require_code_owner_review` with 0 required approvals still forces a code-owner approval (GitHub docs suggest yes): verify at the first `--gates` run. Security lane.

### Questions for the maintainer
- none new.

Verdicts per spec:
- specs/PLATFORM.md: approve with changes (ARC-75, ARC-76, ARC-77; each a few lines, no re-review needed once applied)
- specs/units.md: approve with changes (ARC-75: add PLT-14b to UNT-1's Needs)
- MAINTAINER.md + scripts/create-repos.sh: approve with changes (ARC-76, ARC-77)
- other app specs touched in the critic round (compass, level, magnifier, qr, sound-meter, interval-timer, focus-timer, metronome, tuner, white-noise, voice-recorder, image-resizer, habits, steps, water, bill-split, pdf-tools, meds, doc-scanner): approve

Verdict: approve with changes
