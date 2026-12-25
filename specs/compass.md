# compass: tilt-compensated compass

Status: draft v1, 2026-12-25, spec writer. Follows `specs/PLATFORM.md` (package names, version set, design-system
waves). Facts checked on 2026-12-25 are linked; anything not checked is marked **(verify)**.

## 1. Summary

A compass that tells the truth about itself: a smooth dial and big degree readout that stay right when the phone
is tilted or held upright, an honest accuracy and interference indicator with a calibration hint, a bearing lock
for following a direction, and true north computed **on the device** from the World Magnetic Model, using your
location at most once and never keeping it. No ads, no consent wall, no account.

- Repo: `compass` · App id: `org.serenityapps.compass`
- Launcher name: en "Compass", pt "Bússola", es "Brújula"
- Store name (≤30): en "Compass – No Ads, Private" · pt "Bússola – Sem Anúncios" · es "Brújula – Sin Anuncios"
- `serenity.yaml`: `network: false`, `capabilities: [sensors, permissions, text]`, permissions: none at MVP;
  1.0 adds coarse location only if Q1 is yes (§7).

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
| F2 | Tilt-compensated, works upright | Fixture "tilted 35° pitch, true heading 120°" → 120° ±1° (unit test of the fusion path); when pitch > 65° the heading switches to the back-camera direction with 10° hysteresis and the UI shows "Pointing with the back of the phone"; display rotation (portrait, landscape left/right) corrected | MVP |
| F3 | Accuracy and interference | Fake accuracy `low` → line "Low accuracy: move the phone in a figure 8" + `CalibrationHint`; fake field magnitude 120 µT (outside 20–70 µT) → "Magnetic interference nearby: move away from metal, magnets and electronics"; neither blocks the dial | MVP |
| F4 | Flat-ness crosshair | A small bubble crosshair shows tilt from flat; centred within ±3° shows "Flat" text, not only colour (D30) | 1.0 |
| F5a | True north, manual | Settings → North reference → True; enter declination "−19.5" (parser accepts "19.5 W", "19,5°W", "-19.5"); readout = magnetic + declination, label "True north" visible under the readout | 1.0 |
| F5b | True north, location once (if Q1 = yes) | Tap "Use my location once": system dialog for **approximate** location; granted → declination computed with WMM2025, stored with date; location discarded (test asserts no lat/lon key in prefs); denied → manual entry shown inline, no repeat dialog | 1.0 |
| F6 | Bearing lock | Tap "Lock 247°": target marker on the dial, deviation readout "Turn left 12°" / "On course"; haptic `selection` when crossing into ±2°; tap "Clear" to unlock; the lock survives restart | 1.0 |
| F7 | Screen reader support | "Announce heading" button speaks "247 degrees, west-southwest" (live region on request); setting "Announce direction changes" (off by default) announces at most once per 2 s and only on 8-point cardinal change | 1.0 |
| F8 | Haptic ticks | With haptics on, `selection` when crossing N, E, S, W; none when the app's Haptics switch is off | 1.0 |
| F9 | Copy the reading | Tap the readout → copies "247° WSW (magnetic)" (or "(true)"), toast | 1.0 |
| F10 | No compass sensor | Fake source reports `unsupported` → `EmptyState` "This phone has no compass sensor", no crash, no settings for north | MVP |
| F11 | Lifecycle | App to background → sensors stopped (fake records `stop`); resume → live in ≤500 ms with the same lock and north reference | MVP |
| F12 | Keep screen on | Default on while the compass screen is visible; Settings switch turns it off; released on background | 1.0 |
| F13 | Settings | North reference (Magnetic/True + declination), Keep screen on, Announce changes, Haptics (core), Theme (core), Support/Rate/Restore, Help, About, Licences, Privacy, Diagnostics (≤12 visible rows) | 1.0 |
| F14 | Supporter prompt (platform's) | Idle hook = compass screen visible, no lock change or setting change in the last 30 s, no sheet open; never shows while a bearing is locked and the user moved in the last 30 s (navigating) | 1.0 |

Honest accuracy line (Help and under the readout on first use as an `InlineTip`): "Phone compasses can be off by
several degrees, and much more near metal, magnets (including magnetic cases and car mounts) or electronics.
Don't rely on it alone for safety." No numeric accuracy claim is made.

## 5. Out of scope / later, and anti-features

**Later:**
- Coordinates, elevation, GPS speed (needs fine location continuously; a different app job).
- Angle units other than degrees (mils 6400, gradians): 1.1 candidate, a setting.
- Qibla / sun / moon direction: later; sun needs date + location math, Qibla is a single bearing the user can lock
  with F6 after typing it (Help explains).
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
   - Primary action: "Lock 247°" / "Clear lock" (`SerenityButton`); secondary: "Announce heading" (visible when a
     screen reader is on, otherwise in the overflow), settings icon button.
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
           wmm/wmm_model.dart        # WMM2025 spherical-harmonic evaluation (degree 12), pure Dart
           wmm/wmm2025_coefficients.dart  # generated from WMM.COF, public domain
           interference_detector.dart     # field magnitude window + variance over 1 s
data/
  repositories/ north_reference_repository.dart, bearing_lock_repository.dart, compass_settings_repository.dart
  services/     approximate_location_service.dart   # interface; platform impl via MethodChannel (§8.5)
ui/
  compass/ view_models/compass_view_model.dart, widgets/ (dial_face.dart uses ds Dial; crosshair.dart)
  true_north/ view_models/true_north_view_model.dart, widgets/
```

- `CompassViewModel` subscribes to `OrientationSource.heading` (and `.orientation` for F4) at `SensorRate.ui`,
  applies the north reference, computes cardinal/deviation, throttles **text** updates to 10 Hz (dial animates at
  frame rate by interpolating the shortest arc), fires haptics on crossings with 2° hysteresis. Commands:
  `lock`, `clearLock`, `announce`, `copy`.
- `TrueNorthViewModel`: commands `useLocationOnce` (Command0 → `ApproximateLocationService.current()` with 20 s
  timeout → `WmmModel.declination(lat, lon, altKm: 0, date)` → save), `setManual(text)` (`serenity_text` `LocaleNumberParser`
  + "E/W" suffix handling).
- Lifecycle: the view model pauses the source on `AppLifecycleState.paused` through core's lifecycle helper (§8.4).
- WMM: degree-12 model, ~170 coefficient pairs + secular variation; a port of NOAA's public-domain C reference is
  ~250 lines of Dart. Tested against **NOAA's official WMM2025 test values** table (shipped with the model) to
  0.01°. WMM is public domain and valid 2025.0–2030.0
  ([NCEI WMM page](https://ncei.noaa.gov/products/world-magnetic-model); [release](https://www.ncei.noaa.gov/news/world-magnetic-model-2025-released)).

### 8.2 Shared packages and design-system components

- `serenity_sensors`: `OrientationSource.heading`, `.orientation`, `setRate`; **needs additions** (§8.4).
- `serenity_permissions` (only if Q1): `PermissionGate`/`PermissionCard` for location.
- `serenity_core`: shell, settings, `KeyValueStore`, `Result`, `Command`, `ViewModelHost`, `Haptics`,
  `ScreenAwake`, `ClipboardService`, `SupportPromptPolicy`.
- `serenity_text`: `LocaleNumberParser` (manual declination).
- `serenity_ui`: W1 (scaffold, buttons, sheet, toast, settings rows, `EmptyState`, `ErrorState`, `InlineTip`,
  `PermissionCard` from W3 pulled forward if Q1), W2 (`Dial`, `BigReadout`, `CalibrationHint`).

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
| `Heading` gains `fieldMicroTesla` (magnitude), `axis` (`screenTop`/`backCamera`), and the stream emits `SensorUnavailable` as a typed error | `serenity_sensors` | F2, F3, F10; level reuses `axis`-style auto-switch for flat vs edge |
| Display-rotation remap (Android `Display.getRotation`, iOS interface orientation) inside the package so headings are relative to the screen's top | `serenity_sensors` | every consumer would otherwise get it wrong in landscape |
| `CircularSmoother` (angle low-pass with unwrapping) and `Hysteresis` helpers, pure Dart | `serenity_sensors` | compass, level (angles); the tuner keeps its own needle smoothing (PLATFORM round 2) |
| `LiveSourceLifecycle` (stop on `paused`, restart on `resumed`, debounce rapid toggles) | `serenity_core` | compass, level, magnifier, sound-meter, tuner all need identical behaviour |
| `SerenityPermission.locationApproximate` (+ iOS reduced-accuracy request) | `serenity_permissions` | only if Q1 = yes; one enum value, no new package |

### 8.5 Platform-specific code (app, only if Q1 = yes)

`ApproximateLocationService` over a MethodChannel `org.serenityapps.compass/location`:
- Android (~80 lines Kotlin): framework `LocationManager.getCurrentLocation` (API 30+) or `requestSingleUpdate`
  (API 24–29) on `NETWORK_PROVIDER`, falling back to `FUSED_PROVIDER` (API 31+) and `getLastKnownLocation`; no
  Google Play Services. **Spike:** with coarse permission only, which providers return a fix on a phone without
  GMS and on one with GMS.
- iOS (~50 lines Swift): `CLLocationManager.requestLocation()` with `desiredAccuracy = kCLLocationAccuracyReduced`.
Single user (compass), so it stays in the app per PLATFORM §2's rule.

### 8.6 Data model

`KeyValueStore` keys: `compass.northRef.v1` (`"magnetic"|"true"`), `compass.declination.v1`
(`{"deg":-19.5,"src":"manual|wmm2025","at":"2026-12-25"}`), `compass.lock.v1` (degrees or absent),
`compass.keepAwake.v1`, `compass.announceChanges.v1`. Corrupt → defaults (magnetic, no lock). No user-created data,
so export is N/A (D24, reason: settings only; Auto Backup covers them).

### 8.7 Testing seams

Fusion and WMM are pure Dart (unit tests: NOAA test values, recorded fixtures per orientation, wrap-around at
359°→0°, hysteresis). The native parts are thin and tested on the two reference devices manually per release
(`docs/perf.md` gets a "heading check" row: compare with a known landmark bearing). Integration tests use the fake
source; goldens use fixed headings.

### 8.8 Size

No new native libraries beyond the platform; budget = first measured + 10%, expected close to units **(measure)**.

## 9. Risks and unknowns

- **iOS raw magnetometer** (found above): without the native path the iOS heading can be off by tens of degrees.
  PLT-17/PLT-18 must ship it before CMP-2. **Spike first.**
- **Android devices without a gyroscope** have no rotation vector; the native accelerometer + magnetometer fallback is jumpier. Smoothing
  tuned on fixtures; accept.
- **Magnetic cases / MagSafe:** we can only detect large field anomalies (F3); say so in Help.
- **WMM expiry 2029-12-31:** plan item in the 2029 roadmap to ship WMM2030; the app keeps working with a note.
- **Store 4.2 on iOS** ("duplicates a built-in app"): Compass exists on iOS; our listing leads with accuracy,
  true north without continuous location and accessibility. If rejected, ship Android-only (Q2).
- **Play Data safety wording** for on-device-only location use **(verify)**.

## 10. Plan items

| Id | Item | Done when | Needs |
| --- | --- | --- | --- |
| CMP-0 | Repo from template, `serenity_tool new-app compass`, names en/pt/es, `serenity.yaml` | CI green | PLT-14, repo created |
| CMP-1 | `heading_math` + cardinal (16-point) + l10n of cardinals (en/pt/es) | unit tests incl. wrap-around, deviation sign | CMP-0 |
| CMP-2 | `CompassViewModel` on `FakeOrientationSource`: live, accuracy, interference, unsupported, lifecycle (F1–F3, F10, F11) | VM 100%; fixtures for flat, tilted, upright, landscape | PLT-17, PLT-18 (iOS native), CMP-1 |
| CMP-3 | Compass screen with `Dial`, `BigReadout`, accuracy line, `CalibrationHint` | goldens ×8 + tablet + landscape; F1/F3/F10 ACs | PLT-19 (W2), CMP-2 |
| CMP-4 | Crosshair (F4), keep screen on (F12), copy (F9) | ACs | CMP-3 |
| CMP-5 | Bearing lock + haptics (F6, F8) | ACs; lock persists | CMP-3 |
| CMP-6 | Screen reader: announce button, change announcements (F7) | AC with semantics tester; a11y suite | CMP-3 |
| CMP-7 | WMM2025 port + coefficient generator script + NOAA test values | 100% of NOAA test points within 0.01° | CMP-0 |
| CMP-8 | True north: manual declination (F5a), setup sheet, settings rows (F13) | F5a AC; goldens | CMP-3, CMP-7 |
| CMP-9 | (Q1) `ApproximateLocationService` native Android/iOS + spike notes + permission flow (F5b) | F5b AC with fake service; manual device check logged | CMP-8, PLT-21 |
| CMP-10 | Supporter idle hook (F14), Help text with honest accuracy line, inline tip | F14 AC | PLT-13 |
| CMP-11 | Integration tests per AC, screenshots per locale, pseudo-locale run | green on emulator | PLT-16 |
| CMP-12 | Icon, store listing en/pt/es, store answers, privacy manifest, perf + heading check on reference devices | `serenity_tool store` green | PLT-16 |
| CMP-13 | 1.0.0 RC: DELIGHT checklist, size budget, CHANGELOG, test build | `test-build` APK at 1.0.0 | all |

## 11. Questions for the maintainer

1. **True north: allow one optional "approximate location" permission, used once to compute declination and never
   stored?** Recommended: yes. Declination is large in many places (around 20° in parts of Brazil), most people
   don't know theirs, and the permission is asked only when they tap "Use my location once". If no: ship manual
   entry plus a bundled city picker (~500 cities, GeoNames CC-BY, credited) in 1.1.
2. **If Apple rejects the iOS build as duplicating the built-in Compass (guideline 4.2), ship Android-only?**
   Recommended: yes; Android is where the demand and the ad pain are (research platform note), and nothing else
   changes.
