# DELIGHT.md: what makes our apps excellent

Every app passes every item before a release. Mark each item ✅ in the release PR, or N/A with a one-line reason.
Items are checked by hand, or in CI where noted. Reference devices are the maintainer's own phones
([DECISIONS.md](DECISIONS.md), 2026-12-26). Rows that need a real device are **protocol** rows: the maintainer runs
them on the test APK from the app's `docs/device-protocol.md` whenever he chooses, and the release PR marks them
"protocol". They never hold up store-ready, except rows an app spec marks as release gates.

> Delight comes from usability, not decoration. "A product can be delightful only if it is usable": get
> function, reliability and usability right first, and add flourish last.
> ([NN/G, Theory of User Delight](https://www.nngroup.com/articles/theory-user-delight/))

Thresholds marked *(proposed)* are our own choices, not platform rules, and are on the maintainer's decision list.

## 1. First launch and time to value
Why: onboarding should be "fast, fun, and optional", with defaults so people can start right away
([Apple HIG Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding)).
"Avoid creating app onboarding whenever possible" ([NN/G](https://www.nngroup.com/articles/mobile-app-onboarding/)).

- [ ] **D01** First launch opens straight on the working tool. No onboarding carousel, sign-up, permission dialog or "what's new" screen in front of it.
- [ ] **D02** The core task takes ≤2 taps from a cold launch. Target: 0, the main screen *is* the tool.
- [ ] **D03** Defaults come from the device: language, measurement system, decimal separator, 12/24 h clock, first day of week. No setup needed.
- [ ] **D04** Tips appear next to the control they explain, close in one tap, never return once closed, and can be found again in Settings → Help.
- [ ] **D05** Only the native launch screen. No branded splash, no artificial delay.

## 2. Speed and responsiveness
Why: respond within 400 ms to keep people in flow ([Doherty threshold](https://lawsofux.com/doherty-threshold/)).
Android vitals flags cold start ≥5 s, warm ≥2 s, hot ≥1.5 s ([Android vitals](https://developer.android.com/google/play/vitals/launch-time));
our bar is stricter. Flutter's frame budget is 16 ms at 60 Hz ([Flutter perf](https://docs.flutter.dev/perf/best-practices)).

- [ ] **D06** Cold start to first usable frame ≤1.0 s on the maintainer's phones (release build, median of 5) *(proposed)*. Hard fail above 2 s. Protocol row: every app's device protocol has a cold-start row, logged in `docs/perf.md`.
- [ ] **D07** Resume from background ≤500 ms, with the exact previous state (screen, input, scroll).
- [ ] **D08** Every tap shows visual feedback within 100 ms. Results appear within 400 ms, or a progress indicator shows.
- [ ] **D09** In the scripted core-flow profile, ≥99% of frames finish within 16 ms. Heavy work runs off the UI isolate. Long lists use lazy builders.
- [ ] **D10** Anything over 2 s shows real progress and can be cancelled.
- [ ] **D11** Android download per ABI ≤15 MB, iOS ≤25 MB *(proposed)*. Going over needs a line in `DECISIONS.md`.

## 3. Clarity and simplicity
Why: NN/G heuristics 2, 4, 6 and 8 ([10 heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/)); Hick's and Jakob's laws ([Laws of UX](https://lawsofux.com/)).

- [ ] **D12** Each screen has exactly one visually primary action. The app has ≤5 top-level destinations.
- [ ] **D13** Every icon-only control has a tooltip or long-press label and a screen-reader label.
- [ ] **D14** Copy is plain language in sentence case, with no jargon, reviewed against a style guide.
- [ ] **D15** Settings fit on one scrollable screen (≤12 items, grouped), and every setting has a working default.
- [ ] **D16** Input is forgiving: comma or dot decimals, pasted values with spaces or units, and the keyboard matches the field.

## 4. Feedback and microinteractions
Why: microinteractions "should always serve a purpose" and must not grab attention ([NN/G](https://www.nngroup.com/articles/microinteractions/)).
Haptics follow their documented meanings, sparingly, and can be turned off ([Apple HIG Haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics)).

- [ ] **D17** Every state change (copy, save, toggle, delete) gets a non-blocking confirmation (snackbar or inline check).
- [ ] **D18** Animations last 100–300 ms and each has a purpose. With Reduce Motion on, non-essential motion is off or becomes a fade.
- [ ] **D19** Haptics use system patterns only, matched to their meaning (selection, success, warning, error), fire only on discrete events, and have an on/off switch.
- [ ] **D20** Every result can be copied in one tap, and the copy is confirmed.

## 5. Forgiveness, undo and data safety
Why: NN/G heuristics 3, 5 and 9; "do go to great lengths to provide undo" ([NN/G confirmation dialogs](https://www.nngroup.com/articles/confirmation-dialog/));
errors next to the field, in plain words, keeping the input ([NN/G error messages](https://www.nngroup.com/articles/error-message-guidelines/)).

- [ ] **D21** Every destructive action has Undo (snackbar, ≥5 s). If it truly can't be undone, the confirm dialog uses specific verbs ("Delete 3 items" / "Keep").
- [ ] **D22** No data loss across rotation, backgrounding, process death ("Don't keep activities"), app update or low memory.
- [ ] **D23** Storage migrations are tested in CI from every released schema version to the current one.
- [ ] **D24** All user-created data exports to an open format (JSON or CSV) in ≤3 taps and imports back. It is in Android Auto Backup and iCloud backup, and restore is tested. **Large-media exception** (PLATFORM §7.4): voice recordings and scan page images are left out of Android Auto Backup, because its 25 MB quota per app would otherwise drop the app's whole backup; names and other metadata stay in, iOS backs up everything, and the app's Help points to Share / Save as file.
- [ ] **D25** Errors appear next to their cause, keep the user's input, and name a next step. Never "Something went wrong" alone.

## 6. Accessibility
Why: WCAG 2.2 target size and dragging alternatives ([W3C](https://www.w3.org/WAI/standards-guidelines/wcag/new-in-22/));
48×48 dp and contrast 4.5:1 / 3:1 ([Android](https://developer.android.com/guide/topics/ui/accessibility/apps));
44×44 pt, 200% text, no colour-only signals, Reduce Motion, no timed UI ([Apple HIG Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)).

- [ ] **D26** Touch targets ≥48×48 dp (Android) and ≥44×44 pt (iOS), with ≥8 dp between targets. CI: `androidTapTargetGuideline`, `iOSTapTargetGuideline`.
- [ ] **D27** Text contrast ≥4.5:1 (≥3:1 large or bold), essential non-text UI ≥3:1, in light and dark. CI: `textContrastGuideline`.
- [ ] **D28** At 200% system text, no essential text is clipped or overlaps and nothing needs sideways scrolling (goldens at 1.0× and 2.0×).
- [ ] **D29** The core flow works with TalkBack and VoiceOver: every control announces its purpose, focus order is logical, results are announced as live regions. CI: `labeledTapTargetGuideline`.
- [ ] **D30** Colour is never the only signal. Every gesture has a tap alternative. No essential information sits on a self-dismissing timer.

## 7. Localization
Why: pseudolocales catch hard-coded strings, concatenation, text growth and right-to-left bugs ([Android pseudolocales](https://developer.android.com/guide/topics/resources/pseudolocales)).

- [ ] **D31** No hard-coded user-facing strings and no concatenation. Plurals and genders use ICU messages in ARB files (CI lint).
- [ ] **D32** Numbers, dates, units and currency are formatted with the locale (`intl`), never by hand.
- [ ] **D33** Passes a pseudo-locale run: +40% text with no clipping, and a correct right-to-left mirror.
- [ ] **D34** Ships the 1.0 language set from `DECISIONS.md`. On Android 13+ the per-app language setting works.

## 8. Offline and reliability
Why: functional errors and crashes are the most common complaints ([Khalid et al.](https://swag.uwaterloo.ca/publications/what-do-mobile-app-users-complain-about.html)).

- [ ] **D35** 100% of features work in airplane mode. Only the store purchase sheet and store links need a network, and they explain themselves when offline.
- [ ] **D36** Unit tests cover the core logic, goldens cover the main screens (light, dark, 2× text, right-to-left), and an integration test of the core flow passes in CI.
- [ ] **D37** No known crash in the core flow (CI integration tests). Reviewing Play Console vitals and App Store Connect crash reports (system level, no SDK in the app) before each release is a maintainer protocol row.

## 9. Platform conventions
Why: users expect your app to work like the others they use ([Jakob's law](https://lawsofux.com/)).

- [ ] **D38** System back works everywhere: Android back and predictive back, iOS edge swipe.
- [ ] **D39** Uses the system share sheet, text selection, keyboards and pickers. No custom replacements.
- [ ] **D40** Edge to edge with correct safe areas, checked at 320 dp and ≥840 dp wide and in landscape.

## 10. Polish details
Why: "users remember the bad more than the good" ([NN/G](https://www.nngroup.com/articles/theory-user-delight/)).

- [ ] **D41** Follows the system light or dark theme by default, with a manual override. Every screen is checked in both.
- [ ] **D42** Every screen has designed empty, loading and error states. An empty state gives one sentence and one action.
- [ ] **D43** Icons: Android adaptive and themed (monochrome); iOS light, dark and tinted.
- [ ] **D44** About shows the version, Apache-2.0 licence, source link, open-source licences, and "This app collects no data."

## 11. Respect for attention
Why: unrequested overlays "aggravate your true audience" ([NN/G](https://www.nngroup.com/articles/overuse-of-overlays/)); don't ask at first launch or mid-task ([Apple HIG Ratings](https://developer.apple.com/design/human-interface-guidelines/ratings-and-reviews)).

- [ ] **D45** No unrequested interruption in the first session. At most one unrequested message over the app's life (the supporter prompt).
- [ ] **D46** Fully usable with notifications denied. Notifications fire only for things the user set up.
