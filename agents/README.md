# Reviewer agents

Five Claude Code subagent profiles that review every app spec before anything is built:

| Profile | Lane | Main yardstick |
| --- | --- | --- |
| [ux-expert](ux-expert.md) | Mobile UX, accessibility, localization, copy | [DELIGHT.md](../DELIGHT.md), [ANTI-FEATURES.md](../ANTI-FEATURES.md) |
| [software-engineer](software-engineer.md) | Flutter/Dart design, testability, plan realism | [ENGINEERING.md](../ENGINEERING.md) |
| [security-expert](security-expert.md) | Mobile security and privacy, supply chain, store privacy forms | OWASP MASVS v2.1, ENGINEERING.md §13–14, ANTI-FEATURES.md C |
| [software-architect](software-architect.md) | Reuse across ~20 apps, shared packages, versions, CI, maintenance | ENGINEERING.md, [DECISIONS.md](../DECISIONS.md), `specs/PLATFORM.md` |
| [critic](critic.md) | Last pass: silly things, contradictions, scope creep, store-rejection risk | Everything above, plus common sense |

All five are read-only (`tools: Read, Grep, Glob`). They never edit specs, open PRs or ask the maintainer
anything directly; questions only the maintainer can answer go in the review's "Questions for the maintainer"
section, each with a recommended answer.

## How to use them

