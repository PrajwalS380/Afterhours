# SYS-M1 — Mystery builder: a case template + a seed → one true answer and a clue set

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| M1 (vision §19.2) | Agent B (builds; Lead approved) | A | P0 | Nakama runtime (built), `server/src/` build + tests (built) | D-51, D-52, D-63 (Confirmed), D-93, D-94 |

## Story
As a **player in any World or Case File**, I want **the same story to have a different truth each time**, so that
**nobody can look the answer up online and every crew has to actually investigate**.

## Why it matters
"Same story, different truth" (D-51) is the one idea that makes AFTERHOURS different from every other shooter. Every
mystery we ship (the first-night ledger, Case Files, Clue Hunts, later the Great Mystery) is produced by this one
builder. If it is wrong, everything on top of it is wrong.

## Detailed flow
1. A **case template** is a data file (`server/src/mystery/templates/<id>.ts`: a TypeScript object, because Nakama can't import JSON; D-151): the story text, **slots** (e.g. WHO,
   WHERE, WHEN, HOW), the **candidates** for each slot (e.g. 5 suspects, 4 places, 6 times, 3 methods), and **clue
   kinds** (document, phone, key, footage, witness note) with text patterns.
2. `buildCase(templateId, seed)` picks the **truth**: one candidate per slot, using a seeded random generator
   (same seed → same case, always).
3. It then generates **clues** (D-150): 4 rule clues plus 0–1 red herring. Each clue holds 1–3 facts about the truth, each
   written as a rule the checker understands; every wrong candidate is ruled out by two clues:
   - *eliminates*: "Rafiq was on the night ferry at 2 AM" → WHO ≠ Rafiq or WHEN ≠ 2 AM.
   - *links*: "the key fits a Pier 4 lock" → WHERE = Pier 4 **if** HOW = break-in.
   - *narrows*: "the ledger ink is from after midnight" → WHEN ∈ {after midnight}.
   - Plus 0–2 **red herrings** that are true but useless (never false: we never lie to players).
4. Each clue gets a **player text** (filled from the template patterns, en/hi/Hinglish) and a **kind** (what object it
   is in the world). The rule part never leaves the server.
5. The builder hands the case to the solvability checker (SYS-M2). If it fails, it rebuilds **only the clues** with the
   next sub-seed, keeping the truth so the answer stays fair across seeds (max 50);
   if all fail, the template is flagged broken and the case is not served.
6. Output stored server-side: `{caseId, templateId, seed, truth, clues[]}`. Clients and match servers only ever get
   `{clueId, kind, text}` for clues the player has **earned**.

## Acceptance criteria
- **AC1:** `buildCase(t, s)` is deterministic: the same template and seed give byte-identical output on every run.
- **AC2:** Different seeds give different truths: over 1,000 seeds every candidate of every slot is the truth at least
  once, and no candidate is the truth more than 2× its fair share.
- **AC3:** Every case served has passed SYS-M2 (one answer, solvable, no single giveaway clue).
- **AC4:** No clue text is false. Red herrings are true and are marked so the checker ignores them.
- **AC5:** The truth and clue rules are never sent to any client or match server (checked by a test that scans every
  RPC response and match-server payload for the truth fields).
- **AC6:** Three templates ship with Stage A: *The Mehra Ledger* (first night, DR-009), *Pier 4 Break-in* and
  *The Stopped Clock* (Case Files, SYS-M7).
- **AC7:** Building one case takes < 50 ms on the dev server (Nakama JS runtime).

## Edge cases
| Case | Handling |
|---|---|
| A template has too few candidates to hide the answer | Template validation rejects it (≥ 3 candidates per slot) |
| Seed collides with an old case in the same World | Seeds are `hash(worldId, caseNo)`; uniqueness checked on insert |
| Template edited while cases are live | Templates are versioned; a live case keeps the version it was built with |
| Clue text pattern produces an offensive or real-person name | Names come only from fictional name lists; text passes `text_safety.ts` at build time |

## Safety, privacy & owner rules
- Fictional people, places and brands only. No real crimes, no real victims.
- No gambling (D-93): accusations cost nothing but attempts; no wagers on answers.
- Stores no personal data; a case is game data.

## Tech notes
- New folder `server/src/mystery/` (Agent B): `rng.ts` (seeded PRNG, e.g. mulberry32), `template.ts` (schema +
  validation), `builder.ts`, `templates/*.json`.
- The rule format is shared with SYS-M2 (`rules.ts`): each rule is `{slot, op: "eq"|"neq"|"in"|"notin", values, if?}`.
- Pure functions, no Nakama calls inside, so they run in Node tests and in Nakama.

## Telemetry
Cases built per template, sub-seed retries, templates flagged broken.

## Test plan
- `server/test/mystery_builder.test.js`: determinism (AC1), distribution over 1,000 seeds (AC2), no-false-clue check
  (AC4), payload scan (AC5), timing (AC7).
- CI runs it with every server test (`cd server && npm test`).

## Out of scope
Clue placement in the 3D world (SYS-M3); answer checking (SYS-M6); World-level Great Mystery (W13, Stage B).
