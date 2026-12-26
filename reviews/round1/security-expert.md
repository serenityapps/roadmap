# Security review, round 1 (security-expert)

Reviewer: `agents/security-expert.md` · Date: 2026-12-25 · Inputs: `specs/PLATFORM.md` (draft v2) and the 20 app specs,
against ENGINEERING §13–§14, ANTI-FEATURES C/E, DECISIONS and OWASP MASVS v2.1.

Finding ids run on through the whole file (SEC-01 … SEC-28), so each id is unique across specs.

## Summary

| Spec | Blocker | Major | Minor | Verdict |
| --- | --- | --- | --- | --- |
| PLATFORM | 0 | 7 | 7 | approve with changes |
| units | 0 | 0 | 0 | approve |
| compass | 0 | 0 | 0 | approve |
| level | 0 | 0 | 0 | approve |
| magnifier | 0 | 0 | 0 | approve |
| qr | 0 | 1 | 2 | approve with changes |
| sound-meter | 0 | 0 | 0 | approve |
| interval-timer | 0 | 0 | 0 | approve |
| focus-timer | 0 | 0 | 0 | approve |
| metronome | 0 | 0 | 0 | approve |
| tuner | 0 | 0 | 0 | approve |
| white-noise | 0 | 0 | 0 | approve |
| voice-recorder | 0 | 0 | 0 | approve |
| image-resizer | 0 | 1 | 0 | approve with changes |
| habits | 0 | 0 | 1 | approve |
| steps | 0 | 0 | 1 | approve |
| water | 0 | 0 | 0 | approve |
| bill-split | 0 | 0 | 2 | approve |
| pdf-tools | 0 | 0 | 2 | approve |
| meds | 0 | 1 | 3 | approve with changes |
| doc-scanner | 0 | 0 | 0 | approve |

