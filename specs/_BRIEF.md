# Brief for spec writers (working file, Dec 25)

## The org
serenityapps: free, open source (Apache-2.0) Flutter utility apps for Android and iOS. No ads, no account, no
tracking or analytics, offline. One optional one-time "supporter" purchase that unlocks nothing. One prompt in the
app's life asks to support or rate (spec under review, see ANTI-FEATURES.md "Our supporter prompt"). Store text must
say: open source, no data tracking, ad free, purchases optional. Localized (en, pt, es at least), accessible.
Built mostly by an AI agent working unattended at night, one app at a time.

Read first, all in /home/claude/roadmap: ENGINEERING.md, DELIGHT.md, ANTI-FEATURES.md, DECISIONS.md, BACKLOG.md,
research/IDEAS-RESEARCH.md (evidence and incumbent complaints for every app), research/engineering-gaps.md.
Existing code (read, don't modify): /home/claude/units, /home/claude/design-system (package serenity_ui),
/home/claude/app-core (package serenity_core), /home/claude/app-template. Flutter 3.50.4 is at /home/claude/sdk/flutter
if you need to check an API (`flutter create` in /tmp only).

## Build list (maintainer approved Dec 25), in order
1. units (unit converter, exists; revise it)
2. compass  3. level (level, ruler, protractor kit)  4. magnifier  5. qr (QR and barcode scanner + generator)
6. sound-meter  7. interval-timer (HIIT/Tabata)  8. focus-timer (pomodoro)  9. metronome  10. tuner
11. white-noise  12. voice-recorder  13. image-resizer (resize + photo-info remover)  14. habits (habit tracker)
15. steps (step counter)  16. water (water reminder)  17. bill-split (bill splitter with tip helper)
18. pdf-tools (merge, split, reorder, compress, sign)  19. meds (medication reminder)  20. doc-scanner
Maintainer ruled out: period tracker ("I don't want that risk yet"), score keeper, and others. Don't add them.

## Maintainer's requirements for this round
- A solid feature list and implementation plan for every app.
- UI components, system design, libraries and workflows reusable as much as reasonably possible.
- All apps use the same library versions, so builds are easy to maintain and core-library updates roll out to all apps.
- For every app that iOS or Android already provides, say why ours is better than the built-in one.

## Shared platform (tentative; the architect's specs/PLATFORM.md is the final word)
- `serenity_ui`: design system components (buttons, list tiles, scaffold, number field, dialogs/sheets, gauges, charts...).
- `serenity_core`: app shell (settings, about, licences, supporter prompt + purchase, diagnostics), storage
  (KeyValueStore, Result, Command, Log, SafeLauncher, export/import), shared l10n strings.
- Capability packages, only where 2+ apps need them, e.g.: sensors (compass/level/steps), audio (metronome, tuner,
  sound meter, white noise, interval cues, recorder), timers + background + notifications (interval, focus, water,
  habits, meds), camera (magnifier, qr, doc-scanner), media/PDF (image-resizer, pdf-tools, doc-scanner), local
  database + migrations (habits, steps, water, bill-split, meds).
- Name the shared capability you need as `serenity_<capability>` and describe its API surface in your spec; the
  architect reconciles names.

## Each app spec: write /home/claude/roadmap/specs/<repo-name>.md with these sections
1. **Summary**: one paragraph; repo name; app id `org.serenityapps.<id>`; store name per en/pt/es.
2. **Who it's for and the job**: the core task in one sentence; the 0–2 tap path from launch.
3. **Why ours beats the built-in app** (if iOS or Android has one) and the top incumbents (from the research file).
4. **Feature list v1.0**: numbered F1, F2…; each with a one-line acceptance criterion that an integration test can check. Mark MVP vs 1.0.
5. **Out of scope / later** and **anti-features specific to this app**.
6. **Screens**: list each screen with its main elements and states (empty, loading, error, permission denied). This feeds the mocks.
7. **Permissions and privacy**: each permission, when it's asked, degraded mode when refused; network: false unless justified; store privacy answers.
8. **Implementation plan**: architecture per ENGINEERING.md §3–§9 (domain engines, repositories, services, view models); which shared packages and design-system components it uses; new shared components it needs (put them in shared packages, not the app); third-party packages (each must pass ENGINEERING.md §13.1: say publisher, licence, and whether it pulls in Google Play Services/ML Kit/Firebase or network); platform-specific code; data model and migrations.
9. **Risks and unknowns**: technical risks, store-policy risks, things to verify with a spike first.
10. **Plan items**: an ordered list of PR-sized items (id prefix per app, e.g. CMP-1…), each with "done when", sized for one night or less, MVP first.
11. **Questions for the maintainer**: only decisions that change the product; each with your recommended answer and why.
Be concrete and realistic. Prefer fewer, better features. Don't invent download numbers; cite research/IDEAS-RESEARCH.md.
