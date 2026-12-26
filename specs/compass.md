# compass: tilt-compensated compass

Status: draft v2, 2026-12-25, spec writer (round-1 findings resolved; log in
`reviews/round1/resolution-sensors.md`). Follows `specs/PLATFORM.md` (package names, version set, design-system
waves). Facts checked on 2026-12-25 are linked; anything not checked is marked **(verify)**.

## 1. Summary

A compass that tells the truth about itself: a smooth dial and big degree readout that stay right when the phone
is tilted or held upright, an honest accuracy and interference indicator with a calibration hint, a bearing lock
for following a direction, and true north computed **on the device** from the World Magnetic Model, using your
location at most once and never keeping it. No ads, no consent wall, no account.

- Repo: `compass` · App id: `org.serenityapps.compass`
- Launcher name: en "Compass", pt "Bússola", es "Brújula"
- Store name (≤30): en "Compass: True North & Bearing" · pt "Bússola: Norte Verdadeiro" · es "Brújula: Norte Verdadero"
  (critic CR-11: no promotional words in titles, PLATFORM §7.6)
- Stores: Google Play only for now (PLATFORM §7.12: iOS ships a Compass app); iOS code keeps compiling
- `serenity.yaml`: `network: false`, `capabilities: [sensors, permissions, text]`, `haptics: true`,
  `locales: [en, pt, es]`, permissions: none at MVP; 1.0 adds coarse location only if Q1 is yes (§7).

## 2. Who it's for and the job

Hikers, sailors, people orienting a satellite dish, solar panel, prayer direction or a map, and anyone checking
which way a window faces. **Job:** "Tell me which way I'm facing, and how sure you are."

Path from cold launch: **0 taps**: the dial is live on the first frame after sensors report (target ≤300 ms after
first frame). Lock a bearing: **1 tap**.

## 3. Why ours beats the built-in app, and the incumbents

