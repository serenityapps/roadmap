# UX review, round 2: PLATFORM.md and the 20 app specs

Reviewer: ux-expert (`agents/ux-expert.md`), re-review rules from `agents/README.md` (round 2: earlier ids marked
resolved / not resolved / dispute accepted; no new minors; new blockers or majors only where the changes caused
them or one was clearly missed).

Inputs: `reviews/round1/ux-expert.md`; `reviews/round1/resolution-PLATFORM.md`, `resolution-PLATFORM-3b.md`,
`resolution-sensors.md`, `resolution-audio.md`, `resolution-camera.md`, `resolution-data.md`;
`reviews/round1/DECISIONS-round1.md`; `specs/PLATFORM.md` (draft v3b) and the 20 app specs (draft v2). Every
"fixed" claim below was checked against the spec text, not only the log.

No UX finding was disputed by the authors, so there are no disputes to rule on.

## Summary

| Spec | Round-1 ids (incl. cross-app ids that needed edits there) | Status | New | Verdict |
| --- | --- | --- | --- | --- |
| PLATFORM + cross-app | UX-01…UX-11, Q1–Q3 | all resolved; Q1–Q3 are PLATFORM §9 Q9–Q11 | none | approve |
| units | UX-12…17, UX-01, UX-07 | all resolved | none | approve |
| compass | UX-18…20, UX-01, 02, 07 | all resolved | none | approve |
| level | UX-21, 22, UX-01, 02, 07, 11 | all resolved | none | approve |
| magnifier | UX-23…25, UX-01 | all resolved | none | approve |
| qr | UX-26…28, UX-01, 02, 04, 05 | all resolved | none | approve |
| sound-meter | UX-29, 30, UX-01, 07, 10, 11 | all resolved | none | approve |
| interval-timer | UX-31, 32, UX-01, 04 | all resolved | **UX-62 major** (missed in round 1) | approve with changes |
| focus-timer | UX-33, 34, UX-01, 03, 04, 05 | all resolved | none | approve |
| metronome | UX-35, UX-01, 03 | all resolved | none | approve |
| tuner | UX-36…38, UX-01, 05, 07 | all resolved | none | approve |
| white-noise | UX-39, 40, UX-01, 03, 05 | all resolved | none | approve |
| voice-recorder | UX-41, 42, UX-01, 02, 07, 08 | all resolved | none | approve |
| image-resizer | UX-43…46, UX-01, 02, 09 | all resolved | none | approve |
| habits | UX-47…49, UX-01, 02, 03 | all resolved | none | approve |
| steps | UX-50, UX-01, 02, 07, 10 | all resolved | none | approve |
| water | UX-51, 52, UX-01, 02, 05 | all resolved | none | approve |
| bill-split | UX-53…55, UX-01, 02, 03, 05 | all resolved | none | approve |
| pdf-tools | UX-56, UX-01, 02, 09 | all resolved | none | approve |
| meds | UX-57…59, UX-01, 02 | all resolved | none | approve |
| doc-scanner | UX-60, 61, UX-01, 08 | all resolved | none | approve |

Open blockers: 0. Open majors: 1 (UX-62, interval-timer).

---

## UX review: PLATFORM and cross-app · round 2
Spec: specs/PLATFORM.md (+ all 20 app specs for the cross-app checks)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-01 | resolved | §2.3 Shell: 4 core rows (Haptics only with `haptics: true`), ≤8 app rows asserted in `SettingsScreen` (PLT-13a). Every app spec now lists only its app rows; totals checked: 6–11, all ≤12 (interval-timer 10 incl. 2 conditional sub-rows → 12 at most). |
| UX-02 | resolved | §7.5 (a)–(e), `SupportPromptSlot`, `supporter.card: false` (meds). All 20 specs state `isIdle` and slot; each matches or tightens the round-1 table. |
| UX-03 | resolved | §5 cross-app rule; focus-timer Timer · Stats, metronome Metronome · Songs, white-noise Sounds · Mixes; habits, bill-split and magnifier have no overflow menu. |
| UX-04 | resolved | §2.3 Device; qr and interval-timer Vibrate rows removed; focus-timer "Vibrate with block alerts", metronome "Vibrate on each beat" kept as features that are vibration. |
| UX-05 | resolved | §5 choices rule; qr Create, bill-split tips/split mode, white-noise presets, metronome beat unit/subdivision as wrapping chips; tuner editor uses a Stepper. |
| UX-06 | resolved | §5 undo-toast rule + §7.9 Recently deleted (30 days) in voice-recorder, doc-scanner, habits, bill-split, meds; no "5 s Undo" text left in any spec. |
| UX-07 | resolved | §5 spoken-values rule (`off`/`band`/`always`, trailing 2 s throttle, never live region + manual); each app names only its band or `settle`. |
| UX-08 | resolved | §7.4 + ds `MissingMediaGroup`; voice-recorder F22, doc-scanner F19. |
| UX-09 | resolved | core `WorkDir`/`WorkSession` (round 3b), "Continue where you left off?", 24 h after last change; image-resizer F18, pdf-tools F10. |
| UX-10 | resolved | `serenity.yaml haptics`; sound-meter, steps, white-noise, image-resizer, pdf-tools declare `false`. |
| UX-11 | resolved | `FreezeToggle` (§5, W2, PLT-19); level F6, sound-meter F12 use it. No stray `HoldButton`. |
| Q1 / Q2 / Q3 | resolved | Now PLATFORM §9 Q9, Q10, Q11 with the recommended answers; already the spec default, so builds don't wait. |

