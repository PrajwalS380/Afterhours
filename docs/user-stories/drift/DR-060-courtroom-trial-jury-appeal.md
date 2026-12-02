# DR-060 — The courtroom: trial flow, jury, verdict, appeal

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 20 — Law and order | Agent B | B | P0 | DR-059, DR-062, trust_level.ts, connections.ts, crews.ts | D-86 |

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As **a suspect, a lawyer, a prosecutor, a judge or a juror**, I want **a short, timed trial with evidence on screen, a jury of 5 random unconnected players and one appeal**, so that **justice in the city is fast, fair and played by people**.

## Why it matters
Player courts are unique but risky (bias, harassment). Timers, random unconnected juries, hidden juror names and fairness scoring keep it fair.

## Detailed flow
1. Trial created from a case file (score ≥ 60).
2. Roles: judge (eligible player or NPC rules), prosecutor (the detective), defence (lawyer player or the suspect), 5 jurors.
3. Jury selection: random eligible players online **who switched on "available for jury duty"** (opt-in, off by default, can be turned off any time), Trust Level ≥ 2, no crew/friend/recent-match link to either side, not blocked by/with either side; names hidden.
4. Phases with timers: opening (2 min), evidence (5 min), questions (3 min), closing (2 min), vote (1 min).
5. Verdict by majority; sentence from DR-062 rules; one appeal with new evidence within 3 real days.
6. Text-only option for every role; the judge can mute.

## Acceptance criteria
- **AC1:** Trial state machine with timers and resumable state.
- **AC2:** Jury selection excludes connections and blocks; juror identities hidden from both sides and the public.
- **AC3:** NPC judge fallback when no eligible judge is online.
- **AC4:** Juror fairness score: votes against very strong or very weak evidence lower eligibility over time.
- **AC5:** One appeal per case; requires new evidence.
- **AC6:** All chat through text safety; reports work; real-world accusations are not allowed (redirect to reports).

## Edge cases
| Case | Handling |
|---|---|
| Jurors leave mid-trial | Replacement from the pool; if impossible, NPC rules decide |
| Trial used to harass | Judge ends it; moderators review |

## Safety, privacy & owner rules
- All user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Juror anonymity.

## Tech notes
- `server/src/world/court.ts`: `trial_create`, `trial_state`, `trial_action`, `trial_vote`, `trial_appeal`.

## Telemetry
Trials, durations, verdicts, appeals, juror fairness.

## Test plan
- `world_court.test.js`: jury selection exclusions, timers, NPC fallback, appeal rules, anonymity.

## Out of scope
Sentences (DR-062).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P3: a real courtroom set (wood, fans, files) instead of an abstract UI.
