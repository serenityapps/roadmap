# How the nightly runs work

Every night from 00:07 to 06:30 (São Paulo time) the build session works through
[BACKLOG.md](BACKLOG.md) without stopping and without asking the maintainer.
The routine wakes it every hour until 05:07, so a run that ends early is picked
up again.

## Start of every run
1. Make sure the Flutter version in `kit/platform.yaml` is installed (verify the SDK archive's SHA-256 against Google's release list) and analytics are off.
2. Read this file, `specs/PLATFORM.md` §8, `specs/units.md` §10, `BACKLOG.md`, `DECISIONS.md`, `ENGINEERING.md`, `DELIGHT.md` and `ANTI-FEATURES.md` on `main`.
3. Check open PRs in every serenityapps repo. Finish those first: fix red CI, solve merge conflicts, merge when green.

## The loop (repeat until 06:30)
1. Take the first item in `BACKLOG.md` with status `todo` whose dependencies are `done`.
2. Branch `<item-id>-<short-name>`, build it, add tests, run format, analyze and tests locally.
3. Open a PR that names the item id. Wait for CI.
4. CI green: squash-merge (workflows repo: merge commit, so pinned SHAs stay on `main`), set the item to `done` in `BACKLOG.md` (same night, small PR to `roadmap`), update the repo's `docs/STATUS.md`.
5. Go straight to the next item. Never stop at a milestone.

## When a choice comes up
Pick the sensible option that is easy to undo, write one line in `DECISIONS.md`
(date, item, choice, why), and carry on. Only these wait for the maintainer:
- anything that spends money, publishes to a store, or makes a production release;
- org settings, billing, store accounts, signing keys and secrets;
- creating public repos (the session can only create private ones).

## When something is blocked
- CI fails: find the root cause and fix it, up to 3 attempts. Never skip or disable a test.
- Still blocked, or it needs the maintainer: set the item to `blocked`, write why in `BACKLOG.md`, open an issue labeled `needs-vitor` in `roadmap` with the link and steps for him, and take the item named in its **If blocked** column.

## Rules that always hold
- **Specs reviewed (Dec 26):** the maintainer accepted every default in [QUESTIONS.md](QUESTIONS.md). Work follows the order of play in [specs/PLATFORM.md](specs/PLATFORM.md) §8 (the PLT items units 1.0 needs, then the UNT items in [specs/units.md](specs/units.md) §10); those two tables are the plan of record. Where a PLT or UNT item says it replaces a BACKLOG item, the PLT/UNT item wins.
- Merge only when every check on the PR passed, never with `--auto`, until the required checks are set (SEC-32).
- Every PR follows [ENGINEERING.md](ENGINEERING.md) and answers its §18 checklist before merging. Every release passes [DELIGHT.md](DELIGHT.md). Nothing breaks [ANTI-FEATURES.md](ANTI-FEATURES.md).
- The build list is set (Dec 25): units, then the 19 apps in `specs/`, in the order of the ideas Doc. Sections C to H in the backlog are old placeholders; the specs replace them.
- Build the supporter prompt exactly as PLATFORM §7.5 says (PLATFORM Q9 and Q10, = QUESTIONS 8 and 9, accepted Dec 26): "No thanks", price shown, natural break only, no Rate button on iOS, no card in meds. If the maintainer changes it later, only kit core (`SupportPromptPolicy`, `SupportCard`) changes, not the apps.
- One app at a time. The next app starts when the current one is **store-ready** (everything done except the store steps that need the maintainer's accounts).
- No data collection, ads, analytics or crash SDKs. Only the permissions a feature strictly needs.
- Every user-facing string translated (en, pt, es at least); every control accessible.
- Shared packages and workflows are pinned by commit SHA.
- Nothing is posted in the chat at night. End the night with one line on the task: what merged, what's next, what's blocked.
