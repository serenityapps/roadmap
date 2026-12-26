# units: unit converter (revision for 1.0)

Status: draft v2, 2026-12-25, spec writer (round-1 findings resolved; log in
`reviews/round1/resolution-sensors.md`). Revises the existing app in `serenityapps/units` (0.1.0: engine with
8 categories / 60 units, category list, unit picker, converter screen with swap and copy, en/pt/es). Follows
`specs/PLATFORM.md` (kit monorepo, package names, version set, design-system waves). Facts checked on 2026-12-25
are linked; anything not checked is marked **(verify)**.

## 1. Summary

A fast, private, offline unit converter: type a number, read the answer, copy it. 1.0 opens straight on the last
conversion, searches every unit by name, symbol or alias in the user's language, keeps favorite pairs and recent
ones, accepts sloppy input ("1,5", "1 234", "3/4", "5 km"), and shows results with sane precision. It is also the
**reference app** for the whole org: the first app on the kit, the first to pass every ENGINEERING/DELIGHT/
ANTI-FEATURES gate, and the template's proving ground.

- Repo: `units` · App id: `org.serenityapps.units`
- Launcher name: en "Units", pt "Unidades", es "Unidades"
- Store name (≤30): en "Unit Converter" · pt "Conversor de Unidades" · es "Conversor de Unidades" (critic CR-11: no
  promotional words in titles; "ad free" lives in the description's org block, PLATFORM §7.6)
- Stores: Google Play only for now (PLATFORM §7.12: the iOS Calculator and Spotlight convert units); iOS code keeps
  compiling
- `serenity.yaml`: `network: false`, `permissions: {android: [], ios: []}`, `capabilities: [text]`, `haptics: true`, `locales: [en, pt, es]`
  (pt = Brazilian Portuguese, es = neutral Latin American Spanish, round-1 decision 6)

## 2. Who it's for and the job

Anyone who converts a few times a month (recipes, travel, DIY, school, tyre pressure, car power, food labels).
**Job:** "Turn this number in this unit into that unit, correctly, right now."

Path from cold launch: **0 taps** to read the last conversion (F2), **1 tap** to type a new value (the field is
not auto-focused, so the keyboard doesn't cover the result on launch); **1 tap** on a favorite or recent chip;
**2 taps** to a new pair via search (tap search, type "psi", tap the result).

## 3. Why ours beats the built-in app, and the incumbents

Built-ins: iOS 18's Calculator converts 15 kinds of units, currency included
([MacRumors](https://www.macrumors.com/2024/06/11/ios-18-calculator-these-conversions/)); Spotlight and Google
Search convert too, but Google Search needs a connection. Most Android phones ship no converter app (some OEM
calculators include one **(not verified)**).

Why ours, concretely (each is a feature below, visible in the first ten seconds):
1. **It opens on your last conversion** with the value ready (F2); the iOS Calculator needs a mode switch and two
   unit picks every time.
2. **Favorites and recents** (F6, F7): one tap to "psi → bar" or "cup → mL". The built-ins keep none.
3. **Search in your language with aliases** ("polegada", "lbs", "kph", "xícara") (F5).
4. **Forgiving input** (F3): decimal comma or dot, grouping, fractions like "1 1/2", pasted "5 km".
5. **All units at once** (F9) and **feet + inches / pounds + ounces** results (F10), which casual users ask for
   (height, baby weight).
6. Same app on Android, where there's usually nothing built in, and offline everywhere. Honest gap: we don't do
   currency (needs the network, see §5).

Incumbents: the research file has no unit-converter row (units was chosen on Dec 16 as the platform proving app,
`DECISIONS.md`), so no install numbers are claimed here. `docs/PRODUCT.md` records the complaint we answer: the
most downloaded converters show ads, request the advertising ID and sometimes network access. The org-wide context
(Simple Mobile Tools sold and ads added) is in `research/IDEAS-RESEARCH.md`.

## 4. Feature list v1.0

**MVP** = what exists today, refactored and made correct. **1.0** = the rest. Each acceptance criterion (AC) maps to
one `integration_test` (fakes injected through `AppDependencies`) unless it says "unit test".

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | Convert as you type: value field, from unit, to unit, big result | Enter "100", pair °C→°F: result "212 °F" appears in the same frame batch as the keystroke (≤1 pump), no button press | MVP |
| F2 | Open on the last conversion | Convert 3 ft→m, relaunch (`serenity_test` `relaunch`): same category, pair and value shown, no screen in front | MVP |
| F3 | Forgiving, locale-aware input | Parser table test (unit) passes; in en "1,234.5"→1234.5, in pt "1.234,5"→1234.5, "1,5" in en→1.5, "1 1/2"→1.5, "3/4"→0.75, "−2" (U+2212)→−2; trailing text (typed or pasted) is split off by `UnitInputSplitter` once the input settles: "5 km" while the from unit is mi → the from unit switches to kilometre (and the category, if needed), announced "Converting from kilometres"; a suffix that matches no unit, or several units none of them in the current category, keeps the unit and the hint line says 'Read as 5 (ignored "kmh")'; invalid input keeps the text and shows "Enter a number" under the field | MVP (fixes a bug: today "1,000" in en reads as 1) |
| F4 | Swap | Tap Swap: from/to exchange, value kept, result recomputed; screen reader announces the new pair | MVP |
| F5 | Search all units | Type "psi" → Pressure · Pound per square inch first; "polegada" in pt → Inch; "kph" → km/h; accent- and case-insensitive; empty result shows "No unit matches "xyz"" + "Clear search" | 1.0 |
| F6 | Favorites (pairs) | Tap ☆ on the converter: chip "psi → bar" appears on the home row and survives restart; long-press or the chip's menu → Remove, with Undo (`SerenityToast`: accessible timeout, stays while a screen reader is on; round-1 decision 4) | 1.0 |
| F7 | Recents (pairs) | After 3 different conversions the home row shows them newest first (max 6, favorites excluded); Settings → "Clear recents" empties it with Undo; Settings → "Remember recent conversions" off stops recording and clears the list with a toast "Recents cleared" + Undo; Undo restores the list and leaves the switch off | 1.0 |
| F8 | One-tap copy | Tap the result: the number (locale format, no unit) is copied, a toast "Copied 212" shows, haptic `success` if haptics are on; long-press on the result, or the ⋮ button beside it (labelled "More copy options"), offers "Copy 212" and "Copy 212 °F" | MVP (exists; moves to `CopyableValue`) |
| F9 | All units in this category | Tap "All units": list of the value in every unit of the category, each row showing the value with the unit symbol and the unit name as a separate label (no plural forms needed; any name shown next to a value uses an ICU plural), each row copyable; tap a row's "Use" → becomes the to unit | 1.0 |
| F10 | Mixed results for height and weight | When to = foot or inch: secondary line "5 ft 10.9 in"; to = pound or ounce: "7 lb 4.6 oz"; rounding never shows "12 in" or "16 oz" (carries to the next unit) | 1.0 |
| F11 | Precision setting | Settings → Precision: Auto (default: up to 10 significant digits, trailing zeros trimmed, scientific below 1e-6 and at or above 1e15 in magnitude) or fixed 0/1/2/3/4/6/8 decimals; change applies to the visible result immediately | 1.0 |
| F12 | 12 categories, ~95 units | Catalog test (unit): every unit round-trips 1e-9 relative; every unit has a name in en/pt/es and ≥0 aliases; categories: length, mass, temperature, volume, area, speed, time, digital storage (existing) + **pressure, energy, power, fuel economy** (new) | 1.0 |
| F13 | Device-based defaults | On first launch with region US the length default pair is ft→m, elsewhere m→ft (same rule per category, table in §8.4); the device's decimal mark and grouping are used | 1.0 |
| F14 | Settings screen (core shell) | Core's rows (Appearance, Haptics, Support and rate, Help and about; round-1 decision 1) plus units' Conversion section: Precision, Remember recent conversions, Clear recents. 7 rows in all (D15 ≤12), each with a working default | 1.0 |
| F15 | Supporter prompt, the platform's | Core `SupportPromptSlot` with units' idle hook (§8.6) and the platform rules (round-1 decision 3): with a fake clock and store, the card never shows before ≥10 min total use AND the 3rd session AND a 2nd distinct day, never on install day, never while the field has focus or within 2 s of a result change; buttons as core's `SupportCard` defines them (price and "once" shown, "No thanks"; PLATFORM §7.5); shown in one session only (leaving or closing without answering counts as "No thanks"); never shown to supporters; Settings → Support and rate always works | 1.0 |
| F16 | Accessible and localized | Every screen passes `expectAccessible` + 2× text goldens; the result uses `BigReadout`'s standard behaviour (PLATFORM §5, UX-07): one focusable node that reads value, unit and pair; units keeps "announce changes" on with no setting, band = a settled result (no keystroke for 500 ms), within the platform's 2 s limit (the latest settled value is announced when the window ends), never per keystroke; en, pt (Brazilian), es (Latin American) complete; en-US spellings (meter, liter) via `app_en_US.arb` | 1.0 |
| F17 | Inline tips (D04) | First converter visit shows one tip under the result: "Tap the result to copy it"; × closes it forever; it's listed in Settings → Help | 1.0 |

Not a feature but a release gate: release APK has **zero** permissions except what the Billing library adds
(`com.android.vending.BILLING`, verify in PLT-16); cold start ≤1.0 s (D06); size budget (§8.8).

## 5. Out of scope, later, and anti-features

**Out of scope for 1.0 (with reason):**
- **Currency.** Needs fresh rates over the network; `network: false` is a promise in the store text. A
  manual-rate currency mode (user types the rate) is possible later without network, but it invites wrong
  numbers presented as fact; revisit only if users ask.
- Cooking by ingredient (cup of flour → grams): needs a densities table and per-ingredient sources; later, maybe.
- Expressions beyond fractions ("2*3+1"): later; fractions cover recipes.
- Natural-language search ("5 km in mi" opens the pair with the value): **1.1 candidate**, cheap after F3+F5.
- Home-screen widget, quick tile, Wear OS, sync: no.
- Angle, frequency, illuminance, shoe and clothing sizes (not linear, region tables): later, one category per PR.
- Extra languages fr, de, it, ja, ar: **1.1** (Q2).

**Anti-features specific to units** (on top of ANTI-FEATURES.md):
- No "rate us" after N conversions; the only prompt is the platform's (F15).
- No auto-reading the clipboard to "detect" a number (ANTI 23). Paste is the user's long-press → Paste.
- No precision theatre: never show more digits than the definition supports (a year is defined as 365 d and the
  catalog says so in the unit's description; "month" is not offered because it has no fixed length).
- Recents are local only, can be turned off and cleared in the same number of taps it took to see them (ANTI 28).

## 6. Screens

All built from `serenity_ui` (W1 components). One primary action per screen (D12).

1. **Converter (home)**, `ui/converter/`
   - Top: `SerenitySearchField` ("Search units"), settings: the labelled gear `SerenityIconButton` at the trailing end
     of the app bar (PLATFORM §5, UX-03).
   - Chips row: favorites then recents as `SerenityChip`s in a `Wrap` of at most 2 lines (nothing scrolls
     sideways, D28); chips that don't fit collapse into a "More (4)" chip that opens a `SerenitySheet` list of all
     favorites and recents. At ≥1.5× text the row becomes a vertical list of up to 3 items plus "More". Hidden when
     both are empty.
   - Category selector: current category name as a tappable header → `SerenitySheet` with the 12 categories.
   - `NumberField` (value) with the from unit as a trailing tappable label; Swap `SerenityIconButton` (labelled
     "Swap units"); to unit label; **`BigReadout`** result (primary element, `CopyableValue`; long-press or the ⋮
     "More copy options" button for F8's two copy forms); secondary line for F10; ☆ favorite toggle; "All units" `SerenityButton` (secondary).
   - States: **normal**; **invalid input** (field error "Enter a number", result shows "—", input kept);
     **empty value** (result "—", no error until the field loses focus); **result out of range** (non-finite →
     "Too large to show", copy disabled); **no favorites/recents** (row hidden, no empty-state clutter);
     **support card visible** (below the result, never covering it). No loading state (catalog is const;
     prefs load before first frame via `SharedPreferencesWithCache`).
2. **Unit picker** (pushed from a unit label), `ui/unit_picker/`
   - Search field scoped to the category plus a "Search all categories" switch; list of units: name, symbol,
     selected check. States: **no match** (`EmptyState`: sentence + "Clear search").
3. **Search results** (inline on home when the search field has text; not a route)
   - Grouped by category (`SectionHeader`); tapping a unit sets it as the from unit if it's a different category
     (to = the category default partner) or as the to unit if same category. States: no match (as above).
   - Back (D38): with text in the search field, system back (and predictive back) clears the search and returns
     focus to the converter; a second back leaves the app.
4. **All units** (sheet), `ui/all_units/`
   - Value + from unit at top; list of every unit's result, each row `CopyableValue` + "Use". States: invalid input
     → "Enter a number first" with a "Back to the converter" button.
5. **Settings** (core shell rows + units' Conversion section: Precision, Remember recent conversions, Clear
   recents; F14).
6. **Help / tips**, **About**, **Licences**, **Diagnostics**: core screens, unchanged.

Rotation/tablet: single column, max content width 600 dp centred (§8.10); checked at 320 dp and ≥840 dp (D40).

## 7. Permissions and privacy

- **Permissions:** none, Android or iOS. Release `AndroidManifest` has no `INTERNET` (debug/profile manifests
  keep it for tooling). The only network use is the store purchase sheet and store links, which are system UI.
- **Clipboard:** write only on the copy action; never read.
- **Storage:** `SharedPreferencesWithCache` keys (§8.3). Included in Android Auto Backup (managed
  `backup_rules.xml`) and iOS backup; the supporter "answered" flag is backed up too (no prompt after restore).
- **Logging:** never logs typed values, results or search text (ENGINEERING §7); logs only events like
  `prefs.corrupt key=units.v1.favorites`.
- **iOS `PrivacyInfo.xcprivacy`:** `NSPrivacyTracking` false, no tracking domains, no collected data types,
  required-reason API `NSPrivacyAccessedAPICategoryUserDefaults` with reason `CA92.1` (shared_preferences)
  **(verify the plugin's own manifest covers it; the app's must still declare its own use)**.
- **Store answers (`docs/store-answers.md`):** Play Data safety: no data collected, no data shared, no data
  encrypted in transit needed (nothing sent); App Store privacy: "Data Not Collected"; content rating: Everyone /
  4+; ads: no; target audience: 13+ is not required, a general audience including children is fine but we do not
  opt into the Families programme (Q3).

## 8. Implementation plan

### 8.1 Architecture (ENGINEERING §3–§9)

```
lib/
  main.dart                      # composition root: builds AppDependencies, SerenityShell
  app.dart                       # routes, locale wiring
  routing/routes.dart            # converter (home), unitPicker, settings (core), about (core)
  domain/
    models/  unit.dart (Unit, UnitId), category.dart, unit_converter.dart (sealed: Affine, Reciprocal),
             conversion_pair.dart, converter_state.dart     # precision = serenity_text DigitPrecision
    conversion/  conversion_engine.dart     # convert(value, from, to) → Result<double>
                 unit_input_splitter.dart    # "5 km" → number via LocaleNumberParser + suffix → unit match (F3)
                 mixed_unit_formatter.dart   # ft+in, lb+oz with carry (F10)
                 unit_search.dart            # normalize, rank (F5); pure Dart, labels injected
                 regional_defaults.dart      # F13: RegionDefaults system → default pair per category
  data/
    catalog/units_catalog.dart               # const list (moved from lib/src/conversion)
    repositories/ unit_catalog_repository.dart, favorites_repository.dart,
                  recents_repository.dart, converter_state_repository.dart, units_settings_repository.dart
    codecs/       precision_codec.dart       # PrefCodec<DigitPrecision>: "auto" | "fixed:2"
    services/     region_source.dart         # interface; impl reads PlatformDispatcher.instance.locale (F13)
  ui/
    core/  unit_labels.dart                  # UnitLabels impl over AppLocalizations (names + aliases)
    converter/ view_models/converter_view_model.dart, widgets/...
    unit_picker/ view_models/unit_picker_view_model.dart, widgets/...
    all_units/ widgets/all_units_sheet.dart   # uses ConverterViewModel; no own VM
testing/fakes/  fake_unit_catalog_repository.dart, fake_favorites_repository.dart, fake_region_source.dart, ...
```

- **Domain is pure Dart.** `UnitConverter` is a sealed class: `Affine(factor, offset)` (all existing units) and
  `Reciprocal(k)` for fuel economy (L/100 km = 235.214583 / mpg(US); base: km/L; L/100km = 100 / (km/L)).
  `ConversionEngine.convert` returns `Result<double>`: `Error(NonFiniteResult)` for overflow, `Error(ZeroInReciprocal)`
  for 0 in a reciprocal unit ("0 L/100 km can't be converted").
- **Labels without Flutter in domain:** `UnitSearch` takes an `UnitLabels` interface (`name(UnitId)`,
  `aliases(UnitId)`, `categoryName`) implemented in `ui/core` from `AppLocalizations`; view models receive it from
  the widget layer when the locale changes (`ConverterViewModel.setLabels`), so search and tests stay pure.
- **View models** (`ChangeNotifier`, created by `ViewModelHost`):
  - `ConverterViewModel`: state (category, from, to, raw text, parsed value, result text, mixed line, isFavorite,
    chips); commands `setText`, `swap`, `pickFrom`, `pickTo`, `toggleFavorite` (Command1, can fail on write),
    `applyPair`, `copyResult` (Command0 → `ClipboardService`), `removeChip` with undo token; debounced
    `ConverterStateRepository.save` (300 ms, and on `AppLifecycleState.paused`). Constructed with `Clock`
    (`serenity_time`; debounce through `Clock.timer`, never `Timer(` directly). VM tests: save fires after 300 ms
    of fake time; `onPaused()` before the debounce fires flushes immediately.
  - `UnitPickerViewModel`: query, scope (category/all), results.
- **Repositories** (all through core `PrefKey<T>` on `KeyValueStore`; writes return `Future<Result<void>>`; each
  key covered by `serenity_test` `expectPrefKeyContract`):
  `UnitCatalogRepository` (const catalog; `byId` returns `Result`, unknown id → `Error`, never throws),
  `FavoritesRepository`, `RecentsRepository` (cap 6, dedupe, exclude favorites), `ConverterStateRepository`,
  `UnitsSettingsRepository` (precision as `DigitPrecision`, rememberRecents).
- **Services:** `RegionSource` (F13, a seam so tests can fake the region). Uses core `ClipboardService` and
  `Haptics`.

### 8.2 Shared packages and design-system components used

- `serenity_core`: `SerenityShell`, `SettingsScreen.build`, About/Licences/Diagnostics, `KeyValueStore`, `Result`,
  `Command0/1`, `ViewModelHost`, `AppScope`, `Log`, `installErrorHandlers`, `Haptics`, `PrefKey`, `SupporterStore`,
  `SupportPromptPolicy`, `SupportPromptSlot`, `StoreLinks`, `CoreLocalizations`.
- `serenity_text`: `LocaleNumberParser`, `SignificantFormatter` + `DigitPrecision`, `foldForSearch`,
  `RegionDefaults`; `serenity_time`: `Clock`.
- `serenity_ui` W1: `SerenityScaffold`, `SerenityButton`, `SerenityIconButton`, `SerenityListTile`, `SettingsRow`,
  `SectionHeader`, `NumberField`, `SerenitySearchField`, `SerenitySheet`, `SerenityToast` (Undo), `EmptyState`,
  `InlineTip`, `CopyableValue`, `SerenityChip`, `BigReadout`, `SupportCard` (presentational; core's slot decides
  when it shows).
- `serenity_test` (goldens, a11y), `serenity_tool` (check, sync, store, icons).

### 8.3 Data model and migrations

No released data exists (0.1.0 never shipped and persists nothing), so schema starts at v1. Keys (versioned,
prefixed, JSON strings of ids only):

| Key | Value | Corrupt/missing → |
| --- | --- | --- |
| `units.v1.state` | `{"c":"length","f":"metre","t":"foot","v":"1,5"}` (raw text, so locale and partial input survive) | regional default pair, value "1" |
| `units.v1.favorites` | `["psi>bar","usCup>millilitre"]` | empty list; unknown ids dropped and logged |
| `units.v1.recents` | same shape, max 6 | empty |
| `units.v1.precision` | `"auto"` or `"fixed:2"` (`precision_codec`) | auto |
| `units.v1.rememberRecents` | bool | true |

Each is a `PrefKey<T>` (names `<app>.v1.<name>`, round-1 decision 12): corrupt or missing → the fallback above
plus `Log.warn`.

Catalog ids are a public contract once 1.0 ships: never renamed. No unit is removed in 1.0, so there is no
legacy-id map yet; the first PR that removes a unit adds the map and its test. Export/import (D24): proposed
**N/A** (favorites and recents are a convenience list re-creatable in seconds; Auto Backup covers them), recorded
as maintainer question Q5 and cited by ADR 0004.

### 8.4 Catalog changes (F12, F13)

- Existing 60 units kept with the same ids. Add: imperial pint, imperial fluid ounce, metric cup (250 mL), US legal
  cup (240 mL, nutrition labels); decimetre; carat; month is **not** added.
- **Pressure** (base Pa): Pa, hPa, kPa, MPa, bar, mbar, psi (6894.757293168), atm (101325), mmHg (133.322387415),
  inHg (3386.389), kgf/cm² (98066.5).
- **Energy** (base J): J, kJ, cal (4.184), kcal (4184), Wh, kWh, BTU (IT, 1055.05585262), eV.
- **Power** (base W): W, kW, MW, hp mechanical (745.69987158227), metric horsepower cv/PS (735.49875), BTU/h.
- **Fuel economy** (base km/L): km/L, L/100 km (reciprocal), mpg US (0.425143707 km/L per mpg), mpg UK
  (0.354006189). Brazil uses km/L; the US mpg; Europe L/100 km.
- Every factor cites its definition source in a comment (NIST SP 811 / BIPM SI brochure) **(verify each in UNT-6)**.
- **Regional defaults** (`regional_defaults.dart`): US, LR, MM use customary as the from unit; GB uses mi, mph,
  st, pt (imperial) where applicable; everyone else metric→customary partner. The region comes from
  `RegionSource` (impl reads `PlatformDispatcher.instance.locale`; fake in tests); region → measurement system
  (metric / US customary / UK mixed) comes from `serenity_text` `RegionDefaults`, the one table steps, water and
  pdf-tools will also use (SE X9); units only maps the system to a pair per category. F2's saved state always
  wins.

### 8.5 New shared pieces (go to `kit`, not the app)

| Need | Where | Why shared |
| --- | --- | --- |
| `ClipboardService` (`copy(String) → Result<void>`, fake in testing.dart) | `serenity_core` | units, qr, bill-split, level (copy reading), sound-meter (copy summary) all copy; tests need a seam |
| `SerenityChip` (selectable/removable, menu on long-press with tap alternative) | `serenity_ui` W1 | units chips now; qr history filters, bill-split people later (W9's `QuickAddChips`/`PersonChip` build on it) |
| `BigReadout` (W1, with PLATFORM's standard announce behaviour) | `serenity_ui` | units' result is the first big tabular readout |
| `LocaleNumberParser` (forgiving parse, F3), returning `ignoredSuffix` for trailing text | `serenity_text` (PLATFORM round 2) | bill-split `MoneyField`, interval-timer durations, level manual angles, compass manual declination all parse user numbers; one tested parser |
| `SignificantFormatter` + `DigitPrecision` (auto precision, F11) | `serenity_text` (PLATFORM round 2) | sound-meter, level, compass readouts format with fixed decimals; same wrapper over `intl` |
| `RegionDefaults` (region → metric / US / UK system) | `serenity_text` | units first; steps, water, pdf-tools next (SE X9) |

`UnitSearch`'s accent folding (`foldForSearch`) also goes to `serenity_text` (qr history search, habits, meds
names will search).

### 8.6 Supporter prompt as a swappable component

Units does not implement prompt logic. It provides only:
- `SupportPromptPolicy.isIdle` hook: `true` when the converter is on screen, no field focused, keyboard closed,
  ≥2 s since the result last changed, no sheet open.
- A `SupportPromptSlot` in the normal layout flow below the result, never over it (UX-02).

Wording, trigger thresholds and form live in core: the six ANTI-FEATURES fixes as the platform default (round-1
decision 3, a non-blocking card shown in one session only, also put to the maintainer), so a different answer
changes one kit release, not units. There is no sheet presenter.

### 8.7 Third-party packages

None app-direct except `intl` (allowlisted; caret constraint from the kit lock replaces today's `intl: any`, G8).
Everything else comes through `serenity_core`/`serenity_ui` at the kit SHA. No GMS, ML Kit, Firebase or network
packages (in_app_purchase brings the Play Billing Library, pre-approved in ENGINEERING §13.1).

### 8.8 Quality gates (folded from DELIGHT, ENGINEERING and engineering-gaps)

| Gate | How in units | Gap closed |
| --- | --- | --- |
| View model + repository refactor | §8.1; screen has no parse/convert/format calls | G7 |
| Result/Command | every fallible call; no throws from catalog lookups | G6 (via kit) |
| Strict l10n | `l10n.yaml` per ENGINEERING §10 (managed file), `@` descriptions on every key incl. 95 unit names and aliases, untranslated keys fail CI | G12 |
| Coverage | domain/data/VMs 100%, app ≥95%, l10n excluded | G10 |
| Goldens | converter (normal, invalid, mixed line, chips, support card), picker, search, all units, settings × 4 variants (light, dark, light at 2× text, high-contrast dark; critic CR-10) + one tablet image of the converter; RTL golden of the converter via pseudo-RTL (D33) | G15, B11 |
| Integration tests | one per AC in `docs/PRODUCT.md` (F1–F17), Android emulator, each written in the UNT item that implements the AC; UNT-17 adds screenshots per locale for `store/screenshots/` and the pseudo-locale run | G17, B12 |
| Size budget | `size_budget_kb.apk_arm64` = first measured release arm64 APK + 10% (set in UNT-12); estimate 8–9 MB **(measure)** | G18, B13 |
| Release permissions = `serenity.yaml` | aapt2 diff in `build-android.yml` | G20 |
| Privacy manifest | §7 | G21 |
| `serenity.yaml` | §1 | G28 |
| CHANGELOG | Keep a Changelog, `[Unreleased]` line per feat/fix | G25 |
| ADRs | 0001 record decisions; 0002 sealed UnitConverter with reciprocal; 0003 raw-text state persistence; 0004 no export (D24, Q5's answer) | G23 |
| AGENTS.md | managed shared part + units section; CLAUDE.md = `@AGENTS.md` | G24 |
| Cold start ≤1.0 s, frames | maintainer protocol row (below), logged in `docs/perf.md`; emulator cold start logged per release as a trend; search uses a precomputed folded index (built once per locale, ~100 entries) | D06, D09 |
| Pseudo-locale | en-XA/ar-XB run in integration test, +40% text no clip | D33 |

### 8.9 Platform-specific code

None. App name localization (Android `values-*/strings.xml`, iOS `InfoPlist.strings`) and icons are generated by
`serenity_tool sync`/`icons` from `serenity.yaml` and `assets/icon/*.svg`.

### 8.10 Layout

Single column, max width 600 dp, centred; landscape keeps the same column with the result beside the field when
width ≥ 600 dp and height < 480 dp (keyboard + result both visible). No two-pane layout (one job, one screen).

## 9. Risks and unknowns

- **Parser ambiguity** (F3): "1,234" in en could be 1.234 typed by a pt speaker on an en phone. Rule: the locale
  wins; a single separator followed by exactly 3 digits is grouping only if it's the locale's grouping mark. A
  small hint under the result shows the interpreted number ("Read as 1234") whenever the input had a separator
  that was treated as grouping. Table-tested.
- **Catalog factors** for new categories: one wrong constant ships a wrong answer. Each factor cites a definition
  and is tested against an independent known value (e.g. 1 atm = 14.6959488 psi).
- **Store review 4.2 (minimum functionality)** for a simple converter on iOS: avoided for now by shipping on
  Google Play only (PLATFORM §7.12, critic CR-03); if the maintainer later asks for iOS, the listing leads with the
  differences (§3).
- **Kit dependency:** units 1.0 waits only on the platform items it uses (PLATFORM §8 "Order of play", critic CR-06):
  about 27 platform PRs, then the 21 UNT items, so roughly 48 PRs, or 7–10 nights at 5–7 merged PRs a night with no
  failed nights. The test APK the maintainer asked for ships earlier from today's repos (PLT-3a, round-1 decision 9),
  so nothing waits on the kit for testing.
- **Supporter rules:** set by round-1 decision 3 (also a maintainer question); a different answer changes core
  only (§8.6).

## 10. Plan items

Order respects PLATFORM §8 (PLT items land first where noted). Each is one PR, ≤ ~400 hand-written lines. Every
item adds its strings in en, pt and es in the same PR (round-1 decision 6) and writes the integration tests for the
ACs it implements; it's done when those are green in CI. The emulator workflow (PLT-16c) and the `serenity_test` `relaunch()` harness (PLT-11) land before UNT-3 (round-2 review SE-115: no app-local relaunch helper).

| Id | Item | Done when | Needs |
| --- | --- | --- | --- |
| UNT-1 | Move to kit deps (PLT-5 does the pubspec); Flutter 3.50.4 pin; `serenity.yaml`; managed files via sync; `intl` caret | `serenity_tool check` green; app builds | PLT-5, PLT-14b (sync; ARC-75) |
| UNT-2 | Layout per §8.1: move engine to `domain/` + `data/catalog`, `UnitCatalogRepository` with `Result`, sealed `UnitConverter` (Affine only yet) | engine + repo 100%; old tests pass moved | PLT-8 |
| UNT-3 | `ConverterViewModel` (with `Clock`) + `ConverterStateRepository` on `PrefKey` (F2); screen becomes a view; fakes in `testing/fakes` | screen has no parse/convert/format calls; VM 100%; F2 AC passes with `relaunch` | UNT-2, PLT-9a, PLT-9c, PLT-9d, PLT-11, PLT-16c |
| UNT-4 | Adopt `serenity_text` `LocaleNumberParser` (built in kit by PLT-10) in units (F3) with "Read as" hint; `UnitInputSplitter` (suffix → unit switch, "ignored" hint) | parser table test (≥40 cases, en/pt/es) green in kit; splitter table (km, kmh, oz ambiguity, none); bug "1,000"→1 fixed in units | PLT-10 |
| UNT-5 | Strict l10n: managed `l10n.yaml`, `@` descriptions for every key, aliases keys, `app_en_US.arb` spellings | CI fails on a removed pt key (tested in a scratch commit) | UNT-1 |
| UNT-6 | Catalog 1.0: new units + pressure, energy, power (Affine), each factor cited; names + aliases en/pt/es | catalog test: round-trip, known values, every id named | UNT-2, UNT-5 |
| UNT-7 | Fuel economy with `Reciprocal` converter + zero handling | tests incl. 0 L/100 km error; ADR 0002 | UNT-6 |
| UNT-8 | `SignificantFormatter` + `DigitPrecision` (`serenity_text`, PLT-10) + Precision setting (F11) + `UnitsSettingsRepository` with `precision_codec` | F11 AC | UNT-3, PLT-10 |
| UNT-9 | New converter layout (§6.1): category sheet, Swap icon button, `BigReadout` + `CopyableValue` via core `ClipboardService` (F1, F4, F8), toast | goldens ×4 + tablet; F1/F4/F8 ACs | PLT-12 (W1 + BigReadout + SerenityChip), UNT-8 |
| UNT-10 | `foldForSearch` (`serenity_text`, PLT-10) + `UnitSearch` + search UI on home and in picker (F5) | search tests in en/pt/es; F5 AC | UNT-6, UNT-9 |
| UNT-11 | Favorites + recents repositories and chips row (`Wrap` + "More" sheet) (F6, F7) with Undo | F6/F7 ACs; `relaunch` test; 2× text golden of the row | UNT-9, PLT-11, PLT-12 |
| UNT-12 | All units sheet (F9) + mixed results (F10) | F9/F10 ACs; carry test (11.96 in → 1 ft 0 in) | UNT-9 |
| UNT-13 | `RegionSource` + regional defaults on `RegionDefaults` (F13) | F13 AC with fake region US / BR / GB | UNT-6, PLT-10 |
| UNT-14 | Settings via core shell (F14), Help with tips, inline tip (F17) | F14/F17 ACs; 7 rows | PLT-13, UNT-9 |
| UNT-15 | Supporter wiring (F15): `isIdle` hook, `SupportPromptSlot` below the result | F15 AC with fake clock/store, incl. "ignored in one session = No thanks" | PLT-13 |
| UNT-16 | Screen goldens for all screens and states; pseudo-locale + RTL golden (B11, D33) | goldens committed, CI compares | PLT-11, UNT-14 |
| UNT-17 | Screenshots per locale + pseudo-locale run (B12; AC tests already live in each item) | `integration-test.yml` green on emulator; screenshots committed | PLT-16c |
| UNT-18 | Icon (adaptive + monochrome, iOS light/dark/tinted) from SVG (B9) + localized app name check (B8) | icons in both builds; pt build label "Unidades" | PLT-14a, PLT-14b |
| UNT-19 | `PrivacyInfo.xcprivacy`, store listing `store/listing.yaml` en/pt/es (B14), `docs/store-answers.md` (B15), `docs/perf.md`, `docs/a11y.md` | `serenity_tool store` length and title checks green | PLT-16f |
| UNT-20 | Size budget set from first measured APK (B13) + DELIGHT release checklist run (D01–D46, each ✅, N/A + reason, or "protocol" for device rows) + `docs/device-protocol.md` | budget in `serenity.yaml`; checklist in the RC PR | PLT-16a |
| UNT-21 | 1.0.0 RC: CHANGELOG, version bump `1.0.0+1000000`, test build (B17); mark store-ready | `test-build` APK at 1.0.0 | all above |

**Expected size (critic CR-06):** about 27 platform PRs (PLATFORM §8 "Order of play") + these 21 items ≈ 48 PRs to
1.0. Store-ready excludes the maintainer protocol below.

### Maintainer protocol (critic CR-02: not done-whens; run on the `test-build` APK whenever you choose)

| Row | What | How | Minutes |
| --- | --- | --- | --- |
| UNT-P1 | Cold start ≤1.0 s (D06) | Force-stop, open from the launcher 3 times, note the slowest in `docs/perf.md` (or `adb shell am start -W org.serenityapps.units/.MainActivity`, TotalTime) | 5 |
| UNT-P2 | "Don't keep activities" run (D22) | Developer options → Don't keep activities on; type a value, switch apps, come back: value and units restored | 3 |
| UNT-P3 | TalkBack pass on the converter (optional) | Swipe through; result announced once when it settles | 5 |
| UNT-P4 | pt wording (optional) | Read the pt screens and store text; note anything odd in an issue | 10 |

### Backlog mapping (B1–B17)

| Old | Fate | Now |
| --- | --- | --- |
| B1 KeyValueStore | **Changed** (moved to kit, `SharedPreferencesWithCache`, `Result` setters) | PLT-9 |
| B2 Settings building blocks | **Changed** (kit core shell) | PLT-13 |
| B3 SupporterPurchase | **Changed** (renamed `SupporterStore`, kit) | PLT-13 |
| B4 SupportNotice modal | **Changed** (non-blocking `SupportCard` only, round-1 decision 3) | PLT-13, UNT-15 |
| B5 Unit search | **Changed** (all categories, aliases, accent folding in `serenity_text`) | UNT-10 |
| B6 Favorites and recents | **Changed** (pairs, not single units; recents capped, can be turned off) | UNT-11 |
| B7 Settings + support notice | **Changed** (policy rules, idle hook; no plain 10-minute timer) | UNT-14, UNT-15 |
| B8 Localized app name | **Kept** (generated by sync) | UNT-18 |
| B9 App icon | **Kept** (via `serenity_tool icons`) | UNT-18 |
| B10 ds goldens | **Changed** (moved to kit) | PLT-11 |
| B11 Screen goldens | **Kept** (+ pseudo-locale/RTL) | UNT-16 |
| B12 Integration tests | **Kept** (one per AC) | UNT-17 |
| B13 Size check | **Changed** (check lives in `build-android.yml`; app sets the budget) | PLT-16, UNT-20 |
| B14 Store listing | **Changed** (`store/listing.yaml` + `serenity_tool store`, not hand-written fastlane files) | UNT-19 |
| B15 Store answers | **Kept** | UNT-19 |
| B16 More languages | **Dropped from 1.0**, moved to 1.1 (Q2) | — |
| B17 1.0.0 RC | **Kept** | UNT-21 |

## 11. Changes from the current app

| Area | Today (0.1.0) | 1.0 |
| --- | --- | --- |
| Launch | Category list; converter is 1 tap away and always starts at "1 metre → kilometre" | Opens on the last conversion (F2) |
| Architecture | Widgets parse, convert and format in `State`; globals (`allUnits`, `unitById` throwing `ArgumentError`) | View models + repositories + `Result`; catalog behind `UnitCatalogRepository` |
| Input parsing | `replaceAll(',', '.')`: "1,000" in en reads as **1**; no fractions; paste with unit fails | `LocaleNumberParser` (F3) with "Read as" hint |
| Output | Max 6 decimals; tiny values flip to scientific at 1e-6 | Precision setting, auto significant digits (F11), mixed ft+in / lb+oz (F10) |
| Categories | 8, 60 units, affine only | 12, ~95 units, affine + reciprocal (fuel economy) |
| Search, favorites, recents | none | F5, F6, F7 |
| Copy | Button "Copy result", label flips to "Copied" | Tap the result (`CopyableValue`), toast + haptic, "Copy with unit" option |
| Swap | Full-width secondary button | Labelled icon button between the units; announced |
| Live region | Announces on every keystroke | `BigReadout` standard; settled value only |
| Strings | British spellings for all English | en-US spellings via `app_en_US.arb` |
| Settings, About, supporter | none | Core shell; policy-driven `SupportCard` |
| Dependencies | `serenity_ui` pinned alone at a design-system SHA; `intl: any`; `sdk: ^3.8.0`; CI on `channel: stable` | Kit SHA for every `serenity_*`; `intl` from the kit lock; Flutter 3.50.4; reusable workflows |
| Repo hygiene | No CHANGELOG, ADRs, `serenity.yaml`, privacy manifest, goldens, integration tests; AGENTS/CLAUDE copies | All present; managed files from sync |
| Docs | `docs/PRODUCT.md` lists currency as out of scope, a "10 minutes" notice and no ACs per feature | PRODUCT.md rewritten from §4 with F-numbered ACs |
| Phase plans | `docs/plans/phase-*.md` (5 files) | Replaced by the UNT items; old plans archived under `docs/plans/archive/` |

## 12. Questions for the maintainer

1. ~~If `kit` isn't created soon, may units 1.0 ship on the old two-repo pins?~~ Withdrawn: round-1 decision 9
   ships the test APK from today's repos (PLT-3a); 1.0 itself is built on the kit.
2. **Ship 1.0 in en/pt/es only and add fr, de, it, ja, ar in 1.1?** Recommended: yes. Machine translation of 95
   unit names and aliases without a native reviewer risks wrong terms; pseudo-locale and RTL goldens in 1.0 still
   catch layout problems.
3. **Don't opt into Play's Families / "Designed for families" programme?** Recommended: don't opt in. The app is
   fine for children, but the programme adds review requirements for no user benefit here.
4. **Keep currency out of units entirely (no manual-rate mode)?** Recommended: yes, keeps the "no network, no
   stale numbers" promise simple.
5. **Don't offer export/import for favorites and recents (Auto Backup covers them)?** Recommended: yes. They're a
   convenience list re-creatable in seconds; ADR 0004 cites this answer (D24, ENGINEERING §9). If no, core's
   `ExportService` makes it one PR.
