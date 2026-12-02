# SYS-M5 — Crew evidence board: pin clues, link them, make the accusation

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| M5 (vision §19.2) | Lead (phone UI) + Agent B (board storage) | A | P0 | SYS-M3 (secured clues), SYS-M6 (accuse), chat + text safety (built), parties/crews (built) | D-52 (Confirmed), D-65, UX-007 |

## Story
As a **duo or crew working a case together**, I want **a board on my phone where our clues are pinned, we can draw
lines between them and leave notes**, so that **we reason together like real detectives and make one accusation as a
team**.

## Why it matters
The Decode step happens here. It is where a shooter crew turns into an investigation team, and the most social screen
in the game after chat.

## Detailed flow
1. Open from the phone (lobby now; hideout in DR-010). One board per case per group.
2. Clue **cards** appear when secured: photo-real thumbnail of the object, its text, who secured it and in which match.
3. **Pin and move** cards; **draw a line** between two cards and label it (Same person / Same place / Time / Contradicts).
4. **Notes:** short text notes (max 140 chars) through text safety; visible to the group only.
5. **Suspect sheet:** each slot (WHO, WHERE, WHEN, HOW) as a row of candidates; players can strike out candidates.
   Strikes are just notes: the server doesn't judge them.
6. **Accuse:** any member proposes an answer; it needs **all present members to agree** (duo) or **a majority**
   (squad/crew) within 2 minutes; then SYS-M6 checks it.
7. Live: changes by one member appear for others within 2 s while they're online.

## Acceptance criteria
- **AC1:** Board state is stored on Nakama per `{caseId, groupId}`, readable/writable only by group members.
- **AC2:** Only secured clues appear; clue text comes from Nakama, never from the match server or client cache of
  another group.
- **AC3:** Notes and line labels pass `text_safety.ts` (contact-detail shield, slurs); max 60 notes per board.
- **AC4:** Accusation needs the agreement rule above; one pending proposal at a time.
- **AC5:** Works on a 6-inch phone in landscape with one thumb: cards ≥ 48 dp, pinch to zoom, drag to pan (UX-005).
- **AC6:** All text translatable (UX-007); colour-blind safe line colours (UX-004 palette).
- **AC7:** Removing a member or blocking someone removes them from the board immediately; their notes stay as
  "former member" unless they were reported and removed by moderation.

## Edge cases
| Case | Handling |
|---|---|
| Two members drag the same card | Last write wins per card; no lost cards |
| Member offline during accusation vote | Duo: wait or cancel; crew: majority of members online |
| Board for a case that closed | Read-only, shows the answer and missed clues (SYS-M6) |

## Safety, privacy & owner rules
Group-only visibility; report button on notes; no images uploaded by players (cards use our clue art only).

## Tech notes
- Client: `game/ui/social/evidence_board_screen.gd` (same kit as the other social screens).
- Server (Agent B): `server/src/mystery/board.ts` RPCs `board_get`, `board_update` (versioned writes), `board_propose`,
  `board_vote`; live updates via Nakama notifications or a match-less stream.

## Telemetry
Boards opened, notes per board, lines drawn, proposals, agreement time, solve rate with vs without board use.

## Test plan
Server unit tests for permissions, versioning, votes. Client screenshot test (headless renderer) for layout at
1280×720 and 2400×1080.

## Out of scope
World-level Great Mystery board (Stage B); heist planning board (DR-015 reuses this later).
