## Engineering confirmation after the critic round
Reviewer: software-engineer (`agents/software-engineer.md`), 2026-12-25. Read: `reviews/critic/critic.md`,
`DECISIONS-critic.md`, `resolution.md`, `specs/PLATFORM.md` (draft v4, §2.3, §3, §7.11, §7.12, §8, §10), every app
spec's §10 plan and "Maintainer protocol" table, `scripts/create-repos.sh` (`bash -n` passes; flags checked against
`gh 2.89.0 repo create --help`). Specs were not edited.

Scope: (1) every done-when is testable by the nightly agent with no phone; (2) no plan item depends on a retired item;
(3) the repo script is correct. New findings only where the critic round's changes caused them or a blocker/major was
missed.

### Findings
| id | severity | spec / section | problem | fix |
| --- | --- | --- | --- | --- |
| SE-C1 | major | steps §10 STP-4a | The done-when needs "an emulator run with `adb emu sensor` step events". STP-0a only asks *whether* the emulator exposes a step counter. As far as I know it doesn't: the emulator's settable virtual sensors are acceleration, gyroscope, magnetic field, orientation, light, pressure, proximity, humidity, temperature, heart rate, hinge and wrist-tilt, and no step counter. If STP-0a confirms that, STP-4a can never be done, and STP-4b, STP-5 and the rest of steps wait behind it. | Put a `StepSensorSource` seam in front of `SensorManager` in `StepCounterService`. STP-4a done-when: "JVM unit tests for `SampleJournal` and `NotificationThrottle`; an instrumented or JVM test feeds fake `TYPE_STEP_COUNTER` events through `StepSensorSource` into the service and they reach the journal. If STP-0a found an emulator step counter, the `adb emu sensor` run is added too. Real counts: protocol row STP-P2." |
| SE-C2 | major | meds §1 and §10 MED-13 | MED-13 says "store-ready waits for protocol rows MED-P1–P3", and §1 says meds is "built last". The approved build list (`_BRIEF.md`, the PLATFORM §8 sections, `create-repos.sh`) puts doc-scanner (#20) after meds (#19). NIGHTS starts the next app only when the current one is store-ready. So doc-scanner would wait on the maintainer's 3 h Doze run plus a 7-day soak, which goes against the §8 rule that store-ready excludes the protocol (CR-02). | Reword MED-13: "**MVP done**. The store *release* waits for MED-P1–P3 (§1). Store-ready doesn't wait for them." Drop "built last" from §1, or move meds after doc-scanner in PLATFORM §8 and the script, but only if the maintainer agrees in Q22 (it changes his approved order). doc-scanner uses none of meds' PLT items (PLT-52), so either order builds. |
| SE-C3 | minor | PLATFORM §2.3 `serenity_test` | `goldenVariants()` still reads "light, dark, high-contrast light/dark × 1.0/2.0 text + tablet", which is the old 8 variants. PLT-11, §8 and units §8.8 say 4. An agent copying the API sketch builds the wrong set. | Change it to "light, dark, light at 2× text, high-contrast dark + `tabletVariant()`". |
| SE-C4 | minor | PLATFORM PLT-22b, PLT-28a; voice-recorder VR-0, VR-5 | The emulator done-whens need an emulated camera (PLT-22b no-GPS capture) and a working audio input (PLT-28a virtual mic, VR-0/VR-5 recording). Common CI emulator launches pass `-camera-back none -noaudio`. | Have `integration-test.yml` (PLT-16c/PLT-55) launch with `-camera-back emulated` and without `-noaudio` when the app or catalog uses `serenity_camera` or `serenity_mic`. Word the mic assertions as "frames arrive at the reported rate" (silence is fine), not as level content. Verify in PLT-28a. |
| SE-C5 | minor | white-noise §10 WNZ-8 | The done-when includes "maintainer listening note". That listening is protocol row WNZ-P2 (CR-02 rule). | Drop it from the done-when. The seam results in `docs/sounds.md` stay. (WNZ-8 still needs the maintainer's WNZ-2 downloads by design. Note that white-noise's 1.0 sound set, and so the start of voice-recorder, waits on those picks.) |
| SE-C6 | minor | pdf-tools F3 | The F3 acceptance criterion still says "a 300-page fixture scrolls at 60 fps on the reference phone". PDF-4 correctly moves the measurement to the emulator plus PDF-P2. | Change F3 to "…perf logged on the emulator; 60 fps on a phone is protocol row PDF-P2 (*device*)". |
| SE-C7 | minor | voice-recorder §8 (line ~230) | "VR-0 confirms the call order on a device." VR-0 now runs on the emulator or simulator. | Change to "on the simulator (real iPhone: VR-P2)". |

### Retired-item dependencies
None that break anything. The bare `PLT-14` (CMP-0, LVL-0, MAG-0, SND-0) and `PLT-16` (CMP-11, LVL-12, MAG-10,
SND-12) mean "all parts" by the §8 rule. That includes retired PLT-14e and the deferred parts of 16b and 16d, which add
no work ("id stays so references resolve"). Only PLATFORM's own explanation and change log mention `downstream`,
`affected`, `platform-noop`, `migrate`, `lockdiff`, `native-probe`, `native-deps`, `tree-shake-baseline`, fan-out or
the bot. No done-when or Needs entry does. Units' Needs list (UNT-1…21) uses only items in the §8 units list. PLT-3a
is named in "Order of play" as first.

### Device-free done-whens
I checked every plan row in all 20 specs for phone, device, reference, by ear, native review and maintainer wording.
Apart from SE-C1, C2, C5 and C6, every remaining device step is a `-P<n>` protocol row, or a spike or done-when on the
emulator, simulator or host with conservative defaults: STP-0a, MED-0, DS-0, PDF-E0, IR-0, QR-0, VR-0, INT-0, PLT-17b,
18, 22b, 28a, 30, 31b, 34 and 38. Each of the 20 app specs has a "Maintainer protocol" table (3–6 rows). The CI time
for MED-17's 4 h emulator soak fits a single job (under GitHub's 6 h limit).

