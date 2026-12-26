## UX review: critic-round confirmation · round 5 (final)
Specs: PLATFORM.md (draft v4), units, compass, level, magnifier, sound-meter, qr, white-noise, focus-timer,
pdf-tools, doc-scanner; read against `reviews/critic/critic.md`, `DECISIONS-critic.md`, `resolution.md`,
DELIGHT.md, ANTI-FEATURES.md.

### Findings
| id | severity | section | problem | fix |
| --- | --- | --- | --- | --- |
| UX-64 | major | qr §3 item 4; QR-14 | Same class as CR-12, missed by the critic: "**Make codes**, including a Wi-Fi code for guests and a contact card; built-ins only read." True only of the scanners named in "Built in"; as a general claim it is false on current Android (Settings → Wi-Fi → Share shows a QR code for the saved network; Chrome's share sheet makes a link QR) and iOS Shortcuts has "Generate QR Code". If it reaches store text it is misleading metadata (the profile's "false on current iOS or Android" rule), and QR-14 only checks store text against item 3. | Item 4 becomes: "**Make codes** for a link, text, any Wi-Fi network (not just the one you're on) or a contact card, in the same app that scans them. (Android can share the current Wi-Fi as a QR from Settings, so store text never claims built-ins can't make codes.)" QR-14 done-when: "store text checked against §3 items 3 and 4: no 'built-ins can't' claim". |

### Previous findings (critic items in the UX lane)
| id | status | note |
| --- | --- | --- |
| CR-04 | resolved | PLATFORM §7.5: iOS card has only "Support · <price> once" / "No thanks", equal style, no default focus; Rate only in Settings → Support and rate (`?action=write-review`); no `requestReview` at the idle moment (ANTI 9 kept). `SupportCard.onRate` nullable (§2.3) and PLT-13b tests "no Rate button on iOS". Q9 reworded. ANTI-FEATURES' supporter table (lines 59–78 still show three buttons) is PLT-6's job and PLT-6 is in units' order of play before PLT-13b, so it lands first. |
| CR-10 | resolved | 4 variants (light, dark, light at 2× text, high-contrast dark) + tablet. D28 (1.0× and 2.0× goldens) still met: light 1× and light 2×. D33 still met: component goldens keep "+ RTL" (§5 line 1232, VR-10, DS-5), units keeps its pseudo-RTL converter golden and UNT-16, and every app keeps the `en-XA`/`ar-XB` pseudo-locale run in `integration-test.yml`. D27 contrast in light and dark stays on the a11y suite's `textContrastGuideline`, not goldens, so dropping high-contrast light loses no check. No spec still says ×8. |
| CR-11 | resolved | All five titles replaced as proposed and within 30 chars (longest "Compass: True North & Bearing", 29). Each claim has a 1.0 feature behind it (compass F5a/F6, level F2/F7, magnifier F3/F6, sound-meter dB readout). §7.6 title lint covers en/pt/es terms accent- and case-insensitively, and each listing item runs it. |
| CR-12 | resolved | qr §3 item 3 reworded exactly as proposed, with the note that iOS Photos and Lens read screenshots; QR-14 checks store text against it. (Item 4 is UX-64.) |
| CR-13 | resolved | Beep gone: F20 haptic only with "no sound", F21 says 5 rows, `qr.v1.beep` removed (only `qr.v1.historyEnabled` left). Haptics still has its core switch (D18). |
| CR-16 | resolved | white-noise §5: `isIdle` false 21:00–08:00 local on the injected `Clock` and for 10 min after a sleep timer ends; WNZ-13 tests 21:00, 02:00, 07:59, 08:00 and 9 min after a timer. Combined with the existing "never while playing or a timer is pending", the 3 a.m. case is closed. |
| CR-17 | resolved | Spec title and summary say "Focus timer"; store titles "Focus Timer: Work & Breaks" · "Timer de Foco: Pausas" · "Enfoque: Trabajo y Descansos" (all ≤30); "pomodoro" at most once in the description (FOC-12). |
| CR-18 | resolved | pdf-tools §1 "Store positioning" leads with merge/split/sign and keeps F11 further down; doc-scanner §1 owns "photos to PDF". The in-app "Images to PDF" button on pdf-tools Home stays, so no user loses the feature. |

### Declined to judge
- PLATFORM line 897 still describes `goldenVariants()` as "light, dark, high-contrast light/dark × 1.0/2.0 text + tablet" (8), against §5 and PLT-11 (4). It's a superset, so no UX loss, but the agent building PLT-11 may pick the wrong one → software-engineer.
- ENGINEERING §12 (line 156) still says 8 images; editing it is PLT-6's listed job → software-engineer.
- white-noise line 253 says "WNZ-13 only reviews wording and takes screenshots", but WNZ-13 now also carries the `isIdle` tests → software-engineer (wording only).
- meds en + pt only (CR-15) departs from D34's language set; it's already maintainer question Q22, and if accepted it needs a DECISIONS line → maintainer.
- Store-account, gates and repo-script changes (CR-01, 03, 05–08) → architect / security.

### Questions for the maintainer
- None new.

Verdicts per affected spec:
| spec | verdict |
| --- | --- |
| PLATFORM (CR-04, CR-10, CR-11 lint) | approve |
| units (CR-10, CR-11) | approve |
| compass, level, magnifier, sound-meter (CR-10, CR-11) | approve |
| qr (CR-10, CR-12, CR-13) | approve with changes (UX-64) |
| white-noise (CR-10, CR-16) | approve |
| focus-timer (CR-17) | approve |
| pdf-tools, doc-scanner (CR-18; doc-scanner CR-10) | approve |

Verdict: approve with changes (one major, UX-64 in qr; every other affected spec approved)
