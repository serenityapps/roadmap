# serenityapps roadmap

The list of apps, their order, the app being built now, and org-wide
decisions. Nightly build sessions read this file first.

## Active app
**units** (unit converter): converter screen works; finishing 1.0 (backlog A and B). See [serenityapps/units](https://github.com/serenityapps/units) `docs/STATUS.md`.

## Order
| # | App | Repo | Status |
| --- | --- | --- | --- |
| 1 | Unit converter | units | Phase 1 (plan) |
| 2 | Compass and bubble level | compass (to create) | Queued |
| 3 | QR and barcode scanner and generator | qr (to create) | Queued |
| 4 | Sound level meter | sound-meter (to create) | Queued |
| 5 | White noise and sleep sounds | noise (to create) | Queued |
| 6 | Timelapse / intervalometer | timelapse (to create) | Queued |
| 7 | Tip, percentage and bill split calculator | tip (to create) | Queued |

## Shared repos
| Repo | Purpose | Status |
| --- | --- | --- |
| design-system | Tokens, theme, accessible components | v0.2 |
| app-core | Support purchase, one-time notice, settings, store links | v0.1 |
| app-template | Template every app is created from | Done |
| workflows | Shared build, test and publish workflows | Empty, filled by backlog A |
| .github | Org profile, security policy, contributing guide | Done |

## Working rules for nightly sessions
Full rules in [NIGHTS.md](NIGHTS.md); work order in [BACKLOG.md](BACKLOG.md); choices in [DECISIONS.md](DECISIONS.md).

- Work window 00:00 to 07:00 São Paulo time; stop starting new work at 06:30.
- One app at a time. The next app starts when the active one is store-ready.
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

## Standards
- [ENGINEERING.md](ENGINEERING.md): how every repo is built and tested.
- [DELIGHT.md](DELIGHT.md): the release checklist for a delightful app.
- [ANTI-FEATURES.md](ANTI-FEATURES.md): what our apps never do.
- [research/](research/): app ideas research and the engineering gap analysis.
