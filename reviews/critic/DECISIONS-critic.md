# Lead decisions on the critic's findings (Dec 25)

All accepted, with these adjustments. Items marked (Q) also become maintainer questions with this as the recommendation.

- **CR-01 (Q):** no code-owner gates before the first store release. Keep the dual-SHA policy check (base and head rules). After release, gate only `platform.yaml` allowlists and publish/release workflows, reviewed in a weekly batch that never stops a night.
- **CR-02 (Q):** device checks (real-phone spikes, soaks, cold-start timing) and native-speaker reviews are a maintainer protocol listed in a new `MAINTAINER.md`, not done-whens. Store-ready excludes them. Rewrite spikes to run on an emulator or host where possible; what can't, is a protocol item with exact steps.
- **CR-03 (Q):** Android first for all 20. iOS only for apps with a real iOS gap (the spec author proposes the list), at most one new iOS submission every two weeks, each with its own icon, colours, screenshots and description, plus a standard App Review note. New PLATFORM §7.12.
- **CR-04:** on iOS the unrequested support card has only "Support · price once" and "No thanks". Rate stays in Settings on iOS.
- **CR-05:** cut or defer as the critic proposes, with one exception: **keep the inline kit-ancestry check** (one bash step in the workflows `ci.yml`, no kit code), because SEC-31 is a real hole and the fix is cheap. Replace native-probe / native-deps.lock / native-group scans / lockdiff with one Gradle dependency listing in `build-android` grepped against a forbidden list (GMS, Firebase, ML Kit, analytics) and an iOS `Podfile.lock`/`Package.resolved` grep. Replace the tree-shake baseline subsystem with a pdf-tools ADR plus a one-time size/`http` check in PDF-E0. Drop the GitHub App bot and fan-out: the nightly agent bumps each app's kit ref itself, one PR per app, when it next touches that app or in a weekly sweep. Defer provenance on test APKs, the iOS binary symbol scan, deps-health/outdated jobs until 3+ apps are in a store.
- **CR-06:** units' prerequisites list only what units uses; later-app platform items move later.
- **CR-07:** one script (`scripts/create-repos.sh`) the maintainer runs once to create all 19 app repos from the template (`gh repo create ... --template`), plus whatever repo settings remain after CR-01/CR-05. `MAINTAINER.md` lists every chore with counts and minutes.
- **CR-08 (Q):** open both store accounts as his LTDA (free D-U-N-S number); note Play's closed-testing requirement for personal accounts (12 testers × 14 days, per app) as the reason.
- **CR-09:** NIGHTS.md and PLATFORM must name the same supporter prompt behaviour (the DECISIONS-round1 #3 default, pending the maintainer's answer).
- **CR-10:** goldens cut to 4 variants (light, dark, light at 2× text, high-contrast dark).
- **CR-11:** no "No Ads", "Private", "Sem Anúncios" in store titles; use the critic's replacement titles and add a lint.
- **CR-12, CR-13, CR-16, CR-17, CR-18, CR-19:** fix as the critic proposes ("Focus timer" instead of "Pomodoro" in names and store text; it may appear once in the description if allowed).
- **CR-14 (Q):** steps Android-only for 1.0. **CR-15 (Q):** sharpen meds Q1: given he held back the period tracker over risk, ask whether meds stays in the 20 or is swapped for the next-ranked idea (water is already in; next would be breathing timer or video compressor).
