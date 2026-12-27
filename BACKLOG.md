# Backlog

> **Plan of record (Dec 26):** [specs/PLATFORM.md](specs/PLATFORM.md) §8 (PLT items) and
> [specs/units.md](specs/units.md) §10 (UNT items), then each app spec's plan items. This file is kept for the
> history and status of the old ids. An item whose status reads `replaced → …` is built by the named PLT/UNT item
> instead; don't build it from here. Items that targeted **ds** or **core** now target `kit`
> (`packages/serenity_ui`, `packages/serenity_core`; PLATFORM §1).

Work top to bottom. Status: `todo`, `doing`, `done`, `blocked`, `replaced → <id>`. Each item is
small enough to finish, review and merge on its own.

Repos: **wf** = workflows, **ds** = design-system, **core** = app-core (both now in **kit**),
**tpl** = app-template, **units**, and one repo per later app.

## A. Shared workflows and a test APK (maintainer's request, Dec 24)

| Id | Repo | Item | Done when | Depends | If blocked | Status |
| --- | --- | --- | --- | --- | --- | --- |
| A1 | wf | Reusable `flutter-ci.yml`: format (tracked Dart files only), analyze, test with coverage | units CI calls it and passes | none | B5 | replaced → PLT-3 |
| A2 | wf | Reusable `build-android.yml`: release APK and AAB, uploaded as artifacts | Called from units; artifacts on the run page | A1 | B5 | done (PLT-3a); the rest → PLT-16a |
| A3 | wf | Reusable `build-ios.yml`: iOS build without signing | Called from units; green | A1 | A4 | replaced → PLT-16b |
| A4 | wf | Reusable `test-release.yml`: on push to main, build a release APK signed with a CI-generated throwaway key and attach it to the `test-build` pre-release | units has a release page with a downloadable APK | A2 | B5 | done (PLT-3a)¹ |
| A5 | wf | Reusable `publish-play.yml` and `publish-appstore.yml` (fastlane supply / pilot), skipped when secrets are missing | Workflows exist, documented, called from units and skipped green | A2, A3 | A6 | replaced → PLT-16d, PLT-16e¹ |
| A6 | units, tpl, ds, core | Replace each repo's CI with calls to the shared workflows | All four green through `serenityapps/workflows` | A1, A2, A3 | B5 | replaced → PLT-3, PLT-5 |
| A7 | wf | Lint the workflows themselves (actionlint, zizmor) and Dependabot for actions | CI on the workflows repo green | A1 | A6 | replaced → PLT-16e (Dependabot for actions: PLT-3) |
| A8 | units | Report to maintainer: test APK link and install steps (on the task) | Message sent at the end of the night | A4 | none | todo |

¹ PLATFORM §8's "Replaces" notes don't line up with rows in sections A and A0 in four places: it lists A4 under PLT-16c
(`integration-test`), though A4 here is `test-release.yml`, done by PLT-3a; A5 (publish workflows) under PLT-16d
(`release.yml`), though the publish skeletons are PLT-16e; G11 (policy checks) under PLT-4c (`serenity_tool each`),
though the policy rules are PLT-4b; G19 (licence check) under PLT-16e, though PLATFORM §4 puts the licence check in
`ci.yml`. The pointers name the item that builds the row's content, and PLATFORM's item where it
differs (A4 is done, so it keeps only its PLT-3a note).

## A0. Engineering fixes (from ENGINEERING.md gap analysis, Dec 25)

Do these alongside section A, in this order. Details and the P1/P2 fixes are in
[research/engineering-gaps.md](research/engineering-gaps.md); P1 fixes are folded into the B items they touch.

