# DR-059 — Evidence, warrants and case files

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 20 — Law and order | Agent B | B | P0 | DR-058, DR-055 (evidence emitters), DR-060 | D-86 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a police detective**, I want **evidence objects with quality scores, warrants that need enough evidence, and a case file that goes to trial when strong enough**, so that **policing is about proof, and power is checked**.

## Why it matters
Evidence-based law makes cops vs crews fair and interesting. Warrants stop police abuse; quality and chain-of-custody rules make lawyers matter.

## Detailed flow
1. Evidence types: casings, prints, camera clips, dropped items, witness statements, phone records (warrant only).
2. Each item: type, link to a crime event, quality (0–100), who collected it and when, custody chain.
3. Warrants: requested by a detective with a case; evidence score ≥ 40 (data); approved by a judge player or an NPC judge rule.
4. Case file: score ≥ 60 to go to trial; items gathered before a needed warrant are struck out.
5. Visibility: police see their side's evidence; the defence sees what is presented at trial.

## Acceptance criteria
- **AC1:** Evidence created only by server events (crime events, collection actions).
- **AC2:** Quality decays over time and weather (data) until bagged.
- **AC3:** Warrant RPC checks score and judge availability; NPC judge rules deterministic.
- **AC4:** Case file scoring is server-side; struck evidence excluded automatically.
- **AC5:** Evidence never includes private chats, dates or reports.
- **AC6:** Audit log for every evidence action.

## Edge cases
| Case | Handling |
|---|---|
| Police plant evidence | Not possible: evidence only from server events |
| Crime by a blocked person | Evidence works; no chat contact forced |

## Safety, privacy & owner rules
- Evidence is in-game only.
- All user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/evidence.ts`: `evidence_collect` (server-to-server), `warrant_request`, `case_file_get`, `case_submit`.

## Telemetry
Evidence per crime, warrant approvals, case strength distribution.

## Test plan
- `social_evidence.test.js`: creation, decay, warrants, chain of custody, scoring.

## Out of scope
Police gameplay (DR-058); trials (DR-060).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P9: evidence comes from real simulation (where bullets actually hit, what cameras actually saw).
