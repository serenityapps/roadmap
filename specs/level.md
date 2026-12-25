# level: bubble level, ruler and protractor kit

Status: draft v1, 2026-12-25, spec writer. Follows `specs/PLATFORM.md`. Facts checked on 2026-12-25 are linked;
anything not checked is marked **(verify)**.

## 1. Summary

Three small measuring tools that share one sensor stack and one screen shell: a **level** that switches between
surface (bubble) and edge (inclinometer) by itself, reads in degrees, percent, roof pitch or mm/m, calibrates on
any surface and holds a reading; an on-screen **ruler** calibrated with a bank card; and a touch **protractor**.
No permissions at all, no ads, no pop-ups.

- Repo: `level` · App id: `org.serenityapps.level`
- Launcher name: en "Level", pt "Nível", es "Nivel"
- Store name (≤30): en "Level & Ruler – No Ads" · pt "Nível e Régua – Sem Anúncios" · es "Nivel y Regla – Sin Anuncios"
- `serenity.yaml`: `network: false`, `permissions: {android: [], ios: []}`, `capabilities: [sensors]`

## 2. Who it's for and the job

DIYers hanging shelves and pictures, people checking a washing machine, a camper van, a pool table, a drain's
slope or a roof's pitch; students measuring a small object or an angle. **Job:** "Is this straight, and if not, by
how much?" (ruler and protractor: "how long / what angle is this small thing?").

Path from cold launch: **0 taps** (opens on the level, live). Ruler or protractor: **1 tap** (bottom navigation).

## 3. Why ours beats the built-in app, and the incumbents

