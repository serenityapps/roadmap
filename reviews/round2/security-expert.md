# Security review, round 2 (security-expert)

Reviewer: `agents/security-expert.md` · Date: 2026-12-25 · Inputs: round-1 review
(`reviews/round1/security-expert.md`), resolution logs (`reviews/round1/resolution-*.md`,
`reviews/round1/DECISIONS-round1.md`), current `specs/PLATFORM.md` (round 3 + 3b) and the 20 app specs.

Round-2 rules (agents/README.md): each round-1 id marked `resolved` / `not resolved` / `dispute accepted`; no new
minors; new blockers or majors only where the changes caused them or one was clearly missed. Every fix was checked in
the spec text itself, not only in the logs. New ids continue from SEC-28.

## Summary

| Spec | Round-1 ids | Status | New (round 2) | Verdict |
| --- | --- | --- | --- | --- |
| PLATFORM | SEC-01 … SEC-14 (+ platform parts of SEC-15/16/17/18/19/20/23/28) | all resolved | **SEC-30 major** (native Gradle/CocoaPods/SwiftPM dependencies are unchecked) | approve with changes |
| units | — | — | — | approve |
| compass | — | — | — | approve |
| level | — | — | — | approve |
| magnifier | — | — | — | approve |
| qr | SEC-15, SEC-16, SEC-17 | all resolved | — | approve |
| sound-meter | — | — | — | approve |
| interval-timer | (SEC-07 note) | resolved | — | approve |
| focus-timer | — | — | — | approve |
| metronome | (SEC-07 note) | resolved | — | approve |
| tuner | — | — | — | approve |
| white-noise | — | — | — | approve |
| voice-recorder | — | — | — | approve |
| image-resizer | SEC-22 | resolved | — | approve |
| habits | SEC-23 | resolved | — | approve |
| steps | SEC-28 | resolved | — | approve |
| water | — | — | — | approve |
| bill-split | SEC-24, SEC-25 | resolved | — | approve |
| pdf-tools | SEC-26, SEC-27 | resolved | **SEC-29 major** (the `http` exception's "never called" isn't proven by its checks, so iOS has no guarantee) | approve with changes |
| meds | SEC-18, SEC-19, SEC-20, SEC-21 | all resolved | — | approve |
| doc-scanner | — | — | — | approve |

**New material looked at:**
- **PDF stack change (DECISIONS-round1 #8):** `serenity_pdf` on pure-Dart `pdf` 3.14.0 (nfet.net). Its graph
  (archive, barcode, bidi, crypto, image, meta, path_parsing, vector_math, xml) has no network or native code; the
  writer empties the info dictionary; `PdfTextOracle` reads only our own output, in tests; `poppler-utils` is a CI host
  tool, never shipped. meds and doc-scanner no longer link PDFium at all, so hostile-PDF parsing now exists in one app
  instead of three. **Net security improvement; no finding.**
- **pdf-tools' `network_dependency_exceptions` for `http` (option A):** the scoping is good (one app, named `via`
  packages, a fixed importer set, `review_by`, a gate path, a maintainer question Q5, Android release without
  `INTERNET`). One gap: SEC-29.

---