### Declined to judge
- Notification-action authentication defaults (meds F16, habits F16 widgets) → security-expert; the UX cost (unlock
  before "Taken" on a secure lock screen) is acceptable for medication and private habit names.

### Questions for the maintainer
- None new.

Verdict: approve

---

## UX review: units · round 2
Spec: specs/units.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-12 | resolved | F3 `UnitInputSplitter`: unit switch + "Converting from kilometres"; unmatched/ambiguous suffix → 'Read as 5 (ignored "kmh")'. |
| UX-13 | resolved | §6.1 `Wrap` ≤2 lines + "More (n)" sheet; vertical list at ≥1.5× text; UNT-11 golden. |
| UX-14 | resolved | F7 "Recents cleared" + Undo, switch stays off. |
| UX-15 | resolved | F8 + §6.1 long-press or ⋮ "More copy options". |
| UX-16 | resolved | §6.3 back clears search, second back leaves. |
| UX-17 | resolved | F9 symbol + separate name label, ICU plural rule; pt-BR / LatAm es in §1, F16. |
| UX-01 (app) | resolved | F14: 7 rows. |
| UX-07 (app) | resolved | F16 `always` mode, settle 500 ms, trailing throttle. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: compass · round 2
Spec: specs/compass.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-18 | resolved | F6 "Set bearing…" always visible (and long-press on Lock), 0–359 field, AC 247; §5 Qibla claim now backed. |
| UX-19 | resolved | F7 deviation on 5° bands, same 2 s limit. |
| UX-20 | resolved | F9 one ICU message per reference. |
| UX-01 (app) | resolved | F13: 7 rows. |
| UX-02 (app) | resolved | F14 slot below the action row, never over the dial; extra "navigating" guard. |
| UX-07 (app) | resolved | F7 band = 8-point cardinal; overflow "Announce heading" removed. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: level · round 2
Spec: specs/level.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-21 | resolved | F2 "Roof pitch (x/12)" listed last outside en-US; `intl` numbers; dual readouts one ICU message. |
| UX-22 | resolved | F7/F9 adjustable semantics nodes; LVL-7/LVL-9 semantics tests. |
| UX-01 (app) | resolved | F13: 9 rows (5 app rows; "Announce changes" added by the UX-07 standard, still ≤8 app rows). |
| UX-02 (app) | resolved | F14 Level tab only, below the action row. |
| UX-07 (app) | resolved | F15 band 0.5° on the larger axis. |
| UX-11 (app) | resolved | F6 `FreezeToggle`. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: magnifier · round 2
Spec: specs/magnifier.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-23 | resolved | F4/F9: Zoom −/+, `NudgePad` (≥56 dp, 20%/tap), double-tap 2×, scroll actions; no-gesture corner AC; `NudgePad` moved to W3. |
| UX-24 | resolved | Both settings cut; last zoom and filter always remembered. |
| UX-25 | resolved | F15 card only on the photo view after "Choose another photo" closes. |
| UX-01 (app) | resolved | F14: 6 rows. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: qr · round 2
Spec: specs/qr.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-26 | resolved | §2, §6 Scan "Permission not asked yet", §7, F12 AC (zero `request` calls after cold launch + 2 s); old Q1 closed. |
| UX-27 | resolved | F15 and §6 Settings consistent: no tab while off, "Delete your 42 saved scans?" / "Delete scans" / "Keep scans", kept scans hidden. |
| UX-28 | resolved | F2 polite announcement, focus to sheet title and back. |
| UX-01 (app) | resolved | F21: 6 rows. |
| UX-02 (app) | resolved | `isIdle` Create/History only, never on Scan or with a sheet open. |
| UX-04 (app) | resolved | F20 core Haptics only. |
| UX-05 (app) | resolved | Create type as wrapping chips. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: sound-meter · round 2
Spec: specs/sound-meter.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-29 | resolved | Unit line always ends "phone estimate"; CSV `note` on the first data row. |
| UX-30 | resolved | F8 header in row 1, constant metadata columns. |
| UX-01 (app) | resolved | F14: 7 rows, no Haptics row. |
| UX-07 (app) | resolved | F2 focus reading + Announce button; on-request mode stated. |
| UX-10 (app) | resolved | `haptics: false`. |
| UX-11 (app) | resolved | F12 `FreezeToggle`. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: interval-timer · round 2
Spec: specs/interval-timer.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-62 | major | §4 F12 vs F21 | Missed in round 1 (same class as tuner UX-37). With a screen reader on and Voice cues on, every phase boundary speaks twice at once: the F12 text-to-speech cue ("Rest", "Round 4 of 8") and F21's live-region announcement of the phase label read by TalkBack/VoiceOver, on top of the countdown beeps. A Tabata has 16+ boundaries, so a blind user hears overlapping speech throughout the workout (D29; PLATFORM §5 spoken-values rule: a value is never announced by two mechanisms). | F21 becomes: "Phase changes are announced by one mechanism only. Voice cues on → the phase label is a plain focusable node (no live region); the voice cue is the announcement. Voice cues off or unavailable → the phase label is a polite live region updated only at segment change. Focusing the time reads '12 seconds left in Work, round 3 of 8'." AC: "With a screen reader and voice cues on, the phase label node has no live-region flag; with voice cues off it has one and updates only at segment change." |

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-31 | resolved | F23 `tick()` per phase, `success()` at the end, foreground only. |
| UX-32 | resolved | F12 `noVoiceForLocale` copy; voice stays off, beeps continue. |
| UX-01 (app) | resolved | §6 Settings: 6 app rows, 10 rows (12 with the two conditional sub-rows). |
| UX-04 (app) | resolved | "Vibrate on phase change" removed; F23 follows core Haptics. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: focus-timer · round 2
Spec: specs/focus-timer.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-33 | resolved | F11 `RegionDefaults.firstWeekday`; AC pt-BR Sun, pt-PT Mon, es-ES Mon, es-MX Sun, en-US Sun, en-GB Mon. |
| UX-34 | resolved | F2 + Timer screen: tap readout when stopped → `DurationPicker`. |
| UX-01 (app) | resolved | 7 app rows (Durations and Auto-start as sheets). |
| UX-03 (app) | resolved | Timer · Stats; gear in the app bar. |
| UX-04 (app) | resolved | F15 "Vibrate with block alerts" (notification vibration only). |
| UX-05 (app) | resolved | Phase control states the radio-list fallback. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: metronome · round 2
Spec: specs/metronome.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-35 | resolved | F5 shapes (bar / filled / small / hollow ring), current beat ring + scale, semantics "Beat 3 of 4, muted". |
| UX-01 (app) | resolved | 6 app rows; default sound row cut. |
| UX-03 (app) | resolved | Metronome · Songs (single destination until MET-8). |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: tuner · round 2
Spec: specs/tuner.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-36 | resolved | F8 visible "Play reference" button; long-press kept; custom action "Play A2". |
| UX-37 | resolved | F16 no live region; F10 Eyes-free mode is the only thing that speaks on its own. |
| UX-38 | resolved | F6 "Violão / guitarra"; F12 semitone Stepper. |
| UX-01 (app) | resolved | 7 app rows, 11 in all. |
| UX-05 (app) | resolved | Note names in a 4-option sheet; editor Stepper. |
| UX-07 (app) | resolved | Band = note or 5-cent band; platform 2 s gap adopted. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: white-noise · round 2
Spec: specs/white-noise.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-39 | resolved | F4 live toggle while playing / select while stopped; F10 starter "Deep brown noise" preselected, Play in one tap. |
| UX-40 | resolved | F8 fade length only in the timer sheet. |
| UX-01 (app) | resolved | 2 app rows. |
| UX-03 (app) | resolved | Sounds · Mixes; gear on both. |
| UX-05 (app) | resolved | Timer presets as wrapping chips. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: voice-recorder · round 2
Spec: specs/voice-recorder.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-41 | resolved | F16 + §6 Trim "Replace original" / "Keep original". |
| UX-42 | resolved | F21, §6 Settings and §7 use "Recording controls in notifications". |
| UX-01 (app) | resolved | 5 app rows, 9 in all. |
| UX-02 (app) | resolved | `isIdle` excludes recording, paused-with-recording and playback; slot above the list. |
| UX-07 (app) | resolved | F3 `BigReadout` standard, no live region. |
| UX-08 (app) | resolved | F22 "Not on this phone (6)" + one-time tip. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: image-resizer · round 2
Spec: specs/image-resizer.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-43 | resolved | F10 one save dialog / one folder picker (`FileSaver.saveAllTo`, PLT-26) with progress. |
| UX-44 | resolved | §6 Result: Back returns to Edit with outputs kept. |
| UX-45 | resolved | §6 Edit "More options · JPEG · 85%" row. |
| UX-46 | resolved | F5 "100%" toggle. |
| UX-01 (app) | resolved | 2 app rows. |
| UX-02 (app) | resolved | Home after a completed Share/Save only. |
| UX-09 (app) | resolved | F18 `WorkDir` session restore. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: habits · round 2
Spec: specs/habits.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-47 | resolved | §6.1 row layout rule (≥400 dp and ≤1.3× → one line; else two lines; today + 2 days + "Week" when narrower); goldens 320 dp × 2.0. |
| UX-48 | resolved | F4 custom actions; Help names the tap path. |
| UX-49 | resolved | Names hidden on the lock screen by default; widgets use generic labels then. |
| UX-01 (app) | resolved | 3 app rows. |
| UX-02 (app) | resolved | `isIdle` + slot at the bottom of Today. |
| UX-03 (app) | resolved | Gear in the app bar; no overflow menu. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: steps · round 2
Spec: specs/steps.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-50 | resolved | §6.1 first-run line names both dialogs. |
| UX-01 (app) | resolved | 5 app rows, no Haptics row. |
| UX-02 (app) | resolved | Today ≥2 s, no sheet; slot below the hourly chart. |
| UX-07 (app) | resolved | F3 `BigReadout` focus reading + Announce button. |
| UX-10 (app) | resolved | `haptics: false`. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: water · round 2
Spec: specs/water.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-51 | resolved | F14 last-reminder text + "Scheduled until…", AC with budget 60 and 25/day; same pattern carried to habits F8 and meds F18. |
| UX-52 | resolved | F2 "Change goal" button on Today. |
| UX-01 (app) | resolved | 5 app rows. |
| UX-02 (app) | resolved | Slot below today's log. |
| UX-05 (app) | resolved | Cup chips wrap (golden). |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: bill-split · round 2
Spec: specs/bill-split.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-53 | resolved | §6.8 button names the loss (ICU plural) + "Replaced Rio" toast with Undo from a snapshot, in MVP. |
| UX-54 | resolved | §6.2 per-locale tip chips and tax visibility; F1 AC per locale. |
| UX-55 | resolved | F3 + §6.4 rounding line. |
| UX-01 (app) | resolved | 3 app rows. |
| UX-02 (app) | resolved | Slot below the groups list. |
| UX-03 (app) | resolved | Gear in the app bar; Import is a button on Home, no overflow. |
| UX-05 (app) | resolved | Tip chips and split mode as wrapping chips. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: pdf-tools · round 2
Spec: specs/pdf-tools.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-56 | resolved | F6 + §6 grid: Rotate (cycles right, left in its menu), Move, Delete, More (Extract); goldens 320 dp pt/es. |
| UX-01 (app) | resolved | 3 app rows. |
| UX-02 (app) | resolved | Home after a completed save; never in the workspace. |
| UX-09 (app) | resolved | F10 / §8.1 session restore, "Continue where you left off?". |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: meds · round 2
Spec: specs/meds.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-57 | resolved | F7, §6.1, §6.10: banners dismissible, once per state change; the Next-reminder line carries the fact and opens the health check. |
| UX-58 | resolved | F5 "Taken (2)" ICU plural + "Choose…" foreground action. |
| UX-59 | resolved | F7 and §7: inline "Allow exact reminders" card after the first save, never chained. |
| UX-01 (app) | resolved | 5 app rows. |
| UX-02 (app) | resolved | No unrequested card (`supporter.card: false`, PLATFORM Q10). |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: doc-scanner · round 2
Spec: specs/doc-scanner.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-60 | resolved | §2, §6 Camera, §7, F13 AC: `PermissionCard` + Start scanning, Import photos visible; old Q1 removed. |
| UX-61 | resolved | F18 "Delete originals of 38 pages (frees 72 MB)?" / "Delete originals" / "Keep them". |
| UX-01 (app) | resolved | 4 app rows, 8 in all. |
| UX-08 (app) | resolved | F19 "Not on this phone (6)" + one-time tip. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve
