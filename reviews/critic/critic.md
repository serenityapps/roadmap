# Critic review, pass 1 (all 21 specs)

Reviewer: critic (`agents/critic.md`), 2026-12-25. Inputs: `specs/_BRIEF.md`, `specs/PLATFORM.md` (draft v3b + round-4
fixes), the 20 app specs, ENGINEERING / DELIGHT / ANTI-FEATURES / DECISIONS / NIGHTS / BACKLOG, and the four lanes'
round 1–4 reviews and resolutions. Read-only; nothing in `specs/` was edited.

Ids run CR-01 … CR-19 across this file. Cross-cutting findings live in the PLATFORM block, because that is where
the fix goes; app blocks point to them instead of repeating them.

**Counts:** 3 blockers · 9 majors · 7 minors.

| Verdict | Specs |
| --- | --- |
| reject | PLATFORM (CR-01, CR-02, CR-03) |
| approve with changes | units, compass, level, magnifier, sound-meter (CR-11), qr (CR-12), steps (CR-14), meds (CR-15) |
| approve | interval-timer, focus-timer, metronome, tuner, white-noise, voice-recorder, image-resizer, habits, water, bill-split, pdf-tools, doc-scanner (minors only, or nothing of their own once the PLATFORM fixes land) |

**Size of the platform, for scale (CR-05):** PLATFORM.md is 2,395 lines. Kit has 19 packages plus `catalog/` and
`native-probe/`. There are 93 platform plan rows (about 105 PRs counting the `b…h` ranges) next to about 310 app plan
items, so roughly **410 PRs** in all. `serenity_tool` has 16 subcommands. There are 10 reusable workflows and 5
kit-only jobs. Every app PR runs: format/analyze/test/goldens, two `check` runs plus a kit clone, a licence scan, an
Android release build with five extra checks, a macOS iOS build with four extra checks, and an emulator integration
run. Maintainer setup: a GitHub App with a private key, 2 bot environments, about 23 rulesets, and 20 release
environments with 8 secrets each. At 5–8 merged PRs a night, with no failed nights, that is 50–80 nights.

---

