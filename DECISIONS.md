# Decisions log

One line per decision: date · item · choice · why. Newest last.

| Date | Item | Decision | Why |
| --- | --- | --- | --- |
| 2026-12-16 | plan | Flutter, own design system on the widgets layer, GitHub Actions + fastlane | One codebase, identical look on both platforms |
| 2026-12-16 | plan | First app: unit converter | No permissions, offline, exercises every shared piece |
| 2026-12-24 | process | Nightly runs merge their own PRs once CI passes; until required checks are set, merge only when every check passed, never `--auto` (SEC-32) | Maintainer's yes, Dec 24 |
| 2026-12-24 | process | Pin shared packages by commit SHA, not tags | Tag pushes are refused from the build session |
| 2026-12-25 | process | Next app starts when the current one is store-ready, not published | Store accounts aren't bought yet; waiting would stall all work |
| 2026-12-25 | A4 | Test builds go to a GitHub pre-release named `test-build`, created by CI | The build session can't push tags, but CI's own token can create releases |
| 2026-12-25 | A4 | Test APKs are signed with a throwaway key generated in CI, never the future store key | Installable for testing, no secret to protect |
| 2026-12-25 | standards | Adopt ENGINEERING.md, DELIGHT.md and ANTI-FEATURES.md as the bar for every repo | Maintainer asked for maintainable code and delightful apps without dark patterns |
| 2026-12-25 | standards | ChangeNotifier view models + constructor injection, no provider/riverpod/bloc | Official Flutter guidance, no extra dependency, one pattern for 20 apps |
| 2026-12-25 | standards | Navigator 1.0 with typed routes; go_router only when deep links are needed | Few screens, no deep links yet |
| 2026-12-25 | standards | Goldens use the test font, Linux only; coverage 100% packages, 95% apps | Reproducible images; reversible thresholds |
| 2026-12-25 | standards | `sqflite` is the default SQL store when an app needs one | First-party-adjacent, no codegen |
| 2026-12-25 | backlog | Apps 2 to 20 wait for the maintainer's picks; timelapse dropped from the proposal, tip folded into a bill splitter | Maintainer's request; weak demand evidence for timelapse |
| 2026-12-26 | specs | All 76 maintainer decisions in QUESTIONS.md take their defaults | Maintainer: "Defaults OK", Dec 26 |
| 2026-12-26 | PLT-3a | Test APKs built by `serenityapps/workflows` `build-android.yml` (throwaway key made in the job) and put on each app's `test-build` pre-release by `test-release.yml` | Dec 24 request; workflows PR 1, units PR 4 |
| 2026-12-26 | process | Merge workflows PRs with a merge commit, not squash, so SHAs that apps pin stay on `main` | Apps pin workflows by SHA |
