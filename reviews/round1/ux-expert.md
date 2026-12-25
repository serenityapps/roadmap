# UX review, round 1: PLATFORM.md and the 20 app specs

Reviewer: ux-expert (`agents/ux-expert.md`). Inputs read in full: ANTI-FEATURES.md, DELIGHT.md, DECISIONS.md,
specs/_BRIEF.md, specs/PLATFORM.md (§2 core/ui APIs, §5 design system, §6 template, §7 policies, §9 questions)
and all 20 app specs.

How to read this file:
- The first section reviews PLATFORM.md and holds every **cross-app** finding (issues that repeat in 3+ specs or
  whose fix lives in the platform). Cross-app ids are UX-01 to UX-11.
- Each app section lists only findings unique to that app (UX-12 onward). Under its table, "Cross-app findings
  that require edits here" names the cross-app ids whose fix also needs a change in that app spec; the app's
  verdict counts them. At app level UX-01 counts as a **major** (the app's own list breaks D15 and is easy to cut);
  it's a **blocker** only for PLATFORM, whose core rows make D15 impossible for every app.
- Ids are unique across the whole file and won't be reused in later rounds.

## Summary

| Spec | Blocker | Major | Minor | Cross-app ids that need edits here | Verdict |
| --- | --- | --- | --- | --- | --- |
| PLATFORM + cross-app | 1 | 8 | 2 | (all) | reject |
| units | 0 | 2 | 4 | UX-01, UX-07 | approve with changes |
| compass | 0 | 1 | 2 | UX-01, UX-02, UX-07 | approve with changes |
| level | 0 | 0 | 2 | UX-01, UX-02, UX-07, UX-11 | approve with changes |
| magnifier | 0 | 1 | 2 | UX-01 | approve with changes |
| qr | 1 | 1 | 1 | UX-01, UX-02, UX-04, UX-05 | reject |
| sound-meter | 0 | 0 | 2 | UX-01, UX-07, UX-10, UX-11 | approve with changes |
| interval-timer | 0 | 0 | 2 | UX-01, UX-04 | approve with changes |
| focus-timer | 0 | 1 | 1 | UX-01, UX-03, UX-04, UX-05 | approve with changes |
| metronome | 0 | 0 | 1 | UX-01, UX-03 | approve with changes |
| tuner | 0 | 2 | 1 | UX-01, UX-05, UX-07 | approve with changes |
| white-noise | 0 | 0 | 2 | UX-01, UX-03, UX-05 | approve with changes |
| voice-recorder | 0 | 0 | 2 | UX-01, UX-02, UX-07, UX-08 | approve with changes |
| image-resizer | 0 | 1 | 3 | UX-01, UX-02, UX-09 | approve with changes |
| habits | 0 | 1 | 2 | UX-01, UX-02, UX-03 | approve with changes |
| steps | 0 | 0 | 1 | UX-01, UX-02, UX-07, UX-10 | approve with changes |
| water | 0 | 1 | 1 | UX-01, UX-02, UX-05 | approve with changes |
| bill-split | 0 | 1 | 2 | UX-01, UX-02, UX-05 | approve with changes |
| pdf-tools | 0 | 0 | 1 | UX-01, UX-02, UX-09 | approve with changes |
| meds | 0 | 1 | 2 | UX-01, UX-02 | approve with changes |
| doc-scanner | 1 | 0 | 1 | UX-01, UX-08 | reject |

What's good and should stay: nothing in front of the tool on cold launch in 18 of 20 apps; permission asked on the
user's tap with a degraded mode almost everywhere; Undo on nearly every destructive action; honest accuracy copy
in compass, level and sound-meter; no-guilt streak rules in habits and focus-timer; the flash cap in metronome;
the "shows the link before opening" model in qr; the signature honesty line in pdf-tools; reliability-first meds.

---

## UX review: PLATFORM and cross-app · round 1
Spec: specs/PLATFORM.md (+ all 20 app specs for the cross-app checks)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-01 | blocker | §2.3 `SettingsScreen.build(sections)`, §6 Shell | Core contributes about 10 rows (Appearance, Haptics, Support, Rate, Restore, Help/tips, About, Licences, Privacy, Diagnostics) before any app setting, so D15 (≤12 items on one screen, every setting earns its place) is impossible for any app with more than 2 settings. Every app spec breaks it: units 13 rows, compass 13, level 14, magnifier 14, qr 14, sound-meter 14, voice-recorder 15, doc-scanner 16, metronome ~18, tuner ~18, focus-timer ~21, interval-timer ~23, meds ~17. Four specs (interval-timer, focus-timer, tuner, metronome) read D15 as "≤12 *app* items". Five (habits, steps, water, bill-split, meds) list a different core set ("Support, About" only), so the core rows aren't even consistent. | Change §2.3/§6 to: "Core contributes at most 4 rows: **Appearance** (System/Light/Dark), **Haptics** (only when the app declares `haptics: true` in serenity.yaml, see UX-10), **Support and rate** (opens a sub-screen: 'Support · <price> once', 'Rate on Google Play / the App Store', 'Restore purchase'), **Help and about** (opens a sub-screen: Help and tips, About with version, Apache-2.0, source link and 'This app collects no data', Open-source licences, Privacy, Diagnostics). Apps get at most 8 rows. Backup (Export/Import) is one app row opening a sheet, which keeps D24 at 3 taps." Each app spec replaces its settings list with the app rows in the table below and drops core rows from its own list. |
| UX-02 | major | §7.5 Supporter purchase; app specs | `SupportPromptPolicy.isIdle` must be declared by each app, but 9 specs never define it (qr, voice-recorder, image-resizer, steps, water, bill-split, pdf-tools, meds; habits says only "when idle"). Only units names where the card renders, and nothing says how long an unanswered card stays. A card that reappears every launch until answered breaks ANTI 9 (shown once ever); a card placed over a live camera, dial or recording breaks ANTI 13. | Add to §7.5: "(a) Every app spec states its `isIdle` rule and its card slot (table below). (b) The card is shown in one session only: leaving the screen or closing the app without answering counts as 'No thanks', stored in backed-up prefs. (c) The slot is in the normal layout flow below the screen's primary content, never over a live preview, dial, gauge, waveform or timer, and never on a screen where a recording, measurement, timer, playback or scan is running. (d) Screen readers hear it once as a polite announcement ('Support this app, card'); it never takes focus. (e) An app may declare no unrequested card at all (Settings rows only)." |
| UX-03 | major | §5 `SerenityNavigationBar`; app screens | Settings sits in three different places: a bottom-nav destination (focus-timer, metronome, white-noise), an app-bar icon (level, qr, compass, voice-recorder, image-resizer, doc-scanner) and an overflow menu (habits, bill-split). Users of two of our apps learn two layouts (Jakob's law, D12). | Add to §5: "Settings is always the labelled gear `SerenityIconButton` at the trailing end of the app bar on every top-level screen; it is never a navigation destination or an overflow item. `SerenityNavigationBar` holds 2–4 content destinations only; an app with one content screen has no bar." Then focus-timer = Timer · Stats; metronome = Metronome · Songs; white-noise = Sounds · Mixes; habits and bill-split move Settings out of overflow. |
| UX-04 | major | §2.3 `Haptics`; app settings | Two switches for one concept: core "Haptics" plus an app "Vibrate" in qr (F21 "Vibrate"), interval-timer (F23 "Vibrate on phase change") and focus-timer (F15 "Vibrate"). Users turn one off and still feel the other (one name per concept, D19 single switch). | Rule in §2.3: "Core Haptics is the only switch for in-app haptic feedback; apps don't add their own." Apps keep a separate row only for a feature that *is* vibration and is named for it: metronome "Vibrate on each beat", focus-timer "Vibrate with block alerts" (notification channel). Remove qr's and interval-timer's Vibrate rows. |
| UX-05 | major | §5 `SegmentedControl`, `SerenityChip`/`QuickAddChips` | Specs put 4–7 options in a `SegmentedControl` (qr Create: 5 code types; bill-split tip: 7; white-noise timer presets: 7; tuner custom editor: 12 notes; focus-timer: 3 long labels like "Pausa longa"). At 320 dp with pt/es (+40%) or 200% text, segments clip or truncate (D28, D33). Chip rows (units favorites, water cups) don't say whether they wrap or scroll sideways. | Add to §5: "`SegmentedControl` takes 2–3 options and switches to a vertical radio list when any label doesn't fit on one line at the current width and text scale (measured, golden at 2× text and pseudo-locale). More than 3 options use `SerenityChip`s in a `Wrap`, or a choice row that opens a `SerenitySheet`. Chip rows always wrap; nothing scrolls sideways." |
| UX-06 | major | §5 W1 `SerenityToast` | Undo lives on a ≥5 s snackbar. TalkBack/VoiceOver users often can't reach it in 5 s, so Undo, the main safety net in 20 specs (D21), is out of reach for them; D30 bars essential controls on a self-dismissing timer. | Spec `SerenityToast`: "Duration = max(6 s, Android `AccessibilityManager.getRecommendedTimeoutMillis`); while a screen reader is on (or Android 'Time to take action' is set), the toast stays until the user acts or dismisses it. It announces politely ('Deleted Read. Undo available') without stealing focus, and its Undo is reachable by swipe/explore." |
| UX-07 | major | §5 `BigReadout`; app a11y features | Each sensor and timer app invents its own way to speak values: compass "Announce heading" button, level "Announce reading", sound-meter "reads on request" (mechanism unstated), voice-recorder and steps "on request" (unstated), tuner live region *plus* separate announcements. Inconsistent and in places undefined (D29). | Give `BigReadout` one standard behaviour in §5: "The value is one focusable node that reads the current value with its unit and context on focus. A visible 'Announce' button appears when a screen reader is on. Optional app setting 'Announce changes' (off by default, on by default only where the spec says so): at most one announcement per 2 s, only when a meaningful band changes (app defines the band). A value is never both a live region and manually announced." App specs then name only their band (compass 8-point cardinal, level 0.5°, tuner note or 5-cent band). |
| UX-08 | major | §7.4 "D24 exception, large media" | voice-recorder recordings and doc-scanner page images are excluded from Android Auto Backup while their DB rows and manifests are backed up. After a restore on a new phone, the list shows every old recording or scan by name, and each opens to "This recording can't be played. The file may be damaged." The user is told their data is corrupt when it was never backed up. | Add to §7.4: "When a restored row's media file is missing, show it in a collapsed group 'Not on this phone (6)' with the text 'Android backups don't include recordings. Items you shared or saved elsewhere are safe.' and one action 'Remove from list'. Never show the damaged-file error for them. Before any loss, show a one-time `InlineTip` above the list once the first item exists: 'Android backups don't include recordings. Share or save the ones you want to keep.' (closes forever, D04)." Same wording pattern for scans. |
| UX-09 | major | §2.3 `WorkDir.cleanAllOnLaunch` | pdf-tools and image-resizer delete working files on the next launch. On low-RAM phones the OS often kills the app while the share sheet, save dialog or picker is open; the next launch then wipes a merged/reordered PDF or a finished batch: lost work (D22, ANTI 33). | Change `WorkDir`: "Each session writes a small manifest (source copies, page order or batch settings, outputs). On a cold start that follows an unexpected kill, the app restores the session and shows an inline line 'Continue where you left off?' with Continue / Discard. Sessions are deleted only on Save-and-leave, Discard or Start over, or after 24 h." |
| UX-10 | minor | §2.3 SettingsScreen, §6 serenity.yaml | sound-meter and steps list a Haptics row but fire no haptic events anywhere in their specs: a switch that does nothing (D15). | Add `haptics: true/false` to serenity.yaml; core shows the Haptics row only when true. |
| UX-11 | minor | §5 W2 `HoldButton` | The name suggests press-and-hold (a gesture that needs a tap alternative, D30), but level F6 and sound-meter F12 describe a tap toggle. | Rename to `FreezeToggle` and define it: "tap toggles Held; label changes 'Hold' ↔ 'Release'; state shown by text and icon, not colour; announced 'Held at 2.3 degrees'." |

#### UX-01 settings rows per app (core adds Appearance, [Haptics], Support and rate, Help and about)
| App | App rows (≤8) | Cut or moved, and why |
| --- | --- | --- |
| units | Precision; Remember recent conversions; Clear recents | — |
| compass | North reference; Keep screen on; Announce direction changes | — |
| level | Unit; Level threshold; Keep screen on; Reset calibration | — |
| magnifier | Light on when opening; Keep screen on | Remember zoom and Default filter cut (UX-24) |
| qr | Keep scan history; Beep on scan | Vibrate → core Haptics (UX-04); "Also read rare formats" cut: always on unless the QR-0 spike shows a speed cost, then decided there, not by users |
| sound-meter | Weighting; Response; Calibration; Keep screen on | Haptics hidden (UX-10) |
| interval-timer | Cue volume (+ Test); Countdown beeps; Voice cues (sub-row with Halfway and Last round); Lower music during cues; Keep screen on; Back up workouts | Separate work/rest/finish beep switches cut (always on with beeps); Vibrate → core Haptics |
| focus-timer | Durations (one row → sheet: focus, short, long, long break after); Auto-start (one row → breaks, focus); End sound; Vibrate with block alerts; Keep screen on; Labels; Back up | — |
| metronome | Keep screen on; Screen flash; Vibrate on each beat; Count-in; Voice count; Back up | Default sound cut (the main screen's sound row is the setting) |
| tuner | A4; Note names (letters/solfège × sharps/flats, one choice); Tolerance; Sensitivity; Eyes-free mode; Keep screen on; Back up | — |
| white-noise | Play with other apps' audio; Back up mixes | Fade length lives only in the timer sheet (UX-40); Sound credits → Help and about |
| voice-recorder | Quality; Reduce background noise; Keep screen on; Recording controls in notifications; Storage | — |
| image-resizer | Keep date taken; Allow enlarging | Default format and quality cut: last used is remembered and presets cover it |
| habits | Reminder status; Show habit names on the lock screen; Back up | — |
| steps | Count steps in the background; Goal; Step length; Units; Back up | Haptics hidden (UX-10) |
| water | Goal; Units; Cup sizes; Reminders; Back up | — |
| bill-split | Default currency; Default tip; Back up | — |
| pdf-tools | Default page size; Remove document info on save; Saved signatures | — |
| meds | Reminder defaults (follow-ups, snooze: one sheet); Show names on the lock screen; App lock; Reminder health check; Back up | — |
| doc-scanner | Default page size; Auto-capture; Keep original photos; Storage used | Default quality and filter cut: last used is remembered |

#### UX-02 recommended idle hooks and card slots
| App | `isIdle` true only when | Slot |
| --- | --- | --- |
| units | as written (§8.6) | below the result |
| compass | as written (F14) | below the action row, never over the dial |
| level | as written (F14) | Ruler/Protractor tabs excluded; on Level, below the action row |
| magnifier | never on the live or frozen view; only on the photo view after "Choose another photo" closes, else no card (UX-25) | below the photo view's actions |
| qr | Create or History tab visible, no field focused, ≥2 s idle; never on Scan, never while a result sheet is open | bottom of Create/History content |
| sound-meter | as written (F15) | below the stats on a stopped session |
| interval-timer / focus-timer / metronome / tuner / white-noise | as written in each spec | below the primary control, Home/main screen only |
| voice-recorder | not recording, not paused with an open recording, not playing; Home list idle ≥2 s | above the recordings list |
| image-resizer | Home visible after a completed Share or Save returned ≥2 s ago; never on Edit, Processing or Result | below Home's actions |
| habits | Today visible, no sheet open, ≥2 s after the last check-in | bottom of the Today list |
| steps | Today visible ≥2 s, no sheet open | below the hourly chart |
| water | Today visible ≥2 s after the last log's Undo toast closed | below today's log |
| bill-split | Home visible, no sheet open, ≥2 s | below the groups list |
| pdf-tools | Home visible after a completed save ≥2 s ago; never in the workspace | below Home's actions |
| meds | none: Settings rows only (Q2) | — |
| doc-scanner | as written (library only) | below the library list |

### Declined to judge
- iOS "Rate on the App Store" inside an in-app card vs guideline 5.6.1 → critic (review-rejection risk).
- Store titles containing "No Ads", "Private", "Sem Anúncios" (units, compass, level, magnifier, sound-meter) →
  critic (store metadata rules).
- Kit monorepo, version set, workflows, fan-out → software-architect.
- PDFium build-time binary download, flutter_zxing network helper → security-expert.

### Questions for the maintainer
- Q1: Adopt ANTI-FEATURES' six supporter-prompt fixes (local price and "one-time" on the button, "No thanks",
  ≥10 min over ≥3 sessions on ≥2 days and not the install day, natural-break only, non-blocking card, Settings rows
  always present, never after a purchase) as the platform default now, so 20 specs stop saying "pending"?
  Recommended: yes. PLATFORM §7.5 already builds them but §9 never asks you, so builds would wait on an unasked
  question.
- Q2: Show no unrequested supporter card in meds (Support, Rate and Restore stay in Settings)? Recommended: yes.
  Every Today screen in meds sits next to dose actions; asking for money beside medication feels wrong and the
  "natural break" is never clear.
- Q3: Treat "pt" as Brazilian Portuguese and "es" as neutral Latin American Spanish for 1.0 copy and regional
  defaults (units, tip chips, instrument names), with pt-PT and es-ES differences handled only through locale data
  (dates, first day of week, decimals)? Recommended: yes. The specs already assume pt-BR (Pix, "xícara",
  "Decibelímetro"); writing it down stops each spec guessing.

Verdict: reject

---

## UX review: units · round 1
Spec: specs/units.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-12 | major | §4 F3 | Pasting "5 km" while the from unit is miles reads 5 and silently ignores "km", giving a confident wrong answer (D16 forgiving input must not mean wrong input). | F3 AC becomes: "Pasted '5 km': if the trailing text matches a unit symbol or alias in any category, the from unit switches to it (and the category if needed), announced 'Converting from kilometres'; if it matches nothing, the number is used and the hint line says 'Read as 5 (ignored "kmh")'." |
| UX-13 | major | §6.1 chips row, §8.5 | Favorites and recents are a horizontal list; at 200% text or with many favorites they need sideways scrolling, which D28 forbids, and the chips are the only way to reach favorites. | "Chips row is a `Wrap` of at most 2 lines; extra chips collapse into a 'More (4)' chip that opens a `SerenitySheet` list of all favorites and recents. At ≥1.5× text the row shows as a vertical list of up to 3 items plus 'More'." |
| UX-14 | minor | §4 F7 | Turning off "Remember recent conversions" also clears the list, with no Undo (D21). | "Turning it off stops recording and shows a toast 'Recents cleared' with Undo; Undo restores the list and leaves the switch off." |
| UX-15 | minor | §4 F8, §6.1 | "Copy with unit" lives in an overflow menu that no screen lists. | Add to §6.1: "Long-press on the result, or the ⋮ button beside it (labelled 'More copy options'), shows 'Copy 212' and 'Copy 212 °F'." |
| UX-16 | minor | §6.3 Search results | Inline search replaces the converter, but back behaviour isn't stated (D38). | "With text in the search field, system back (and predictive back) clears the search and returns focus to the converter; a second back leaves the app." |
| UX-17 | minor | §4 F9, F12 | All-units rows that pair a value with a unit *name* need plural forms (1 metre / 2 metres); pt-BR words ("xícara") differ from pt-PT ("chávena"). | "All-units rows show the value with the unit symbol and the name as a separate label (no plural needed); if a name is ever shown next to a value, it uses an ICU plural. pt strings are pt-BR (see PLATFORM Q3)." |

Cross-app findings that require edits here: UX-01 (13 rows → 3 app rows), UX-07 (readout behaviour).

### Declined to judge
- Catalog constants and the parser ambiguity rule → software-engineer.
- Store name "Unit Converter – No Ads" → critic.

### Questions for the maintainer
- None beyond the spec's own.

Verdict: approve with changes

---

## UX review: compass · round 1
Spec: specs/compass.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-18 | major | §4 F6, §5 (Qibla) | §5 and Help promise "type a bearing and lock it" (Qibla, a map bearing), but F6 only locks the current heading. The dial also has no text-entry alternative. A claim with no feature behind it. | Add to F6: "Long-press 'Lock' or tap 'Set bearing…' (always visible next to Lock) opens a field (0–359, `LocaleNumberParser`, accepts '247', '247°'); Save locks that bearing. AC: enter 247 → marker at 247°, deviation shown." |
| UX-19 | minor | §4 F6, F7 | Screen-reader users following a locked bearing hear cardinal changes only, not the deviation that F6 shows visually. | "When a bearing is locked and 'Announce direction changes' is on, announce the deviation when it crosses 5° bands ('Turn left 10 degrees', 'On course'), same 2 s limit." |
| UX-20 | minor | §4 F9 | Copied text "247° WSW (magnetic)" looks concatenated. | "Built from one ICU message per reference: `{deg}° {cardinal} (magnetic)` / `(true north)`, translated whole." |

Cross-app findings that require edits here: UX-01 (13 rows → 3), UX-02 (slot), UX-07 (announce band = 8-point cardinal).

### Declined to judge
- WMM port accuracy and the native heading path → software-engineer.
- Coarse-location data-safety wording → security-expert.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: level · round 1
Spec: specs/level.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-21 | minor | §4 F2, F7 | "Pitch (rise per 12)" is a US roofing convention that means nothing in pt/es; readouts like "8.56 cm · 3 3/8 in" are shown with dot decimals and look concatenated (D32, D31). | "Pitch is labelled 'Roof pitch (x/12)' and is offered in every locale but listed last outside en-US; all numbers through `intl` ('8,56 cm' in pt/es); dual readouts are one ICU message." |
| UX-22 | minor | §4 F7, F9 | Ruler handles and protractor arms have nudge buttons but no screen-reader semantics. | "Each handle and arm is an adjustable semantics node ('Left handle, 8.56 centimetres') with increase/decrease actions mapped to the nudge step." |

Cross-app findings that require edits here: UX-01 (14 rows → 4), UX-02, UX-07 (announce band 0.5°), UX-11 (Hold).

### Declined to judge
- Android density MethodChannel and the calibration backup exclusion → software-engineer / software-architect.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: magnifier · round 1
Spec: specs/magnifier.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-23 | major | §4 F4, F9; §6.1–6.2 | In the frozen and photo views, zoom is pinch-only and panning is drag-only: no tap alternative (D30). This app's users (older adults, low vision, often with a tremor) are the ones who most need one. | "In frozen and photo views, Zoom −/+ act on the image, and a 'Move' `NudgePad` (four labelled arrows, ≥56 dp) pans by 20% of the view per tap; double-tap zooms 2× at that point. Screen readers get scroll actions. AC: with no gestures, the fixture's bottom-right corner can be reached and read at 4×." |
| UX-24 | minor | §4 F6, F14 | "Default filter" duplicates F6's "last filter remembered", and "Remember zoom" is a setting almost nobody changes (D15). | Cut both settings: the last zoom and filter are always remembered. |
| UX-25 | minor | §4 F15 | "Or on returning from Settings" lands the user on the live view, which the same line forbids. | "The card shows only on the photo view after a photo closes; otherwise magnifier shows no unrequested card." |

Cross-app findings that require edits here: UX-01 (14 rows → 2).

### Declined to judge
- Quick Settings tile implementation → software-engineer.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: qr · round 1
Spec: specs/qr.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-26 | blocker | §2 path, §6 Scan states, §7 camera row, Q1 | The system camera dialog appears on first launch before the user taps anything. That breaks D01 (no permission dialog in front of the tool), ANTI 12 and 21, and PLATFORM §7.3 step 1 ("Nothing is asked at launch"). It's also inconsistent with magnifier, tuner and sound-meter, which ask on a "Start" tap. | §6 Scan, state "Permission not asked yet": "The preview area shows `PermissionCard` 'Scan codes with your camera' + primary 'Start scanning'; 'Scan a photo' and 'Make a code' stay visible. The tap shows the system dialog; granted → live; later cold launches open live." Change Q1's recommendation to the button. AC in F12: "fresh install → no system dialog until 'Start scanning' is tapped." |
| UX-27 | major | §4 F15, §6 History | F15 says a fresh install shows "no history tab content beyond an explanation"; §6 and Q2 say the tab is hidden while history is off. The "Delete existing history?" dialog has no button wording, and it's unstated what happens to kept history while off. | "History off: no History tab. Turning it on adds the tab. Turning it off asks 'Delete your 42 saved scans?' with 'Delete scans' / 'Keep scans'; kept scans stay hidden until history is turned on again." Rewrite F15's AC to match. |
| UX-28 | minor | §4 F2, §6 Result sheet | When the sheet opens on a scan, screen-reader focus and announcement aren't specified. | "On open, announce 'QR code found: Link, example dot com' and move focus to the sheet title; closing returns focus to the scanner area." |

Cross-app findings that require edits here: UX-01 (14 rows → 2), UX-02 (no card on Scan), UX-04 (drop Vibrate), UX-05 (Create type picker becomes a list or choice row, not a 5-segment control).

### Declined to judge
- `UrlInspector` rules and punycode handling → security-expert.
- Native Wi-Fi/contact/event intents → software-engineer.

### Questions for the maintainer
- None beyond UX-26's change to Q1.

Verdict: reject

---

## UX review: sound-meter · round 1
Spec: specs/sound-meter.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-29 | minor | §4 F9, F8 | The "Phone estimate, not a certified meter" note is a closable tip. Once closed, the screen and the exported CSV (often sent to a landlord or council) only say "Default calibration". | "The unit line always reads e.g. 'dB(A) · fast · phone estimate'; the CSV gets a column `note` = 'phone estimate, not a certified measurement' on the first data row." |
| UX-30 | minor | §4 F8 | Metadata header lines above the CSV header row break spreadsheet import for people opening the file in Excel or Sheets. | "Row 1 is the column header; weighting, response, offset and start time are columns filled on every row (or on the first row only)." |

Cross-app findings that require edits here: UX-01 (14 rows → 4), UX-07 (on-request reading undefined today), UX-10 (no haptics), UX-11 (Hold).

### Declined to judge
- A/C filter tolerances and default offset math → software-engineer.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: interval-timer · round 1
Spec: specs/interval-timer.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-31 | minor | §4 F23 | `Haptics.warning()` at every phase change uses the "warning" pattern for a routine event (D19: match meaning). | "Phase change uses `Haptics.tick()`; workout end uses `success()`." |
| UX-32 | minor | §4 F12 | Covers "no TTS engine" but not "engine present, no voice for the app language", which would speak Portuguese words with an English voice. | "If `SpeechRenderer.availability(locale)` lacks the app language, the Voice row reads 'No Portuguese voice on this phone. Beeps will play.' and voice cues stay off." |

Cross-app findings that require edits here: UX-01 (~23 rows → 6), UX-04 (drop Vibrate on phase change).

### Declined to judge
- iOS background-audio review risk and per-cue ducking → critic / software-engineer.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: focus-timer · round 1
Spec: specs/focus-timer.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-33 | major | §4 F11 AC | The AC hard-codes "Monday-first in pt/es". Brazilian locale data (CLDR) starts the week on Sunday, as habits F15 correctly says; the AC would force a wrong default for this app's largest audience (D03). | "Week starts on the device region's first day (CLDR via `intl`). AC: pt-BR Sunday, pt-PT Monday, es-ES Monday, es-MX Sunday, en-US Sunday, en-GB Monday." |
| UX-34 | minor | §6 Timer | Changing the length of the next block needs Settings → Focus → picker (3 taps), though "a 50-minute block now" is common. | "When stopped, tapping the readout opens a `DurationPicker` for the selected phase; the value saves to the setting." |

Cross-app findings that require edits here: UX-01 (~21 rows → 7), UX-03 (Settings out of the nav bar), UX-04 (rename to "Vibrate with block alerts"), UX-05 (3-segment control must wrap).

### Declined to judge
- `USE_EXACT_ALARM` declaration → critic / maintainer Q5.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: metronome · round 1
Spec: specs/metronome.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-35 | minor | §4 F5, F9 | Accent states and the current beat are told apart by size and colour only (D30). | "Accent = large filled dot with a bar above, normal = filled, soft = small filled, mute = hollow ring; current beat = ring outline plus scale. Semantics 'Beat 3 of 4, muted'." |

Cross-app findings that require edits here: UX-01 (~18 rows → 6), UX-03 (nav = Metronome · Songs).

### Declined to judge
- Scheduling accuracy and the SoLoud voice limit → software-engineer.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: tuner · round 1
Spec: specs/tuner.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-36 | major | §4 F8 | The reference tone plays only on long-press of a string or note: a hidden gesture with no tap alternative (D30). | "A visible 'Play reference' button (speaker icon + label) sits beside the string row and the chromatic note; it plays the selected string's pitch until tapped again. Long-press stays as a shortcut; screen readers get a custom action 'Play A2'." |
| UX-37 | major | §4 F10 vs F16 | With a screen reader on, F16's live region (1 update/s) and F10's announcements (every 1.5 s) both speak, so users hear overlapping, doubled speech while tuning. | "When Eyes-free mode is on, the readout is not a live region and only F10's announcements speak. When it's off, the readout is a plain focusable value read on focus (UX-07); no live region at all." |
| UX-38 | minor | §4 F6, §6 custom editor | pt speakers distinguish "violão" (acoustic) from "guitarra" (electric), both tuned the same; the custom editor proposes a `SegmentedControl` for 12 note names. | "pt picker label 'Violão / guitarra'; note pickers use a `Stepper` (semitone −/+) with the note name as text." |

Cross-app findings that require edits here: UX-01 (~18 rows → 7), UX-05, UX-07.

### Declined to judge
- MPM detector parameters → software-engineer.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: white-noise · round 1
Spec: specs/white-noise.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-39 | minor | §6 Sounds, §2 path | Tile behaviour while stopped vs playing isn't stated, and a fresh install has no mix, so the first play needs a pick plus Play (D02 target 0). | "While playing, toggling a tile adds or removes it live (150 ms fade). While stopped, toggling only selects. First launch preselects the starter mix 'Deep brown noise', so Play works in one tap." |
| UX-40 | minor | §4 F8, §6 Settings | Fade length is set both in the timer sheet and in Settings (two homes for one value, D15). | Keep fade length in the timer sheet only. |

Cross-app findings that require edits here: UX-01, UX-03 (nav = Sounds · Mixes), UX-05 (timer presets as wrapping chips).

### Declined to judge
- Sound licensing (CC-BY) → critic / maintainer Q1.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: voice-recorder · round 1
Spec: specs/voice-recorder.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-41 | minor | §6 Trim | The "Replace original" confirm uses "Cancel" as the safe button (ANTI 11). | Buttons: "Replace original" / "Keep original". |
| UX-42 | minor | §4 F21, §7 | §7 adds a Settings row "Show recording controls in notifications"; F21 and §6 don't list it. | Add it to F21 and §6 Settings as "Recording controls in notifications". |

Cross-app findings that require edits here: UX-01 (15 rows → 5), UX-02 (idle hook missing; recording is the clearest mid-task case), UX-07 (on-request timer reading), UX-08 (restored rows without files).

### Declined to judge
- Crash-safe ADTS pipeline and playback engine choice → software-engineer.
- Microphone FGS declaration → critic.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: image-resizer · round 1
Spec: specs/image-resizer.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-43 | major | §4 F10 | "Save as files" for a batch is undefined ("one dialog per file is avoided by Share → Files"); `FileSaver` saves one file, so 50 photos means 50 dialogs or a dead end. | "One file: system save dialog. Several files: one folder picker (Android `ACTION_OPEN_DOCUMENT_TREE`, iOS folder picker) and all files written there, with progress. Add `FileSaver.saveAllTo(List<ShareFile>)` to `serenity_files`." |
| UX-44 | minor | §6 Result, §7 | Leaving Result deletes outputs; a back press after a long batch throws the work away. | "Back from Result returns to Edit with outputs kept; outputs are deleted on Start over, on a new pick, or per UX-09." |
| UX-45 | minor | §6 Edit | About 10 controls on one screen; crowded at 320 dp and 2× text. | "Format and quality sit under one row 'More options · JPEG · 85%' that expands in place." |
| UX-46 | minor | §4 F5 | Zoom to 100% is pinch-only (D30). | Add a "100%" toggle button on the preview. |

Cross-app findings that require edits here: UX-01 (14 rows → 2), UX-02, UX-09.

### Declined to judge
- Lossless strip correctness across vendors → software-engineer / security-expert.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: habits · round 1
Spec: specs/habits.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-47 | major | §6.1 Today, F4 | Each row holds an icon, name, schedule hint and 7 day cells. At 320 dp with 2× text, names truncate or cells drop below 48 dp (D26, D28). | "Width ≥ 400 dp and text ≤ 1.3×: one line. Otherwise two lines: name and hint on top, the 7 cells below at ≥48 dp each; below 7 × 56 dp available, show today plus the previous 2 days and a 'Week' button that opens the detail. Goldens at 320 dp × 2.0." |
| UX-48 | minor | §4 F4, F5, F14 | Rest day and note on a yes/no habit are reachable by long-press, or by detail → heatmap → day (3 taps, unstated). | "Each day cell has semantics custom actions 'Mark as rest day' and 'Add note'; Help names the tap path (habit → day in the calendar)." |
| UX-49 | minor | §7 | Lock-screen visibility defaults to public; habit names can be private ("No drinking", "Therapy exercises"). | "Default: names hidden on the lock screen (public version 'Habit reminder'); switch 'Show habit names on the lock screen'." |

Cross-app findings that require edits here: UX-01, UX-02, UX-03 (Settings out of the overflow menu).

### Declined to judge
- Background isolate writes → software-engineer.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: steps · round 1
Spec: specs/steps.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-50 | minor | §7, §6.1 first run | One "Start counting" tap shows two system dialogs back to back (activity recognition, then notifications); voice-recorder avoids exactly this. | Keep both (the FGS needs the notification), but the first-run line names both: "Android will ask to count your steps and to show a small counting notification." |

Cross-app findings that require edits here: UX-01, UX-02, UX-07, UX-10.

### Declined to judge
- `health` FGS and boot receiver policy → critic / software-architect.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: water · round 1
Spec: specs/water.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-51 | major | §8.4, §9 risk 5 | On iOS, a 30-minute window uses the 60-notification budget in about 2 days; if the app isn't opened, reminders stop silently. The job is "be reminded", and Help is the only warning. | Reuse meds F18: "The last notification in the horizon reads 'Reminders pause after this one. Open Water or log a drink to keep them coming.' The Reminders screen shows 'Scheduled until Thu 21:00'." AC with budget 60 and 25/day. |
| UX-52 | minor | §6.1, Q1 | Q1 says the goal is editable from the first screen, but Today has no goal control. | "Tapping 'of 2,000 ml' (a labelled button 'Change goal') opens the goal sheet." |

Cross-app findings that require edits here: UX-01, UX-02, UX-05 (cup chips wrap).

### Declined to judge
- Play Health declaration category → critic.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: bill-split · round 1
Spec: specs/bill-split.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-53 | major | §6.8 Import preview (MVP) | "Replace my copy" overwrites local expenses irreversibly, with no Undo or consequence named (D21). | "MVP keeps the 1.0 Undo: a snapshot of the group's rows is kept and a toast 'Replaced Rio' with Undo follows. The button names the loss when there is one: 'Replace my copy (2 local expenses will be lost)'." |
| UX-54 | minor | §4 F1, §6.2 | Tip chips (0–20%) and the tax field are the same in every locale; tipping customs differ (D32 locale content). | "Per-locale defaults: en-US chips 15/18/20/25, default 18, tax shown; pt-BR chips 0/10/12/15, default 10, tax hidden behind 'Add tax'; es chips 0/5/10/15, default 10, tax hidden. Help: 'Check whether service is already on the bill.'" |
| UX-55 | minor | §4 F3 | The leftover cent goes to members by order without saying so, which invites "why do I pay more?". | "When a split leaves a remainder, the expense shows 'Ana pays 1 cent more (rounding)'." |

Cross-app findings that require edits here: UX-01, UX-02, UX-03 (Settings out of overflow), UX-05 (tip chips wrap).

### Declined to judge
- Group code decoder limits and fuzzing → security-expert.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: pdf-tools · round 1
Spec: specs/pdf-tools.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-56 | minor | §6 Page grid bottom bar | With a selection, five labelled actions (Rotate left, Rotate right, Move, Extract, Delete) don't fit at 320 dp with pt/es labels. | "Show Rotate (one button cycling right; left in its menu), Move, Delete; Extract goes under 'More'." |

Cross-app findings that require edits here: UX-01, UX-02, UX-09 (workspace lost after a kill during Share or Save).

### Declined to judge
- Vector stamping via PDFium and memory on 150 MB files → software-engineer.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: meds · round 1
Spec: specs/meds.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-57 | major | §6.1 banners, §6.10, F7 | After notifications or exact alarms are denied, Today shows a banner that can't be dismissed, with a "Fix"/"Turn on" button, forever. That is repeated pressure after a denial (ANTI 22), including for people who deliberately use meds as a log only. | "Banners are dismissible. After dismissal the always-visible 'Next reminder' line carries the fact ('Reminders are off' / 'Reminders may be a few minutes late'), and tapping it opens the Reminder health check where the fix lives." |
| UX-58 | minor | §4 F5 | The notification's "Taken" logs every medicine in the slot; someone who took only one of two can't say so without opening the app. | "Label 'Taken (2)' via ICU plural; slots with more than one medicine add a foreground action 'Choose…' that opens the dose sheet." |
| UX-59 | minor | §6.2 vs §7 | §6.2 asks for exact alarms through an inline card the user taps; §7 says "right after notifications, on the first save" (back-to-back flows). | Use §6.2's inline card; fix §7's "When asked" cell to "Inline card after the first save; the user taps 'Allow exact reminders'". |

Cross-app findings that require edits here: UX-01, UX-02 (PLATFORM Q2: no unrequested card).

### Declined to judge
- App Store 5.1.1(ix), health declaration → critic.
- App lock and recents hiding → security-expert.

### Questions for the maintainer
- None beyond PLATFORM Q2.

Verdict: approve with changes

---

## UX review: doc-scanner · round 1
Spec: specs/doc-scanner.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-60 | blocker | §2 path, §6 Camera, §7 camera row, Q1 | Same as qr UX-26: the camera dialog appears on first launch with no user tap (D01, ANTI 12, 21, PLATFORM §7.3). | "The camera area shows `PermissionCard` 'Scan paper with your camera' + primary 'Start scanning', with 'Import photos' visible; the tap shows the dialog; later launches open live." Change Q1's recommendation. |
| UX-61 | minor | §4 F18 | Turning off "Keep original photos" says originals are deleted, but not whether existing ones go too or how to keep them. | "Turning it off applies to new pages. If saved scans hold originals, ask 'Delete originals of 38 pages (frees 72 MB)?' with 'Delete originals' / 'Keep them'." |

Cross-app findings that require edits here: UX-01 (16 rows → 4), UX-08 (restored scans without images).

### Declined to judge
- Pure-Dart edge detector quality and speed → software-engineer.

### Questions for the maintainer
- None beyond UX-60's change to Q1.

Verdict: reject
