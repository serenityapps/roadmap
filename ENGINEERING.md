# ENGINEERING.md: serenityapps engineering standards

Status: v1.1, 2026-12-26 (PLT-6: aligned with [specs/PLATFORM.md](specs/PLATFORM.md); v1 2026-12-25).
Applies to every repo in `serenityapps`: apps, `kit` (`serenity_ui`, `serenity_core` and the other `serenity_*`
packages; `design-system` and `app-core` moved there), `app-template` and `workflows`.
Audience: the nightly agent first, human contributors second.

Tags: **[CI]** a check fails the build · **[Lint]** the analyzer enforces it · **[Review]** the PR checklist
covers it · **[ADR]** deviate only with a decision record in `docs/decisions/`.

The gap analysis against today's repos is in [research/engineering-gaps.md](research/engineering-gaps.md);
its fix items are in [BACKLOG.md](BACKLOG.md) section A0, now mostly replaced by PLATFORM §8 items.

## 0. Non-negotiables
1. No ads, analytics, crash-reporting, attribution or growth SDKs, including transitive ones. **[CI]**
2. No network calls unless `serenity.yaml` says `network: true` and names the feature. **[CI]**
3. No account, sign-in or remote config.
4. Apache-2.0, with licence-compatible dependencies only (§13.3). **[CI]**
5. Only the permissions a shipped feature needs, listed in `serenity.yaml`. **[CI]**
6. UI only from `serenity_ui`; no `material.dart` or `cupertino.dart` imports. **[CI]**
7. Never weaken a check to get green: no lowered thresholds, unexplained `// ignore:`, skipped or deleted tests, or unexplained golden updates. **[Review]**

