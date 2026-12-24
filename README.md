# serenityapps roadmap

The list of apps, their order, the app being built now, and org-wide
decisions. Nightly build sessions read this file first.

## Active app
**units** (unit converter): phase 1, plan. See [serenityapps/units](https://github.com/serenityapps/units) `docs/STATUS.md`.

## Order
| # | App | Repo | Status |
| --- | --- | --- | --- |
| 1 | Unit converter | units | Phase 1 (plan) |
| 2 | Compass and bubble level | not created | Queued |
| 3 | QR and barcode scanner and generator | not created | Queued |
| 4 | Sound level meter | not created | Queued |
| 5 | White noise and sleep sounds | not created | Queued |
| 6 | Timelapse / intervalometer | not created | Queued |
| 7 | Tip, percentage and bill split calculator | not created | Queued |

## Shared repos
| Repo | Purpose | Status |
| --- | --- | --- |
| design-system | Tokens, theme, accessible components | v0.1 in review |
| app-core | Support purchase, one-time notice, settings, store links | Not started |
| app-template | Template every app is created from | Not started |
| .github | Org profile, security policy, contributing guide | Done |

## Working rules for nightly sessions
- Work window 00:00 to 07:00 São Paulo time; stop starting new work at 06:30.
- One app at a time. The next app starts only when the active one reaches production.
- Branch and PR per item. Merge your own PR once CI passes; leave it open if CI fails or did not run.
- Never publish a production release without the maintainer's approval.
- Need the maintainer? Open an issue labeled `needs-vitor` and move on.
- End every session by updating the active repo's `docs/STATUS.md`.

## Decisions
| Date | Decision |
| --- | --- |
| 2026-12-16 | Flutter, own design system on the widgets layer, GitHub Actions + fastlane |
| 2026-12-16 | First app: unit converter |
| 2026-12-24 | Nightly runs auto-merge their PRs once CI passes |