### `scripts/create-repos.sh`
Correct. `bash -n` passes. It creates `kit` with `--public --add-readme --description`, and creates the 19 apps with
`--public --template serenityapps/app-template --description`; all of these are valid flags, and `--template` isn't
combined with `--add-readme`, `--license` or `--gitignore`. It skips repos that exist. The ruleset JSON has every
required `pull_request` parameter, `~DEFAULT_BRANCH`, deletion and non-fast-forward rules, and an optional
`required_status_checks`. It updates in place by id (PUT) or creates (POST). The release environment has the user's
id as reviewer and a custom branch policy limited to `main` (idempotent check). `--dry-run` changes nothing; it only
reads `gh auth status` and `gh api user`. The 19 names match the build list. Nits, none blocking:
(a) `--help` also prints line 16 (`set -euo pipefail`); use `sed -n '2,15p'`.
(b) `--gates` sets `require_code_owner_review: true` with `required_approving_review_count: 0`. Verify on the first
    `--gates` run that a PR touching `policy.yaml` is actually blocked. If it isn't, set the count to 1 for kit and
    workflows only.
(c) The script creates the `meds` repo before Q22 decides whether meds stays. It's harmless, but if meds is swapped
    out the repo needs archiving.

### Verdicts (per affected spec)
| Spec | Verdict |
| --- | --- |
| PLATFORM (+ create-repos.sh) | approve (minors SE-C3, C4) |
| steps | approve with changes (SE-C1) |
| meds | approve with changes (SE-C2) |
| white-noise | approve (minor SE-C5) |
| pdf-tools | approve (minor SE-C6) |
| voice-recorder | approve (minors SE-C4, C7) |
| units, compass, level, magnifier, qr, sound-meter, interval-timer, focus-timer, metronome, tuner, image-resizer, habits, water, bill-split, doc-scanner | approve |
