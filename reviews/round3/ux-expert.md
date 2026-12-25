# UX review, round 3: PLATFORM.md and the 20 app specs

Reviewer: ux-expert (`agents/ux-expert.md`), round-3 rules from `agents/README.md`: only my open findings and
anything the round-2 fixes broke in my lane; no new minors.

Inputs: `reviews/round2/ux-expert.md`, `reviews/round2/resolution.md`, `specs/interval-timer.md` (current),
and the round-2 fix sites in `specs/PLATFORM.md` (change log "round-2 review fixes", §2.3, §5 W7, §7.9, PLT-39b),
`specs/pdf-tools.md` §8.7, `specs/units.md` §10, `specs/focus-timer.md` §8.1. Each fix was checked against the
spec text, not only the log.

## Summary

| Spec | Open from round 2 | Status | New | Verdict |
| --- | --- | --- | --- | --- |
| interval-timer | UX-62 | resolved | **UX-63 major** (caused by the UX-62 fix) | approve with changes |
| PLATFORM + cross-app | none | ARC-73 / SEC-29 / SEC-30 / SE-113 / SE-114 / ARC-72 checked: no UX side effect | none | approve |
| units, compass, level, magnifier, qr, sound-meter, focus-timer, metronome, tuner, white-noise, voice-recorder, image-resizer, habits, steps, water, bill-split, pdf-tools, meds, doc-scanner | none | round-2 edits touching them (SE-115 units §10, SE-61 focus-timer rename, SEC-29 pdf-tools §8.7, ARC-73 Recently deleted seam) are build/CI/naming only; user-facing behaviour unchanged | none | approve |

Open blockers: 0. Open majors: 1 (UX-63, interval-timer).

---

## UX review: interval-timer · round 3
Spec: specs/interval-timer.md (+ specs/PLATFORM.md)

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-63 | major | §4 F21 (with F9, F12, §5, §8.1 WorkoutSession) | Caused by the UX-62 fix. F21 keys the live region off the Voice cues **setting**, but there are three ways the setting is on and no voice actually speaks: (a) cue volume 0% = sounds off (F9, §5); (b) the user taps Cancel while phrases render, so the run "starts with beeps only" (F12); (c) a single phrase failed to render and "falls back to beeps" (R4). In each case the phase label has no live region **and** no voice cue, so a TalkBack/VoiceOver user gets no phase announcement at all: for (a) and (b) for the whole workout. (a) is a likely setup for a screen-reader user who wants TalkBack, not app beeps (D29; PLATFORM §5 spoken values: a value is announced by exactly one mechanism, not zero). | Replace F21's condition with the effective one: "The phase label is a live region for a boundary unless a voice phrase will actually play at that boundary. `CuePlanner` marks each boundary `voiceSpoken: true` only when Voice cues is on, `availability` = `available`, cue volume > 0%, rendering finished (not cancelled), and that boundary's phrase rendered; `WorkoutSession` sets the label's live-region flag from that mark at each segment change." Add to F21's AC: "(4) with a screen reader, Voice cues on and cue volume 0%, the phase label has the live-region flag; (5) with Voice cues on and render cancelled (Cancel → beeps only), it has the flag; (6) with a `FakeSpeechRenderer` that fails the 'Rest' phrase only, the label has the flag at rest boundaries and not at work boundaries." Run (4)–(6) in INT-10 next to tests 1–2. |

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-62 | resolved | F21 now uses one mechanism per boundary (voice on → plain focusable label; voice off / `noEngine` / `noVoiceForLocale` → polite live region at segment change only); readout never a live region; focus reads "12 seconds left in Work, round 3 of 8"; 3 a11y tests split across INT-4 and INT-10. The double-speak is gone; the silent gap it left is UX-63. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve with changes

---

## UX review: PLATFORM and cross-app · round 3
Spec: specs/PLATFORM.md (+ the 20 app specs for cross-app effects)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| (none open) | — | Round-2 fixes checked for UX side effects. ARC-73: `RecentlyDeletedList` / `MissingMediaGroup` keep the same user-facing behaviour (rows "Deleted 3 days ago", Restore per row, "Delete now" with confirm, empty state; "Not on this phone (N)", explanation, "Remove from list"); goldens + a11y stay in PLT-39b; only the seam moved. SEC-29, SEC-30, SE-113, SE-114, ARC-72: CI, supply-chain and repo plumbing, nothing a user sees. |

### Declined to judge
- `RecentlyDeletedLabels` / `MissingMediaLabels` shape (ARC-73) → software-architect / software-engineer: the labels "Deleted N days ago" and "Not on this phone (N)" need ICU plural forms in pt and es (D32), so they should be `String Function(int)` members, not plain strings. Not a new UX finding; noted so the type is built right in PLT-39b.

### Questions for the maintainer
- None.

Verdict: approve

---

## The other 19 app specs · round 3
Specs: units, compass, level, magnifier, qr, sound-meter, focus-timer, metronome, tuner, white-noise, voice-recorder,
image-resizer, habits, steps, water, bill-split, pdf-tools, meds, doc-scanner (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| (none open) | — | All UX ids for these specs were resolved in round 2. Round-2 edits that touch them: units §10 (PLT-11 before UNT-3/UNT-11, build order only), focus-timer §8.1/FOC-3 (`FocusRun` rename, internal), pdf-tools §8.7/Q5 (CI claim wording; no new screen, state or copy), and the ARC-73 seam for voice-recorder, doc-scanner, habits, bill-split and meds (same Recently deleted UI). No UX regressions. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict (each): approve
