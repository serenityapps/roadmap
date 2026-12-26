# Decisions to confirm (the grill list)

Every question below already has a default that the specs follow, so nightly builds never wait on these.
Answer whenever you like, in the task's thread or on this file:

- **"Defaults OK"** accepts every pick below.
- Or list the numbers you want changed, e.g. "17: no, personal account; 49: drop it".

Numbers 56, 69 and 73 repeat a shared question and take the same answer. Source of each question: the
"Questions" section of `specs/PLATFORM.md` or the app's spec.

## Shared platform

1. **Create one `kit` repo for all shared packages and archive `design-system` and `app-core` after the move?**  
   My pick: yes. One SHA per app, skew becomes impossible, one CI.

2. **Until store setup, let nights merge everything on green CI with no code-owner review at all, keeping the dual-SHA check that stops a PR from relaxing the rules that judge it?**  
   My pick: yes. It is your Dec 24 "Yes, auto-merge" applied to platform work too; as gated before, about 20 of the first 35 platform PRs would have waited for you.

3. **iOS home-screen widgets and share extensions need App Group IDs, and focus-timer/meds' time-sensitive notifications need an entitlement, all in the Apple Developer account; ship those on Android first and add iOS once the Apple account exists?**  
   My pick: yes; nothing else waits on it (iOS "Open in" for PDFs and images works without an App Group, PLT-50). 