## Security review: PLATFORM · round 2
Spec: specs/PLATFORM.md

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SEC-30 | major | §3.2, §3.3 lockdiff, §4 `build-android.yml`/`build-ios.yml`, §6 managed files, §7.11 | ENGINEERING §13.1 ("no Google Play Services, ML Kit or Firebase") and §13.4: every supply-chain check here works on **pub** names and pub directories. The native dependencies those packages pull in (Gradle/Maven artifacts, CocoaPods, SwiftPM packages) are never listed or checked. Also, sync manages only the SDK block of `android/app/build.gradle.kts`, so the app's own `dependencies {}` block isn't managed, isn't a gate path and isn't checked. (Missed in round 1; SEC-04's fix covers pub only.) **Exploit:** a patch release of a plugin already in the lock (e.g. `image_picker_android`, which already ships a disabled GMS module hint) adds `com.google.android.gms:play-services-base` to its **existing** `android/build.gradle`. `lockdiff` sees a version-only bump with no new `android/` directory, the 7-day soak passes, the nightly session auto-merges it, and GMS ships in the 7 `files` apps. No permission changes, so the aapt2 diff stays green. The same applies to a Maven line the agent adds to steps' or compass's `build.gradle.kts` for its native code, or a SwiftPM package added to Runner. | **(1)** §6: sync manages the whole `dependencies {}` block of `android/app/build.gradle.kts` (empty, plus entries from a `platform.yaml` `android_app_dependencies` allowlist such as core library desugaring and test-only artifacts), and the iOS Runner's package references (only Flutter's generated plugin package). **(2)** `build-android.yml` writes `./gradlew :app:dependencies --configuration releaseRuntimeClasspath` to an artifact and fails on any group in a `platform.yaml` `forbidden_native_groups` list (`com.google.android.gms`, `com.google.firebase`, `com.google.mlkit`, `com.google.android.play:core*` except billing, `com.crashlytics*` and the analytics vendors from §13.4). `build-ios.yml` does the same over `Podfile.lock` and `Package.resolved` (Firebase*, GoogleMLKit*, GoogleUtilities, GoogleAppMeasurement, analytics SDKs). **(3)** kit's `downstream` job (or a kit `native-deps` job on catalog) saves that resolved native list. `lockdiff` compares it with the base and flags any **added native artifact**, even inside an existing plugin's `android/`, for code-owner approval, like a new package (§7.11). **(4)** In §7.11, add each app's `android/app/build.gradle.kts` and `ios/Runner.xcodeproj/project.pbxproj` as gate paths until (1) is in place. Plan: add to PLT-15c / PLT-16a / PLT-16b. |

### Previous findings
| id | status | note |
| --- | --- | --- |
| SEC-01 | resolved | §7.11 gate paths, §3.6 rulesets with an empty bypass list, nightly never merges gate-path PRs, dual-SHA `check` (§3.2), `lockdiff` required check. Leaving app `pubspec.yaml` out is accepted: any change that relaxes the rules goes through `platform.yaml` (a gate path), and the dual-SHA check fails a non-allowlisted direct dependency, an override with no live entry, or a non-kit `serenity_*` source. The native-dependency side is a new finding (SEC-30), not a reopening. |
| SEC-02 | resolved | `release` environment secrets per app (main only, maintainer reviewer for every publish including internal/TestFlight); called jobs declare `environment: release`; no `secrets: inherit` in `app.yml`; bot key in `platform-bot` environments; Play SA limited to testing tracks (§3.5, §3.6, §4). The env-secret-in-called-workflow behaviour is correctly marked verify (PLT-16e). |
| SEC-03 | resolved | App on selected repos only; fan-out split into tokenless `fan-out-sync` and `fan-out-push`, which runs no project code and mints a one-repo token; `release` builds nothing (§3.3, §3.5 step 6). |
| SEC-04 | resolved | `bump_min_age_days: 7`, `outdated --min-age 7d`, Dependabot actions-only with cooldown, `lockdiff` table and required check, forbidden/licence checks over the whole lock (§3.1–3.3). |
| SEC-05 | resolved | §2.3 intake hardening (`content:` only, generated `IdGenerator.uuidV4()` names, sniffed type, sanitized label, per-type caps), same rule for pickers and output namers, PLT-23 native fallback. |
| SEC-06 | resolved | §6 generated `PrivacyInfo.xcprivacy` from the capability table; `check` compares it (§3.2); `build-ios.yml` symbol scan (§4). |
| SEC-07 | resolved | `Recurrence.fromJson` → `Result` with ranges (§2.3); §7.7 value-range rule; each app spec now lists its ranges (habits, steps, water, meds, interval-timer, focus-timer, metronome, tuner, white-noise, bill-split, pdf-tools' signature limits). |
| SEC-08 | resolved | §6 exported-components rule plus the APK comparison in `build-android.yml`; unused plugin receivers removed through `android.remove`; §7.1 payloads only navigate. |
| SEC-09 | resolved | §3.2 policy scan (`HttpClient`/`Socket`/`WebSocket`/`package:http`/`banned_entry_points`), §7.7 iOS note. The exception mechanism it added for pdf-tools is reviewed under SEC-29. |
| SEC-10 | resolved | PLT-54 monthly PDFium pin comparison, `-v8` assertion, out-of-band release on Chrome PDFium fixes. |
| SEC-11 | resolved | `ClipboardService.copy(text, {sensitive})` with Android 13+ `EXTRA_IS_SENSITIVE` and iOS local-only, 2-minute expiry. |
| SEC-12 | resolved | `KeyValueStore.session()` / `PrefStore.session`, `work/` outside backups, §7.4 rule. qr (OS state restoration) and pdf-tools (WorkDir manifest) solve it differently, and both keep the state out of backups. |
| SEC-13 | resolved | `test-release.yml` provenance attestation, APK SHA-256 in notes, job-scoped `id-token`/`attestations`, README verify line. |
| SEC-14 | resolved | Header-first 100 MP refusal in `serenity_image` and `BarcodeReader.decodeImage`, ≤4,096 px barcode downsample. |
| SEC-15 / 16 / 17 / 18 / 19 / 20 / 23 / 28 (platform parts) | resolved | §7.7 `SafeLauncher` refuses service-code `tel:`/`sms:`; `session()` store; `copy(sensitive:)`; core `AppLockGate` (queued routes, monotonic timeout, fail-closed `AuthOutcome`s, PLT-52b); `NotifyAction.authenticationRequired` → Android 12+ (verify item kept); `exported="false"` for widget receivers and `android.components` (PLT-47). |

### Declined to judge
- "Required approvals: 0" plus "Require review from Code Owners" (§3.6): GitHub rulesets accept that combination. Whether the maintainer can approve PRs that the nightly session opens under the maintainer's own identity is a workflow question for software-architect / critic, not a security gap.
- `just_audio` (conditional, voice-recorder): if VR-0 adopts it, that ADR PR should add `setUrl`/`AudioSource.uri` with an http(s) scheme to `banned_entry_points`. It isn't in the build today, so there's no finding.
- Build hooks (`pdfium_dart`, `flutter_zxing`) run third-party code in jobs that hold signing secrets (`sign=upload`). That's true of any native plugin build and is limited by the 7-day soak plus `lockdiff`. Accepted risk.

### Questions for the maintainer
None new (round-1 Q1–Q3 are now PLATFORM Q13/Q14 and DECISIONS-round1 #11).

Verdict: approve with changes

---

## Security review: units · round 2
Spec: specs/units.md (+ specs/PLATFORM.md)

### Findings
None. Still no permissions, `network: false`, no app-direct packages beyond `intl`.

### Previous findings
None in round 1.

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: compass · round 2
Spec: specs/compass.md (+ specs/PLATFORM.md)

### Findings
None. `geolocator` stays rejected (its Play services location dependency is exactly what SEC-30's native check would catch if it ever came back through another package).

### Previous findings
None in round 1.

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: level · round 2
Spec: specs/level.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
None in round 1.

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: magnifier · round 2
Spec: specs/magnifier.md (+ specs/PLATFORM.md)

### Findings
None. Camera after a tap (DECISIONS-round1 #2), `gal` compiled out on iOS.

### Previous findings
None in round 1.

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: qr · round 2
Spec: specs/qr.md (+ specs/PLATFORM.md)

### Findings
None new.

### Previous findings
| id | status | note |
| --- | --- | --- |
| SEC-15 | resolved | F3 and the §8.4 table: `* # , ; p w` after percent-decoding → danger line, Copy only, no Call/Text; SMS ≤6 digits → caution; QR-5 tests no launch for service codes; `SafeLauncher` also refuses them (PLATFORM §7.7), so there are two layers. |
| SEC-16 | resolved | The open result is kept only in Flutter state restoration (OS saved-instance bundle), never in prefs or backups; Wi-Fi password field not restorable; `restartAndRestore` test. |
| SEC-17 | resolved | F6: `copy(…, sensitive: true)` for Wi-Fi passwords and raw `WIFI:` payloads, with a per-type test. |

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: sound-meter · round 2
Spec: specs/sound-meter.md (+ specs/PLATFORM.md)

### Findings
None. Mic after a tap; file-timestamp reason now comes from the generated manifest.

### Previous findings
None in round 1.

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: interval-timer · round 2
Spec: specs/interval-timer.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| SEC-07 (declined-to-judge note) | resolved | §8.6 value ranges (durations, intervals/block, blocks, ≤200 intervals, `repeat` 1–99, segment cap, ≤500 workouts per file) with a fuzz AC; run snapshot in `PrefStore.session` (SEC-12). |

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: focus-timer · round 2
Spec: specs/focus-timer.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
None in round 1 (SEC-07 ranges added; snapshot in `deviceLocal`, not `session`, with a stated reason: it drives exactly-once logging after process death. Not backed up, and it holds nothing sensitive. Accepted).

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: metronome · round 2
Spec: specs/metronome.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
| id | status | note |
| --- | --- | --- |
| SEC-07 (declined-to-judge note) | resolved | §8.5 value ranges (bpm, beats, accents, ≤2000 songs, ≤200 setlists × 200 items, references must resolve inside the file) with a fuzz AC. |

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: tuner · round 2
Spec: specs/tuner.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
None in round 1.

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: white-noise · round 2
Spec: specs/white-noise.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
None in round 1.

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: voice-recorder · round 2
Spec: specs/voice-recorder.md (+ specs/PLATFORM.md)

### Findings
None. `flutter_foreground_task`'s exported `RebootReceiver`, its `RestartReceiver` and `RECEIVE_BOOT_COMPLETED` are removed through `android.remove`, and the exported-components APK check enforces that.

### Previous findings
None in round 1.

### Declined to judge
- Conditional `just_audio`: see PLATFORM "Declined to judge" (ban URL entry points in the VR-0 ADR if adopted).

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: image-resizer · round 2
Spec: specs/image-resizer.md (+ specs/PLATFORM.md)

### Findings
None new.

### Previous findings
| id | status | note |
| --- | --- | --- |
| SEC-22 | resolved | F14 is now MVP: `photo-<n>-<W>x<H>.<ext>` by default when info is removed and the date isn't kept; "Keep original file names" (off) under More options, which is fine because names are fixed before processing; AC with the four camera-style names. |

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: habits · round 2
Spec: specs/habits.md (+ specs/PLATFORM.md)

### Findings
None new.

### Previous findings
| id | status | note |
| --- | --- | --- |
| SEC-23 | resolved | `HomeWidgetBackgroundReceiver` `exported="false"`; widget/notification handlers check that the habit exists and isn't archived or deleted before `ToggleToday` (F13 AC); generic labels on lock-screen/StandBy widgets while names are hidden (F16); "Done" requires authentication in that mode. |

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: steps · round 2
Spec: specs/steps.md (+ specs/PLATFORM.md)

### Findings
None new. (Steps' own Kotlin has a Gradle `dependencies {}` block today with framework APIs only; SEC-30's PLATFORM fix covers it, so no app change is needed.)

### Previous findings
| id | status | note |
| --- | --- | --- |
| SEC-28 | resolved | `StepCounterService` and `StepBootReceiver` `exported: false` in `android.components`, checked against the release APK. |

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: water · round 2
Spec: specs/water.md (+ specs/PLATFORM.md)

### Findings
None.

### Previous findings
None in round 1 (SEC-07 limits and SEC-08 receiver rule applied).

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: bill-split · round 2
Spec: specs/bill-split.md (+ specs/PLATFORM.md)

### Findings
None new.

### Previous findings
| id | status | note |
| --- | --- | --- |
| SEC-24 | resolved | §8.4 `GroupValidator` strips bidi (U+202A–202E, U+2066–2069, U+200E/F) and C0/C1 controls from names and titles on import, backup and local input; fuzz fixtures include bidi names (BSP-9). |
| SEC-25 | resolved | F11/§8.4 clamp `updated_at` to now + 24 h and flag it in the preview; `rate_e6` 1…10^12; `Rate.apply` uses `BigInt`, result must fit 1…10^13 (F7, BSP-2). |

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: pdf-tools · round 2
Spec: specs/pdf-tools.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SEC-29 | major | §8.7 items 2–4, §9 item 4a, §11 Q5; PLATFORM §3.1 `network_dependency_exceptions`, PLT-49c | ANTI 19 / ENGINEERING §0.2, MASVS-NETWORK, PRIVACY-1. The exception rests on "never called at runtime", and §8.7 says that on iOS "the guarantee rests on checks 2–3". Those checks prove less than that. Check 2 proves only that **our** `lib/` never names a banned entry point. Check 3 compares the **set of files** that import `package:http` and doesn't look for `dart:io` `HttpClient`/`Socket`. Neither shows whether pdfrx_engine reaches its `http` code from the paths we do call (`openFile`/`openData`, render, `saveTo`, `loadText`). Q5 tells the maintainer "a monthly check fails if upstream adds a network path", and it doesn't: a new call from those paths into `Pdfrx.createHttpClient` or `pdf_file_cache.dart` (both files already in the importer set), or a `dart:io HttpClient` use anywhere upstream, passes every check. Fallback B is triggered "if upstream starts calling `http` from a path we use", but nothing in the plan would detect that. **Exploit:** a pdfrx_engine minor resolves remote resources or "linearized" byte ranges through its cached loader when a PDF asks for them. A hostile PDF opened on iPhone (no OS-level network switch) then makes a request to an attacker's host, which confirms that the document was opened and when, from which IP, while the store label says "Data Not Collected". Android fails only because `INTERNET` is missing. | Make reachability a mechanical fact instead of a reading of the source. **(1)** New check in `build-android.yml`, required when the app has a `network_dependency_exceptions` entry (PLT-49c): a separate `flutter build apk --release --target-platform android-arm64 --analyze-size` step (it can't share `--split-debug-info` with the release build; **verify flags in PDF-E0**) fails if the code-size JSON lists any `package:http/` library or `dart:_http` code retained by pdfrx_engine. Dart AOT tree-shaking is the same for iOS and Android here (both use pdfrx_engine's native path), so this one Linux check covers the iOS guarantee. PDF-E0 runs it once first: if `http` is retained, option A's premise is false, and that goes to the maintainer as the fallback-B ADR before PDF-1. **(2)** Widen the upstream surface check (§8.7 item 3, PLT-54) to grep resolved pdfrx_engine/pdfium sources for `dart:io` `HttpClient`, `Socket`, `RawSocket`, `WebSocket` and `HttpClient(` too, with the same fixed-set rule. **(3)** Reword §8.7 item 4 and Q5 to say what is proven: "CI proves the release build contains no `http` code (tree-shaken), and fails if an upgrade changes that". |

### Previous findings
| id | status | note |
| --- | --- | --- |
| SEC-26 | resolved | Workspace state moved into the `WorkDir` session manifest in `work/` (backup-excluded on both platforms), not prefs; 24 h expiry. |
| SEC-27 | resolved | Export sheet switch "Include saved signatures", off by default; device backups unchanged; importer validates signature values (≤5,000 points, coordinates 0–1, width bounds, known font id, text ≤100). |

### Declined to judge
- Option A vs B as such: once SEC-29 makes "unreachable" a CI fact, A is the safer choice (a fork loses verified-publisher and pin-update tracking). Recommending yes on Q5 is fine after the rewording.
- `pdfium_dart`'s build-time download through `proxy_http_client.dart`: build machine only, SHA-256-checked archives, non-V8 asserted; not runtime network.
- PDFium as the only hostile-PDF parser left (meds and doc-scanner moved to the pure-Dart writer): covered by SEC-10's pin tracking and §9 item 5.

### Questions for the maintainer
None new (Q5 stands, reworded per SEC-29).

Verdict: approve with changes

---

## Security review: meds · round 2
Spec: specs/meds.md (+ specs/PLATFORM.md)

### Findings
None new. Using `serenity_pdf` (pure Dart) for the report removes PDFium from meds entirely.

### Previous findings
| id | status | note |
| --- | --- | --- |
| SEC-18 | resolved | F15/§6.8/§8.3 item 4: core `AppLockGate` above the Navigator; notification, catch-up, banner, deep-link and restore routes queue until unlock; Back leaves the app; monotonic timeout; ACs for cold/warm notification taps and a clock change (MED-16, PLT-52b). |
| SEC-19 | resolved | Cancel, lockout, permanent lockout and errors keep it locked (device PIN allowed); only no-credentials / not-available unlocks, turns the lock off and says why; test per `AuthOutcome`. |
| SEC-20 | resolved | F16: Taken and Snooze require authentication on iOS and Android 12+ when App lock is on or names are shown; plugin support carried as a verify item with a kit-receiver fallback (PLATFORM). |
| SEC-21 | resolved | Report files in a core `WorkDir` session, removed at the next launch, not on sheet close. |

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None new (round-1 Q1 on backups stands as asked).

Verdict: approve

---

## Security review: doc-scanner · round 2
Spec: specs/doc-scanner.md (+ specs/PLATFORM.md)

### Findings
None. Export is now through the pure-Dart `serenity_pdf` writer (empty info dictionary); no PDF parsing in the app; no OpenCV or ML Kit.

### Previous findings
None in round 1 (SEC-05 intake, SEC-06 manifest and SEC-14 size guard applied).

### Declined to judge
- Nothing new in lane.

### Questions for the maintainer
None.

Verdict: approve