## Critic review: PLATFORM · pass 1
Spec: specs/PLATFORM.md · after: UX, SE, SEC, ARC approved (round 4)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| CR-01 | blocker | §7.11, §3.6, §9 Q13, §10 batch-approve | **The build waits on the maintainer at almost every step.** Gate paths cover all of `packages/serenity_tool/**`, every kit `packages/*/pubspec.yaml`, the whole `workflows` repo, `platform.yaml`, every `.github/**`, and each app's `serenity.yaml`. The nightly agent may never merge any of them. On the units 1.0 path that is about 20 of roughly 35 platform PRs: PLT-2, 3, 3a, 4a–c, 9b–d (core gains `file_selector`, `share_plus`, `wakelock_plus`), 11, 12a, 13b (`in_app_purchase`), 14b–e, 16a–f, PLT-5 and UNT-1. Over the whole build it is 60 or more (each new capability package's pubspec, each new app's `serenity.yaml`, each workflows change). Q13 says "a few PRs a month", which is wrong by an order of magnitude while building. On Dec 25 the maintainer asked for a plan that "can work uninterruptedly and without asking for my input". Meanwhile §10's approve loop (`gh pr review --approve` over every PR a search returns) turns code-owner review into a rubber stamp, so the delay buys little safety. | (1) **Until the first store release:** no gate paths, and no code-owner review required by a ruleset. Merge automatically on green CI (his Dec 24 "Yes, auto-merge"). Keep the dual-SHA `check`: it runs the rules from the base branch, so a PR still can't relax the rules that judge it. Test APKs are throwaway-signed and reach no users. (2) **From the first store release:** gate only what decides what may ship: the allowlist and forbidden sections of `platform.yaml`, plus `publish-*.yml` and `release.yml`. Not tool code, package pubspecs or `serenity.yaml`, which the forbidden-package, licence and aapt2 permission checks already judge. (3) A gate PR never stops a night: it waits for a weekly batch, and later items build on the base branch. Rewrite Q13 with the real count and drop the blind approve loop. Confirm: security-expert, software-architect. |
| CR-02 | blocker | DELIGHT D06/D37, DECISIONS, §8 (PLT-30, 31b), `docs/device-checks.md`; app items listed | **Steps that need a real phone, with no phone and no owner.** DELIGHT says the reference devices "are set in DECISIONS.md", but DECISIONS names none, and the nightly agent has no phone. Done-whens and release gates still need one: PLT-30 (latency "on the reference Android phone"), PLT-31b (30 min with the screen off), STP-0 (24 h battery, 500 hand-counted steps), MED-0 (Doze), MED-17 (7-day soak), white-noise F14/WNZ-12 (8 h soak on Android **and iPhone**, "release gate"), PDF-E0/PDF-12 (150 MB file), CMP-12 (heading against a landmark), DS-0 (detector speed), metronome F2 (10-minute recording), interval-timer F10 and voice-recorder F4 (locked runs on both platforms), IR-0 ("20 real samples from the maintainer's and testers' phones"), D06 cold start on both devices. "Native review of pt/es wording" sits in six MVP items (QR-8, VR-8, IR-8, PDF-8, DS-9, MED-13), and nobody here is a native Spanish speaker. "Next app starts when store-ready" plus these release items means every app stalls at its release candidate. | Add to DECISIONS: "The nightly agent has no device. Anything marked *device*, and any native-speaker review, is a maintainer release protocol, not a done-when. Store-ready = everything except that protocol." Collect the rows in `kit/docs/device-checks.md` plus a per-app `docs/device-protocol.md`, run on the test APK whenever he chooses. Set the reference devices (or write "the maintainer's own phones"). Rewrite the spikes STP-0, MED-0, DS-0 and PDF-E0 as emulator or host measurements with conservative defaults, each followed by a protocol row. Make translation review "pt by the maintainer when he wants; es machine-checked only" unless he names a reviewer. Add a maintainer question asking whether he accepts the protocol and roughly how long it takes per app. Confirm: software-engineer. |
| CR-03 | blocker | §7 (missing), §9; compass Q2, magnifier Q1, steps Q2, voice-recorder §3, doc-scanner §3, units §9 | **No plan for publishing 20 look-alike utilities from one developer account.** All 20 share one design system, one settings shell, one support card and the same description block, and most are in categories Apple calls saturated (4.3(b) names flashlights; compass, level, magnifier, QR, converter and water-reminder apps are the same kind). Apple's 4.3 says spamming the store "may lead to your removal from the Apple Developer Program", which would take down all 20 apps. Eight apps have an iOS built-in (units, compass, level, magnifier, qr, voice-recorder, doc-scanner, steps), and four specs say outright that it does the job as well or better (magnifier, voice-recorder, doc-scanner, steps). Each spec handles its own 4.2 risk alone; nothing plans the portfolio. Google Play's spam policy ("repetitive content") is the Android equivalent. | Add PLATFORM §7.12, "Store release plan": (a) Android first for all 20. (b) iOS only where there is a real iOS gap: habits, interval-timer, focus-timer, metronome, tuner, sound-meter, white-noise, bill-split, image-resizer, pdf-tools (meds per its Q1). The other eight ship on iOS only if he asks after the first approvals. (c) At most one new iOS submission every ~2 weeks, each with its own icon motif, accent colour, screenshot style and description (the org block only at the end), never a shared subtitle or keyword pattern. (d) A standard App Review note that explains the org (one open-source developer, separate single-purpose apps). Ask it as one maintainer question (below). Confirm: ux-expert. |
| CR-04 | major | §7.5 `SupportCard`; ANTI-FEATURES supporter table | **An unrequested card with a "Rate on the App Store" button is a custom review prompt** (Apple 5.6.1). The UX lane handed it to the critic in round 1 and nothing changed, so 20 apps carry the same rejection risk. | On iOS the unrequested card has two equal buttons: "Support · <price> once" and "No thanks". "Rate on the App Store" stays in Settings → Support and rate (a button the user asked for, opening `?action=write-review`). Android keeps three buttons. Don't also call `requestReview` at the idle moment (that would be a second unrequested prompt, ANTI 9). Update ANTI-FEATURES' table and Q9's wording. Confirm: ux-expert. |
| CR-05 | major | §1 tree, §2.2.1, §3.1–3.3, §4, §7.11, §8 | **Grossly overbuilt for 20 small offline apps** (numbers at the top). Most of the supply-chain machinery guards against one threat: the nightly agent adding a network or tracking dependency. The simple checks already catch that: the forbidden-package scan over the whole lock, the licence check, the aapt2 permission diff (no `INTERNET` in release), and the Dart network-import / banned-entry-point scan. | Cut, or defer until 3+ apps are in the stores: **(a)** `native-probe/`, `native-deps.lock`, the kit `native-deps` job, `forbidden_native_groups` with its Gradle/Podfile/SwiftPM scans, and `lockdiff` reading PR reviews. Replace them with one step in `build-android` that fails when `gradlew :app:dependencies` lists `com.google.android.gms`, `com.google.firebase` or `datatransport`. That also removes PLT-14e (leave `dependencies {}` unmanaged). **(b)** `tree-shake-baseline.json`, its kit job, `network_dependency_exceptions` importer sets and `review_by`. Replace them with a pdf-tools ADR plus the `--analyze-size` check run in PDF-E0 and in the monthly PLT-54. **(c)** The kit ancestry step: it matters only for outside PRs, and there are none yet. **(d)** The GitHub App bot, `fan-out-sync`/`fan-out-push`, `platform-pr.yml`, `affected`, `platform-noop`, `migrate` codemods and the required `downstream` matrix. Instead, the nightly agent bumps each app's kit `ref` itself as a normal PR (it has push access), which still rolls updates to every app, as the brief asks. This removes PLT-1b, PLT-15a–b and Q2. **(e)** Build provenance on throwaway-signed test APKs, the iOS binary symbol scan, and the `deps-health`/`outdated` jobs (Dependabot plus PLT-54 cover them). Expect about 25 fewer platform PRs, no bot, about half the maintainer setup, and units 1.0 weeks sooner. Confirm: software-architect, security-expert. |
| CR-06 | major | §8 "Lands before", units §10 "Needs" | **Units 1.0 carries work meant for later apps.** UNT-18 needs "PLT-14" and UNT-17/19/20 need "PLT-16". By the §8 rule a bare id means all its parts, so units also waits for 14c `new-app`, 14d (`app_lock`, `android.remove`), 14e (Gradle management for apps with native code), 16b's iOS symbol and Podfile scans, 16d provenance and 16e publish skeletons. That is about 35 platform PRs before the one app the maintainer asked to have built "to completion". | Units' Needs list only what it uses: PLT-2, 3, 4a, 4b, 5, 8, 9a, 9c, 9d, 10, 11, 12a and the W1 components it renders, 13a, 13b, 14a, 14b, 16a, 16c, 16f. Move 14c, 14d and 14e to "before compass", and the 16b scans, 16d and 16e to "before the first store upload". State the expected PR count in units §10 so he knows when 1.0 lands. Confirm: software-architect. |
| CR-07 | major | §10 app repos (ARC-23), §3.5 step 6, §3.6 | **Four manual steps at every app transition.** Each app needs, when it starts: create the repo, add it to the bot installation, add a ruleset, add a `release` environment. Since the next app starts when the current one is store-ready, the night stops at every transition until he does them, again against "uninterruptedly". ARC-23's reason (empty repos would get bump PRs) doesn't hold: fan-out targets only `apps.yaml` members, and `new-app` adds them. | Give one script now: a loop that creates all 19 repos (the `gh repo create` lines exist) and in the same loop applies the ruleset (`gh api repos/serenityapps/$r/rulesets --input ruleset.json`) and the environment (`gh api -X PUT repos/serenityapps/$r/environments/release`). `new-app` re-syncs template content when the app starts. Add `MAINTAINER.md` listing every chore across all specs: when, how many times, minutes each. Confirm: software-architect. |
| CR-08 | major | §3.6, §9 (missing), meds Q2 | **Store-account cost nobody mentions.** Google Play personal developer accounts created after Nov 2023 must run a closed test with at least 12 opted-in testers for 14 days before production access **(verify current Play Console wording, per app)**. Across 20 apps that is a large recruiting and time cost. Organisation accounts are exempt. meds Q2 raises an organisation account for Apple only. | Add PLATFORM Q18: "Open both store accounts (Google Play and Apple) as an organisation, your LTDA (needs a free D-U-N-S number), before buying either?" Recommended: yes. It skips the 12-tester closed test, settles meds' 5.1.1(ix) question, and gives the same seller name on all 20 apps. Confirm: security-expert. |
| CR-09 | minor | NIGHTS.md vs §7.5 / Q9 | NIGHTS says the supporter prompt "keeps the maintainer's spec (10 minutes, once, three choices)", but PLATFORM builds the six fixes as the default. A night following NIGHTS would build the wrong one. | PLT-6 also edits NIGHTS: "build §7.5; Q9 pending; a different answer changes core only." |
| CR-10 | minor | ENGINEERING §12, §5 waves | Goldens: 8 variants plus tablet for every screen and state in 20 apps (units alone about 80 images). That is thousands of PNGs, and every UI change needs an `update-goldens` round trip. | Per screen: light and dark at 1×, light at 2× text, high-contrast light, plus one tablet image of the main screen. The a11y suite stays as it is. Confirm: software-engineer. |

### What a one-star review or a store reviewer would say
1. App Review: "Your app duplicates the functionality of built-in iOS apps / is one of many similar apps from this developer (4.3)." — CR-03
2. App Review: "Your app displays a custom prompt to rate the app (5.6.1)." — CR-04
3. Maintainer, six months on: "I asked for it to run without me, and I approve PRs every morning and still have no app." — CR-01, CR-06, CR-07

### Declined to judge
- The kit monorepo and lockstep version: the right call for "same library versions", and the brief asks for it.
- The design-system rule "2+ named users, single-app composites stay in the app": sound, not overbuilt.
- The `USE_EXACT_ALARM` reading for focus-timer (Play names timer apps) and the media-session FGS for the three audio apps: plausible, and already a maintainer question (Q5).
- CC-BY-4.0 sounds (white-noise Q1): ENGINEERING §13.3 already allows CC-BY for art.

### Questions for the maintainer
- Q1: Publish all 20 on Google Play first, and on the App Store only the ten with a real iOS gap (habits, interval-timer, focus-timer, metronome, tuner, sound-meter, white-noise, bill-split, image-resizer, pdf-tools; meds per its own Q1), at most one new iOS app every two weeks? Recommended: yes. One developer account sending 20 look-alike utilities to Apple risks 4.3 rejections, and repeated spam findings can end the account and all 20 apps with it.
- Q2: Until the first store release, let nights merge everything on green CI with no code-owner gates, and from then on gate only the allowlists and the publish workflows, reviewed weekly? Recommended: yes. As written, about 20 of the first 35 platform PRs would wait for you.
- Q3: Will you run a short device protocol per app on the test APK (cold start, a locked-screen run, the app's own soak where it has one), whenever you choose, rather than having it block "store-ready"? Recommended: yes. The agent has no phone; the alternative is dropping the device rows.
- Q4: Open both store accounts as your LTDA (free D-U-N-S number) before buying them? Recommended: yes, to skip Play's 12-tester, 14-day closed test.

Verdict: reject

---

## Critic review: units · pass 1
Spec: specs/units.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| CR-11 | major | §1 store name; same in compass §1, level §1, magnifier §1, sound-meter §1 | **"No Ads" / "Sem Anúncios" / "Private" in the store title.** Apple 2.3.7 rejects names that carry descriptions or promotional terms. Google Play's metadata policy bars promotional claims in titles (its own examples include "free") **(verify current wording)**. It also breaks consistency: the other 15 specs use "Name: what it does". Five identical "– No Ads" suffixes also feed CR-03's look-alike problem. The org's required "ad free" line already goes in the full description through §7.6. | Titles: units "Unit Converter" (pt/es unchanged); compass "Compass: True North & Bearing" · "Bússola: Norte Verdadeiro" · "Brújula: Norte Verdadero"; level "Level & Ruler: Bubble, Slope" · "Nível e Régua" · "Nivel y Regla"; magnifier "Magnifier: Light & Filters" · "Lupa com Luz e Filtros" · "Lupa con Luz y Filtros"; sound-meter "Sound Meter: dB Level" · "Decibelímetro: Nível de Som" · "Sonómetro: Nivel en dB". Add a `serenity_tool store` lint that fails on "no ads", "ad-free", "free", "sem anúncios", "sin anuncios" or "private" in a title or subtitle. Confirm: ux-expert. |
| — | major | §10 Needs | Critical path, see **CR-06** (PLATFORM). | Trim the Needs column as CR-06 says. |

### What a one-star review or a store reviewer would say
1. App Review / Play: "Title contains promotional text." — CR-11
2. "iPhone Calculator already converts units." — none: covered by §3 and §9 (it leads with last conversion, favorites, forgiving input), and the iOS decision moves to CR-03.
3. "Typed 1,000 and got 1." — none: covered (F3 fixes the existing bug).

### Declined to judge
- 1.0 in en/pt/es only (Q2): sensible.
- No export for favorites (Q5): fine for a convenience list.

### Questions for the maintainer
- none beyond the spec's own and PLATFORM's.

Verdict: approve with changes

---

## Critic review: compass · pass 1
Spec: specs/compass.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| CR-11 | major | §1 | Store title "Compass – No Ads, Private". | As CR-11 (units block). |

### What a one-star review or a store reviewer would say
1. "Points the wrong way near my car." — none: covered (F3 interference line, honest Help text).
2. App Review: "Duplicates the built-in Compass." — CR-03 (Q2 already says Android-only if rejected).
3. "Asked for my location." — none: covered (only on "Use my location once", approximate, discarded).

### Declined to judge
- WMM2025 port and its 2029 expiry test: well handled.

### Questions for the maintainer
- none new.

Verdict: approve with changes

---

## Critic review: level · pass 1
Spec: specs/level.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| CR-11 | major | §1 | Store title "Level & Ruler – No Ads". | As CR-11 (units block). |

### What a one-star review or a store reviewer would say
1. "Ruler is off on my phone." — none: covered (card calibration, "Not calibrated: may be off by up to 10%").
2. "Not level on my table but it says level." — none: covered (two-step calibration, Help).
3. App Review: "iOS Measure has a level." — CR-03.

### Declined to judge
- Three tools in one app: level, ruler and protractor are one job ("measure this small thing") and help against 4.2. Not scope creep.

### Questions for the maintainer
- none new.

Verdict: approve with changes

---

## Critic review: magnifier · pass 1
Spec: specs/magnifier.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| CR-11 | major | §1 | Store title "Magnifier – No Ads, Private". | As CR-11 (units block). |

### What a one-star review or a store reviewer would say
1. "Blurry when frozen." — none: covered (full-resolution still, F4).
2. App Review: "Duplicates the built-in Magnifier." — CR-03 (Q1 already says Android first).
3. "Can't read in the dark." — none: covered (torch, "Light on when opening").

### Declined to judge
- Supporter card only on the photo view: right for an app people use to read.

### Questions for the maintainer
- none new.

Verdict: approve with changes

---

## Critic review: qr · pass 1
Spec: specs/qr.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| CR-12 | major | §3 item 3 | **A false "better than built-in" claim:** "built-in camera scanners can't read a QR code that's already on your screen". iOS Photos detects QR codes in screenshots and photos (Visual Look Up / Live Text), and Google Lens reads them from screenshots and Google Photos on most Android phones. If the line reaches store text, it is misleading metadata. | Reword: "Scan from a photo or screenshot inside the same app, with the same safe preview, and without Google Lens or a Google account." Check store text against it. Confirm: ux-expert. |
| CR-13 | minor | F20, F21, §8 | "Beep on scan" (off by default) has no sound source: qr doesn't use `serenity_audio` (§2.1) and ships no sound asset. It is a setting few will touch, and building it would pull the audio engine (and its size) into a scanner. | Cut "Beep on scan" from 1.0 (haptic success stays). Settings becomes 5 rows. |

### What a one-star review or a store reviewer would say
1. "It made me confirm before opening the link, annoying." — none: deliberate (the core promise), and the confirm is one tap.
2. "Doesn't read the QR in my screenshot better than Lens." — CR-12
3. "Asked for the camera right away." — none: covered (Start scanning card).

### Declined to judge
- 21 features is a lot, but each serves "read a code safely" or "make a code". History is off by default.

### Questions for the maintainer
- none new.

Verdict: approve with changes

---

## Critic review: sound-meter · pass 1
Spec: specs/sound-meter.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| CR-11 | major | §1 | Store title "Sound Meter dB – No Ads". | As CR-11 (units block). |

### What a one-star review or a store reviewer would say
1. "Reads 10 dB lower than my real meter." — none: covered ("phone estimate" on every reading, calibration offset).
2. "Stops when I lock the phone." — none: deliberate, stated in §5 and in the paused state.
3. "Lost my 2-hour measurement." — none: covered (F11 journal).

### Declined to judge
- The CDD-based default offset: SE and ARC lanes looked at it.

### Questions for the maintainer
- none new.

Verdict: approve with changes

---

## Critic review: interval-timer · pass 1
Spec: specs/interval-timer.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| — | — | F10 (*device*) | Device rows: see **CR-02**; no spec change once the DECISIONS line lands. | — |

### What a one-star review or a store reviewer would say
1. "Cues stop when the screen is off." — none: covered (media-playback FGS, iOS audio mode, App Review note).
2. "Silence trick drains battery." — none: covered (no background run when cues are off).
3. "Can't hear it over my music." — none: covered (independent cue volume, optional ducking).

### Declined to judge
- iOS `audio` background mode for a timer: a gray zone, already handled with audible-only keep-alive and a review note.

### Questions for the maintainer
- none new.

Verdict: approve

---

## Critic review: focus-timer · pass 1
Spec: specs/focus-timer.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| CR-17 | minor | §1 store titles | "Pomodoro" in the title: "Pomodoro Technique" is a registered trademark of its creator's company **(verify the current registrations and whether the stores act on it)**. A takedown would mean a rename after launch. | Keep "pomodoro" in the description and keywords; titles become "Focus Timer: Work & Breaks" · "Timer de Foco: Pausas" · "Enfoque: Trabajo y Descansos". |

### What a one-star review or a store reviewer would say
1. "Didn't ring when the app was closed." — none: covered (exact alarms scheduled at start, F4).
2. "Counted time I wasn't there." — none: covered (next focus waits for a tap, Q2).
3. "Lost my stats when I changed phones." — none: covered (backup, export).

### Declined to judge
- `USE_EXACT_ALARM` as a timer app: plausible under Play's policy; PLATFORM Q5.

### Questions for the maintainer
- none new.

Verdict: approve

---

## Critic review: metronome · pass 1
Spec: specs/metronome.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| — | — | F2, F12 (*device*) | Device rows: see **CR-02**. | — |

### What a one-star review or a store reviewer would say
1. "Drifts after a few minutes." — none: covered (sample-anchored scheduling).
2. "Late with Bluetooth headphones." — none: stated as later (visual-delay calibration); the drift fix is unaffected.
3. "Setlists are paid." — none: free.

### Declined to judge
- Headphone unplug stops the metronome but not interval-timer: deliberate, and right for each app's job.

### Questions for the maintainer
- none new.

Verdict: approve

---

## Critic review: tuner · pass 1
Spec: specs/tuner.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
No findings.

### What a one-star review or a store reviewer would say
1. "Shows the wrong octave on my bass." — none: covered (F2 octave-error fixtures).
2. "Non-guitar tunings are locked." — none: everything free.
3. "Microphone stays on." — none: covered (stops on background and after 2 min of silence).

### Declined to judge
- The pt label "Violão / guitarra": a UX lane matter, and it reads right.

### Questions for the maintainer
- none new.

Verdict: approve

---

## Critic review: white-noise · pass 1
Spec: specs/white-noise.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| CR-16 | minor | §5 supporter rule | The card may appear "when stopped and idle ≥2 s on Sounds". In a sleep app that is often at night, when someone half-awake stops or changes the mix: the 2 a.m. case. | Add to `isIdle`: false between 21:00 and 08:00 local time (injected `Clock`), and false within 10 min of a sleep timer ending. |
| — | — | F14 (8 h soak, "release gate") | See **CR-02**: a protocol row, not a gate on store-ready. | — |

### What a one-star review or a store reviewer would say
1. "Stops after an hour." — none: covered (background playback, soak protocol).
2. "Hear a click every loop." — none: covered (exact loop frames, offline seam check, your listening pass in Q3).
3. "Asked me to pay at 3 a.m." — CR-16

### Declined to judge
- CC-BY sounds (Q1): allowed by ENGINEERING §13.3.

### Questions for the maintainer
- none new.

Verdict: approve

---

## Critic review: voice-recorder · pass 1
Spec: specs/voice-recorder.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| — | — | §3, F4, VR-8 | iOS positioning ("Voice Memos already does this job well") goes to **CR-03**; device rows and "native review" go to **CR-02**. | — |

### What a one-star review or a store reviewer would say
1. "Lost my lecture when the phone died." — none: covered (ADTS, recovery).
2. "Recordings gone after a new phone." — none: covered (honest "Not on this phone" group, tip before loss).
3. "Stopped when I locked the screen." — none: covered (microphone FGS, iOS audio mode).

### Declined to judge
- `RetentionPolicy` vs `TrashRetention` naming: the lanes set it aside as a leftover minor.

### Questions for the maintainer
- none new.

Verdict: approve

---

## Critic review: image-resizer · pass 1
Spec: specs/image-resizer.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| — | — | IR-0, IR-8 | "20 real samples from the maintainer's and testers' phones" and "native review" are human steps: see **CR-02** (make IR-0 a `needs-vitor` issue with steps, and let the spike run on committed CC0 samples first). | — |

### What a one-star review or a store reviewer would say
1. "Still had my location in it." — none: covered (F7 strip, tested on output).
2. "Rotated sideways." — none: covered (F12).
3. "Made my photo bigger." — none: covered (never upscales by default).

### Declined to judge
- None.

### Questions for the maintainer
- none new.

Verdict: approve

---

## Critic review: habits · pass 1
Spec: specs/habits.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
No findings.

### What a one-star review or a store reviewer would say
1. "Missed a day, lost my streak." — none: covered (rest days bridge the streak, neutral copy).
2. "Widget doesn't update." — none: covered (background action path with an integration test).
3. "Lost everything switching to iPhone." — none: covered (same export on both).

### Declined to judge
- Clean-room from Loop (GPL): handled.

### Questions for the maintainer
- none new.

Verdict: approve

---

## Critic review: steps · pass 1
Spec: specs/steps.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| CR-14 | major | §10 STP-0, STP-4a, STP-6, STP-13 | **The first plan item needs a phone and a person walking:** "24 h battery and accuracy vs. a manual count of 500 steps on the reference phone". The agent can't do it, so the spike that informs the ADR becomes a hidden maintainer task at the start of the app. | Split STP-0: (a) agent: emulator `adb emu sensor` support, CoreMotion API notes, ADR with conservative defaults (batching on, notification throttle). (b) Maintainer protocol row (CR-02): 24 h battery and 500-step count on his phone, run on the test APK when he chooses. STP-4a's and STP-6's device rows become protocol rows too. Confirm: software-engineer. |
| — | — | Q2 (iOS) | The spec calls iOS its "weakest case" against Health: decide under **CR-03** (recommend Android only). | — |

### What a one-star review or a store reviewer would say
1. "Permanent notification." — none: deliberate, it shows the count, and one switch turns it off (Q1).
2. "Battery hog." — CR-14 (unmeasured until the protocol runs).
3. App Review: "Health already counts steps." — CR-03

### Declined to judge
- `health` FGS acceptance on Play: security lane, plus the Play declaration at store setup.

### Questions for the maintainer
- Q1: Ship steps on Android only (no iOS build in the stores)? Recommended: yes. Health already counts steps on every iPhone, the spec admits it's the weakest case, and it lowers the 4.3 risk for the rest.

Verdict: approve with changes

---

## Critic review: water · pass 1
Spec: specs/water.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
No findings.

### What a one-star review or a store reviewer would say
1. "Can't set my own goal." — none: covered (F2, editable from Today).
2. "Nags me at night." — none: covered (user-set window, off by default).
3. "Keeps reminding after I hit my goal." — none: covered (F7).

### Declined to judge
- Overlap with habits (a habit tracker can count glasses): different jobs (reminders that follow your last drink), and fine.

### Questions for the maintainer
- none new.

Verdict: approve

---

## Critic review: bill-split · pass 1
Spec: specs/bill-split.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
No findings. Scope is large (quick split, groups, four split modes, multi-currency, QR/text sharing with merge),
but it is staged: merge (BSP-15) comes after MVP, and live camera scanning has a measured exit (Q4).

### What a one-star review or a store reviewer would say
1. "My friend's changes didn't sync." — none: stated honestly (no sync; merge on re-import, Q1).
2. "A cent is missing." — none: covered (remainder owner shown, exact sums).
3. "Why does a calculator want my camera?" — none: covered (asked only on "Scan QR"; photo, paste and file stay).

### Declined to judge
- Settle-up "at most n−1 transfers, not minimum": honest.

### Questions for the maintainer
- none new.

Verdict: approve

---

## Critic review: pdf-tools · pass 1
Spec: specs/pdf-tools.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| CR-18 | minor | F11, store text | "Images to PDF" overlaps doc-scanner's photo import and PDF export. Two apps from one developer making PDFs from photos feeds CR-03 and splits users. | Keep F11, but leave it out of pdf-tools' title, short description and first screenshots (lead with merge, split, sign); doc-scanner owns "photos to PDF" in store text. |
| — | — | §8.7 option A, Q5 | The `http` exception machinery is part of the **CR-05** cut (a one-time `--analyze-size` check in PDF-E0 plus the monthly PLT-54 check, no baseline subsystem). PDF-E0's and PDF-12's 150 MB device rows → **CR-02**. | — |

### What a one-star review or a store reviewer would say
1. "Signature isn't legally valid." — none: covered (permanent honesty line, F17).
2. "Crashed on a big PDF." — none: covered (streamed save, 500 MB cap; device row via CR-02).
3. "Compressed PDF lost its text." — none: covered (warning before running).

### Declined to judge
- PDFium licence and binary download: security lane.

### Questions for the maintainer
- none new.

Verdict: approve

---

## Critic review: meds · pass 1
Spec: specs/meds.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| CR-15 | major | §10 MED-0, MED-13, MED-17; F9 | **Reliability rests on human steps the plan treats as done-whens:** MED-0 (forced Doze on the reference phone), MED-13 ("device protocol run 1 logged", native-speaker review of medical wording in pt **and es**), MED-17 (7-day device soak). For the one app where a missed reminder can harm someone, the agent can't produce the evidence, and nobody is named who can review Spanish medical wording. | MED-0: emulator `dumpsys deviceidle force-idle` measurements plus an ADR defaulting to `exactAllowWhileIdle` when granted. The 7-day soak and Doze checks become a maintainer protocol (CR-02), and meds doesn't go to the stores until that protocol has run once. es medical wording: ship meds in en and pt only until a named Spanish reviewer exists (or he accepts machine-checked es). Confirm: software-engineer, ux-expert. |

### What a one-star review or a store reviewer would say
1. "Missed my evening dose." — CR-15 (evidence depends on the protocol).
2. "Shows my medicine names on the lock screen." — none: covered (F16).
3. App Review: "Medical apps must come from an organisation (5.1.1(ix))." — CR-08 / Q2.

### Declined to judge
- App lock without database encryption (Q4): reasonable.

### Questions for the maintainer
- Q1 (sharpened): You held back the period tracker because you "don't want that risk yet". A medication reminder where a missed alert can cause harm carries at least as much risk. Keep meds in the build list, last, and not in the stores until your own device protocol has passed? Recommended: yes, on those terms; otherwise drop it from 1.0 of the org.

Verdict: approve with changes

---

## Critic review: doc-scanner · pass 1
Spec: specs/doc-scanner.md (+ specs/PLATFORM.md) · after: UX, SE, SEC, ARC approved

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| CR-19 | minor | §4 fixtures, DS-0 | The 40-image detector fixture set is "shot by us or synthetic renders". The agent can't take photos, so it's synthetic only unless someone shoots them, and the F1 accuracy bar measured on synthetic renders can be misleading for real crumpled receipts in dim light. | Say: synthetic renders plus CC0 photos from named sources (logged in `ASSETS.yaml`) for 1.0; a `needs-vitor` issue asks the maintainer for 10 real phone photos as an optional later set. DS-0's speed on a reference phone → CR-02. |

### What a one-star review or a store reviewer would say
1. "Can't find the edges on my white desk." — none: covered (fixtures include white on white; manual crop always available).
2. "Huge PDF." — none: covered (target size, quality presets).
3. App Review: "Notes already scans documents." — CR-03

### Declined to judge
- No OCR in v1 (Q1): right.

### Questions for the maintainer
- none new.

Verdict: approve