**Inputs for every review:** `specs/PLATFORM.md` (shared platform: design system, app-core, workflows,
library versions), `specs/<app>.md` (the app's features and implementation plan), and the org standards
(`DELIGHT.md`, `ANTI-FEATURES.md`, `ENGINEERING.md`, `DECISIONS.md`). For round 2 onward, also the previous
review and the author's resolution log.

**Invoke** from Claude Code, one reviewer per call, for example:

```
Use the ux-expert agent to review specs/units.md against specs/PLATFORM.md. Round 1.
```

**Output (identical shape for all five):**

1. Header: reviewer, spec file(s), round number.
2. Findings table: `| id | severity | section | problem | fix |`. Ids are prefixed per lane
   (`UX-`, `SE-`, `SEC-`, `ARC-`, `CR-`) and never reused across rounds.
3. Previous findings (round 2+): each earlier id marked `resolved`, `not resolved` or `dispute accepted`.
4. Declined to judge: things considered and set aside as outside the lane or the spec, one line each.
5. Questions for the maintainer: only decisions nobody else can make, each with a recommended answer,
   worded so "yes" accepts it.
6. `Verdict: approve / approve with changes / reject`.

**Severity, shared by all five:**

| Severity | Meaning | Examples |
| --- | --- | --- |
| **blocker** | Breaks a non-negotiable or a hard rule, makes the plan unbuildable, or would cause store rejection, data loss or a security hole | A network SDK; a modal at first launch; a forbidden dependency; a permission asked at launch |
| **major** | Real harm to users or real rework later, but fixable in the spec now | No empty/error state for a screen; a feature that belongs in `serenity_core`; untestable acceptance criteria |
| **minor** | Polish; the author may take or leave it with a one-line reason | Clearer wording; a nicer default |

**Verdict is mechanical:** any blocker → `reject`; no blocker but any major → `approve with changes`;
minors only or nothing → `approve`.

Every finding cites the rule it rests on (for example `DELIGHT D21`, `ANTI-FEATURES 13`,
`ENGINEERING §9`, `MASVS-PLATFORM-1`) or, when no written rule covers it, says what concretely goes wrong
and for whom. Every finding has a concrete fix: the text or change to put in the spec, not "improve X".

## The review loop

```
            ┌───────────────────────────────────────────────┐
            ▼                                               │
spec ─► ux-expert ┐                                         │
        software-engineer ├─► author resolves each finding ─┤ any blocker or major left?
        security-expert   │   (fixed / disputed / question) │   yes ─► next round (same four)
        software-architect┘                                 │   no  ─┐
                                                            └────────┘
                                                                     ▼
                                                     critic (last pass) ─► blockers/majors? ─► back to the author,
                                                                                               then affected experts
                                                                     │ none
                                                                     ▼
                                                     spec approved; questions go to the maintainer in one batch
```

1. **Round 1:** the four experts review the same spec version in parallel. They don't see each other's
   reviews, so one lane can't mask another.
2. **Author resolves** every finding, in a resolution log at the end of the spec (or next to it):
   - `fixed`: what changed, with the section;
   - `disputed`: a technical reason grounded in the standards or the code, not "won't do";
   - `question`: moved to the maintainer list with a recommended answer.
   Verify a finding before acting on it; don't agree performatively, and don't implement a suggestion that
   contradicts the standards or `DECISIONS.md` without raising it.
3. **Round 2+:** the same four re-review the changed spec plus the log. They confirm or reopen earlier ids,
   accept or reject disputes with a reason, and report new findings only where the changes caused them or a
   blocker/major was missed. No new minors after round 2 (stop churn).
4. **Exit** when all four return `approve` (no blocker or major left).
5. **Critic last**, on the approved spec, the four final reviews and the log. It hunts for what slipped
   through all four. Its blockers and majors go back to the author, then to the expert(s) whose lane they
   touch for a confirming re-review; then the critic checks once more.
6. **Maintainer questions** from all rounds go out as one batch, so builds never wait on the maintainer mid-night.

Stop after 4 rounds without convergence: the remaining disagreement becomes a maintainer question with both
positions and a recommendation.

## Sources reviewed

Read on 2026-12-25 from the files themselves (raw.githubusercontent.com), not search snippets.

| Source | Licence | Verdict | Used in |
| --- | --- | --- | --- |
| [mattpocock/skills](https://github.com/mattpocock/skills): `skills/engineering/code-review`, `codebase-design`, `improve-codebase-architecture`, `skills/productivity/grilling`, `writing-for-agents` | MIT | Best-written source found. Process skills, not reviewer personas: two-axis review (standards vs spec), a Fowler smell baseline, the deep-module vocabulary, "don't re-litigate ADRs", and grilling with a recommended answer per question. | software-engineer (smell baseline **copied verbatim**, credited); software-architect, critic and the questions format (inspiration) |
| [obra/superpowers](https://github.com/obra/superpowers): `skills/requesting-code-review/code-reviewer.md`, `skills/receiving-code-review/SKILL.md` | MIT | Strong. "The spec is a vision document: a reasonable person's expectation is a requirement", a "declined to judge" list, calibrated severity, a clear verdict, read-only review, and a disciplined way to receive feedback. | Shared rules in all five; author resolution step (inspiration, own words) |
| [VoltAgent/awesome-claude-code-subagents](https://github.com/VoltAgent/awesome-claude-code-subagents): `04-quality-security/surgeon-reviewer.md`, `ponder-auditor.md`, `08-business-product/ux-microcopy-reviewer.md`; also read `architect-reviewer`, `accessibility-tester`, `flutter-expert` | MIT | Mixed. Surgeon reviewer (prove each finding before reporting; "what goes wrong, for whom"; no alarm inflation), ponder (no churn on later passes; an empathy pass), and the microcopy checklist are good. The architect, accessibility and Flutter profiles are generic capability lists. | critic, re-review rules, ux-expert copy checks (inspiration) |
| [wshobson/agents](https://github.com/wshobson/agents): `agent-teams/agents/team-reviewer.md`; also read `comprehensive-review/agents/architect-review.md`, `security-auditor.md`, `frontend-mobile-security/agents/mobile-security-coder.md`, `multi-platform-apps/agents/flutter-expert.md`, `ui-design/agents/ui-designer.md`, `accessibility-expert.md` | MIT | team-reviewer is good: one dimension per reviewer, structured findings, honest "no findings". The others are long keyword lists aimed at cloud and microservices, with little procedure. | Shared output format (inspiration); mobile-security-coder as a topic checklist for security-expert |
| [anthropics/claude-code-security-review](https://github.com/anthropics/claude-code-security-review): `.claude/commands/security-review.md` | MIT | Strong on calibration: report only with high confidence, give an exploit scenario per finding, hard exclusions for noise. Web/backend-oriented. | security-expert (inspiration, own words) |
| [trailofbits/skills](https://github.com/trailofbits/skills): `plugins/sharp-edges`, `supply-chain-risk-auditor` | CC BY-SA 4.0 | High quality. "Pit of success" and a "rationalizations to reject" table. Share-alike would bind any copied text, so nothing was copied. | security-expert (inspiration only) |
| [flutter/flutter `docs/rules`](https://docs.flutter.dev/ai/ai-rules) (read `rules_4k.md` via the googlesource mirror) | BSD-3-Clause | Useful baseline, but several defaults conflict with ours (`go_router` everywhere, Material 3, `google_fonts`, `json_serializable`). | software-engineer: lists those conflicts; ENGINEERING.md wins |
| [OWASP MASVS v2.1.0](https://github.com/OWASP/owasp-masvs) `controls/` | OWASP project (licence file not found at the path tried) | The standard to map mobile findings to. Only control IDs and our own one-line summaries are used. | security-expert |
| [anthropics/skills](https://github.com/anthropics/skills) | Apache-2.0 (most skills) | No reviewer or critic skills (creative, document and builder examples). | Not used |
| [anthropics/claude-code](https://github.com/anthropics/claude-code) plugins (code-review, pr-review-toolkit) | All rights reserved (Anthropic Commercial Terms) | Couldn't open the agent files at the paths tried; the licence wouldn't allow copying anyway. | Not used |
| [hesreallyhim/awesome-claude-code](https://github.com/hesreallyhim/awesome-claude-code) | CC BY-NC-ND 4.0 | A directory. Used only to find sources; nothing copied. | Discovery only |

**Why these:** no public collection has reviewer profiles for offline, ad-free Flutter apps, and the large
persona collections (wshobson, VoltAgent) mostly list technologies rather than give a review procedure. So
the profiles combine the best *procedures* (Matt Pocock's two axes and smell baseline, superpowers'
calibration and declined-to-judge list, surgeon reviewer's "prove it before you report it", Anthropic's
confidence bar) with our own standards as the yardstick. Lane checklists are written for this org.

## Third-party notices

`software-engineer.md` contains the "smell baseline" list copied from
[mattpocock/skills `skills/engineering/code-review/SKILL.md`](https://github.com/mattpocock/skills/blob/main/skills/engineering/code-review/SKILL.md):

> MIT License
>
> Copyright (c) 2026 Matt Pocock
>
> Permission is hereby granted, free of charge, to any person obtaining a copy of this software and
> associated documentation files (the "Software"), to deal in the Software without restriction, including
> without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
> copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the
> following conditions:
>
> The above copyright notice and this permission notice shall be included in all copies or substantial
> portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT
> LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO
> EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER
> IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE
> USE OR OTHER DEALINGS IN THE SOFTWARE.

All other text in this folder is original to serenityapps (Apache-2.0); sources listed as inspiration
above were paraphrased, not copied.
