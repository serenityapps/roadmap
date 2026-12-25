# Engineering gaps: today's repos vs ENGINEERING.md (Dec 25, 2026)

Measured on local clones with Flutter 3.50.4. All tests pass in all four repos.

- **Coverage:** units 94.8% (inflated by generated l10n; `unit.dart` 60%), design-system 96.2%, app-core 100%, app-template 91.2%.
- **very_good_analysis trial:** units 47 findings, design-system 83 (67 are API docs), app-core 33, including a real dropped future at `app-core/lib/src/usage_tracker.dart:38` (`_flush()` not awaited, so usage time can be lost on pause or kill).

The fix items are in BACKLOG.md section A0 (P0) and folded into B items (P1, P2).

## P0: before more feature work
| # | Repo | Gap | Fix | Done when |
| --- | --- | --- | --- | --- |
| G1 | all | CI uses `channel: stable` (unpinned); pubspecs say `sdk: ^3.8.0` | Pin Flutter 3.50.4 via `environment.flutter`; shared CI reads it; `sdk: ^3.14.0` | No `channel: stable` anywhere; logs show 3.50.4 |
| G2 | units, tpl, core | Pin skew: units uses serenity_ui v0.2, core and template v0.1; adding serenity_core to units will fail `pub get` | `SHARED_PINS.md`; bump core then template to ds v0.2; pin check in CI | units resolves with both packages; CI fails on a mismatched SHA |
| G3 | wf | CI copied into four repos and already drifting | Reusable `flutter-ci.yml` and callers (= A1 + A6) | All four call `serenityapps/workflows` |
| G4 | core | Dropped future in `usage_tracker.dart:38` | Chain or `unawaited` with documented order; test quick pause/resume | Test proves no usage lost; lint clean |
| G5 | all | 13 hand-picked lint rules | Adopt `very_good_analysis` per §2 and fix findings | Zero issues in all four repos |
| G6 | core | No Result, Command, ViewModelHost, AppScope, error handlers or Log | Add them to serenity_core 0.2.0, credit flutter/samples (BSD-3) in NOTICE | Exported with 100% coverage |
| G7 | units | No view-model layer; converter screen parses, converts and formats in widget state; globals instead of a repository | `ConverterViewModel` and `UnitCatalogRepository`; §3 layout; `testing/fakes/`. Before B5/B6 | Screen has no parse/convert/format calls; VM and repo at 100% |
| G8 | units | `intl: any` | Caret constraint; policy rejects `any` | No `any` in any pubspec |

## P1: before units 1.0
| # | Repo | Gap | Fix |
| --- | --- | --- | --- |
| G9 | tpl | Template off-standard: hard-coded strings, no l10n, prompt timer in widget state, no routing/domain/data/testing folders, no `serenity.yaml`, CHANGELOG or decisions | Rebuild on the §3 skeleton |
| G10 | wf | Coverage not enforced; l10n inflates it | Coverage gates per §12 |
| G11 | wf | No policy checks | `tool/policy_check` per §13.4 with fixture tests |
| G12 | units | `l10n.yaml` lacks strict options; missing translations don't fail CI | §10 config and `@` descriptions |
| G13 | ds | Theme objects lack `==`, so every dependent rebuilds on any MediaQuery change | Value equality plus test |
| G14 | ds | `SerenityButton` uses `Opacity` | Colour alpha instead |
| G15 | ds, units | No goldens | Golden setup per §12 (= B10, B11) |
| G16 | ds | `SerenityApp` supports only `home:` | Add navigatorKey, observers, onGenerateRoute, `.router` |
| G17 | units | No integration tests | = B12 |
| G18 | units, wf | No size budget; only debug APKs | = A2, B13 |
| G19 | wf | No licence check | Very Good CLI licence check |
| G20 | wf, units | No release permission check | `aapt2 dump permissions` vs `serenity.yaml` |
| G21 | units, tpl | No iOS privacy manifest | Add `PrivacyInfo.xcprivacy` |
| G22 | units, tpl | Release falls back to debug signing | CI throwaway key for test builds (= A4, A5) |

## P2: hygiene
| # | Gap | Fix |
| --- | --- | --- |
| G23 | No repo has `docs/decisions/` although CLAUDE.md names it | Add template and backfill ADRs |
| G24 | AGENTS.md and CLAUDE.md are copies that will drift; no link to standards | AGENTS.md is the source; CLAUDE.md = `@AGENTS.md`; link ENGINEERING.md |
| G25 | No CHANGELOG in units and template | Keep a Changelog plus CI rule |
| G26 | No PR template or title check | Org PR template with §18 checklist; title check job |
| G27 | Dependabot ungrouped | Grouped config |
| G28 | No `serenity.yaml` | Add per repo |
| G29 | `KeyValueStore` setters have no error path | Build B1 on `SharedPreferencesWithCache`, setters return `Result` |
| G30 | `Unit` has no value equality | Persist ids in B6 |

Suggested order: G1 → G3 (with G5, G10, G11, G19 inside the shared CI) → G2 → G6 → G4 → G7 → G8, then B items with the P1 fixes folded in.
