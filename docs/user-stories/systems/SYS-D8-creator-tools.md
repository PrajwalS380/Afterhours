# SYS-D8 — Creator tools for Case Files (moderated)

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| D8 (vision §19.5) | Lead (editor UI) + Agent B (review, publishing) | D | P2 | SYS-M1, SYS-M2, SYS-M7, moderation (built) | D-51, D-02, D-93 |

## Story
As a **creative player**, I want **to make my own Case File with the same builder the game uses and share it**, so
that **the best community mysteries get played by thousands**.

## Why it matters
Endless fresh content, and a status path for detectives (vision §15/§17 steps).

## Detailed flow
1. In-game editor on the phone: pick a map area, write the story, define slots/candidates, place clue spawns, write
   clue texts using rules from a guided list (no free code).
2. The solvability checker (SYS-M2) must pass before submit.
3. Review: text safety + human moderation queue (cost flagged: moderation time); then published as "community".
4. Rewards: reputation and cosmetic badges; any revenue share only after legal review and owner approval.

## Acceptance criteria
- **AC1:** Unsolvable or multi-answer cases can't be submitted.
- **AC2:** Every published case passed human review; report button on every community case.
- **AC3:** No real people, places, brands or crimes; no sexual content; text safety on all fields.
- **AC4:** Moderation cost estimated and approved before launch (D-02).

## Edge cases
| Case | Handling |
|---|---|
| Creator copies another's case | Similarity check on templates; reports go to moderation |
| A community case becomes unsolvable after a game update | It is unpublished, re-checked and the creator is told |

## Safety, privacy & owner rules
18+, moderation, no gambling (D-93), no real-money rewards without approval.

## Tech notes
`game/ui/creator/`, `server/src/mystery/community.ts`.

## Telemetry
Submissions, rejection reasons, plays and ratings of community cases.

## Test plan
Checker gate test, moderation queue test.

## Out of scope
Map editing beyond spawn placement.