**iOS** has a Level inside the Measure app (surface and edge, tap to set a reference) (listed under Measure in the
[iPhone User Guide](https://support.apple.com/en-me/guide/iphone/iph1ac0b663/ios)); Measure's AR ruler needs a
LiDAR phone for the "ruler view" **(verify)**. iOS has no protractor and its level reads only degrees. Ours, visible
on the first screen or one tap away:
1. **Slope units people actually use**: percent (drains, ramps), roof pitch "4/12", mm/m, degrees (F2).
2. **Calibrate on your own surface** (F4) with the two-step flip method, and **Hold** that averages the last half
   second (F6), so the number you write down is steady.
3. **Ruler and protractor** in the same app (F7–F9), with card calibration so the ruler is honest on any screen.
4. Same app on Android, where nothing is built in.

Incumbents (`research/IDEAS-RESEARCH.md` R5): Gamma Level ~19M, Nixgame 5M+, Smart Measure ~44M, Protractor ~1.6M.
Complaints: **hard-to-close ads** and **home-screen pop-ups**. We have neither (ANTI 1, 12, 17).

## 4. Feature list v1.0

ACs run as integration tests with `FakeOrientationSource` (gravity fixtures) and a fake `ScreenMetrics`, unless
marked "unit test".

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | Auto surface/edge level | Fixture "face up, tilted 1.5° x, −0.4° y": bubble view, readouts "1.5°" / "0.4°" with direction words; fixture "on long edge, 3° from horizontal": edge view with one big readout "3.0°" drawn along gravity; switch has 10° hysteresis; a manual mode toggle (Auto/Surface/Edge) overrides | MVP |
| F2 | Units | Settings → Unit: Degrees (default), Percent (tan × 100), Pitch (rise per 12, shown "4.0/12"), mm/m; fixture 2.0°: "2.0°", "3.5%", "0.42/12", "34.9 mm/m" (unit test of conversions, integration test of one) | 1.0 |
| F3 | "Level" signal | Within ±0.2° (edge) or both axes within ±0.2° (surface): word "Level" + success colour + one `success` haptic (if haptics on), re-armed only after leaving ±0.4°; colour is never the only signal (D30); screen reader announces "Level" once | MVP |
| F4 | Two-step calibration | "Calibrate" → step 1 "Place the phone and tap Next" → step 2 "Turn it 180° in the same spot and tap Done"; with fixtures 1.0° then −0.6° the stored offset is 0.2° and later readings subtract it; separate offsets for surface (x, y) and edge; "Reset calibration" restores zero with Undo | MVP |
| F5 | Set zero (relative) | Tap "Set zero" at 12.0°: readout shows "0.0° relative" (label always visible) and measures from there; "Clear zero" returns to absolute. This is how users get the angle between two surfaces | 1.0 |
| F6 | Hold | Tap Hold: readout freezes at the mean of the last 0.5 s of samples (fixture with noise ±0.3° → mean within 0.05° of truth), "Held" label, haptic `selection`; tap again to release | 1.0 |
| F7 | Ruler | Ruler tab: cm/mm along the left long edge, inches (1/16 ticks) along the right; two draggable handles with a readout "8.56 cm · 3 3/8 in" (also "3.37 in"); each handle has −/+ nudge buttons (0.5 mm or 1/32 in) as the drag alternative (D30) | 1.0 |
| F8 | Ruler calibration with a card | "Calibrate" shows a card outline; user matches a bank or ID card's long edge (85.60 mm, ISO/IEC 7810 ID-1) by dragging or −/+; saved; status line "Calibrated with a card" / "Not calibrated: may be off by up to 10%" with a "Calibrate" button on iOS until calibrated; Android starts from the system's reported screen density when it's plausible (§8.5) | 1.0 |
| F9 | Protractor | Protractor tab: vertex at the left middle of the screen, two arms draggable with −/+ 0.5° buttons for the selected arm; readout "37.5°" and its supplement "142.5°"; arms snap to 0/90/180 within 1° only while dragging, released with a nudge | 1.0 |
| F10 | Copy the reading | Tap any big readout: copies e.g. "3.5% (2.0°)", "8.56 cm", "37.5°", toast | 1.0 |
| F11 | Lifecycle | Background → sensor stopped; resume ≤500 ms; state (tab, mode, zero, hold, ruler handles, protractor arms) restored after process death | MVP |
| F12 | No accelerometer | Fake `unsupported` → level tab shows `EmptyState` "This device has no motion sensor"; ruler and protractor still work | MVP |
| F13 | Settings | Unit, Level threshold (0.1°/0.2°/0.5°, default 0.2°), Keep screen on (default on while the level is visible), Reset calibration, Haptics (core), Theme (core), Support/Rate/Restore, Help, About, Licences, Privacy, Diagnostics (≤12 visible rows) | 1.0 |
| F14 | Supporter prompt (platform's) | Idle hook: level not held, no calibration flow open, no drag in the last 5 s, readout changed less than 0.5° in the last 3 s (not mid-measurement); never on the ruler or protractor while a handle has focus | 1.0 |
| F15 | Screen reader guidance | Level tab: "Announce reading" speaks "Tilted 2.3 degrees left, 0.4 degrees toward you"; setting "Announce while moving" (off by default) speaks direction words at most every 2 s until "Level" | 1.0 |

Honest accuracy statement (Help + first-use `InlineTip` on the level): "Readings show 0.1°. Calibrate on the surface
you're measuring for the best result; phone cases with a bump can tilt the reading." No ± claim beyond what we show.

## 5. Out of scope / later, and anti-features

**Later:**
- Camera protractor / camera inclinometer (needs the camera permission; 1.0 stays permission-free, Q1).
- Long ruler by sliding the phone (mark and move): 1.1 candidate.
- AR tape measure: no (needs ARCore, Play Services; research R22).
- Sound beeps for level: 1.1 candidate, user-enabled only (ANTI 26).
- Plumb-bob / pendulum visualisation, wall stud finder (magnetometer gimmick): no.
- Wear OS: no.

**Anti-features specific to level:**
- No home-screen pop-ups, no overlays outside the app (Smart Measure complaint).
- No claimed precision we can't keep (no "±0.01°").
- No "Pro ruler" or calibration behind a purchase (ANTI 3).
- No auto-rotate fights: the level draws its own orientation from gravity; UI chrome stays put (§6).

## 6. Screens

Shell: `SerenityScaffold` + **`SerenityNavigationBar`** with three destinations: Level, Ruler, Protractor (labels +
icons, D12/D13). Settings via the app bar icon.

1. **Level**
   - Surface view: circular `BubbleVial` (app widget, CustomPainter) with centre ring sized to the threshold,
     x/y readouts with direction words ("left", "toward you"); edge view: horizon line drawn along gravity with one
     `BigReadout` that rotates to stay readable (text never upside down: flips at ±90°).
   - Primary action: **Hold** (`HoldButton`, W2). Secondary row: Set zero / Clear zero, Calibrate, mode toggle
     (`SegmentedControl` Auto/Surface/Edge).
   - States: **starting**, **live**, **level** (word + colour + haptic), **held**, **relative** (label
     "Relative to your zero"), **calibrating** (step 1/2 sheet with illustrations; Cancel keeps the old offset),
     **unsupported** (`EmptyState`), **sensor error** (`ErrorState` + "Try again").
2. **Ruler**
   - Full-height ruler (app widget), two handles, readout chip mid-screen, nudge buttons for the focused handle.
   - States: **not calibrated** (status line + Calibrate), **calibrating** (card outline, drag edge, −/+, Save /
     Cancel), **calibrated**. Landscape: ruler along the long edge in either orientation.
3. **Protractor**
   - Semicircle scale (app widget), two arms, readout + supplement, nudge buttons. States: default (arms at
     0° and 90°), dragging (snap hints).
4. **Settings**, **Help** (how to calibrate each tool, card size note, accuracy note), **About**, **Licences**,
   **Diagnostics**: core.

Orientation: the level and protractor lock the app to portrait on phones (the level renders by gravity, so UI
rotation would only fight it); tablets allow both; D40 landscape check covers the ruler and settings, N/A with this
reason for the level.

## 7. Permissions and privacy

- **Permissions:** none on Android or iOS. Motion data needs no permission on Android; iOS device motion needs no
  usage string **(verify, same note as compass)**.
- **Network:** false. **Logging:** no readings logged. **Storage:** settings and calibration in `KeyValueStore`.
- **Store answers:** Play "No data collected"; App Store "Data Not Collected"; `PrivacyInfo.xcprivacy` with
  UserDefaults CA92.1; content rating Everyone / 4+.

## 8. Implementation plan

### 8.1 Architecture

```
domain/
  models/  tilt.dart (x, y, edgeAngle), slope_unit.dart, calibration.dart, level_mode.dart, ruler_scale.dart,
           protractor_state.dart
  level/   tilt_math.dart            # gravity → surface x/y and edge angle; auto-mode with hysteresis
           slope_units.dart          # deg ↔ %, pitch/12, mm/m
           two_step_calibration.dart # offset = (a + b) / 2 per axis
           window_mean.dart          # mean over the last N ms, for Hold
  ruler/   ruler_math.dart           # px ↔ mm/in, fraction formatting (1/16), card calibration
  protractor/ protractor_math.dart   # arm angles, supplement, snap
data/
  repositories/ calibration_repository.dart, level_settings_repository.dart, ruler_scale_repository.dart,
                tool_state_repository.dart        # tab, mode, zero, handles, arms (D22)
  services/     screen_metrics_service.dart       # interface; Android impl via MethodChannel (§8.5)
ui/
  level/      view_models/level_view_model.dart, widgets/ bubble_vial.dart, edge_view.dart, calibration_sheet.dart
  ruler/      view_models/ruler_view_model.dart, widgets/ ruler_painter.dart, card_calibration.dart
  protractor/ view_models/protractor_view_model.dart, widgets/ protractor_painter.dart
```

- `LevelViewModel`: subscribes to `OrientationSource.orientation` (gravity vector, ~60 Hz, low-pass in package),
  computes tilt, applies calibration and zero, converts units, signals level with hysteresis, keeps a 0.5 s ring
  buffer for Hold. Text updates throttled to 15 Hz; vial animates at frame rate. Commands: `hold`, `release`,
  `setZero`, `clearZero`, `startCalibration`, `calibrationNext`, `resetCalibration` (with undo), `copy`.
- `RulerViewModel`: scale from `RulerScaleRepository` (card value wins; else Android system density; else nominal),
  handle positions in mm, nudge, card calibration flow. Logical px per mm is recomputed from **physical** px per mm
  ÷ `devicePixelRatio` so changing the system display size doesn't break calibration.
- `ProtractorViewModel`: arm angles, selection, snap, nudge.
- Lifecycle via core `LiveSourceLifecycle`; screen awake via core `ScreenAwake.keepOnWhile(levelVisible)`.

### 8.2 Shared packages and design-system components

- `serenity_sensors`: `OrientationSource.orientation`, `setRate`, `CircularSmoother`/`Hysteresis` (shared with
  compass, see compass §8.4), `SensorUnavailable`.
- `serenity_core`: shell, settings, `KeyValueStore`, `Result`, Commands, `Haptics`, `ScreenAwake`,
  `ClipboardService`, `LiveSourceLifecycle`, `SupportPromptPolicy`.
- `serenity_ui`: W1 (scaffold, buttons, `SegmentedControl`, sheet, toast with Undo, settings rows, states,
  `InlineTip`), W2 (`BigReadout`, `HoldButton`, `CalibrationHint`), and **new `SerenityNavigationBar`** (§8.4).
- App-only widgets (PLATFORM §5: single-app visuals stay in the app): bubble vial, edge view, ruler, protractor.

### 8.3 Third-party packages

None app-direct. `serenity_sensors` is native on both platforms (no plugin; PLATFORM round 2).

### 8.4 New shared needs (to `kit`)

| Need | Package | Why |
| --- | --- | --- |
| `SerenityNavigationBar` (2–5 destinations, label + icon, ≥48 dp, selected state not colour-only, safe areas) | `serenity_ui` W2 | level now; later pdf-tools, habits, bill-split, focus-timer (timer/stats), voice-recorder (record/list) all have 2–3 top-level destinations. Not in PLATFORM §5 today |
| Gravity from the fused source: Android `TYPE_GRAVITY` when present (else accelerometer low-pass), iOS `CMDeviceMotion.gravity` from the same native module compass needs | `serenity_sensors` | steadier level readings than raw accelerometer; one native module for both apps |
| Optional `OrientationSource.rawGravity` (unsmoothed, for averaging) | `serenity_sensors` | Hold's mean must not average already-smoothed data twice |
| `LiveSourceLifecycle`, `ClipboardService` | `serenity_core` | as in compass/units specs |

### 8.5 Platform-specific code (app)

`ScreenMetricsService` over MethodChannel `org.serenityapps.level/screen` (Android only, ~25 lines Kotlin):
returns `DisplayMetrics.xdpi`/`ydpi` from the current display. Used as the default ruler scale only when both are
within 120–800 dpi and within 15% of each other; otherwise the nominal value is used and the "Not calibrated" status
shows. iOS has no public physical-density API, so iOS always starts "Not calibrated" (status line, no nag). Single
user, so it stays in the app.

### 8.6 Data model

`KeyValueStore`: `level.calibration.v1` (`{"surface":{"x":0.2,"y":-0.1},"edge":0.15,"at":"…"}`), `level.unit.v1`,
`level.threshold.v1`, `level.keepAwake.v1`, `level.state.v1` (tab, mode, zero, held value, handles mm, arms deg),
`ruler.scale.v1` (`{"physPxPerMm":17.3,"src":"card|system|nominal"}`). Corrupt → defaults and log. No user-created
data: export N/A (D24, settings and calibration only; Auto Backup keeps them, and a restored calibration on a
different phone model is wrong, so `ruler.scale.v1` and `level.calibration.v1` are **excluded** from backup via the
managed `backup_rules.xml`/iOS `isExcludedFromBackup` equivalent (PLATFORM round 2: backup rules are per file, so both keys live in
`KeyValueStore.deviceLocal`, excluded from backup on both platforms, PLT-20)).

### 8.7 Testing seams

All math pure Dart with table tests (unit conversions, calibration, hysteresis, fractions "3 3/8", carry at 16/16).
Fake orientation fixtures recorded from the reference phone. Painters covered by goldens (fixed tilt, fixed
handles). A manual release check in `docs/perf.md`: level against a known-level surface, ruler against a real card.

## 9. Risks and unknowns

- **"Three apps in a trench coat"** (critic lens): kept honest by one shell, no per-tool settings beyond unit and
  calibration, and the level as the home tool. If the critic still objects, cut the protractor to 1.1 (Q2).
- **Ruler accuracy on iOS** depends on user calibration; stated plainly.
- **Apple 4.2 / built-in Level:** the iOS Measure app has a level; the listing leads with slope units, calibration,
  ruler and protractor.
- **Backup of calibration** to another device (handled in §8.6, verify mechanism).
- **Camera bump**: lying flat on the back, most phones rock; Help says to calibrate in place or use the edge.

## 10. Plan items

| Id | Item | Done when | Needs |
| --- | --- | --- | --- |
| LVL-0 | Repo from template, `new-app level`, names, `serenity.yaml` | CI green | PLT-14, repo created |
| LVL-1 | `tilt_math`, `slope_units`, `two_step_calibration`, `window_mean` | 100% unit tests incl. hysteresis and edge flips | LVL-0 |
| LVL-2 | `LevelViewModel` on fake source (F1, F3, F11, F12) + `ToolStateRepository` | VM 100%; process-death restore test | PLT-17, PLT-18, LVL-1 |
| LVL-3 | Adopt `SerenityNavigationBar` (built in kit by PLT-19, PLATFORM round 2; no app-side component) | level shell uses the kit component | PLT-19 |
| LVL-4 | Shell with three tabs; level screen: bubble vial + edge view + `BigReadout` | goldens ×8 + tablet; F1/F3 ACs | LVL-2, LVL-3, PLT-19 (W2) |
| LVL-5 | Calibration flow (F4) with Undo on reset | F4 AC; goldens of both steps | LVL-4 |
| LVL-6 | Units (F2), Set zero (F5), Hold (F6), copy (F10) | ACs | LVL-4 |
| LVL-7 | Ruler: math, painter, handles, nudge (F7) | F7 AC; goldens | LVL-4 |
| LVL-8 | Ruler card calibration + Android `ScreenMetricsService` (F8) | F8 AC with fake metrics; device check logged | LVL-7 |
| LVL-9 | Protractor (F9) | F9 AC; goldens | LVL-4 |
| LVL-10 | Settings (F13), screen reader guidance (F15), supporter idle hook (F14), Help, inline tip | ACs | PLT-13, LVL-6 |
| LVL-11 | Move calibration keys to `KeyValueStore.deviceLocal` (§8.6) | restore test shows defaults for calibration, settings kept | PLT-20 |
| LVL-12 | Integration tests per AC, pseudo-locale, screenshots per locale | green on emulator | PLT-16 |
| LVL-13 | Icon, store listing en/pt/es, store answers, privacy manifest, perf and accuracy checks | `serenity_tool store` green | PLT-16 |
| LVL-14 | 1.0.0 RC: DELIGHT checklist, size budget, CHANGELOG, test build | `test-build` APK at 1.0.0 | all |

## 11. Questions for the maintainer

1. **Keep 1.0 permission-free (no camera protractor/inclinometer)?** Recommended: yes. "No permissions at all" is a
   visible promise in a category whose incumbents ask for many; the camera mode can come in 1.1 behind
   `PermissionGate` if people ask.
2. **If reviewers think three tools is too much for 1.0, cut the protractor first (keep level + ruler)?**
   Recommended: keep all three. The protractor is ~1 night of work, uses no sensor, and the research lists it among
   the incumbents users install separately (Protractor ~1.6M).