## 1. Toolchain
- One exact Flutter version for the org (now **3.50.4**), set once in `kit/platform.yaml` (`flutter:`) and copied into every `pubspec.yaml` under `environment: flutter:` by `serenity_tool sync`; `serenity_tool check` fails on a difference. CI reads it with `flutter-version-file`; never `channel: stable`. **[CI]**
- Dart `sdk: ^3.14.0` (`platform.yaml` `dart_sdk`). Android (compile/target/min SDK, NDK, AGP, Kotlin, Gradle) and iOS deployment-target versions also live in `platform.yaml` (PLATFORM §3.1).
- Flutter and library upgrades: monthly item PLT-54. One kit PR bumps `platform.yaml` and runs `flutter pub upgrade --major-versions`, taking only versions published at least 7 days earlier; order workflows → kit → template → apps, each green before the next; the weekly kit-bump sweep carries it to the apps (PLATFORM §3.3).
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
- Packages expose one library, `lib/<package>.dart`, exporting from `lib/src/`, plus at most one test-only library, `lib/testing.dart`, with fakes of the package's interfaces. **[Lint]**
- Kit layers (PLATFORM §1, [kit ADR 0004](https://github.com/serenityapps/kit/blob/main/docs/decisions/0004-foundation-layer.md)): foundation (`serenity_time`, `serenity_text`: pure Dart, no Flutter, depending only on `intl`, `timezone`, `meta`) → `serenity_ui` → `serenity_core` → `serenity_permissions` → capability packages (never each other) → apps. A package imports only layers above it. **[CI]**
- Plugins: each is reached through one adapter class that takes the plugin object in its constructor and holds no logic. Static plugin entry points and platform channels sit behind a one-method port in `lib/src/native/` (≤20 lines per file, no branches). Apps never import a wrapped plugin. **[CI]**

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
- Every PR that adds strings adds en, pt and es in the same PR; there are no "translate later" items (PLATFORM §7.10).
- pt is Brazilian Portuguese and es is neutral Latin American Spanish; pt-PT and es-ES differences come only from locale data (dates, first weekday, decimals) through `serenity_text` `RegionDefaults`. The maintainer reviews pt wording when he wants (a protocol row); es is machine-checked only, unless a reviewer is named.
- Locales inside `serenity_text` are BCP 47 strings (`pt-BR`), not Flutter `Locale`, so the package stays pure Dart.
- The integration run adds the pseudo-locales `en-XA` and `ar-XB` (artifacts, never store screenshots).

## 11. Theming
- Apps use only `serenity_ui` tokens and components. **[CI]** no colour, font-size or spacing literals in app `lib/ui/**`.
- Missing component: add it to `serenity_ui` in kit first (own PR, tests, goldens), then sync the app to that green kit `main` SHA (§13.2); the app being built needs no kit release.
- A component goes into `serenity_ui` only with 2+ named users. A single-app composite lives in that app's `lib/ui/core/`, built from `serenity_ui` primitives, and moves to kit when a second app needs it (PLATFORM §5).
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

- **Coverage [CI]** (excluding `lib/l10n/**`, `*.g.dart`, `main.dart`): packages 100%; apps ≥95% overall and 100% for domain, data and view models; never lower than the base branch. The shared `ci.yml` sets the defaults (`kind: kit` 100, `kind: app` 95). In kit, `lib/src/native/**` is the only path left out of the 100% gate, and only for a package whose native paths run in the kit integration job (PLT-55); `serenity_tool check` verifies that list and the 20-line cap.
- Fakes over mocks; `mocktail` only for SDK types and plugin adapters (§3). Each package's fakes ship in its `lib/testing.dart`.
- Deterministic: inject clocks, seeds and timers; no real delays. A flaky test gets a `flaky` issue and a linked `skip:`, never deletion.
- **Time comes from `Clock`** (`serenity_time`): no `Timer(`, `Timer.periodic(`, `DateTime.now()` or `Stopwatch()` in any `lib/` outside `SystemClock`; every view model or use case with time behaviour takes a `Clock`, and tests use `FakeClock.elapse`. **[CI]** (`serenity_tool policy`)
- **Goldens:** built-in `matchesGoldenFile`, tagged `golden`. Per screen or component, 4 variants from `serenity_test` `goldenVariants()`: light, dark, light at 2.0× text, high-contrast dark; plus one tablet image (`tabletVariant()`) of each app's main screen (critic CR-10). Generated and compared on Linux only at the pinned Flutter version; an `update-goldens` dispatch job uploads new images. PRs list each changed image and why.
- **Accessibility, every screen [CI]:** `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline`, `textContrastGuideline`, no exception at 2.0× text, key semantics labels, live regions for results.
- Integration tests use `integration_test`, with host-side `adb` steps and pre-granted permissions; Patrol is not adopted ([kit ADR 0007](https://github.com/serenityapps/kit/blob/main/docs/decisions/0007-no-patrol.md)). Switching runners needs an org ADR. Screenshots per locale are saved as artifacts.
- Anything that needs a real phone (latency, screen-off runs, soaks, reboots, accuracy against a physical reference) is a maintainer protocol row, never a test or a done-when (DECISIONS, 2026-12-26).

## 13. Dependencies and supply chain
**13.1 A dependency is allowed only if all hold:** truly needed (not writable in under ~200 lines); first-party or verified publisher (else ADR); licence on the allowlist; healthy (release in the last 12 months, Android and iOS); no data collection, no closed binaries, no Google Play Services, ML Kit or Firebase; adds no undeclared permission. The one exception: `in_app_purchase` in apps that opt in through `serenity_billing`, whose Play Billing Library pulls the Play services, datatransport and Firebase encoder modules named in `kit/policy.yaml` `forbidden_native.allowed_via` and adds `BILLING`, `INTERNET` and `ACCESS_NETWORK_STATE`, which sync derives (maintainer 2026-12-27; kit ADR 0008).
- For a federated flutter.dev plugin, a release of an implementation package in use (e.g. `file_selector_android`) counts toward the 12-month rule (PLATFORM Q17, accepted Dec 26).
- Third-party plugins are wrapped by a kit capability package (PLATFORM §2.2). An app lists a third-party package itself only when `kit/policy.yaml` `app_direct_dependencies` (or `app_direct_dev_dependencies`) allows it for that app. **[CI]**
- Foundation packages (`serenity_time`, `serenity_text`) may depend only on `policy.yaml` `foundation_allowlist`: `intl`, `timezone`, `meta`.

Pre-approved: `intl`, `shared_preferences`, `path_provider`, `url_launcher`, `in_app_purchase`, `share_plus`, `sqflite`; dev: `very_good_analysis`, `mocktail`. (`sensors_plus` was dropped: `serenity_sensors` is native code, [kit ADR 0005](https://github.com/serenityapps/kit/blob/main/docs/decisions/0005-native-sensors.md).)

**13.2 Pinning:** caret constraints only, never `any`. `pubspec.lock` committed everywhere.
- **One version set:** `kit/pubspec.lock` (one workspace resolution of every kit package plus `serenity_versions`) is the org's version set. `serenity_tool sync` copies its entries into each app's lock; CI runs `flutter pub get --enforce-lockfile` and `serenity_tool check` fails on any difference ([kit ADR 0003](https://github.com/serenityapps/kit/blob/main/docs/decisions/0003-lock-copy-versioning.md)).
- **Kit SHA:** an app's kit SHA is the `ref` of the `serenity_*` git dependencies in its own `pubspec.yaml`, the same full 40-character SHA on every one; that is the single record. There is no `SHARED_PINS.md`, and `kit/apps.yaml` holds no SHA (only `{repo, state}` for the weekly sweep; ARC-72). Released apps use the latest kit release; the app being built may use any green kit `main` SHA that isn't older than its current `ref`, never a commit off `main`. CI's kit ancestry step enforces it. **[CI]**
- Reusable workflows pinned by SHA (`kit/policy.yaml` `workflows_sha`); actions pinned by SHA. **[CI]**
- **Dependabot:** GitHub Actions only, in `kit` and `workflows`, weekly, `cooldown: {default-days: 7}`. Off in apps and the template, where it would fight the kit lock and the pinned workflow SHA. Pub updates come from the monthly kit upgrade (§1).

**13.3 Licences:** allowed Apache-2.0, MIT, BSD-2/3, ISC, Zlib, Unlicense, CC0; OFL-1.1 for fonts, CC-BY-4.0 for art (credited in `NOTICE`). Accepted by name for the SoLoud sound engine inside `serenity_audio` only (maintainer, 2026-12-27 and 2026-12-29; kit ADR 0010): WTFPL (FFTReal, vizsn) and Takuya Ooura's FFT permission notice, with their notices on the app's licence page. Forbidden: GPL family, SSPL, non-commercial, unknown. **[CI]** licence check on every PR.

**13.4 Policy checks (`serenity_tool policy` and `serenity_tool check` in kit, run in every repo by the shared `ci.yml`) [CI]:** no Material or Cupertino imports; layer rules (§3, incl. the foundation layer and no kit type named like a `widgets.dart` type); forbidden packages over the whole lock, transitives included (`firebase_*`, `google_mobile_ads`, `sentry*`, `*crashlytics*`, `amplitude*`, `mixpanel*`, `appsflyer*`, `adjust*`, `facebook*`, `onesignal*`, `google_mlkit*`, `posthog*`, `datadog*`, `bugsnag*`, `instabug*`, `in_app_review`); no HTTP or socket code and no `policy.yaml` `banned_entry_points` when `network: false`, and `network: true` only for an app listed in `policy.yaml` `network_apps`; no `any`; kit refs equal and on kit `main`, app lock equal to the kit lock, workflow SHAs equal to `workflows_sha` (§13.2); the time-source rule (§12); no literal pref keys; the `lib/src/native/` exclusion cap (§12); required files exist; no style literals or hard-coded strings; release APK permissions equal `serenity.yaml` exactly, and iOS usage strings match. `check` runs twice on every PR, with the base branch's rules and the head's, so a PR can't relax the rules that judge it. `build-android` and `build-ios` also grep the native dependency graph for `policy.yaml` `forbidden_native` (base ∪ head lists, failing closed); the modules of `forbidden_native.allowed_via` pass only under `com.android.billingclient:billing` in `serenity_billing` apps, when base and head both list them (base ∩ head). Allowlists, banned entry points, `forbidden_native` and exceptions live in `kit/policy.yaml` (PLATFORM §3.1).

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
- Runtime permissions asked at the moment of use, with a degraded mode when refused. `INTERNET` only in debug and profile manifests unless `network: true`, or the app sells the supporter purchase through `serenity_billing` (Play Billing Library; our code still opens no connection).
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
- Conventional Commit PR titles, squash-merged (workflows repo: merge commits, because callers pin its SHAs). **[CI]**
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