4. **focus-timer declares `USE_EXACT_ALARM` as a timer app (Play's policy names timer apps; needs a Play Console declaration), and meds asks the user for `SCHEDULE_EXACT_ALARM`, falling back to slightly-late reminders?**  
   My pick: yes. Meds isn't an alarm/timer/calendar app, so `USE_EXACT_ALARM` would risk rejection there.

5. **Use Lucide (ISC) as the one bundled icon set?**  
   My pick: yes: open licence, consistent line style, works with Flutter's icon tree shaking. 

6. **Skip F-Droid for now?**  
   My pick: yes, skip; revisit with a no-purchase flavour if people ask. 

7. **One Play upload key for all apps, with Play App Signing holding each app's signing key?**  
   My pick: yes, decide when you buy the Play account; fewer keys to rotate. Round 3: the key is still stored per app as a `release` environment secret (§3.6), not as an org secret, so only `main` with your approval can read it.

8. **Adopt the six supporter-prompt fixes from ANTI-FEATURES as the default for every app**  
   My pick: yes. §7.5 already builds them; without your yes 20 specs say "pending".

9. **Show no unrequested supporter card in meds (Support, Rate and Restore stay in Settings)?**  
   My pick: yes. Asking for money next to dose actions feels wrong, and meds has no clear natural break.

10. **Write "pt" as Brazilian Portuguese and "es" as neutral Latin American Spanish for 1.0 copy and regional defaults, with pt-PT/es-ES differences only through locale data (dates, first weekday, decimals)?**  
   My pick: yes. The specs already assume pt-BR (Pix, "xícara"); writing it down stops each spec guessing.

11. **Let thin plugin adapters (≤20-line ports in `lib/src/native/`, no branches) skip the 100% unit-coverage gate, only when the kit's emulator/simulator integration job covers them?**  
   My pick: yes. Without it the gate can't pass for the camera, audio, barcode, mic and image packages, and the nightly agent would be pushed to weaken it.

12. **From store setup, before the first `release` secret, make yourself the required code owner of only `kit/policy.yaml` (allowlists, forbidden lists, exceptions, `network_apps`, `workflows_sha`) and the workflows repo's `publish-play.yml`, `publish-appstore.yml`, `release.yml`, `ci.yml`, `build-android.yml`, `build-ios.yml` and `lint-workflows.yml`, reviewed in one weekly batch, with the nightly agent never merging those PRs but never waiting on them either (later items build on `main`)?**  
   My pick: yes. These files decide what may ship; tool code, package pubspecs and `serenity.yaml` are already judged by the forbidden-package, licence and aapt2 permission checks.

13. **Keep store credentials only in each app's `release` environment (readable only from `main`, every publish waits for your approval, internal and TestFlight included), and give the Play service account release permission for internal and testing tracks only, promoting to production yourself in Play Console?**  
   My pick: yes. A leaked CI credential then can't reach users' phones.

14. **Batch shared-platform releases (at most weekly, at an app's release candidate, or for a fix a released app needs), and let the app being built use the newest green shared code without a release?**  
   My pick: yes. It keeps the agent's kit-bump PRs and CI runs across 20 apps manageable, and nothing waits for a release mid-build.

15. **At store setup, check Google's Play SDK Index / guidance for the Play Billing Library before answering "no data collected" in Data safety?**  
   My pick: yes. No official data-disclosure page for `com.android.billingclient` was found on Dec 25, so the answer is unconfirmed rather than wrong.

16. **Amend ENGINEERING §13.1 so that, for federated flutter.dev plugins, a release of an implementation package in use counts toward the 12-month rule?**  
   My pick: yes. `file_selector` 1.1.0 (the app-facing package) is from 2025-11-21, but `file_selector_android` was released 2026-12-21 and `file_selector_ios` 2026-10-17; the code that actually runs is maintained.

17. **Open both store accounts, Google Play and Apple, as your LTDA (an organisation), before buying either? It needs a free D-U-N-S number.**  
   My pick: yes. Google Play makes personal accounts created after Nov 2023 run a closed test with at least 12 opted-in testers for 14 days before production, per app **(verify the current Play Console wording)**, which across 20 apps is a large recruiting and time cost; organisation accounts are exempt.

18. **Publish all 20 on Google Play first, and on the App Store only the ten with a real iOS gap (§7.12: sound-meter, interval-timer, focus-timer, metronome, tuner, white-noise, image-resizer, habits, bill-split, pdf-tools), at most one new iOS app every two weeks, each with its own icon, colours, screenshots and description and a standard App Review note?**  
   My pick: yes. One developer account sending 20 look-alike utilities to Apple risks 4.3 rejections, and repeated spam findings can end the account and all 20 apps with it.

19. **Run a short device protocol per app on its test APK (cold start, a locked-screen run, the app's own soak where it has one; checklist in `MAINTAINER.md` and each app's `docs/device-protocol.md`), whenever you choose, with "store-ready" not waiting for it? Reviews of pt wording are yours when you want them; es is machine-checked only unless you name a reviewer.**  
   My pick: yes. The nightly agent has no phone and nobody on the project is a native Spanish speaker; the alternative is dropping the device rows.

20. **Ship steps on Android only for 1.0 (no iOS build in the App Store)?**  
   My pick: yes. Apple Health already counts steps on every iPhone, the steps spec calls iOS its weakest case, and leaving it out lowers the 4.3 risk for the rest (steps Q2).

21. **You held back the period tracker because you "don't want that risk yet". A medication reminder where a missed alert can cause harm carries at least as much risk. Keep meds in the 20 (in its list place, Android only, not released to the store until your own device protocol has passed once), or swap it for the next-ranked idea (breathing timer or video compressor)?**  
   My pick: keep it on those terms; otherwise swap. Details in meds Q1.

## units

22. **Ship 1.0 in en/pt/es only and add fr, de, it, ja, ar in 1.1?**  
   My pick: yes. Machine translation of 95 unit names and aliases without a native reviewer risks wrong terms; pseudo-locale and RTL goldens in 1.0 still catch layout problems.

23. **Don't opt into Play's Families / "Designed for families" programme?**  
   My pick: don't opt in. The app is fine for children, but the programme adds review requirements for no user benefit here.

24. **Keep currency out of units entirely (no manual-rate mode)?**  
   My pick: yes, keeps the "no network, no stale numbers" promise simple. 

25. **Don't offer export/import for favorites and recents (Auto Backup covers them)?**  
   My pick: yes. They're a convenience list re-creatable in seconds; ADR 0004 cites this answer (D24, ENGINEERING §9).

## compass

26. **True north: allow one optional "approximate location" permission, used once to compute declination and never stored?**  
   My pick: yes. Declination is large in many places (around 20° in parts of Brazil), most people don't know theirs, and the permission is asked only when they tap "Use my location once".

## level

27. **Keep 1.0 permission-free (no camera protractor/inclinometer)?**  
   My pick: yes. "No permissions at all" is a visible promise in a category whose incumbents ask for many; the camera mode can come in 1.1 behind `PermissionGate` if people ask.

28. **If reviewers think three tools is too much for 1.0, cut the protractor first (keep level + ruler)?**  
   My pick: keep all three. The protractor is ~1 night of work, uses no sensor, and the research lists it among the incumbents users install separately (Protractor ~1.6M).

## qr

29. **History off by default, as you asked, with no nudge to turn it on?**  
   My pick: yes, and no tip suggesting it either; the History tab only appears once it's on, so the app has two tabs by default. 

30. **Show Pix (BR Code) details (payee, city, amount, key) with "Copy Pix code" only?**  
   My pick: yes. It's read-only, helps spot a swapped QR on a payment terminal, and never initiates a payment.

31. **Include a small bundled shortener list for the "short link" warning?**  
   My pick: yes (10 hosts, updated with app releases). Unshortening would need the network, which we don't use.

## sound-meter

32. **Keep 1.0 foreground-only (measuring stops when you leave the app)?**  
   My pick: yes. Background measuring needs a microphone foreground service, a Play declaration and a harder privacy explanation, for a feature most people don't need; the crash-safe journal (F11) covers long sessions with the screen on.

33. **Launcher name in Portuguese "Decibelímetro" (what Brazilians search for) rather than a translation of "Sound Meter"?**  
   My pick: yes; it's the common term in pt-BR, and es "Sonómetro" likewise. 

## interval-timer

34. **Voice cues use the phone's own text-to-speech voice (rendered at Start), not recorded voice packs?**  
   My pick: yes. Recorded packs need a voice actor per language and licences; TTS is free, offline and already localized.

35. **No workout history or stats in 1.0?**  
   My pick: yes, keep it a timer. History adds a database of personal activity, export duties and a stats screen; Tabata Timer's 5M+ installs show the timer alone is the job.

36. **Interval timer asks for no notification permission and has no "workout finished" notification beyond the media controls?**  
   My pick: yes. The media notification is exempt from the permission on Android 13+, so the app asks for nothing at all.

## focus-timer

37. **Blocks stopped early (≥1 minute) count in stats as partial time, marked "Stopped early"?**  
   My pick: yes. It's honest about time actually spent; dropping them would under-report, and the neutral tag avoids guilt.

38. **Defaults: breaks start by themselves, the next focus block waits for your tap?**  
   My pick: yes. A break starting itself costs nothing; a focus block starting while you're away silently logs time you didn't focus.

39. **No Do Not Disturb or app blocking, now or later?**  
   My pick: yes. Both change device settings or need special access, and Focus modes already do it well; we point to them in Help.

## metronome

40. **Tempo range 20–400 BPM, whole numbers only?**  
   My pick: yes. It covers the research's v1 range and nearly all practice; decimal tempos add input complexity for a handful of users.

41. **Setlists and the tempo trainer are in 1.0, voice count too (using the phone's voice)?**  
   My pick: yes for setlists and trainer (the features incumbents charge for); yes for voice count since it reuses the interval timer's voice renderer at little cost, and clicks stay the default. 

## tuner

42. **Default note names per language: letters (C D E) in English and Portuguese, Do Re Mi in Spanish, with a switch on the settings screen?**  
   My pick: yes. Brazilian chord charts (cifras) use letters, while Spanish speaking teaching mostly uses Do Re Mi.

43. **Strobe display left for after 1.0?**  
   My pick: yes. The needle with ±1 cent accuracy covers the job; strobe is a precision nicety that doubles the visual work.

## white-noise

44. **Allow CC-BY-4.0 recordings (credited in the app) besides CC0, as ENGINEERING §13.3 already allows for art?**  
   My pick: yes. It roughly doubles the pool of good field recordings; the credits screen handles attribution.

45. **No alarm or wake-up sound in 1.0?**  
   My pick: yes. A wake-up alarm needs exact alarms and a reliability promise (you ruled out the alarm clock idea); the sleep timer covers falling asleep.

46. **You pick the final recordings by ear from the agent's shortlist, and download the Freesound ones (it needs an account)?**  
   My pick: yes. The agent can check licences and loop math but can't hear; about 30 minutes of listening once, with links and steps in a `needs-vitor` issue.

## voice-recorder

47. **Don't ask for notification permission on the first recording; offer it in Settings?**  
   My pick: yes. Two system dialogs back to back on the first tap is a poor first minute, and recording works without the notification (Android still lists the running service).

48. **Skip a metadata JSON export in v1 (names and bookmarks), since the recordings themselves are the export?**  
   My pick: yes for v1, add "Export all with names" (a zip) later if asked. D24 marked N/A with that reason.

49. **Recording files left out of Android Auto Backup (25 MB cap), names/bookmarks kept in it?**  
   My pick: yes; the cap would silently drop most recordings anyway. The one-time tip and Help tell people to share/save what matters, and restored rows without files show as "Not on this phone" (DECISIONS-round1 #5), never as damaged.

## image-resizer

50. **"Remove photo info" on by default for every output?**  
   My pick: yes. It's the safe choice and the reason people pick this app; the report makes it visible and one switch turns it off.

51. **Don't request Android's new "include location" picker option, even to show the location in the report?**  
   My pick: don't. It would add a consent prompt to show something we then remove; "no location in this copy" is accurate.

## habits

52. **Keep streaks (current/best) at all?**  
   My pick: yes, neutral copy only; tracking a streak is the job of a habit tracker and ANTI-FEATURES 25 allows it here. No badges or celebrations.

53. **Ship Android widgets in 1.0 and iOS widgets only after the Apple account (App Group)?**  
   My pick: yes, same as PLATFORM Q4. 

54. **Import from Loop's CSV in 1.0?**  
   My pick: no, later**: it's the best switching hook on Android, but the format needs a fixture from a real export first; ship our own backup first. 

## steps

55. **On Android, count in the background with a foreground service and a permanent silent notification ("4,213 steps today")?**  
   My pick: yes. It's the only way Android delivers step-sensor events to an app that isn't on screen; the notification doubles as a glanceable count; one switch turns it off.

56. **(Same as 20) Ship steps on Android only for 1.0 (no iOS build in the App Store)?**  
   My pick: yes. Apple Health already counts steps on every iPhone and this spec calls iOS its weakest case; leaving it out lowers the 4.3 risk for the other apps (PLATFORM §7.12, Q21).

57. **Default goal 8,000 steps?**  
   My pick: yes, editable in one tap and never presented as health advice. 

## water

58. **Default goal 2,000 ml (64 oz in the US), shown as "your goal", never as a recommendation?**  
   My pick: yes. The incumbent's top complaint is not being able to set your own goal; we make it editable from the first screen and avoid weight-based formulas (medical advice).

59. **Reminders off by default, turned on by the user with their own hours?**  
   My pick: yes (ANTI-FEATURES 24, D46). 

## bill-split

60. **No sync, ever: groups move by QR, text code or file, with merge on re-import?**  
   My pick: yes. Sync needs a server and accounts, which the org rules out; merge covers the common "send me your expenses" case.

61. **Home screen = groups list with Quick split as the first, primary card (1 tap), rather than opening straight on the calculator?**  
   My pick: yes: groups are where the data lives; Quick split is one tap away. 

62. **Add a `serenity_barcode` kit package (flutter_zxing) shared with qr?**  
   My pick: yes: two apps need it, and PLATFORM's rule is that shared plugins are wrapped once in kit. 

63. **Keep live QR scanning (camera) in MVP rather than shipping photo/paste/file import only?**  
   My pick: yes, unless BSP-1 measures more than 3 MB extra on the arm64 APK for `serenity_camera`. The main import moment is a friend showing the group QR on their phone at the table; without the camera that becomes "photograph it with another app, then pick the photo" (two apps, 5+ taps).

## pdf-tools

64. **Signature wording: "Add your signature (a picture of it)" with the permanent line "not a certified digital signature"?**  
   My pick: yes. Plain, accurate, and keeps us clear of e-signature claims in store review.

65. **No "recent files" list in v1?**  
   My pick: none. A recents list keeps references to private documents and needs persisted URI permissions; reopening via the picker or "Open with" is fast.

66. **No screenshot blocking (`FLAG_SECURE`) for open documents?**  
   My pick: none. The documents are the user's own, screenshots are a feature, and blocking them also blocks screen sharing when someone helps the user.

67. **Compress as a 1.0 feature (not MVP), since it's lossy and needs careful copy?**  
   My pick: yes; MVP is organize/merge/split/images-to-PDF. 

68. **Ship pdf-tools with `http` in its dependency graph as a documented, CI-checked exception to ANTI 19 (§8.7, option A), instead of maintaining a fork of pdfrx_engine?**  
   My pick: yes. The only importers are the `openUri` download path and a build hook, and the app never references them (policy-checked on every PR).

## meds

69. **(Same as 21) You held back the period tracker because you "don't want that risk yet". A medication reminder where a missed alert can cause harm carries at least as much risk. Keep meds in the 20 (built in its list place, Google Play only, en and pt only, and not in the store until your own device protocol MED-P1–P3 has passed once), or swap it for the next-ranked idea (breathing timer or video compressor; water is already in)?**  
   My pick: keep it on those terms**; otherwise swap. The research shows real demand and real harm from the incumbents (missed reminders, data sharing), store text never promises "never miss a dose", and the protocol is about 30 minutes of your time plus a week of carrying the phone.

70. **Doses follow local clock time after a time-zone change (with a banner), no "keep home time" option in v1?**  
   My pick: yes: matches what Apple Health and most users expect; the option can come later. 

71. **App lock optional and off by default; no database encryption?**  
   My pick: yes: the lock covers someone holding your unlocked phone; OS encryption covers the rest; SQLCipher would add a native dependency for little gain. 

72. **Keep meds data in Android Auto Backup and iCloud backup (restored on a new phone), with one line in Help and Privacy saying so?**  
   My pick: yes. Losing a medication history on a phone change is the bigger harm; Android backups are end-to-end encrypted with the screen lock on Android 9+, and export stays the user's own act.

73. **(Same as 9) No unrequested supporter card in Meds (Support, Rate and Restore only in Settings)?**  
   My pick: yes (PLATFORM question; decision 3 already applies it here). Asking for money next to dose actions feels wrong.

## doc-scanner

74. **Ship v1 without OCR (scans are image PDFs)?**  
   My pick: yes. On-device OCR without ML Kit means bundling Tesseract language data (tens of MB); revisit as a separate research item after 1.0.

75. **Page images excluded from Android Auto Backup (25 MB cap), manifests included, with a one-time tip, a Help note and "Not on this phone" for restored scans (DECISIONS-round1 #5)?**  
   My pick: yes, same rule as voice-recorder recordings, so the two apps behave alike. 

76. **If the pure-Dart detector misses the bar, accept OpenCV (bigger download) rather than ship manual corners only?**  
   My pick: first try "detect on capture only" (no size cost); OpenCV only if that also fails. 

