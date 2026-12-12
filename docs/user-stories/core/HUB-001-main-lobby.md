# HUB-001 — Main lobby

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 06 Hub & lobby | Lead | 2 | P0 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **an attractive lobby with my avatar and party on a night rooftop**, so that **the game feels premium from the first screen**.

## Why it matters
First impression and the home screen people see daily.

## Detailed flow
1. Night rooftop in the rain, city skyline, my avatar.
2. PLAY with the chosen mode; People, Look, Profile, Alerts; dev tools under More.
3. Party avatars, phone and store entries.

## Acceptance criteria
- **AC1:** Shows avatar(s), Play, mode select, phone, store, profile.
- **AC2:** Loads in under 5 s on mid-range phones after first launch.
- **AC3:** Battery saver lowers effects (GFX-004).
- **AC4:** Fits all screen sizes.

## Edge cases
| Case | Handling |
|---|---|
| Weak phone | Low tier backdrop |
| Offline | Offline modes only |

## Safety, privacy & owner rules
- No other players' personal data shown in the lobby; party avatars only for party members.

## Tech notes
- `game/scenes/boot/boot.gd`, `lobby_backdrop.gd`.

## Telemetry
Lobby load time.

## Test plan
- `test_lobby.gd`.

## Out of scope
Hideout as lobby (DR-010).

## Status
🟡 Partly built — Built: night rooftop lobby with my avatar, PLAY + mode, People/Look/Profile/Alerts, Store and Party buttons (#53, #74, #77). Missing: party members' avatars on the rooftop and the phone entry (PHN-001).

## Gap plan (2026-12-11, D-1173)
**Phone check.** AC2: the new Device check screen measures lobby load time on the owner's own Android phone and gives a report to paste back. Whole list: `docs/plans/2026-12-gap-plan.md`.
