# DR-006 — Character record: appearance storage, selfie privacy and moderation

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 2 — Enter the Night | Agent B | A | P0 | DR-004, avatar AVA-002/010 (built), economy.ts | D-60, D-66, D-100 |

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As **a player who just built a character at the mirror**, I want **my look saved on the server as parameters (never as my photo), restored on any phone, and protected from abuse**, so that **my character is mine everywhere while my real face stays private**.

## Why it matters
The selfie-to-character feature is powerful and sensitive. The server must never receive a face photo, and the look itself must not be used to impersonate real people or show hate symbols.

## Detailed flow
1. The client sends an **appearance record**: version, face sliders, skin, hair, body, outfit ids, tattoos/piercings ids, lighting preset is local only.
2. The server validates every value against allowed ranges and the item catalogue the player owns or the free set.
3. Moderation checks: banned tattoo/emblem ids, celebrity-like preset flags (presets reviewed by us), outfit combinations flagged by moderators later.
4. Free re-edits: face and hair edits are free once per week; outfits are free to change any time (owned items). Extra face re-edits are **not sold**: the next free edit unlocks after the weekly cooldown (no link between money and changing your face).
5. Restore: signing in on a new phone loads the record (AVA-010).

## Acceptance criteria
- **AC1:** The API accepts parameters only; any field that looks like image data is rejected; a test asserts no binary payloads are accepted.
- **AC2:** Values outside ranges or unowned items are rejected with coded errors.
- **AC3:** Banned ids (hate symbols, real brands) can't be saved; the list is server data updated without a client release.
- **AC4:** One free face/hair re-edit per 7 days, tracked per account; no paid re-edits of any kind (coins can later be bought with real money, so face edits never cost coins).
- **AC5:** Records are versioned so the client can migrate old records.
- **AC6:** Other players receive only the fields needed to render the character (no internal flags).
- **AC7:** Reports on a look (impersonation, hate) create a moderation item with the record snapshot.
- **AC8:** Moderators can force-reset a look to a default preset with a reason (logged).

## Edge cases
| Case | Handling |
|---|---|
| A look resembles a real celebrity | Reports + moderator reset; presets never based on real people |
| Client sends an old record version | Server migrates or asks the client to migrate |
| Item later removed from the catalogue | Rendered as the closest default; the owner keeps a refund in in-game money |
| Impersonating another player's look exactly | Allowed for general looks (people can look alike); name + look impersonation handled by D-100 reports |

## Safety, privacy & owner rules
- The selfie never leaves the phone; the server stores parameters only.
- Hate symbols and real brands blocked.
- Moderation with logs.

## Tech notes
- `server/src/social/appearance.ts`: `appearance_set`, `appearance_get`; storage collection `appearance`, key `current`, others read the render subset only through `appearance_get`, which hides it from blocked players (no public-read storage).

## Telemetry
Selfie vs preset ratio (client-reported flag only), re-edit rate, rejected values, reports on looks.

## Test plan
- `social_appearance.test.js`: validation, ownership, banned ids, weekly free edit, migration, moderator reset.

## Out of scope
The mirror UI and on-device analysis (DR-004).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P5 humans: the record stores enough parameters for realism (skin undertone, wrinkle level, scars, freckles, hair density, body fat/muscle) rather than cartoon sliders.
