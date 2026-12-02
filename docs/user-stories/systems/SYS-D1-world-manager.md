# SYS-D1 — World manager: open, merge and archive Worlds

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| D1 (vision §19.5) | Agent B (builds; Lead approved) | D | P0 | SYS-W1, SYS-W14, DR-048 Legend Worlds | D-56, D-02 |

## Story
As **the team running AFTERHOURS**, I want **to open new Worlds when the game grows, merge quiet ones and archive
finished ones**, and as a **player**, I want **my World never to feel empty**, so that **every World stays healthy**.

## Why it matters
Many Worlds (Stage D) need a safe way to start, combine and end them.

## Detailed flow
1. **World health:** players active per night, crews, mystery progress, economy health → a score on the admin dashboard.
2. **Open** a World: new seed, empty state, announced in World cards (DR-011).
3. **Merge**: two low-health Worlds at the same Chain point; characters move, crews keep names (clash → suffix),
   turf and the mystery reset to the healthier World's state; players warned 7 days ahead.
4. **Archive**: finished Worlds become read-only Legend snapshots (DR-048).

## Acceptance criteria
- **AC1:** Merge is a dry-run first, with a report of every conflict; then applied in one maintenance window.
- **AC2:** No character loses owned cosmetics or account progress in a merge.
- **AC3:** Each new World's cost is shown before opening (D-02).
- **AC4:** Players get a 7-day notice in the app before a merge or archive affects their World.

## Edge cases
| Case | Handling |
|---|---|
| Two characters of one account in merged Worlds | Player chooses which one stays active; the other is kept read-only |
| Two crews with the same name | The smaller crew gets a short suffix; both are told before the merge |

## Safety, privacy & owner rules
Bans and blocks carry over; merge never exposes private data.

## Tech notes
`server/src/world/manager.ts`, admin screens in mod tools.

## Telemetry
Health score per World, merges, archive sizes.

## Test plan
Merge dry-run tests with fixture Worlds.

## Out of scope
Cross-World arenas (DR-044).
