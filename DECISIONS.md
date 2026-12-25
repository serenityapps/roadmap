# Decisions log

One line per decision: date · item · choice · why. Newest last.

| Date | Item | Decision | Why |
| --- | --- | --- | --- |
| 2026-12-16 | plan | Flutter, own design system on the widgets layer, GitHub Actions + fastlane | One codebase, identical look on both platforms |
| 2026-12-16 | plan | First app: unit converter | No permissions, offline, exercises every shared piece |
| 2026-12-24 | process | Nightly runs auto-merge their PRs once CI passes | Maintainer's yes, Dec 24 |
| 2026-12-24 | process | Pin shared packages by commit SHA, not tags | Tag pushes are refused from the build session |
| 2026-12-25 | process | Next app starts when the current one is store-ready, not published | Store accounts aren't bought yet; waiting would stall all work |
| 2026-12-25 | A4 | Test builds go to a GitHub pre-release named `test-build`, created by CI | The build session can't push tags, but CI's own token can create releases |
| 2026-12-25 | A4 | Test APKs are signed with a throwaway key generated in CI, never the future store key | Installable for testing, no secret to protect |