| Id | Repo | Item | Done when | Depends | If blocked | Status |
| --- | --- | --- | --- | --- | --- | --- |
| G1 | all | Pin Flutter 3.50.4 in every pubspec (`environment.flutter`), `sdk: ^3.14.0`; shared CI reads the version file | No `channel: stable` left; CI logs show 3.50.4 | A1 | G2 | replaced → PLT-3 (CI), PLT-2/PLT-5 (pubspecs) |
| G2 | core, tpl, units | `SHARED_PINS.md` here; bump app-core then template to serenity_ui v0.2 SHA; pin check in shared CI | units resolves with both packages; mismatched SHA fails CI | A1 | G4 | replaced → PLT-5 |
| G5 | all | Adopt `very_good_analysis` per ENGINEERING.md §2 and fix findings | `flutter analyze` zero issues in all four repos | A6 | G4 | todo |
| G6 | core | `Result`, `Command0/1`, `ViewModelHost`, `AppScope`, `installErrorHandlers`, `Log` in serenity_core 0.2.0; credit flutter/samples in NOTICE | Exported, 100% coverage, CHANGELOG entry | none | G4 | done; kit version → PLT-8 |
| G4 | core | Fix dropped `_flush()` future in `usage_tracker.dart`; test quick pause/resume | Test proves no usage lost | none | G7 | done; kit version → PLT-8 |
| G7 | units | `ConverterViewModel` + `UnitCatalogRepository`, folders per §3, `testing/fakes/` | Screen has no parse/convert/format calls; VM and repo 100% | G6 | B8 | replaced → UNT-2, UNT-3 |
| G8 | units | Replace `intl: any` with a caret constraint; policy rejects `any` | No `any` in any pubspec | none | G7 | replaced → UNT-1 |
| G10 | wf | Coverage gates per §12 in the shared CI | Removing a test turns CI red | A1 | G11 | replaced → PLT-3 |
| G11 | wf | `tool/policy_check` per §13.4, with fixture tests | All four repos green under it | A1 | G19 | replaced → PLT-4b, PLT-4c¹ |
| G19 | wf | Licence check in the shared CI | A GPL package turns CI red | A1 | B5 | replaced → PLT-3 (`ci.yml`), PLT-16e¹ |

B5 and B6 wait for G7. B1 is built on `SharedPreferencesWithCache` with setters returning `Result` (gap G29).

## B. Units 1.0, store-ready

