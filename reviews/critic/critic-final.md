# Critic review, pass 2 (final)

Reviewer: critic (`agents/critic.md`), 2026-12-26. Read: `reviews/critic/critic.md` (pass 1), `DECISIONS-critic.md`,
`resolution.md`, `confirm-ux.md`, `confirm-engineer.md`, `confirm-security.md`, `confirm-architect.md`,
`resolution-confirm.md`; current `specs/PLATFORM.md` (2,072 lines), `MAINTAINER.md`, `scripts/create-repos.sh`
(`bash -n` passes), and the app specs where pass-1 findings landed (units, compass, level, magnifier, sound-meter, qr,
focus-timer, white-noise, steps, meds, pdf-tools, doc-scanner, image-resizer, voice-recorder). Read-only; nothing in
`specs/` was edited.

## Pass-1 findings

| id | status | note |
| --- | --- | --- |
| CR-01 | resolved | §7.11: no gates before store setup; afterwards only `policy.yaml` and the publish/check workflows, weekly batch, a gate PR never stops a night. Dual-SHA `check` kept. Q3/Q13 rewritten with real counts; the batch-approve loop is gone. The security lane's widening (SEC-32–35) keeps the list short and is sound. |
| CR-02 | resolved | §8 "Device protocol" rule, §7.10 (pt by the maintainer when he wants, es machine-checked), a "Maintainer protocol" table in all 20 app specs, spikes moved to emulator/host. The DECISIONS line and DELIGHT D06/D37 wording are PLT-6's job (listed in its row). |
| CR-03 | resolved | §7.12 store release plan: Android first for all 20, ten iOS apps in a stated order with reasons, pacing, per-app identity, App Review note, "answer a 4.2/4.3 rejection once". Q19. Every app spec states its store line. |
| CR-04 | resolved | §7.5: iOS card has only "Support · price once" / "No thanks"; Rate only in Settings; no `requestReview` at the idle moment; `onRate` nullable and tested in PLT-13b. |
| CR-05 | resolved | Bot, fan-out, native-probe/lock/lockdiff, tree-shake baseline retired; one fail-closed Gradle listing and one Podfile.lock/Package.resolved grep, base ∪ head; deferred items named with their trigger. Kit-ancestry step kept per the lead. |
| CR-06 | resolved | Order of play: units 1.0 ≈ 27 platform PRs + 21 UNT ≈ 48 PRs; later-app items moved; units §10 states the size. |
| CR-07 | resolved, with CR-20 below | One script creates kit + 19 app repos (README only), rulesets and `release` environments, idempotent, `--dry-run`, `--gates`; `MAINTAINER.md` lists every chore with counts, minutes and commands. |
| CR-08 | resolved | Q18 and §7.12 item 1 (both accounts as the LTDA; D-U-N-S; Play's personal-account closed test marked verify). |
| CR-09 | resolved | PLT-6 edits NIGHTS to match §7.5 (and carries the SEC-32 merge line). |
| CR-10 | resolved | 4 variants + one tablet image everywhere, including `goldenVariants()`; ENGINEERING §12 edit is in PLT-6. |
| CR-11 | resolved | All five titles replaced; §7.6 title lint (en/pt/es, case- and accent-insensitive). |
| CR-12 | resolved | qr §3 item 3 reworded; item 4 fixed too (UX-64); QR-14 checks store text against both. |
| CR-13 | resolved | Beep cut; haptic only; Settings 5 rows. |
| CR-14 | resolved | steps Android-only for 1.0 (Q21); STP-0 split; `StepSensorSource` seam makes STP-4a doable without an emulator step counter (SE-C1). |
| CR-15 | resolved | MED-0 on the emulator with an ADR default; MED-P1–P4 protocol; store release waits for P1–P3, store-ready doesn't (SE-C2); en+pt until es has a reviewer; Q22 sharpened. |
| CR-16 | resolved | white-noise `isIdle` false 21:00–08:00 and for 10 min after a sleep timer; WNZ-13 tests the edges. |
| CR-17 | resolved | "Focus timer" titles; "pomodoro" at most once in the description. |
| CR-18 | resolved | pdf-tools "Store positioning" row; doc-scanner owns "photos to PDF". |
| CR-19 | resolved | Synthetic + CC0 fixtures from named sources; real photos an optional `needs-vitor` set (DS-P2). |

## New findings (introduced by the latest changes, or missed)

| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| CR-20 | major | `scripts/create-repos.sh` `ruleset_json`; MAINTAINER §1 | **The "run it now" script dies on a stock Mac.** The shebang is `#!/usr/bin/env bash`, which on macOS is `/bin/bash` 3.2 unless Homebrew bash comes first in `PATH`. The script runs under `set -u`, and `ruleset_json` expands `"${list[@]}"` after `IFS=',' read -r -a list <<<"$checks"`. On the first run the checks are empty (PLT-3 hasn't written `required-checks.env`), so `list` is an empty array, and bash ≤ 4.3 treats that as an unbound variable. The `body="$(ruleset_json …)"` assignment fails and `set -e` stops the script after the repos are created but before any ruleset or `release` environment. `--dry-run` fails the same way, because `ruleset_json` runs before the dry-run branch. The maintainer's machine is a Mac mini. The engineer's check ran on Linux bash 5, where this works. | In `ruleset_json`, skip the loop when there are no checks: wrap the `read` and the `for` in `if [[ -n "$checks" ]]; then … fi` (or iterate `${list[@]+"${list[@]}"}`). Add to the script header and MAINTAINER §1: "works with macOS /bin/bash 3.2; try `/bin/bash scripts/create-repos.sh --dry-run` first". |
| CR-21 | minor | MAINTAINER §5, release secrets row | `base64 -w0 upload.jks` is GNU-only. macOS `base64` has no `-w` and exits with "invalid option". | `base64 < upload.jks \| tr -d '\n' \| gh secret set UPLOAD_KEYSTORE --env release --repo serenityapps/<repo>` (works on both). |
| CR-22 | minor | PLATFORM Q20 | Q20 says a store release waits only for protocol rows marked as release gates "(meds)". white-noise WNZ-P1 (overnight soak) is also a release gate, per its spec and MAINTAINER §3. | "(meds; white-noise's overnight soak)". |
| CR-23 | minor | PLATFORM §8 order of play, PLT-6 | PLT-6 carries the NIGHTS line "merge only when every check passed, never `--auto`, until required checks are set" (SEC-32), but it has no fixed slot, and DECISIONS still reads "auto-merge once CI passes". A night that runs PLT-3/PLT-5 first follows the old rule. | Order of play: "PLT-3a first, then PLT-6". |

Looked at and fine: the stub workflows in PLT-3 keep `app.yml` valid; `required-checks.env` is parsed, not sourced;
creating 19 README-only public repos now is harmless (no Dependabot file, `new-app` fills them); the iOS grep failing
closed when neither `Podfile.lock` nor `Package.resolved` exists can't trip, since every app uses kit plugins with iOS
code; the weekly kit-bump sweep (≈19 PRs at full portfolio) runs on free public-repo runners; Q19 lists the same ten
iOS apps as §7.12 (different order, but Q19 doesn't claim an order).

## What a one-star review or a store reviewer would say now
1. Maintainer, day one: "The script stopped halfway on my Mac." — CR-20
2. App Review: "One of many similar apps (4.3)." — handled by §7.12 (ten iOS apps, paced, each with its own face).
3. "Rate prompt / promotional title." — handled (CR-04, CR-11).

## Verdict per spec

| Spec | Verdict |
| --- | --- |
| specs/PLATFORM.md | approve (minors CR-22, CR-23) |
| MAINTAINER.md + scripts/create-repos.sh | approve with changes (CR-20; minor CR-21) |
| units | approve |
| compass, level, magnifier, qr, sound-meter, interval-timer, focus-timer, metronome, tuner, white-noise, voice-recorder, image-resizer, habits, steps, water, bill-split, pdf-tools, meds, doc-scanner | approve |

### Questions for the maintainer
- none new (Q18–Q22 already carry the critic's questions with recommended answers).

Verdict: approve with changes (one major, CR-20, in the repo script; every spec approved)
