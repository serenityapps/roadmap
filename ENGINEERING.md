# ENGINEERING.md: serenityapps engineering standards

Status: v1, 2026-12-25. Applies to every repo in `serenityapps`: apps, `design-system` (`serenity_ui`),
`app-core` (`serenity_core`), `app-template` and `workflows`.
Audience: the nightly agent first, human contributors second.

Tags: **[CI]** a check fails the build · **[Lint]** the analyzer enforces it · **[Review]** the PR checklist
covers it · **[ADR]** deviate only with a decision record in `docs/decisions/`.

The gap analysis against today's repos is in [research/engineering-gaps.md](research/engineering-gaps.md);
its fix items are in [BACKLOG.md](BACKLOG.md) section A0.

## 0. Non-negotiables
1. No ads, analytics, crash-reporting, attribution or growth SDKs, including transitive ones. **[CI]**
2. No network calls unless `serenity.yaml` says `network: true` and names the feature. **[CI]**
3. No account, sign-in or remote config.
4. Apache-2.0, with licence-compatible dependencies only (§13.3). **[CI]**
5. Only the permissions a shipped feature needs, listed in `serenity.yaml`. **[CI]**
6. UI only from `serenity_ui`; no `material.dart` or `cupertino.dart` imports. **[CI]**
7. Never weaken a check to get green: no lowered thresholds, unexplained `// ignore:`, skipped or deleted tests, or unexplained golden updates. **[Review]**

## 1. Toolchain
- One exact Flutter version for the org (now **3.50.4**), in every `pubspec.yaml` under `environment: flutter:`. CI reads it with `flutter-version-file`; never `channel: stable`. **[CI]**
- Dart `sdk: ^3.14.0`.
- Flutter upgrades: one org-wide PR series, in order workflows → design-system → app-core → template → apps, each green before the next. Monthly backlog item.
- Format tracked Dart files only: `dart format --output=none --set-exit-if-changed $(git ls-files '*.dart')`. **[CI]**
- `flutter analyze` with zero issues of any severity. **[CI]**

## 2. Static analysis
```yaml
include: package:very_good_analysis/analysis_options.yaml   # pinned in dev_dependencies

analyzer:
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true
  errors:
    discarded_futures: error
    unawaited_futures: error
  exclude:
    - build/**
    - lib/l10n/**
    - "**/*.g.dart"

linter:
  rules:
    public_member_api_docs: false   # apps only; on in serenity_ui and serenity_core
```
- Package imports everywhere (`always_use_package_imports`), one style for agents.
- `// ignore: rule — reason` on the same line; no `ignore_for_file` outside generated code. **[Review]**

## 3. Project layout
Follows the official Flutter case study (compass_app): data by type, UI by feature.
```
lib/
  main.dart            # composition root only
  app.dart             # SerenityApp, routes, locale wiring
  routing/routes.dart  # typed route factories
  ui/core/             # app-wide widgets built from serenity_ui
  ui/<feature>/view_models/  ui/<feature>/widgets/
  domain/models/  domain/<engine>/  domain/use_cases/ (optional)
  data/repositories/  data/services/
  utils/
l10n/                  # ARB files, app_en.arb is the template
test/                  # mirrors lib/; test/goldens/
testing/fakes/  testing/fixtures/
integration_test/
docs/
serenity.yaml
```
- Dependencies point down only: widgets → view models → (use cases) → repositories → services. A widget never imports `data/`; a repository never imports another repository. **[CI]**
- `domain/` and `data/` never import Flutter widgets, so their tests are pure Dart. **[CI]**
- Packages expose one library, `lib/<package>.dart`, exporting from `lib/src/`. **[Lint]**

