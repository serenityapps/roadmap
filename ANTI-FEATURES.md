# ANTI-FEATURES.md: things our apps never do

Each rule is a hard no. CI enforces what it can; reviewers check the rest on every PR that touches UI,
purchases, permissions or dependencies.

## A. Money and purchases
1. **No ads of any kind**, including house ads and cross-promotion. "Too many ads" is the top ad complaint (45.5%). [Ad review study](https://ar5iv.arxiv.org/html/2008.12112)
2. **No subscriptions, free trials or recurring charges.** Hidden subscriptions and hard cancellation are core dark patterns. [FTC report](https://www.ftc.gov/news-events/news/press-releases/2022/09/ftc-report-shows-rise-sophisticated-dark-patterns-designed-trick-trap-consumers), [deceptive.design](https://deceptive.design/types/)
3. **No feature behind the supporter purchase.** Any perk is cosmetic and stated before buying. The promise is "free". [Apple guidelines](https://developer.apple.com/app-store/review/guidelines/)
4. **No pre-selected, default-focused or visually dominant purchase option.** Preselection and visual interference. [NN/G deceptive patterns](https://www.nngroup.com/articles/deceptive-patterns/)
5. **No hidden costs.** The local store price and the words "one-time" show before the store sheet opens. No virtual currency. [deceptive.design](https://deceptive.design/types/)
6. **No fake urgency or scarcity:** no countdowns, "today only" or "limited". [EU sweep](https://ec.europa.eu/commission/presscorner/api/files/document/print/en/ip_23_418/IP_23_418_EN.pdf)
7. **No social-proof counters** ("10,000 supporters!"). [deceptive.design](https://deceptive.design/types/)
8. **No feature taken away or newly paywalled in an update.** [Khalid et al.](https://swag.uwaterloo.ca/publications/what-do-mobile-app-users-complain-about.html)

## B. Prompts, nagging and wording
9. **No unrequested prompt shown more than once, ever.** [NN/G deceptive patterns](https://www.nngroup.com/articles/deceptive-patterns/)
10. **No confirmshaming.** Decline options read "No thanks" or "Not now", never guilt or self-blame. [NN/G shaming](https://www.nngroup.com/articles/shaming-users/)
11. **No trick wording:** no double negatives; buttons name the outcome ("Delete", not "OK"). [NN/G confirmation](https://www.nngroup.com/articles/confirmation-dialog/)
12. **No modal, sheet or interstitial at launch or before the first completed task.** [StoreKit: requesting reviews](https://developer.apple.com/documentation/storekit/requesting-app-store-reviews)
13. **No interruption mid-task:** never while typing, measuring, recording or while a timer runs. [Apple HIG Ratings](https://developer.apple.com/design/human-interface-guidelines/ratings-and-reviews)
14. **No review gating:** never "Do you like the app?" first, never routing unhappy users away from the store, never rewards for ratings. [Play in-app review](https://developer.android.com/guide/playcore/in-app-review), Apple 5.6.3
15. **No custom star-rating UI, and no system review API fired from a button.** Buttons open the store page. Apple 5.6.1 disallows custom review prompts; StoreKit says "avoid requesting a review as the result of a user action"; Google says the same for buttons.
16. **No hidden or tiny close.** Every dialog closes with back, Esc, a tap on the scrim, or a visible ≥48 dp / 44 pt control.
17. **No disguised promotions** styled as content, system alerts or notifications. [Play Deceptive Behavior](https://support.google.com/googleplay/android-developer/answer/17006354)
18. **No "rate or support to continue" gate.** [deceptive.design](https://deceptive.design/types/)

## C. Privacy and data
19. **No network requests from app code:** no analytics, crash, ads or attribution SDKs, no remote config. CI fails on HTTP client dependencies and checks the release permission list. Only the system store sheet and store links use the network (plus any app whose `serenity.yaml` declares a network feature). An app that sells the supporter purchase through Google Play (`serenity_billing`) carries Google's Play Billing Library, which needs `INTERNET` and sends its own diagnostics to Google; its Play listing says so instead of "no data tracking" (maintainer, 2026-12-27: "Keep billing, reword text"; kit ADR 0008). Our code still makes no request.
20. **No account, login, email or phone number**, required or offered.
21. **No permission asked before the user touches the feature that needs it**, and none for unused features. Prefer system pickers. [Android permissions](https://developer.android.com/training/permissions/requesting)
22. **No pressure after a permission is denied:** no full-screen block, no repeated rationale. "Open settings" appears only when the user taps that feature again.
23. **No data leaves the device except through the user's own Share or Export.** No silent clipboard reads.

## D. Attention and engagement
24. **No notifications the user didn't set up:** no "we miss you", tips or promotions.
25. **No engagement gamification:** no badges or red dots. Streaks only where tracking a streak is the app's job (habit tracker), and never with guilt.
26. **No autoplaying or untriggered sound.**
27. **No "What's new" modal after updates.** Changes go in the store notes and About.

## E. Control and exit
28. **No roach motel.** Anything turned on can be turned off in the same number of steps or fewer.
29. **No sneaking on update:** settings are never reset or flipped, and new behaviour never arrives opted in.
30. **No changes to device settings** that outlive the app without an explicit, reversible user action.
31. **No remote kill switch or forced update.** An old version keeps working forever.

## F. Quality annoyances
32. **No loading or splash screen beyond the native launch screen.**
33. **No lost input** on error, rotation or backgrounding.
34. **No dead-end errors.**
35. **No feature creep off the app's single job:** no feeds, chatbots or "discover" carousels.
36. **No timed UI holding the only copy of important information.**

---

## Our supporter prompt checked against these rules

The original spec (maintainer, Dec 16): shown once ever after 10 minutes of total use, three equal buttons
"Support with a one-time purchase" / "Rate in the store" / "I don't want to support", any choice closes it forever.
The last column is the accepted rule (below) that closes each gap.

| Check | Original spec | Why | Accepted rule |
| --- | --- | --- | --- |
| Nagging (9) | Pass | Shown once ever. Store the answered flag in backed-up storage so a restore doesn't show it again. | Shown in one session only; leaving without answering counts as "No thanks" |
| Confirmshaming (10) | Mild fail | "I don't want to support" makes the user state a refusal. | "No thanks" (fix 1) |
| Preselection (4) | Pass if styled right | Same size and style for all buttons, no default focus, stable order. | Equal style, no default focus (fix 1) |
| Hidden cost (5) | Gap | The button must show the local price and say "one-time". If the price can't load (offline), wait. | "Support · <price> once"; offline, the card waits (fix 1) |
| Interruption (12, 13) | Fail as specified | A plain 10-minute timer can fire mid-task or in the first session (a timer left running). | Trigger and natural-break rules (fixes 2–4) |
| Review gating (14) | Pass | No "Enjoying the app?" title, ever. | Unchanged |
| Android Rate | Pass | Opening the Play listing is what Google prescribes for a button. | "Rate on Google Play" on the card |
| iOS Rate | Fix | Apple 5.6.1 treats a Rate button on an unrequested card as a custom review prompt (critic CR-04). | No Rate button on the iOS card. Rate lives only in Settings → Support and rate, opening `https://apps.apple.com/app/id<ID>?action=write-review`; `requestReview` is never called at the idle moment (that would be a second unrequested prompt, rule 9) |
| Forced action (16, 18) | Pass with fix | Back, scrim tap or swipe-down count as "No thanks", closed forever. | A non-blocking card has no scrim to dismiss; leaving the screen or the app counts as "No thanks" |

**Accepted fixes** (maintainer, Dec 26, "Defaults OK": PLATFORM Q9, QUESTIONS 8; built in kit core by PLT-13b,
rules in PLATFORM §7.5):
1. Buttons, equal style, no default focus. **Android:** "Support · R$ X,XX once" / "Rate on Google Play" / "No thanks".
   **iOS:** "Support · R$ X,XX once" / "No thanks". Body states that nothing changes either way.
2. Trigger: ≥10 minutes total, at least the 3rd session, on ≥2 different days, not the install day.
3. Show only at a natural break the app declares (`SupportPromptPolicy.isIdle`): no field focused, nothing measuring,
   recording, playing or running.
4. Form: a non-blocking card in the normal layout below the screen's main content, never over a live preview, gauge or
   timer; shown in one session only; screen readers hear it once and it never takes focus. An app may show no card
   at all (`serenity.yaml supporter.card: false`); meds does (PLATFORM Q10).
5. Settings always has Support, Rate and Restore purchase. Never show the prompt to someone who already bought.
6. Tests: trigger rules; equal buttons; no Rate button on iOS; leaving the screen or closing the app stores "declined"; goldens
   at 2× text and right-to-left.
