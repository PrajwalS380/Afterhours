# DR-042 — New clue types: art, music, family trees, tides

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 14 — Port Verona | Agent B | D | P1 | Mystery builder M1, solvability checker M2, DR-040, DR-043 | D-78, D-51 |

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As **a detective in Port Verona**, I want **new kinds of clues (a detail in a painting, a melody played in order, a family tree, tide tables) seeded per World**, so that **the third Great Mystery feels fresh and rewards different kinds of thinking**.

## Why it matters
New clue types keep mysteries from feeling repetitive and invite different players (visual, musical, logical). They must be solvable, seeded and accessible.

## Detailed flow
1. Art clue: a painting asset with seeded variations (an object, a number, a face direction) that matters.
2. Music clue: a melody whose note order encodes a sequence; has a visual alternative (notes shown as symbols).
3. Genealogy clue: a family tree with seeded relations; deduce a relation from documents.
4. Tide clue: tide tables + a time; the clue is only reachable/legible at certain tides.
5. Each type plugs into the mystery builder with generators and checker rules.

## Acceptance criteria
- **AC1:** Each type has a generator producing a seeded instance and a checker rule proving it's solvable from available info.
- **AC2:** Music clues always have a non-audio alternative (accessibility).
- **AC3:** Art variations are pre-authored layers combined by seed (no runtime image generation).
- **AC4:** Tide clues depend on the World's tide schedule (DR-043).
- **AC5:** Checker runs across thousands of seeds in CI with no unsolvable or ambiguous cases.
- **AC6:** Clue payloads sent to clients only when earned.

## Edge cases
| Case | Handling |
|---|---|
| Colour-blind players and art clues | Variations never rely on colour alone |
| Hearing-impaired players and music clues | Symbol alternative |

## Safety, privacy & owner rules
- Fictional art and music only (no copyrighted works).

## Tech notes
- Extends the SYS-M1 builder (`server/src/mystery/`) with one generator per clue type and the SYS-M2 checker with one rule per type.

## Telemetry
Solve times per clue type; hint usage.

## Test plan
- Checker sweeps per type; accessibility alternative presence tests.

## Out of scope
Port Verona gameplay (DR-040).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P3: painting clues rendered with real canvas and varnish materials.