## 4. State management and dependency injection
- **Decision:** one `ChangeNotifier` view model per screen, Commands (`Command0`/`Command1` from `serenity_core`, adapted from flutter/samples) for actions that can fail or take time, rebuilt with `ListenableBuilder`. No riverpod or bloc: one pattern across 20 small apps, no extra dependency. [Flutter architecture recommendations](https://docs.flutter.dev/app-architecture/recommendations)
- Views hold only show/hide logic, animation, layout and simple navigation. Parsing, formatting, converting, sorting and filtering live in the view model or domain. **[Review]**
- Controllers (`TextEditingController`, `FocusNode`, `AnimationController`) belong to the widget's `State`; their values are pushed into the view model.
- DI: `main.dart` builds services and repositories into an immutable `AppDependencies`; route factories construct view models from it. Deep access through `AppScope.of(context)` (a small `InheritedWidget` in `serenity_core`). No `provider`, `get_it` or global singletons without an ADR.
- `ViewModelHost<T>` creates and disposes a view model; none outlives its route. **[Review]**
- Const catalogs (like unit definitions) are reached through a repository, so tests and features have a seam.

## 5. Models
- Immutable: `@immutable`, final fields, const constructors, unmodifiable collections.
- Hand-written `==`/`hashCode` for anything compared, cached, in a Set/Map or passed to an `InheritedWidget`, with an equality test. `copyWith` where updated.
- `sealed class` for closed state sets, `enum` for fixed choices, records only for short-lived tuples.
- No code generation (freezed, json_serializable) unless an app passes about 10 serialized models. **[ADR]**
- Persist ids, not objects.

## 6. Error handling
1. Expected failures return `Result<T>` (sealed `Ok`/`Error` in `serenity_core`, with optional `StackTrace`). Callers `switch` on it. [Result pattern](https://docs.flutter.dev/app-architecture/design-patterns/result)
2. Programmer errors throw an `Error` subclass and are never caught.
3. No silent catches: catch a named type and convert, rethrow, or log and surface it. **[Lint]**
4. Never drop a future: `await`, or `unawaited(...)` with a reason. **[Lint]**
5. `serenity_core.installErrorHandlers()` sends uncaught errors to the local log only.
6. The UI shows localized messages, never raw exception text.

## 7. Logging without telemetry
- `Log` facade in `serenity_core`, never `print`. Debug builds use `dart:developer`; release builds keep the last 500 lines in memory only.
- Settings → About → Diagnostics shows the buffer with a Copy button. Sharing is always the user's act.
- Never log user content (typed values, scanned codes, file names, clipboard, location). **[Review]**

## 8. Navigation
- **Decision:** Navigator 1.0 with typed route factories and `SerenityPageRoute` (respects reduced motion). go_router only when an app needs deep links, shortcuts, widgets or share intents. **[ADR]**
- Back behaviour is covered in widget tests.

## 9. Persistence
| Data | Store | Rule |
| --- | --- | --- |
| Settings and small state | `shared_preferences` via `SharedPreferencesWithCache` or `SharedPreferencesAsync`, behind `KeyValueStore` | Not for data users would hate to lose |
| Growing collections, anything sorted or searched | SQLite (`sqflite`) behind a `*DatabaseService` | `schema_version` plus a tested migration per version **[ADR]** |
| Files the user creates | App documents directory | Deleted with their record |

- Keys are prefixed `<app>.` (or `serenity.` for core) and versioned.
- Corrupt or missing values fall back to defaults and log; one test per key.
- Write failures return `Result.error` and the UI says so.
- Any app with user-created data has JSON export through the share sheet.

## 10. Localization
`flutter gen-l10n`, with this `l10n.yaml`:
```yaml
arb-dir: l10n
template-arb-file: app_en.arb
output-dir: lib/l10n
output-localization-file: app_localizations.dart
output-class: AppLocalizations
nullable-getter: false
required-resource-attributes: true
untranslated-messages-file: build/untranslated.json
use-escaping: true
```
- Generated files are git-ignored. **[CI]** fails if a locale in `serenity.yaml` has untranslated keys, and on a heuristic scan for hard-coded strings in `lib/ui/**`.
- ICU plural and select; never concatenate translations. `intl` for numbers, dates and units.
- A smoke test per shipped locale; a right-to-left golden per screen once an RTL locale ships.
- `serenity_core` ships translations for its own shared strings.

## 11. Theming
- Apps use only `serenity_ui` tokens and components. **[CI]** no colour, font-size or spacing literals in app `lib/ui/**`.
- Missing component: add it to `serenity_ui` first (own PR, tests, goldens), then bump the pin.
- `serenity_ui` components: semantic label, 48×48 / 44×44 minimum target, visible focus ring, contrast test per colour role (4.5:1, 7:1 high contrast), no overflow at 200% text, no animation when disabled. Theme objects implement `==`.

## 12. Testing
| Layer | Test | Requirement |
| --- | --- | --- |
| domain | unit (pure Dart) | Every branch and edge value; round-trip tests for math engines |
| data | unit with fakes | Success and failure per method; corrupt data; migrations |
| view models | unit with fake repositories | Every command: running → ok and running → error |
| screens | widget | Each state renders; interactions call the right command; a11y suite |
| visual | golden | Every component and screen |
| end to end | `integration_test` | One test per acceptance criterion in `PRODUCT.md`, Android emulator in CI |

- **Coverage [CI]** (excluding `lib/l10n/**`, `*.g.dart`, `main.dart`): packages 100%; apps ≥95% overall and 100% for domain, data and view models; never lower than the base branch.
- Fakes over mocks; `mocktail` only for SDK types.
- Deterministic: inject clocks, seeds and timers; no real delays. A flaky test gets a `flaky` issue and a linked `skip:`, never deletion.
- **Goldens:** built-in `matchesGoldenFile`, tagged `golden`. Per screen or component: light, dark, high-contrast light and dark, at 1.0× and 2.0× text (8 images), plus one tablet size. Generated and compared on Linux only at the pinned Flutter version; an `update-goldens` dispatch job uploads new images. PRs list each changed image and why.
- **Accessibility, every screen [CI]:** `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline`, `textContrastGuideline`, no exception at 2.0× text, key semantics labels, live regions for results.
- Integration tests use `integration_test`; `patrol` only for apps with native permission dialogs **[ADR]**. Screenshots per locale are saved as artifacts.

## 13. Dependencies and supply chain
**13.1 A dependency is allowed only if all hold:** truly needed (not writable in under ~200 lines); first-party or verified publisher (else ADR); licence on the allowlist; healthy (release in the last 12 months, Android and iOS); no data collection, no closed binaries, no Google Play Services, ML Kit or Firebase; adds no undeclared permission.
Pre-approved: `intl`, `shared_preferences`, `path_provider`, `url_launcher`, `in_app_purchase`, `share_plus`, `sensors_plus`, `sqflite`; dev: `very_good_analysis`, `mocktail`.

**13.2 Pinning:** caret constraints only, never `any`. `pubspec.lock` committed everywhere. Shared packages pinned by commit SHA, with the blessed SHAs in `SHARED_PINS.md` and a CI pin check. Actions pinned by SHA. Dependabot weekly, grouped.

**13.3 Licences:** allowed Apache-2.0, MIT, BSD-2/3, ISC, Zlib, Unlicense, CC0; OFL-1.1 for fonts, CC-BY-4.0 for art (credited in `NOTICE`). Forbidden: GPL family, SSPL, non-commercial, unknown. **[CI]** licence check on every PR.

**13.4 Policy script (in `workflows`, run by every repo) [CI]:** no Material or Cupertino imports; layer rules; forbidden packages (`firebase_*`, `google_mobile_ads`, `sentry*`, `*crashlytics*`, `amplitude*`, `mixpanel*`, `appsflyer*`, `adjust*`, `facebook*`, `onesignal*`, `google_mlkit*`, `posthog*`, `datadog*`, `bugsnag*`, `instabug*`, `in_app_review`); no HTTP or socket imports when `network: false`; no `any`; shared pins match; required files exist; no style literals or hard-coded strings; release APK permissions equal `serenity.yaml` exactly, and iOS usage strings match.

**13.5 `serenity.yaml`:**
```yaml
kind: app            # app | package | template
id: org.serenityapps.units
network: false
permissions: { android: [], ios: [] }
locales: [en, pt, es]
size_budget_kb: { apk_arm64: 9000 }
```

## 14. Security
- No secrets in git. Signing and store keys live only in the publish workflows' secrets; test APKs use a CI throwaway key.
- CI: `permissions: contents: read` by default, `persist-credentials: false`, no `pull_request_target`, actionlint and zizmor.
- Runtime permissions asked at the moment of use, with a degraded mode when refused. `INTERNET` only in debug and profile manifests unless `network: true`.
- **Safe links** only through `serenity_core.SafeLauncher`: scheme allowlist (`https`, `market`, `mailto`), external app mode, and links from untrusted input (QR, paste, files) show the full address and need a confirm tap; punycode hosts are shown decoded with a warning.
- Clipboard: write only on a user action; never read without one.
- Every iOS app ships `PrivacyInfo.xcprivacy` (no tracking, no collected data, required-reason entries).
- Release builds use `--split-debug-info`; no obfuscation (the code is open source).

## 15. Performance budgets
- Release APK (arm64, split per ABI) under `size_budget_kb`: first measured size + 10%, ceiling 12 MB without native plugins. **[CI]** also fails on >5% growth unless the PR raises the budget with a reason.
- Cold start ≤1.0 s on a mid-range Android phone, measured per release on a device and logged in `docs/perf.md`.
- Frames: build ≤8 ms, raster ≤8 ms. Static rules in review: `const`, lazy lists, no `Opacity` for fades, avoid `saveLayer`, scoped rebuilds, `Isolate.run` for work over 16 ms.

## 16. Docs every repo has [CI: presence check]
README, LICENSE, NOTICE, AGENTS.md (CLAUDE.md contains only `@AGENTS.md`, and links here), `docs/STATUS.md`,
`docs/plans/`, `docs/decisions/NNNN-title.md`, CHANGELOG.md (Keep a Changelog). Apps and the template also have
`docs/PRODUCT.md` (numbered acceptance criteria), PRIVACY.md, `serenity.yaml`, `docs/perf.md`, `docs/a11y.md`.

## 17. Commits, PRs and versions
- Conventional Commit PR titles, squash-merged. **[CI]**
- One plan item per PR, about 400 changed lines at most (excluding generated files, goldens, ARB, locks). Branch `feat/<item-id>-slug`.
- SemVer. Apps: `version: X.Y.Z+N` with `N = X*1_000_000 + Y*10_000 + Z*100 + build`.
- When a merge to `main` changes `version:`, CI creates the GitHub release with the CHANGELOG section.
- Every `feat`/`fix` PR adds a CHANGELOG line under `[Unreleased]`. **[CI]**

## 18. Review checklist for agent PRs
Auto-merge is on, so every box is answered in the PR body before merging.
- [ ] One backlog item, id in the body, plan box ticked.
- [ ] Conventional title; CHANGELOG updated for feat/fix.
- [ ] Layers respected; async or fallible actions are Commands.
- [ ] Every fallible call returns or handles a `Result`; no untyped or empty catch; no dropped futures.
- [ ] Strings in every `serenity.yaml` locale with `@` descriptions.
- [ ] Tests for success and failure; coverage gates green and not lower.
- [ ] A11y suite and 2× text on every touched screen; changed goldens listed with reasons.
- [ ] No new dependency or permission without §13.1 and an ADR.
- [ ] No network, user-content logging or clipboard read added.
- [ ] Size budget green.
- [ ] `STATUS.md` updated; ADR for non-obvious choices.
- [ ] Passes [DELIGHT.md](DELIGHT.md) items it touches and breaks no [ANTI-FEATURES.md](ANTI-FEATURES.md) rule.
- [ ] No check weakened.
- [ ] Merge conflicts with `main` resolved and CI green after the rebase.

## 19. Definition of done
A PR is done when CI is fully green on the pinned Flutter, the §18 checklist is answered, the plan item and
`STATUS.md` are updated, the branch is current with `main`, user-visible changes have a golden or screenshot and
a CHANGELOG line, and nothing waits on the maintainer (otherwise a `needs-vitor` issue with links and steps).

## Sources
[Architecture recommendations](https://docs.flutter.dev/app-architecture/recommendations) ·
[Architecture guide](https://docs.flutter.dev/app-architecture/guide) ·
[Case study](https://docs.flutter.dev/app-architecture/case-study) ·
[Result](https://docs.flutter.dev/app-architecture/design-patterns/result) ·
[Command](https://docs.flutter.dev/app-architecture/design-patterns/command) ·
[Key-value data](https://docs.flutter.dev/app-architecture/design-patterns/key-value-data) ·
[Testing](https://docs.flutter.dev/testing/overview) ·
[Accessibility testing](https://docs.flutter.dev/ui/accessibility/accessibility-testing) ·
[Internationalization](https://docs.flutter.dev/ui/internationalization) ·
[Performance](https://docs.flutter.dev/perf/best-practices) ·
[App size](https://docs.flutter.dev/perf/app-size) ·
[Security](https://docs.flutter.dev/security) ·
[Effective Dart](https://dart.dev/effective-dart/style) ·
[Verified publishers](https://dart.dev/tools/pub/verified-publishers) ·
[very_good_analysis](https://pub.dev/packages/very_good_analysis) ·
[VGV architecture](https://engineering.verygood.ventures/architecture) ·
[Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) ·
[Apple privacy manifests](https://developer.apple.com/documentation/bundleresources/privacy-manifest-files)
