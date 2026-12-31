# MAINTAINER.md: everything the maintainer does, and when

The nightly agent does everything else. It never waits on these chores: anything that needs you becomes a
`needs-vitor` issue or PR and the night moves on (PLATFORM §7.11). Find them all with:

```sh
gh search issues --owner serenityapps --state open --label needs-vitor
gh search prs --owner serenityapps --state open --label needs-vitor
```

Minutes are hands-on time; "passive" means the phone runs something while you do other things. Source of each chore:
PLATFORM §3.6, §7.11, §7.12, §9, §10 and each app spec's "Maintainer protocol" table.

## 1. Now (once, about 50 minutes)

| Chore | Count | Min each | How |
| --- | --- | --- | --- |
| Answer the open questions; the recommended answer is already the default, so only disagreements matter | 1 | 40 | PLATFORM §9 (Q1–Q22; the new ones are Q18 store accounts as your LTDA, Q19 store plan, Q20 device protocol, Q21 steps Android-only, Q22 meds keep or swap), then §11/§12 of each app spec |
| Create kit + the 19 app repos (README only; each app's first PR copies the template in), with the `main` ruleset and `release` environments | 1 | 5 | `gh auth status`, then from the roadmap repo: `./scripts/create-repos.sh` (safe to re-run). If Q22 swaps meds out, archive its repo: `gh repo archive serenityapps/meds --yes` |

## 2. Before the units release (about 45 minutes, spread over the first nights)

| Chore | Count | Min each | How |
| --- | --- | --- | --- |
| Make every code-judging CI job a required check, once PLT-5 is merged (PLT-3 commits the names to `scripts/required-checks.env`; the agent opens a `needs-vitor` issue). Until then the agent merges only when every check passed, never with `--auto` | 1 | 2 | `git pull`, then from the roadmap repo: `./scripts/create-repos.sh` (it reads the file; every later re-run keeps the checks) |
| Archive the old shared repos, once PLT-5 is merged | 1 | 1 | `gh repo archive serenityapps/design-system --yes` and `gh repo archive serenityapps/app-core --yes` |
| Install the units test APK and run its protocol (UNT-P1–P4) | 1 | 25 | On your phone open https://github.com/serenityapps/units/releases/tag/test-build, install the arm64 APK; steps in `specs/units.md` §10 |
| Kit device checks (`kit/docs/device-checks.md`), when a kit PR touches native code | ~1 a month | 15 | Install the catalog test APK from the kit releases page; tick the rows |

## 3. Per app (20 apps, whenever its test APK says "store-ready")

Install `https://github.com/serenityapps/<repo>/releases/tag/test-build` and run the rows in the app spec's
"Maintainer protocol" table (also in the app repo's `docs/device-protocol.md`). Every app has a cold-start and a
"Don't keep activities" row; pt wording review is optional everywhere; es is machine-checked only.

| App | Rows | Active min | Passive |
| --- | --- | --- | --- |
| units | UNT-P1–P4 | 25 | — |
| compass | CMP-P1–P3 | 20 | — |
| level | LVL-P1–P3 | 15 | — |
| magnifier | MAG-P1–P5 | 20 | — |
| qr | QR-P1–P4 | 30 | — |
| sound-meter | SND-P1–P3 (P1 only before its iOS submission) | 40 | — |
| interval-timer | INT-P1–P5 | 25 | 80 min (locked workout + soak) |
| focus-timer | FOC-P1–P3 | 10 | 10 min |
| metronome | MET-P1–P4 | 30 | 60 min |
| tuner | TUN-P1–P4 | 25 | — |
| white-noise | WNZ-P1–P3 (**P1 overnight soak is a release gate**) | 30 | one night |
| voice-recorder | VR-P1–P6 | 25 | 30 min |
| image-resizer | IR-P1–P4 | 30 | — |
| habits | HAB-P1–P4 | 30 | — |
| steps | STP-P1–P5 | 30 | one day |
| water | WTR-P1–P3 | 25 | — |
| bill-split | BSP-P1–P3 (P1 needs a second phone or a screenshot) | 20 | — |
| pdf-tools | PDF-P1–P4 | 25 | — |
| meds | MED-P1–P4 (**P1–P3 must pass before the store**) | 40 | 3 h + 7 days |
| doc-scanner | DS-P1–P4 | 35 | — |

Total: about 9 hours of hands-on testing across the programme, one app at a time. Also answer any `needs-vitor`
asset issues when you like: white-noise sound shortlist (WNZ-2), image-resizer real photos (IR-0), doc-scanner real
photos (DS-0); 10–20 minutes each, none blocks a night.

## 4. Store accounts (once, before the first store release)

| Chore | Count | Min each | How |
| --- | --- | --- | --- |
| D-U-N-S number for your LTDA (free; can take days) | 1 | 15 | https://developer.apple.com/enroll/duns-lookup/ |
| Google Play Console as an organisation (US$25 once; identity check takes days) | 1 | 30 | https://play.google.com/console/signup |
| One upload key for all apps (Q8) | 1 | 5 | `keytool -genkeypair -v -keystore upload.jks -keyalg RSA -keysize 4096 -validity 10000 -alias upload`, in this repo folder (gitignored); put `UPLOAD_KEYSTORE_PASSWORD=...` in `.env` next to it; keep both in your password manager too |
| Play service account (Q14, changed 2026-12-31: testing tracks and production) | 1 | 20 | Google Cloud console: turn on the Google Play Android Developer API, then IAM → Service accounts → create, add a JSON key (no Cloud roles needed); Play Console → Users and permissions → invite it with release rights for testing tracks and production. Save the key as `play-sa.json` at the root of this repo folder (gitignored) |
| Apple Developer Program as an organisation (US$99/year), only before the first iOS submission | 1 | 30 | https://developer.apple.com/programs/enroll/ |
| App Store Connect API key (for TestFlight uploads) | 1 | 10 | App Store Connect → Users and Access → Integrations → App Store Connect API → generate (role App Manager) |
| Turn on the gates **before adding the first `release` secret** (PLATFORM §7.11; needs PLT-16e's CODEOWNERS files, the script refuses without them) | 1 | 5 | `./scripts/create-repos.sh --gates`. Then check once that it bites: on any open agent PR that touches `kit/policy.yaml`, the merge box must say a code-owner review is required, and you must be able to approve it. If either fails, open a `needs-vitor` issue so the agent proposes the fix (e.g. one required approval in kit and workflows) |
| Read the "policy baseline" PR before the first store upload (the agent opens it, `needs-vitor`): it diffs `kit/policy.yaml` and the enforcement steps of `ci.yml`, `build-android.yml`, `build-ios.yml` against their state when PLT-2/PLT-16a merged, so you see once what unreviewed nights changed in the rules (PLATFORM §7.11) | 1 | 15 | `gh search prs --owner serenityapps --state open --label needs-vitor "policy baseline"`; approve and merge it, or comment what to undo |

## 5. Per Android store release (20 apps)

| Chore | Count | Min each | How |
| --- | --- | --- | --- |
| Create the app in Play Console and fill its forms: content rating, target audience, Data safety (step by step in the repo's `docs/store-answers.md`; template in `PLAY-CONSOLE.md`), ads = none, foreground-service declaration (interval-timer, metronome, white-noise, voice-recorder, steps), exact-alarm declaration (focus-timer), health declaration (steps, meds), supporter in-app product `org.serenityapps.<id>.supporter` with your price | 20 | 45 first, then 30 | https://play.google.com/console; the first app bundle may have to be uploaded by hand from the release's AAB **(verify at the first app)** |
| Release environments and secrets for every app (maintainer, 2026-12-31) | 1 | 2 | with `upload.jks`, `.env` and `play-sa.json` at the root of this repo folder: `./scripts/create-repos.sh`. It turns the gates on, then gives every app `release-test` (all five secrets, no approval) and `release` (service account only, you approve). Re-run it after changing a key |
| Test the internal build and approve production | 20 | 10 | merging a version bump uploads to the internal track by itself; install it from Play on your phone, then approve the waiting `production` job at https://github.com/serenityapps/<repo>/actions (the first upload of each app is by hand: the run keeps a `play-first-upload` bundle for it) |

## 6. Per iOS store release (10 apps, at most one new app every two weeks, PLATFORM §7.12)

| Chore | Count | Min each | How |
| --- | --- | --- | --- |
| Run the app's iOS protocol rows on an iPhone (e.g. INT-P1, SND-P1, WNZ-P1) | 10 | 20 | Install from TestFlight after the upload below |
| Register the bundle id and create the app record: privacy labels (Data Not Collected), age rating, price free, supporter in-app product | 10 | 45 | https://developer.apple.com/account/resources/identifiers/list, then https://appstoreconnect.apple.com |
| Add the App Store secrets to the `release` environment | 10 | 3 | `gh secret set ASC_KEY_ID --env release --repo serenityapps/<repo>`; same for `ASC_ISSUER_ID`; `gh secret set ASC_KEY_P8 --env release --repo serenityapps/<repo> < AuthKey_<id>.p8` |
| Upload to TestFlight, approve, submit for review with the review note | 10 | 10 | `gh workflow run app --repo serenityapps/<repo> -f publish=testflight`, approve the run; in App Store Connect paste `store/review-note.md` into App Review Information and submit |

## 7. Recurring

| Chore | When | Min | How |
| --- | --- | --- | --- |
| Review gate PRs (`kit/policy.yaml`; the workflows repo's publish, release, `ci`, `build-android`, `build-ios`, `lint-workflows` files) | weekly, from store setup | 10 | `gh search prs --owner serenityapps --state open --label needs-vitor`; nights never wait on them. For a PR that changes `workflows_sha`, first run `gh api repos/serenityapps/workflows/compare/main...<sha> --jq .status`: it must print `identical` or `behind` (the SHA is on workflows `main`, not only in a fork) |
| Read `needs-vitor` issues | whenever | 5 | first command at the top |
| Production promotion and App Review answers | per release | 5 | as in §5 and §6 |

Not yours any more (critic round): no GitHub App bot or private key, no per-repo rulesets for gate paths, no
morning batch-approve, no repo creation at each app start, no native-speaker review as a done-when.
