# UX review, round 4 (final): PLATFORM.md and the 20 app specs

Reviewer: ux-expert (`agents/ux-expert.md`), final-round rules from `agents/README.md`: only my open findings and
anything the latest fixes broke in my lane; no new minors; anything I still can't approve becomes a question for the
maintainer.

Inputs: `reviews/round3/ux-expert.md`, `reviews/round3/resolution.md`, `specs/interval-timer.md` (F21, §8.1
`CuePlanner`/`WorkoutSession`, R4, INT-4, INT-10), and `specs/PLATFORM.md` §2.3 core, §5 W7, and PLT-39b. Each fix was
checked against the spec text, not only the resolution log.

## Summary

| Spec | Open from round 3 | Status | New | Verdict |
| --- | --- | --- | --- | --- |
| interval-timer | UX-63 | resolved | none | approve |
| PLATFORM | plural-label note (PLT-39b) | resolved | none | approve |
| units, compass, level, magnifier, qr, sound-meter, focus-timer, metronome, tuner, white-noise, voice-recorder, image-resizer, habits, steps, water, bill-split, pdf-tools, meds, doc-scanner | none | round-3 fixes touching them (pdf-tools §8.7 / PDF-E0 / Q5 tree-shake baseline wording; PLT-39b plural labels used by voice-recorder, doc-scanner, habits, bill-split, meds) change no screen, state or flow; the plural change improves pt/es copy | none | approve |

Open blockers: 0. Open majors: 0. Questions for the maintainer: 0.

---

## UX review: interval-timer · round 4
Spec: specs/interval-timer.md (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| UX-63 | resolved | F21 now keys the live region off whether a phrase will *actually* play: `CuePlanner` takes `VoiceStatus` (availability, rendered phrase ids, `cancelled`) and returns `CuePlan(cues, boundaries)`; `BoundaryMark.voiceSpoken` is true only with Voice cues on, `available`, volume > 0%, render not cancelled and that boundary's phrase rendered. Re-planned on start, resume and any cue-settings change, so a mid-run volume change to 0% flips the flag at the next boundary. `WorkoutSession` publishes the mark at each segment change and the VM sets the flag to its inverse (§8.1). R4 says failed phrases leave their boundaries unvoiced. AC adds tests 4–6 (volume 0%, render cancelled, only "Rest" fails), run in INT-10 with tests 1–2; INT-4 keeps tests 2–3. All three silent cases from round 3 are covered; the "exactly one mechanism, never zero, never two" rule now holds by construction. |

### Fix side effects checked
- One mechanism per boundary is still true in every path: voiced → plain label (no double speak, UX-62 stays fixed);
  unvoiced → live region at segment change only (no per-second chatter). The readout is still never a live region.
- The sounds-off path (§5, no `AudibleSession`) still gets announcements, because volume 0% marks every boundary unvoiced.

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## UX review: PLATFORM · round 4
Spec: specs/PLATFORM.md (+ the 20 app specs for cross-app effects)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| Plural-label note (PLT-39b, round 3 "declined to judge") | resolved | §5 W7 and PLT-39b: `RecentlyDeletedLabels.deletedDaysAgo` is `String Function(int days)` ("Deleted today" / "Deleted 1 day ago" / "Deleted 3 days ago") and `MissingMediaLabels.groupTitle` is `String Function(int count)`; fixed texts stay `String`. §2.3: core builds both from ICU plural messages in `CoreLocalizations`. PLT-39b done-when adds plural tests for 0, 1, 2 and 5 in en, pt and es against the ARB messages. That covers D32 for the shared Recently deleted / Not on this phone UI in all five apps that use it. |

### Fix side effects checked
- SEC-31 (`kit-ancestry`), SE-116 (desugaring), SE-117 (pbxproj check-only), SE-118 (`native-deps.lock`), SE-119
  (tree-shake baseline), ARC-74 (`when` entries), the `native-probe/` app and the merge-ref diagram are CI, build and
  supply-chain changes; nothing a user sees.
- Play Billing fallback (PLT-13b): the exclude path requires a test purchase to still complete on the internal track,
  so the supporter prompt's buy button can't silently break; prompt copy, guards and price display are unchanged.

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict: approve

---

## The other 19 app specs · round 4
Specs: units, compass, level, magnifier, qr, sound-meter, focus-timer, metronome, tuner, white-noise, voice-recorder,
image-resizer, habits, steps, water, bill-split, pdf-tools, meds, doc-scanner (+ specs/PLATFORM.md)

### Findings
No findings.

### Previous findings
| id | status | note |
| --- | --- | --- |
| (none open) | — | No UX ids were open after round 3. Round-3 edits touching these specs: pdf-tools §8.7 items 4–5, PDF-E0 and Q5 (tree-shake baseline wording; no screen, state or copy change), and the PLT-39b plural labels that voice-recorder, doc-scanner, habits, bill-split and meds consume through `RecentlyDeletedSection` (better pt/es copy, same layout and actions). No regressions. |

### Declined to judge
- None.

### Questions for the maintainer
- None.

Verdict (each): approve

---

## Final verdicts (all 21 specs)

| Spec | Verdict |
| --- | --- |
| PLATFORM | approve |
| units | approve |
| compass | approve |
| level | approve |
| magnifier | approve |
| qr | approve |
| sound-meter | approve |
| focus-timer | approve |
| interval-timer | approve |
| metronome | approve |
| tuner | approve |
| white-noise | approve |
| voice-recorder | approve |
| image-resizer | approve |
| habits | approve |
| steps | approve |
| water | approve |
| bill-split | approve |
| pdf-tools | approve |
| meds | approve |
| doc-scanner | approve |