| Id | Repo | Item | Done when | Depends | If blocked | Status |
| --- | --- | --- | --- | --- | --- | --- |
| B1 | core | `SharedPreferences`-backed `KeyValueStore` | Tests pass; used by template | none | B5 | replaced → PLT-9a |
| B2 | core | Settings building blocks: Support, Rate, About, Licenses, Privacy rows; shared strings in en/pt/es | Widget + a11y tests pass | B1 | B5 | replaced → PLT-13a |
| B3 | core | `SupporterPurchase` interface + `in_app_purchase` implementation (non-consumable, restore) with a fake for tests | Tests with the fake pass; real store untested until accounts exist | B1 | B4 | replaced → PLT-13b |
| B4 | core | Show `SupportNotice` as an accessible modal (barrier, focus trap, back closes as "no thanks") | Widget + a11y tests pass | none | B5 | replaced → PLT-13a, UNT-15 |
| B5 | units | Unit search by name or symbol, localized, accent-insensitive | Tests pass in en/pt/es | G7 | B6 | replaced → UNT-10 |
| B6 | units | Favorites and recent conversions on the home screen, saved on device (persist unit ids) | Survive restart in tests | B1, G7 | B5 | replaced → UNT-11 |
| B7 | units | Settings screen and support notice wired in (10 minutes, once) | Integration test covers the notice | B2, B4 | B8 | replaced → UNT-14, UNT-15 |
| B8 | units | Localized app name (Android label, iOS display name) | Shows "Unidades" on a pt device build | none | B9 | replaced → UNT-18 |
| B9 | units | App icon (adaptive Android, iOS set), made from a vector in the repo | Icons in both builds | none | B10 | replaced → UNT-18 |
| B10 | ds | Golden tests for all components: light, dark, high contrast, 200% text | Goldens committed, CI compares | none | B11 | replaced → PLT-11 |
| B11 | units | Golden tests for every screen in the same modes | Goldens committed | B10 | B12 | replaced → UNT-16 |
| B12 | units | Integration tests on an Android emulator in CI, also saving screenshots per locale | Screenshots as artifacts | A2 | B13 | replaced → UNT-17 |
| B13 | units | Release size check: per-ABI APKs, size budget in CI | Budget enforced | A2 | B14 | replaced → PLT-16a, UNT-20 |
| B14 | units | Store listing in `fastlane/metadata` (title, short and full description with the org's required lines) for en, pt-BR, es | Files present and length-checked in CI | none | B15 | replaced → UNT-19 |
| B15 | units | Draft answers for the store questionnaires (privacy labels, data safety, content rating) for the maintainer | `docs/store-answers.md` | none | B16 | replaced → UNT-19 |
| B16 | units | More languages: fr, de, it, ja, ar (right-to-left check) | Name test passes for all | none | B17 | moved to units 1.1 (units Q2) |
| B17 | units | 1.0.0 release candidate: changelog, version bump, test build; mark store-ready | `test-build` APK at 1.0.0 | B1-B16 | C0 | replaced → UNT-21 |

Design-system pieces pulled in when an item needs them: search field (B5),
icon set from an open-licensed icon font plus icon button (B7, C3), dialog (B4),
segmented control (C5).

## Next app after units: breathe (maintainer pick, Dec 27)

On Dec 27 the maintainer said: "I want to build the breathing app next, want something that can do box breathing".
Plan of record: [specs/breathe.md](specs/breathe.md) §10 (BRE items), after units 1.0 is store-ready. It is the first
user of the audio and timer kit items (PLT-30, PLT-31a/b, PLT-32a…e), which land first.

| Id | Repo | Item | Done when | Depends | If blocked | Status |
| --- | --- | --- | --- | --- | --- | --- |
| BRE | breathe | Breathing timer 1.0 (box breathing default), built from BRE-1 to BRE-16 in specs/breathe.md | `test-build` APK at 1.0.0; store-ready | units 1.0 (UNT-21), PLT-30, PLT-31a/b, PLT-32a…e | foreground-only MVP (specs/breathe.md R1) | todo |

## Apps 2 to 20: waiting for the maintainer's picks

**Do not start any item below.** On Dec 25 the maintainer picked apps 2 to 20 from a list of 52 researched ideas
([research/IDEAS-RESEARCH.md](research/IDEAS-RESEARCH.md)); their specs in `specs/` and PLATFORM §8 replace
sections C to H, which stay only as old placeholders.

## C. App 2: compass and bubble level (repo `compass`)

| Id | Item | Done when | Depends | Status |
| --- | --- | --- | --- | --- |
| C0 | Create repo content from the template; rename ids to `org.serenityapps.compass` | CI green | repo exists | todo |
| C1 | `docs/PRODUCT.md` and plans; heading engine from magnetometer + accelerometer with low-pass filter | Engine tests with recorded samples | C0 | todo |
| C2 | Compass screen: dial, degrees, cardinal point; screen reader announces heading on request | Widget + a11y tests | C1 | todo |
| C3 | Calibration hint when accuracy is low; magnetic north only (true north needs location, which we don't ask for) | Logged in DECISIONS | C2 | todo |
| C4 | Bubble level (flat and edge modes), hold value, haptic at level (respects system setting) | Tests | C0 | todo |
| C5 | Settings, support notice, translations, icon, goldens, test APK, store listing | Same bar as B7-B17 | C2, C4 | todo |

## D. App 3: QR and barcode scanner and generator (repo `qr`)
D0 template · D1 scanner with a library that sends no data (no Google ML Kit; evaluate zxing-cpp based packages, log choice) · D2 result screen with safe link preview and confirm before opening · D3 generator (text, link, Wi-Fi, contact) with share/save · D4 local history with delete-all · D5 same store-ready bar.

## E. App 4: sound level meter (repo `sound-meter`)
E0 template · E1 microphone level engine, dB(A) estimate, calibration offset · E2 live gauge and min/avg/max · E3 store-ready bar.

## F. App 5: white noise and sleep sounds (repo `noise`)
F0 template · F1 CC0 sound set with sources logged · F2 mixer and timer, background audio · F3 store-ready bar.

## G. App 6: timelapse / intervalometer (repo `timelapse`)
G0 template · G1 camera capture at intervals · G2 encode to video on device · G3 store-ready bar.

## H. App 7: tip, percentage and bill split (repo `tip`)
H0 template · H1 calculator engine with rounding rules · H2 screens · H3 store-ready bar.