**iOS** ships Compass: latitude, longitude, direction and elevation, tap the dial to lock a direction, and it asks
for Location Services ([Apple iPhone guide](https://support.apple.com/en-me/guide/iphone/iph1ac0b663/ios)). It's
good. Honest edge on iOS, all visible on the main screen:
1. **Accuracy you can see** (F3): a plain-language accuracy line ("Good", "Low: calibrate", "Magnetic
   interference nearby") and a hint, instead of a silent wrong reading.
2. **True north without continuous location** (F5): we use your location once to compute declination, or you type
   it; iOS Compass needs Location Services on to show true north and position.
3. **Screen-reader first** (F7): "Announce heading" and cardinal-change announcements, haptic ticks at N/E/S/W.
4. Same app, same look on Android.

**Android** has no compass app in stock Android (Google Maps only shows a calibration screen; some OEM skins ship
one **(not verified)**), so on Android the comparison is with Play incumbents.

Incumbents (from `research/IDEAS-RESEARCH.md` R8): PixelProse Compass ~10.2M installs, KTW, Gamma PRO. Complaints:
a **consent wall for ads** before the compass shows, and **wrong readings**. We answer both: nothing in front of the
dial (D01), and the reading tells you when it's unreliable (F3).

## 4. Feature list v1.0

ACs run as integration tests with `serenity_sensors`' `FakeOrientationSource` fed from recorded sample fixtures
(`testing/fixtures/sensors/*.json`), unless marked "unit test".

| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | Live dial + readout | Fake heading 90°: readout "90°" and cardinal "E" (en) / "L" (pt, *leste*) / "E" (es); the dial's N mark points to −90° on screen; 16-point cardinals, localized via ARB | MVP |
| F2 | Tilt-compensated, works upright | Fusion is native (kit `serenity_sensors`), so "tilted 35° pitch, true heading 120° → 120° ±1°" is a kit integration-job check (`adb emu sensor set`, PLT-55) and a maintainer protocol row (§10), not an app test. In the app: the kit's pure-Dart `PointingAxisSelector` (on `Hysteresis`) picks `headingBackCamera` when pitch rises above 65° and returns to `headingScreenTop` below 55° (unit test with fixtures); the UI then shows "Pointing with the back of the phone"; display rotation (portrait, landscape left/right) is corrected inside the kit | MVP |
| F3 | Accuracy and interference | Fake accuracy `low` → line "Low accuracy: move the phone in a figure 8" + `CalibrationHint`; fake field magnitude 120 µT (outside 20–70 µT) → "Magnetic interference nearby: move away from metal, magnets and electronics"; neither blocks the dial | MVP |
| F4 | Flat-ness crosshair | A small bubble crosshair shows tilt from flat; centred within ±3° shows "Flat" text, not only colour (D30) | 1.0 |
| F5a | True north, manual | Settings → North reference → True; enter declination "−19.5" (parser accepts "19.5 W", "19,5°W", "-19.5"); readout = magnetic + declination, label "True north" visible under the readout | 1.0 |
| F5b | True north, location once (if Q1 = yes) | Tap "Use my location once": system dialog for **approximate** location; granted → declination computed with WMM2025, stored with date; location discarded (test asserts no lat/lon key in prefs); denied → manual entry shown inline, no repeat dialog | 1.0 |
| F6 | Bearing lock | Tap "Lock 247°": target marker on the dial, deviation readout "Turn left 12°" / "On course"; haptic `selection` when crossing into ±2°; tap "Clear" to unlock. "Set bearing…" (always visible next to Lock; long-press on Lock does the same) opens a field (0–359, `LocaleNumberParser`, accepts "247" and "247°"); Save locks that bearing: enter 247 → marker at 247°, deviation shown. This is the text alternative to the dial and how a Qibla or map bearing is followed. The lock survives `relaunch` (`serenity_test`) | 1.0 |
| F7 | Screen reader support | `BigReadout` standard behaviour (PLATFORM §5, UX-07): focus reads "247 degrees, west-southwest, magnetic"; its "Announce" button is visible while a screen reader is on. Setting "Announce direction changes" (off by default): band = 8-point cardinal, at most one announcement per 2 s. With a bearing locked, it announces the deviation when it crosses a 5° band ("Turn left 10 degrees", "On course") instead, same limit | 1.0 |
| F8 | Haptic ticks | With haptics on, `selection` when crossing N, E, S, W; none when core's Haptics switch is off (the only haptics switch, UX-04) | 1.0 |
| F9 | Copy the reading | Tap the readout → copies "247° WSW (magnetic)" or "247° WSW (true north)", built from one ICU message per reference (`{deg}° {cardinal} (magnetic)`), translated whole; toast | 1.0 |
| F10 | No compass sensor | Fake source reports `unsupported` → `EmptyState` "This phone has no compass sensor", no crash, no settings for north | MVP |
| F11 | Lifecycle | App to background → sensors stopped (fake records `stop`); resume → live in ≤500 ms with the same lock and north reference | MVP |
| F12 | Keep screen on | Default on while the compass screen is visible; Settings switch turns it off; released on background | 1.0 |
| F13 | Settings | Core's rows (Appearance, Haptics, Support and rate, Help and about; round-1 decision 1) plus compass's: North reference (Magnetic/True + declination), Keep screen on, Announce direction changes. 7 rows (D15) | 1.0 |
| F14 | Supporter prompt (platform's) | Platform rules (round-1 decision 3: ≥10 min, 3rd session, 2nd day, not install day, one session only, never to supporters). Idle hook = compass screen visible, no lock change or setting change in the last 30 s, no sheet open; never while a bearing is locked and the user moved in the last 30 s (navigating). `SupportPromptSlot` below the action row, never over the dial (UX-02) | 1.0 |

Honest accuracy line (Help and under the readout on first use as an `InlineTip`): "Phone compasses can be off by
several degrees, and much more near metal, magnets (including magnetic cases and car mounts) or electronics.
Don't rely on it alone for safety." No numeric accuracy claim is made.

## 5. Out of scope / later, and anti-features

**Later:**
- Coordinates, elevation, GPS speed (needs fine location continuously; a different app job).
- Angle units other than degrees (mils 6400, gradians): 1.1 candidate, a setting.
- Qibla / sun / moon direction: later; sun needs date + location math, Qibla is a single bearing the user can lock
  with F6's "Set bearing…" (Help explains).
- Map overlay, waypoints, back-bearing navigation: no (feature creep, ANTI 35).
- Camera "sighting" view: later; needs the camera permission for a small gain.
- Wear OS / watch: no.
- City picker for declination without permission (bundled city table, GeoNames CC-BY): only if Q1 = no.

**Anti-features specific to compass:**
- No continuous location, no location history, no "share my location" (ANTI 19, 23).
- No fake precision: readout in whole degrees; no "±0.1°" claims.
- No ads-style "calibrate now!" full-screen interrupt: calibration is an inline hint (ANTI 12, 13).
- No sound.

## 6. Screens

1. **Compass (home)**
   - `Dial` (W2: rotating card, ticks, 8 labelled cardinals, target marker when locked), fixed lubber line at top.
   - `BigReadout` "247°" + cardinal "WSW" + reference label ("Magnetic" / "True north"), tappable to copy.
   - Accuracy line (text + icon, never colour alone) and crosshair bubble (F4).
   - Primary action: "Lock 247°" / "Clear lock" (`SerenityButton`); secondary: "Set bearing…"; `BigReadout`'s
     "Announce" button while a screen reader is on; settings: labelled gear at the trailing end of the app bar
     (UX-03). Support card slot below the action row (F14).
   - States: **starting** (dial greyed, "Starting sensors…" for ≤1 s, then live); **live**; **low accuracy**
     (`CalibrationHint` inline, figure-8 animation, static illustration with Reduce Motion); **interference**;
     **upright** (label "Pointing with the back of the phone"); **locked** (deviation readout); **unsupported**
     (`EmptyState`); **sensor error** (`ErrorState` "The compass sensor stopped responding" + "Try again").
2. **True north setup** (sheet from Settings or from tapping the reference label)
   - Explains declination in two sentences; "Use my location once" (if Q1), "Enter declination" field, current
     value and its date and source ("Computed Dec 25, 2026, World Magnetic Model 2025").
   - States: **permission denied** (`PermissionCard` inline: "Location is off for Compass. You can type the
     declination instead." + "Open settings" only on the next tap of "Use my location once"); **locating** (spinner,
     Cancel, 20 s timeout → "Couldn't get a location. Type the declination instead."); **model expired** (after
     2029-12-31: value still computed, note "The magnetic model is out of date; update the app").
3. **Settings**, **Help**, **About**, **Licences**, **Diagnostics**: core shell (§F13).

Landscape and tablet: dial left, readout and actions right when width > height; max dial size 480 dp.

## 7. Permissions and privacy

- **MVP and 1.0 without Q1:** no permissions. Motion sensors need none on Android; on iOS, `CMMotionManager`
  device-motion and magnetometer data need no usage string **(verify: Core Motion needs `NSMotionUsageDescription`
  only for activity/pedometer data, not raw device motion)**.
- **F5b (if Q1 = yes):** Android `ACCESS_COARSE_LOCATION` only (no FINE, no background); iOS
  `NSLocationWhenInUseUsageDescription` ("Compass uses your approximate location once to work out the difference
  between magnetic and true north. It isn't stored."), requesting reduced accuracy is fine. Asked only when the user
  taps "Use my location once". Denied → manual declination (degraded mode, fully functional). The location is
  passed to the WMM function in memory and dropped; only `{declinationDeg, computedAt, model: "WMM2025"}` is saved.
- **Network:** false. WMM coefficients are bundled.
- **Logging:** never logs location or declination value; logs `northref.changed source=wmm`.
- **Store answers:** Play Data safety: "No data collected" — approximate location is processed on device and not
  sent off it, which Play does not count as collection **(verify wording in the Data safety help before PLT-16)**;
  App Store: "Data Not Collected". `PrivacyInfo.xcprivacy`: no tracking, no collected types, UserDefaults CA92.1.
- **Play:** location permission triggers no special declaration for foreground coarse location **(verify)**.

## 8. Implementation plan

### 8.1 Architecture

```
domain/
  models/  heading_reading.dart (degrees, reference, accuracy, axis), declination.dart, bearing_lock.dart,
           cardinal.dart (16-point, index only; names in l10n)
  compass/ heading_math.dart        # apply declination, wrap 0..360, signed deviation, cardinal index
           wmm/wmm_model.dart        # WMM2025 spherical-harmonic evaluation (degree 12), pure Dart; validUntil
           wmm/wmm2025_coefficients.dart  # committed output of tool/wmm/generate.dart, public domain
           interference_detector.dart     # field magnitude window + variance over 1 s, windowed by sample timestamps
tool/wmm/  generate.dart, WMM.COF   # regenerates the coefficients file; a unit test regenerates and diffs
data/
  repositories/ north_reference_repository.dart, bearing_lock_repository.dart, compass_settings_repository.dart
  services/     approximate_location_service.dart   # interface; platform impl via MethodChannel (§8.5)
ui/
  compass/ view_models/compass_view_model.dart, widgets/ (dial_face.dart uses ds Dial; crosshair.dart)
  true_north/ view_models/true_north_view_model.dart, widgets/
```

- `CompassViewModel` subscribes to `OrientationSource.heading` (and `.tilt`, `TiltReading`, for F4) at
  `SensorRate.ui`, picks the axis with `PointingAxisSelector`, applies the north reference, computes
  cardinal/deviation, throttles **text** updates to 10 Hz (dial animates at frame rate by interpolating the shortest
  arc), fires haptics on crossings with 2° hysteresis, rate-limits announcements to one per 2 s. Commands: `lock`,
  `lockAt(text)` (Set bearing), `clearLock`, `announce`, `copy`. `CompassViewModel`, `TrueNorthViewModel` and
  `InterferenceDetector` take `Clock` (`serenity_time`) for the throttle, the 2 s limit and the 20 s timeout;
  table tests run on fake time (SE-112).
- `TrueNorthViewModel`: commands `useLocationOnce` (Command0 → `ApproximateLocationService.current()` with 20 s
  timeout → `WmmModel.declination(lat, lon, altKm: 0, date)` → save), `setManual(text)` (`serenity_text` `LocaleNumberParser`
  + "E/W" suffix handling).
- Lifecycle: the view model pauses the source on `AppLifecycleState.paused` through core's lifecycle helper (§8.4).
- WMM: degree-12 model, ~170 coefficient pairs + secular variation; a port of NOAA's public-domain C reference is
  ~250 lines of Dart. Tested against **NOAA's official WMM2025 test values** table (shipped with the model) to
  0.01°. WMM is public domain and valid 2025.0–2030.0
  ([NCEI WMM page](https://ncei.noaa.gov/products/world-magnetic-model); [release](https://www.ncei.noaa.gov/news/world-magnetic-model-2025-released)).

### 8.2 Shared packages and design-system components

- `serenity_sensors`: `OrientationSource.heading`, `.tilt`, `setRate`, `PointingAxisSelector`; **needs additions**
  (§8.4).
- `serenity_permissions` (only if Q1): `PermissionGate`/`PermissionCard` for location.
- `serenity_core`: shell, settings, `KeyValueStore` + `PrefKey`, `Result`, `Command`, `ViewModelHost`, `Haptics`,
  `ScreenAwake`, `ClipboardService`, `LiveSourceLifecycle`, `SupportPromptPolicy`/`SupportPromptSlot`.
- `serenity_text`: `LocaleNumberParser` (manual declination, Set bearing); `serenity_time`: `Clock`.
- `serenity_ui`: W1 (scaffold, buttons, sheet, toast, settings rows, `EmptyState`, `ErrorState`, `InlineTip`,
  `BigReadout`, `SupportCard`; `PermissionCard` from W3 if Q1), W2 (`Dial`, `CalibrationHint`).

### 8.3 Third-party packages

None app-direct. `serenity_sensors` is native on both platforms (PLATFORM round 2 dropped `sensors_plus`). **Rejected:** `geolocator`
(its Android implementation depends on Google Play Services location, fails ENGINEERING §13.1 **(verify the
dependency in its pubspec at PLT time)**), `flutter_compass` (stale, PLATFORM §2.2), any WMM package (none verified;
writing ~250 lines beats a dependency, §13.1 "under ~200 lines" spirit).

### 8.4 New shared needs (to `kit`)

| Need | Package | Why |
| --- | --- | --- |
| **Native heading on iOS is mandatory, not a spike outcome.** `sensors_plus` 7.1.1's iOS magnetometer uses `CMMotionManager.startMagnetometerUpdates` (raw, uncalibrated: includes the device's own magnetic bias) — read in its `FPPStreamHandlerPlus.swift` on 2026-12-25. iOS heading must come from `CMDeviceMotion` with `.xMagneticNorthZVertical` (`heading` property, `magneticField.accuracy`) | `serenity_sensors` (ios) | compass and level share the motion stream; doing it once avoids two native modules |
| Android `TYPE_ROTATION_VECTOR` + `onAccuracyChanged`; native fusion (`getRotationMatrix`) of `TYPE_ACCELEROMETER` + `TYPE_MAGNETIC_FIELD` (calibrated on Android) as fallback when the rotation vector sensor is absent | `serenity_sensors` (android) | same |
| Native emits per sample: `pitch`, `roll`, `headingScreenTop`, `headingBackCamera`, accuracy, `fieldMicroTesla` and the sensor event `timestamp`; the stream emits `SensorUnavailable` as a typed error. Axis choice moves out of native into a pure-Dart `PointingAxisSelector` (on `Hysteresis`, 65°/55°) so it is testable (SE-25) | `serenity_sensors` | F2, F3, F10; timestamps let the interference window run on sample time (SE-28); level reuses the selector pattern for flat vs edge |
| Display-rotation remap (Android `Display.getRotation`, iOS interface orientation) inside the package so headings are relative to the screen's top | `serenity_sensors` | every consumer would otherwise get it wrong in landscape |
| `CircularSmoother` (angle low-pass with unwrapping) and `Hysteresis` helpers, pure Dart | `serenity_sensors` | compass, level (angles); the tuner keeps its own needle smoothing (PLATFORM round 2) |
| `LiveSourceLifecycle` (stop on `paused`, restart on `resumed`, debounce rapid toggles) | `serenity_core` | compass, level, magnifier, sound-meter, tuner all need identical behaviour |
| `SerenityPermission.locationApproximate` (+ iOS reduced-accuracy request) | `serenity_permissions` | only if Q1 = yes; one enum value, no new package. Other apps don't link location code: `serenity_tool sync` derives permission_handler's iOS location switch from `serenity.yaml` (`ios: [NSLocationWhenInUseUsageDescription]` present or not, PLATFORM ARC-13) |

### 8.5 Platform-specific code (app, only if Q1 = yes)

`ApproximateLocationService` over a MethodChannel `org.serenityapps.compass/location`:
- Android (~80 lines Kotlin): framework `LocationManager.getCurrentLocation` (API 30+) or `requestSingleUpdate`
  (API 24–29) on `NETWORK_PROVIDER`, falling back to `FUSED_PROVIDER` (API 31+) and `getLastKnownLocation`; no
  Google Play Services. **Spike:** with coarse permission only, which providers return a fix on a phone without
  GMS and on one with GMS.
- iOS (~50 lines Swift): `CLLocationManager.requestLocation()` with `desiredAccuracy = kCLLocationAccuracyReduced`.
Single user (compass), so it stays in the app per PLATFORM §2's rule. The native side is a thin channel (returns one
fix or an error code); the 20 s timeout, error mapping and "location discarded" logic live in Dart behind the
interface and are unit-tested with a fake. The native part is a maintainer protocol row (SE X6, critic CR-02).

### 8.6 Data model

`PrefKey`s (round-1 decision 12): `compass.v1.northRef` (`"magnetic"|"true"`), `compass.v1.declination`
(`{"deg":-19.5,"src":"manual|wmm2025","at":"2026-12-25"}`), `compass.v1.lock` (degrees or absent),
`compass.v1.keepAwake`, `compass.v1.announceChanges`. Corrupt → defaults (magnetic, no lock) + `Log.warn`; each key
covered by `expectPrefKeyContract`. No user-created data,
so export is N/A (D24, reason: settings only; Auto Backup covers them).

### 8.7 Testing seams

Fusion is native, in the kit: its tilt accuracy is covered by the kit integration job (`adb emu sensor set`, PLT-55)
and a maintainer protocol row. In the app, WMM, heading math, `InterferenceDetector` and the use of
`PointingAxisSelector` are pure Dart (unit tests: NOAA test values, recorded fixtures per orientation, wrap-around
at 359°→0°, axis hysteresis, interference on irregular sample timestamps). The "heading check" against a known
landmark bearing is maintainer protocol row CMP-P1 (§10), logged in `docs/perf.md`. Integration tests use the
fake source; goldens use fixed headings.

### 8.8 Size

No new native libraries beyond the platform; budget = first measured + 10%, expected close to units **(measure)**.

## 9. Risks and unknowns

- **iOS raw magnetometer** (found above): without the native path the iOS heading can be off by tens of degrees.
  PLT-17/PLT-18 must ship it before CMP-2. **Spike first.**
- **Android devices without a gyroscope** have no rotation vector; the native accelerometer + magnetometer fallback is jumpier. Smoothing
  tuned on fixtures; accept.
- **Magnetic cases / MagSafe:** we can only detect large field anomalies (F3); say so in Help.
- **WMM expiry 2029-12-31:** `WmmModel.validUntil` plus a unit test that fails once the run date is within 6 months
  of it, so CI turns red in mid-2029 by itself; CMP-7's roadmap PR adds a dated BACKLOG line "2029-06: ship
  WMM2030". The app keeps working past expiry with a note.
- **Store 4.2 on iOS** ("duplicates a built-in app"): avoided for now; compass ships on Google Play only (PLATFORM
  §7.12, critic CR-03). If the maintainer later asks for iOS, the listing leads with accuracy, true north without
  continuous location and accessibility.
- **Play Data safety wording** for on-device-only location use **(verify)**.

## 10. Plan items

Every item adds its strings in en, pt and es in the same PR (round-1 decision 6) and writes the integration tests
for the ACs it implements; it's done when those are green in CI.

| Id | Item | Done when | Needs |
| --- | --- | --- | --- |
| CMP-0 | Repo from template, `serenity_tool new-app compass`, names en/pt/es, `serenity.yaml` | CI green | PLT-14, repo created |
| CMP-1 | `heading_math` + cardinal (16-point) + l10n of cardinals (en/pt/es) | unit tests incl. wrap-around, deviation sign | CMP-0 |
| CMP-2 | `CompassViewModel` (with `Clock`) on `FakeOrientationSource`: live, axis selection, accuracy, interference, unsupported, lifecycle (F1–F3, F10, F11) | VM 100%; fixtures for flat, tilted, upright, landscape, irregular timestamps | PLT-17, CMP-1 |
| CMP-3 | Compass screen with `Dial`, `BigReadout`, accuracy line, `CalibrationHint` | goldens ×4 + tablet + landscape; F1/F3/F10 ACs | PLT-19 (W2), CMP-2 |
| CMP-4 | Crosshair (F4), keep screen on (F12), copy (F9) | ACs | CMP-3 |
| CMP-5 | Bearing lock, Set bearing field + haptics (F6, F8) | ACs; lock persists across `relaunch` | CMP-3 |
| CMP-6 | Screen reader: `BigReadout` announce, cardinal-band and deviation-band announcements (F7) | AC with semantics tester on fake time; a11y suite | CMP-3 |
| CMP-7 | WMM2025 port + `tool/wmm/generate.dart` (committed output) + NOAA test values + `validUntil` | 100% of NOAA test points within 0.01°; regenerate-and-diff test; expiry-warning test | CMP-0 |
| CMP-8 | True north: manual declination (F5a), setup sheet, settings rows (F13) | F5a AC; goldens | CMP-3, CMP-7 |
| CMP-9 | (Q1) `ApproximateLocationService` native Android/iOS + spike notes + permission flow (F5b) | F5b AC with fake service; real-phone check is protocol row CMP-P2 | CMP-8, PLT-21 |
| CMP-10 | Supporter idle hook (F14), Help text with honest accuracy line, inline tip | F14 AC | PLT-13 |
| CMP-11 | Screenshots per locale + pseudo-locale run (AC tests already live in each item) | green on emulator | PLT-16 |
| CMP-12 | Icon, store listing en/pt/es, store answers, privacy manifest, `docs/device-protocol.md` (rows below) | `serenity_tool store` green (length and title lint) | PLT-16f, PLT-18 |
| CMP-13 | 1.0.0 RC: DELIGHT checklist, size budget, CHANGELOG, test build | `test-build` APK at 1.0.0 | all |

### Maintainer protocol (critic CR-02: not done-whens; on the `test-build` APK whenever you choose)

| Row | What | How | Minutes |
| --- | --- | --- | --- |
| CMP-P1 | Heading vs a known landmark | Stand where a street or building line has a known bearing (map app), hold flat, then upright at ~35° pitch; both readings within ±5° after a figure-8 calibration; note in `docs/perf.md` | 10 |
| CMP-P2 | "Use my location once" (only if Q1 = yes) | Tap it outdoors; declination appears; Settings → Location shows no ongoing access | 5 |
| CMP-P3 | Cold start and "Don't keep activities" (D06, D22) | As in units' protocol | 5 |

## 11. Questions for the maintainer

1. **True north: allow one optional "approximate location" permission, used once to compute declination and never
   stored?** Recommended: yes. Declination is large in many places (around 20° in parts of Brazil), most people
   don't know theirs, and the permission is asked only when they tap "Use my location once". If no: ship manual
   entry plus a bundled city picker (~500 cities, GeoNames CC-BY, credited) in 1.1.
2. ~~If Apple rejects the iOS build as duplicating the built-in Compass (guideline 4.2), ship Android-only?~~
   Superseded by PLATFORM Q19 / §7.12 (critic CR-03): compass ships on Google Play only unless you ask for iOS after
   the first iOS approvals.