Overall: the app specs are unusually careful about untrusted input (qr's link inspector, bill-split's decoder limits,
image-resizer's strip pass). Most of the real risk sits in the **shared platform and CI**: an agent that merges its own
PRs, a bot with write access to every repo, and secrets scoped at org level. Those are fixable in PLATFORM now.

---

## Cross-app section

Where each cross-cutting topic stands; the findings themselves are in the PLATFORM section below.

| Topic | Status | Findings |
| --- | --- | --- |
| **Supply chain: version set and bump bot** | One lock for the org is good (one place to audit). Gaps: the gate that checks the lock lives in the repo it checks and merges itself; new upstream versions reach every app within a night with no soak; the fan-out job runs project code while holding an org-wide write token. | SEC-01, SEC-03, SEC-04 |
| **CI secrets** | ENGINEERING §14 says signing keys live "only in the publish workflows' secrets", but org/repo secrets are readable by any workflow on any branch of a repo that can see them; `secrets: inherit` passes all of them. | SEC-02 |
| **Untrusted input: QR** | Strong: no action without a tap, `UrlInspector`, scheme cap in `SafeLauncher`. Gap: phone service codes. | SEC-15 (qr) |
| **Untrusted input: files, share intents** | Envelope import rules are good (§7.4, §7.7). Gaps: how shared URIs and display names are resolved; semantic bounds on imported schedules/workouts; image bombs. | SEC-05, SEC-07, SEC-14 |
| **Untrusted input: PDFs** | PDFium is pinned by SHA-256 to `chromium/8125` non-V8 archives (verified in `pdfium_dart` `lib/src/pdfium_archive_integrity.dart`); 500 MB cap; per-page error handling. Gap: how PDFium security fixes reach us. | SEC-10 |
| **Data at rest: meds, habits** | App sandbox + OS file encryption, no SQLCipher: agreed for L1 (see Declined). Gaps: app-lock entry points and lock-screen actions in meds; restore/session state written to backed-up prefs in qr and pdf-tools. | SEC-18–SEC-20, SEC-12 |
| **App lock** | meds only. Lock must gate every route, use a monotonic timeout, and fail closed. | SEC-18, SEC-19 |
| **Exported components** | Tile service is permission-protected (magnifier); home_widget's own example declares `HomeWidgetBackgroundReceiver` `exported="false"` (checked in its 0.11.0 example manifest). No platform rule or CI check yet. | SEC-08, SEC-23, SEC-28 |
| **Store privacy declarations** | "Data Not Collected" holds for app code. Gaps: `PrivacyInfo.xcprivacy` required-reason entries are deferred with "(verify)" in 8 specs and only checked for presence; Play Billing Library disclosure not confirmed. | SEC-06, PLATFORM Q3 |
| **Network on iOS** | Android release builds drop `INTERNET`; iOS has no such switch, so the promise rests on never calling `openUri`/`readBarcodeImageUrl`/`loadUrl`. | SEC-09 |

---

## Security review: PLATFORM · round 1
Spec: specs/PLATFORM.md

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SEC-01 | major | §3.3, §3.2, §8, Q3 | Reviewer rule "anything that lowers a gate must be impossible to merge without the maintainer" (security-expert profile, ENGINEERING §0.7). The forbidden-package list, the direct-dependency allowlist, `override_exceptions` and the layer rules all live in `kit` (`serenity_tool`, `platform.yaml`), and the PR that edits them is judged by the edited tool. **Exploit:** the nightly agent (steered by text in a public issue, an upstream changelog or a dependency's README, or just mistaken) adds a plugin to a kit package, or an `app_direct_dependencies`/`override_exceptions` entry, or trims the forbidden list; kit CI runs the new `serenity_tool` and is green; the agent auto-merges; fan-out PRs to all 20 apps are checked by the same new tool and merged the same night. A tracker SDK or an extra dependency ships in every app with no human seeing it. | Add to §3.5 (maintainer, once) and §8 (PLT-3/PLT-15): **(1)** `CODEOWNERS` with the maintainer for kit `packages/serenity_tool/**`, `platform.yaml`, `apps.yaml`, `packages/serenity_versions/**`, every `packages/*/pubspec.yaml`, the whole `workflows` repo, and in each app `serenity.yaml`, `.github/**` and `CODEOWNERS` itself; **(2)** a repo ruleset on `main` in kit, workflows, template and apps: "Require a pull request", "Require review from Code Owners", no bypass actors (not the bot, not the nightly session's identity); **(3)** `serenity_tool check` in PR CI runs twice, with the base branch's kit SHA and with the head's, and both must pass, so a PR can't relax the rules that judge it. Lock-only version bumps (no new package, no new native/hook code) stay auto-mergeable under SEC-04. |
| SEC-02 | major | §3.5, §4 (`publish-*.yml`, `app.yml` `secrets: inherit`) | ENGINEERING §14 ("store keys only in the publish workflows' secrets"). Org secrets with "selected repositories" and repo secrets are readable by **any** workflow run from **any** branch of that repo, including `pull_request` runs from same-repo branches, and the nightly session has push access. The `production` environment gates only our workflow, not the credential. **Exploit:** a branch adds a workflow that prints `PLAY_SERVICE_ACCOUNT_JSON` (or `PLATFORM_BOT_KEY` in kit) base64-encoded into the public Actions log; anyone can then push a malicious update through the Play API, or mint bot tokens with write access to every repo. | In §3.5 and §4: store `PLATFORM_BOT_KEY` as an **environment secret** of environment `platform-bot` in kit and workflows (deployment branches: `main` only); store every signing/upload secret (`UPLOAD_KEYSTORE*`, `PLAY_SERVICE_ACCOUNT_JSON`, `ASC_*`) as environment secrets of an environment `release` per app repo, deployment branch `main` only, maintainer as required reviewer for **all** publish jobs (internal/TestFlight included); no org- or repo-level copies. Replace `secrets: inherit` with an explicit `secrets:` map per publish job. Add to Q8: create the Play service account without production-release permission (see Q2 below). |
| SEC-03 | major | §3.3 fan-out, §3.5 | MASVS-CODE-3 / least privilege. The App has Contents, Pull requests and **Workflows** write on **all repositories**, and the fan-out job clones, runs `dart pub global activate serenity_tool` and `serenity_tool sync` (which runs `flutter pub get`) while holding that token. Kit packages pull plugins with **Dart build hooks** that run third-party code at build time (e.g. `pdfium_dart` `hook/build.dart` downloads PDFium; `flutter_zxing` builds native code). **Exploit:** one compromised dependency version executed in the fan-out (or in kit's `release` job if it builds) receives a token that can rewrite workflows in every repo, then push a workflow that exfiltrates secrets. | §3.5 step 6: install the App on **selected repositories** = kit, workflows, app-template and app repos (not `.github`, `roadmap`). §3.3: split fan-out into (a) a `sync` job with `permissions: {}` and **no token**, that produces a patch per repo as an artifact, and (b) a `push` job that runs no project code, mints a token per repo with `actions/create-github-app-token` `repositories: <repo>` right before `git push`, and opens the PR. The `release` job runs no build or test. Rulesets (SEC-01) stop the bot from pushing to `main` directly. |
| SEC-04 | major | §3.3 (Dependabot, monthly upgrade, auto-merge of bump PRs) | MASVS-CODE-3. New upstream versions reach every app's test APK within one night, with no soak time and no human view of what changed in the lock. **Exploit:** a hijacked publisher account releases a patch version of a plugin with added native code (a network call or a tracker); Dependabot's grouped kit PR is auto-merged, fan-out merges it into all apps, and it ships in the next release the maintainer approves without seeing the transitive diff. | §3.3: Dependabot `cooldown: {default-days: 7}` in kit's `dependabot.yml` (and the `pub outdated` fallback picks only versions published ≥7 days ago). Every kit bump PR body is generated by `serenity_tool lockdiff`: added/removed/changed packages with publisher, licence and whether the package has `android/`, `ios/`, `darwin/` or `hook/` code; a **new** package, or an existing one that gains native or hook code, needs code-owner review (SEC-01). The forbidden-package and licence checks run over the full lock (transitives), not only direct dependencies. |
| SEC-05 | major | §2.3 `serenity_files` `IncomingShare`, `DocumentPicker`; §7.7 | MASVS-PLATFORM-1, CODE-4. Share targets and "Open with" filters accept data from any app, and the spec doesn't say how `receive_sharing_intent` resolves URIs and file names (not verified anywhere in PLATFORM). **Exploit:** a malicious app sends `ACTION_SEND` to pdf-tools with `EXTRA_STREAM file:///data/data/org.serenityapps.<app>/…` (a sender targeting an old SDK avoids `FileUriExposedException`), and our app reads its own private file as if the user shared it, then may pass it on through Share; or a malicious content provider returns `DISPLAY_NAME` `../../shared_prefs/…`, and an intake that copies by display name writes outside the cache dir. | Add a rule to §2.3/§7.7, implemented in PLT-23: `IncomingShare` accepts only `content:` URIs (refuses `file:` and every other scheme); reads through `ContentResolver`; copies into `WorkDir.session()` under a generated name (UUID + extension from the **sniffed** MIME, magic bytes, never the intent's type); `DISPLAY_NAME` is used only as a label after stripping `/`, `\`, control and bidi characters, ≤100 chars; a per-app size cap is checked before copying (from `serenity.yaml files.incoming`, e.g. pdf 500 MB, image 100 MB, json 1 MB). Same naming rule for `DocumentPicker` and every app's output namer. Tests with fixture intents for each case. If the plugin doesn't meet this, PLT-23 wraps or replaces its Android side (~100 lines Kotlin). |
| SEC-06 | major | §6 managed `PrivacyInfo.xcprivacy`, §4 `build-ios.yml` | ENGINEERING §14; App Store rejects uploads that use required-reason APIs without declared reasons (ITMS-91053). The spec manages the file but never says how entries are chosen, and CI checks only that it exists; 8 app specs defer with "(verify)". Concrete uses: `Storage.freeBytes` reads `volumeAvailableCapacityForImportantUsage` (disk space), `WorkDir.cleanAllOnLaunch` and sound-meter's 7-day cleanup read file dates (file timestamp), `shared_preferences` uses UserDefaults. **Failure:** first App Store upload of voice-recorder, image-resizer or doc-scanner is rejected. | §6: `serenity_tool sync` generates the manifest from a per-capability table in kit (core → UserDefaults `CA92.1`; files → DiskSpace `E174.1`, FileTimestamp `C617.1`; add rows as packages need them), always with `NSPrivacyTracking false`, no tracking domains, no collected data types. `build-ios.yml` fails if a required-reason symbol found in the built `Runner.app` (symbol/string scan) has no reason in the app's or a bundled plugin's privacy manifest. |
| SEC-07 | major | §2.3 `serenity_time` `Recurrence`, §7.4 import, §7.7 | MASVS-CODE-4. §7.7 caps size and depth, but not the **values** inside imported models. **Exploit:** a backup someone shares ("here's my habits template"), or a corrupted file, contains `{"type":"everyN","n":0}`, `IntervalWindow every: 0`, or 50,000 times per day; `occurrences()` loops or explodes during the background reconcile. In meds the reconcile never finishes, so no reminders are scheduled, silently. The same applies to interval-timer workouts (`repeat`, interval count) and metronome setlists. | `Recurrence.fromJson` returns `Result` and enforces: `n` 1–365, `every` 1 min–24 h, ≤24 times per day, minutes 0–1439, weekdays a non-empty subset of 1–7, anchors within ±100 years; `occurrences()` stops at a hard item cap per call. §7.7 adds: every app's `EnvelopeMigrator` validates value ranges for each model before the preview (with the ranges listed in the app spec, e.g. interval-timer `repeat` ≤99, intervals ≤200), and fuzz tests include semantic mutations (zero, negative, huge, empty lists). |
| SEC-08 | minor | §6 managed manifest | MASVS-PLATFORM-1. No rule for `android:exported`. | Sync writes `android:exported="false"` on every service and receiver it generates (kit system-change receivers, `HomeWidgetBackgroundReceiver`, notification receivers, steps' service and receiver; system broadcasts still arrive); `exported="true"` only for MainActivity, `TileService` (with `BIND_QUICK_SETTINGS_TILE`) and `AppWidgetProvider`s. `build-android.yml` compares the release APK's exported components to that list. Rule in §7.1: notification payloads and `HomeWidgetBridge.launches` URIs only navigate; any write still needs a tap in the app or a background action we created, and ids are looked up in the DB. |
| SEC-09 | minor | §13.4 policy via §2.2 | ANTI 19 on iOS: release builds have no OS-level network switch on iOS, so "no network" rests on never calling `pdfrx_engine.openUri` (pulls `http`), `flutter_zxing.readBarcodeImageUrl`, `flutter_soloud.loadUrl`. | `serenity_tool policy` scans kit and app Dart for `dart:io` `HttpClient`/`Socket`/`WebSocket`, `package:http` and those three APIs by name, and fails unless `network: true`; third-party packages that contain network code are listed in `platform.yaml` with the banned entry points. |
| SEC-10 | minor | §2.2 `pdfrx_engine`/`pdfium_flutter` | MASVS-CODE-3. PDFium (C++) parses hostile PDFs; it's pinned to `chromium/8125` with SHA-256 per archive, but fixes reach us only when `pdfium_dart` bumps its pin. | PLT-54 compares the pinned PDFium release with the newest `bblanchon/pdfium-binaries` release monthly; an out-of-band kit release when Chrome stable release notes list PDFium security fixes; CI asserts the downloaded archive names have no `-v8` (JavaScript-free build). |
| SEC-11 | minor | §2.3 `ClipboardService` | MASVS-STORAGE-2. Copied Wi-Fi passwords show in Android 13+'s clipboard preview and keyboard suggestions. | `copy(String text, {bool sensitive = false})`: Android 13+ sets `ClipDescription.EXTRA_IS_SENSITIVE`; iOS uses `UIPasteboard` local-only with a 2-minute expiry when sensitive. qr uses it for passwords. |
| SEC-12 | minor | §2.3 `KeyValueStore`, §7.4 backups | MASVS-STORAGE-2. Restore-after-process-death state goes into backed-up prefs in apps (qr `qr.pendingResult` holds scanned payloads incl. Wi-Fi passwords; pdf-tools `pdf.workspace.v1` holds document paths), so it reaches cloud backups and contradicts "no history"/"no recent files". | Add `KeyValueStore.session()`: backup-excluded like `deviceLocal`, cleared at cold start when older than 1 hour (or use Flutter's `RestorationMixin`). §7.4 rule: session and restore state never goes in backed-up storage. |
| SEC-13 | minor | §4 `test-release.yml` | Test APKs on a public pre-release are signed with a different throwaway key each run, so nobody can tell a CI-built APK from a swapped one. | Add `actions/attest-build-provenance` (SHA-pinned; `id-token: write`, `attestations: write` on that job only) and the APK's SHA-256 in the release notes; README line on `gh attestation verify`. |
| SEC-14 | minor | §2.3 `BarcodeReader.decodeImage`, `ImageOps` | MASVS-CODE-4 (robustness). A shared or picked image of 1×60,000 px or 20,000×20,000 px crashes the app with out-of-memory. | Read dimensions from the header first; refuse >100 MP everywhere (image-resizer's rule, moved into kit); barcode decode downsamples to ≤4,096 px long edge before decoding. |

### Declined to judge
- SQLCipher / database encryption for meds and habits — app sandbox + file-based encryption covers L1; the only extra threat (unlocked phone in someone's hands) is what meds' app lock is for. Agree with meds Q4.
- `FLAG_SECURE`, root/jailbreak detection, certificate pinning, anti-tamper — out of scope for open-source offline apps (profile: RESILIENCE out of scope, NETWORK N/A).
- iOS Data Protection class `Complete` for meds — would break background reconcile on time-zone change while locked; default class is the right trade-off.
- Where the shared types live (`PickedFile`, `LumaFrame` in core) — software-architect's lane.
- Permission timing on qr/doc-scanner first launch — ux-expert's lane.
- Kit monorepo vs separate repos — architecture; from a security view one lock is easier to audit, which I support.

### Questions for the maintainer
- Q1: Require your review on PRs that touch the gate paths in SEC-01 (policy tool, `platform.yaml`, package pubspecs, workflows, each app's `serenity.yaml` and `.github/`), while nightly runs keep auto-merging everything else? Recommended: yes. It's a handful of PRs a month, and it's the only thing that stops a mistaken or manipulated night from shipping a dependency to all 20 apps.
- Q2: When you create the Play service account, give it release permission for internal and testing tracks only, and promote to production yourself in Play Console? Recommended: yes. A leaked CI credential then can't reach your users' phones.
- Q3: At store setup, check the Play SDK Index / Google's guidance for the Play Billing Library before answering "no data collected" in Data safety? Recommended: yes. I couldn't find an official data-disclosure page for `com.android.billingclient` on Dec 25 (Google's Play services disclosure page covers only `play-services-*`), so this is unconfirmed rather than wrong.

Verdict: approve with changes

---

## Security review: units · round 1
Spec: specs/units.md (+ specs/PLATFORM.md)

### Findings
None. No permissions, `network: false`, clipboard write-only on tap, paste only through the system text field.

### Declined to judge
- Billing library's manifest additions — PLATFORM marks it "(verify with aapt2 in PLT-16)", and the aapt2 diff gate covers it.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: compass · round 1
Spec: specs/compass.md (+ specs/PLATFORM.md)

### Findings
None. Q1's location design is minimal: coarse only, foreground, one-shot, coordinates never stored (test asserts no lat/lon key), only declination persisted.

### Declined to judge
- `FUSED_PROVIDER`/`NETWORK_PROVIDER` on Google phones route through the OS's location service, which may query Google under the user's own settings — that's the OS, not an SDK in our app; no Data safety change.
- Stored declination is not location data in any useful sense (isolines span thousands of km).

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: level · round 1
Spec: specs/level.md (+ specs/PLATFORM.md)

### Findings
None. No permissions; calibration in `KeyValueStore.deviceLocal`.

### Declined to judge
- Nothing in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: magnifier · round 1
Spec: specs/magnifier.md (+ specs/PLATFORM.md)

### Findings
None. Camera asked on tap; frozen stills in cache, deleted on unfreeze/start; shared JPEG re-encoded without EXIF; tile service protected by `BIND_QUICK_SETTINGS_TILE`.

### Declined to judge
- Opening the camera from the Quick Settings tile on a locked phone — Android asks for unlock before starting a normal activity from a tile; no change needed.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: qr · round 1
Spec: specs/qr.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SEC-15 | major | §6 Phone / SMS cards, F3, §8.1 classify | MASVS-CODE-4. `tel:` payloads open the dialer prefilled after one tap, with no check for GSM service codes. **Exploit:** a "Call support" sticker on a parking meter encodes `tel:**21*+15551234567%23` (unconditional call forwarding); the user taps Call, then Call in the dialer, and all their calls, including banks' voice one-time codes, now go to the attacker. | `PayloadClassifier`: a phone number containing `*`, `#`, `,`, `;`, `p` or `w` is a **service code**: the card shows a danger `WarningLine` "This is a phone service code, not a phone number. Codes like this can change your phone's settings, such as forwarding your calls." and offers Copy only (no Call button). SMS to a number of ≤6 digits shows a caution line "Short numbers can charge you per message" above Text. Fixture tests for both, and a test that no launch happens for a service code. |
| SEC-16 | minor | §8.1 process death | MASVS-STORAGE-2. `qr.pendingResult` writes the open scan (Wi-Fi passwords included) to backed-up prefs, breaking "keeps no history unless you turn it on" if the process dies with a sheet open. | Use PLATFORM's `KeyValueStore.session()` (SEC-12) or Flutter restoration; clear on sheet close and at cold start. |
| SEC-17 | minor | §6 Wi-Fi card, F6 | MASVS-STORAGE-2. "Copy password" and "Copy" on a Wi-Fi payload put the password in the clipboard preview. | Call `ClipboardService.copy(…, sensitive: true)` (SEC-11) for Wi-Fi passwords and raw `WIFI:` payloads. |

### Declined to judge
- Camera dialog on first launch (Q1) — ux-expert's lane; not a privacy issue since the scanner is the screen.
- Wi-Fi passwords stored in opt-in history and its backups — the user chose history; shown masked. Fine.
- "Search the web" for product barcodes — sends a number to a search engine only after a confirm; acceptable.

### Questions for the maintainer
None beyond the spec's own.

Verdict: approve with changes

---

## Security review: sound-meter · round 1
Spec: specs/sound-meter.md (+ specs/PLATFORM.md)

### Findings
None. Mic only while visible, no audio written, numeric temp series with cleanup, offset in `deviceLocal`.

### Declined to judge
- File-timestamp reason for the 7-day cleanup — covered by PLATFORM SEC-06.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: interval-timer · round 1
Spec: specs/interval-timer.md (+ specs/PLATFORM.md)

### Findings
None app-specific.

### Declined to judge
- Imported workouts need value bounds (`repeat`, interval count, seconds) — tracked once as PLATFORM SEC-07; list the ranges in this spec when resolving it.
- Workout/phase names on the lock-screen media notification — user-chosen, low sensitivity.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: focus-timer · round 1
Spec: specs/focus-timer.md (+ specs/PLATFORM.md)

### Findings
None. Labels use private visibility with a generic public version; `USE_EXACT_ALARM` is justified as a timer app (PLATFORM Q5).

### Declined to judge
- Nothing else in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: metronome · round 1
Spec: specs/metronome.md (+ specs/PLATFORM.md)

### Findings
None.

### Declined to judge
- Setlist import bounds — PLATFORM SEC-07.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: tuner · round 1
Spec: specs/tuner.md (+ specs/PLATFORM.md)

### Findings
None. Mic stops on `paused`, no FGS, nothing recorded.

### Declined to judge
- Nothing in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: white-noise · round 1
Spec: specs/white-noise.md (+ specs/PLATFORM.md)

### Findings
None. Bundled assets are ours (sha256 logged in `SOUNDS.yaml`); unknown sound ids on import are dropped with a message.

### Declined to judge
- Licence provenance of CC0/CC-BY recordings — legal/critic, not security.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: voice-recorder · round 1
Spec: specs/voice-recorder.md (+ specs/PLATFORM.md)

### Findings
None. Mic FGS started only from a visible tap, never auto-resumes, boot receiver removed, no names on the lock screen, OS mic indicator plus the FGS entry in the Task Manager when notifications are off.

### Declined to judge
- Recordings excluded from Android Auto Backup — a stated, reasoned D24 exception; not a security issue.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: image-resizer · round 1
Spec: specs/image-resizer.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SEC-22 | major | F14 output naming, F7, F16 | MASVS-PRIVACY-1. The app's promise is removing photo info, with date taken removed by default (F16 off), but outputs keep the original name (`<original-name>-<W>x<H>`). **Leak:** the user strips `PXL_20261225_143002123.jpg` before posting it on a marketplace; the file arrives as `PXL_20261225_143002123-1080x810.jpg` and still tells the buyer the exact date and time it was taken (Pixel, Samsung, Android camera and many export names embed timestamps). | When "Remove photo info" is on and "Keep date taken" is off, the default name is `photo-<n>-<W>x<H>.<ext>` (n = position in the batch); a switch "Keep original file names" (off) in the output panel. AC: inputs `PXL_20261225_143002123.jpg`, `IMG_20261225_143002.jpg`, `20261225_143002.jpg`, `IMG_1234.HEIC` produce names with no run of 8 digits; sanitizer test stays. |

### Declined to judge
- Copy of location values in the report (F17) — a user action on their own data.
- Ultra HDR gain map removal — stated in the report; correctness, not security.

### Questions for the maintainer
None.

Verdict: approve with changes

---

## Security review: habits · round 1
Spec: specs/habits.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SEC-23 | minor | §8.6 widgets, §7 lock-screen setting | MASVS-PLATFORM-1, STORAGE-2. The widget toggle writes from a background receiver, and "Hide habit names on the lock screen" covers notifications only; iOS 17+ lock-screen widgets and StandBy (F16) show without unlock. | Name SEC-08's rule here: `HomeWidgetBackgroundReceiver` `exported="false"`; the habit id from the widget URI must exist and not be archived before `ToggleToday` runs. When "Hide habit names" is on, published widget data uses generic labels ("Habit 1") on widgets that can appear on the lock screen. |

### Declined to judge
- Notes (F14) in backups — user data, D24.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: steps · round 1
Spec: specs/steps.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SEC-28 | minor | §8.2 native, §8.6 `android.components` | MASVS-PLATFORM-1. "Not exported beyond the system broadcast" isn't a manifest value; the service's export state isn't stated. | State `android:exported="false"` for `StepCounterService` and `StepBootReceiver` in `android.components` (system `BOOT_COMPLETED` is still delivered), covered by SEC-08's CI check. |

### Declined to judge
- Activity data stays local; `health` FGS tied to the visible switch — fine.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: water · round 1
Spec: specs/water.md (+ specs/PLATFORM.md)

### Findings
None app-specific (widget receiver export: SEC-08).

### Declined to judge
- Nothing else in lane.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: bill-split · round 1
Spec: specs/bill-split.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SEC-24 | minor | §8.4 decoder limits | MASVS-CODE-4. Names and titles from codes are length-checked but may contain bidi overrides; a member named with U+202E can make the shared summary text read differently from what the numbers say. | `GroupValidator` strips or rejects Unicode bidi controls (U+202A–202E, U+2066–2069, U+200E/F) and C0/C1 controls in names and titles; fixture test. |
| SEC-25 | minor | §8.4, §8.5 merge, `rate_e6` | MASVS-CODE-4. An `updated_at` far in the future wins every later merge; `rate_e6` has no bounds, and `amount × rate` can overflow Dart's 64-bit int silently (10^13 × large rates). | Clamp imported `updated_at` to ≤ now + 24 h and flag such rows in the preview; bound `rate_e6` to 1…10^12 and use overflow-checked (or `BigInt`) multiplication in `Rate`. |

### Declined to judge
- A friend's code deleting expenses via tombstones — shown in the merge preview with counts and 5 s Undo; acceptable.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: pdf-tools · round 1
Spec: specs/pdf-tools.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SEC-26 | minor | §8.1 process death | MASVS-STORAGE-2. `pdf.workspace.v1` puts source paths and the edit stack in backed-up prefs, at odds with "no recent files". | Use `KeyValueStore.session()` (SEC-12). |
| SEC-27 | minor | §8.6 export, F15 | MASVS-PRIVACY-4. Saved signatures go into the backup envelope by default; that JSON gets shared through chats and mail and carries a reusable copy of the signature. | Export screen switch "Include saved signatures", off by default; device backups unchanged (D24). |

### Declined to judge
- PDFium hardening — PDFium is pinned by SHA-256, non-V8 (verified in `pdfium_dart` 0.4.x source); updates tracked as PLATFORM SEC-10. Output file names: PLATFORM SEC-05.
- No `FLAG_SECURE` (Q3) — agree.

### Questions for the maintainer
None.

Verdict: approve

---

## Security review: meds · round 1
Spec: specs/meds.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| SEC-18 | major | F15, §6 screens 3 and 8, §8.7 | MASVS-STORAGE-2 / PRIVACY. The lock is specified "on launch and after 0/1/5 min in background", but the dose sheet opens from a notification tap, and the timeout clock isn't specified. **Exploit:** someone holding the user's unlocked phone taps a meds notification in the shade; the app routes straight to the dose sheet, and Back reaches Today and the medicine list, with no lock shown. Or they move the system clock back, so "time in background" is negative and the timeout never trips. | `AppLockGate` sits above the Navigator: any route from a notification payload, catch-up, banner or process-death restore is queued and pushed only after unlock; Back from the lock screen leaves the app. The timeout uses a monotonic clock (`SystemClock.elapsedRealtime` / `ProcessInfo.systemUptime`), not wall time. ACs: with the lock on, a notification tap (cold and warm start) shows the lock first; a clock change doesn't skip it. |
| SEC-19 | minor | §8.6 `local_auth`, F15 | MASVS-AUTH (local). The spec doesn't say what happens on cancel, lockout or errors, the usual place a lock fails open. | Cancel, lockout, permanent lockout and any error keep the app locked with an Unlock button (`biometricOnly: false`, so the device PIN works). Only `noCredentialsSet`/`notAvailable` (the phone no longer has a screen lock) unlocks, turns App lock off and says why. Unit tests per outcome with a fake. |
| SEC-20 | minor | §8.2 channels, F16 | MASVS-PLATFORM-3. `authenticationRequired` on Taken is iOS-only; on Android with "Show names on the lock screen" on, anyone holding the locked phone can log doses (history and supply change). | When App lock is on or names are shown on the lock screen, set Android 12+ `setAuthenticationRequired(true)` on Taken and Snooze as well. |
| SEC-21 | minor | §8.5 report | MASVS-STORAGE-2. Report PDFs/CSVs are deleted "after the share sheet closes", which can break the receiving app's read, and they remain if the process dies first. | Write them to `WorkDir.session()`; clean at next launch (`cleanAllOnLaunch`), not on sheet close. |

### Declined to judge
- No database encryption (Q4) — agree, see PLATFORM Declined.
- Android < 13 recents preview not hidden, no `FLAG_SECURE` — stated trade-off.
- Health-claims wording — critic's lane.

### Questions for the maintainer
- Q1: Keep meds data in Android Auto Backup and iCloud backup (it's restored on a new phone), with one line in Help and Privacy saying so? Recommended: yes. Losing a medication history on a phone change is the bigger harm; Android backups are end-to-end encrypted with the screen lock on Android 9+, and the export stays the user's own act.

Verdict: approve with changes

---

## Security review: doc-scanner · round 1
Spec: specs/doc-scanner.md (+ specs/PLATFORM.md)

### Findings
None. No auto-capture by default, originals EXIF-stripped on write, exports via WorkDir, page images out of Android Auto Backup by stated decision, no ML Kit/OpenCV.

### Declined to judge
- No library lock for scanned IDs in v1 — listed as "later"; a product decision, not a gap against our rules.
- `scan.json` paths are read back from our own app storage only (no manifest import), so no traversal path.

### Questions for the maintainer
None.

Verdict: approve
