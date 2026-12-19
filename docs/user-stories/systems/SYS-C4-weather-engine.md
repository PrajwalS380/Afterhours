# SYS-C4 — Weather engine: storms, whiteouts and forecasts as server events

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| C4 (vision §19.4) | Lead (visuals, match effects) + Agent B (schedule) | C (rain already in A/B) | P0 | SYS-W1, rain/wet look (built, R3), DR-027 survival | D-60, D-65, D-73 |

## Story
As a **player crossing the mountains**, I want **weather that is forecast, shared by everyone and changes how I
play** (snowstorms cut visibility, wind pushes ropes, rain makes roads slick), so that **I plan around it like a real
expedition**.

## Why it matters
Survival (DR-027), avalanches, the Crossing (DR-026) and later sandstorms/tides need one weather system.

## Detailed flow
1. Weather per region is a **seeded schedule** on the server: rain, heavy rain, fog, wind, snow, whiteout, sandstorm.
2. **Forecasts:** a short one at camps by radio (next 2 in-game hours, DR-027) and a long one in the phone app (next 2 in-game nights); both are right about 80 % of the time.
3. Match servers receive the current weather; effects that change gameplay (visibility, grip, wind on ropes, cold)
   are server rules; looks are client-side.
4. Quality tiers scale visuals; gameplay effects are the same on every phone (fairness).

## Acceptance criteria
- **AC1:** Same weather for everyone in a region at the same time.
- **AC2:** Gameplay effects identical across tiers (test: visibility rule doesn't depend on fog rendering).
- **AC3:** Forecast accuracy measured in the sim within 75–85 %.
- **AC4:** Frame budget held in the heaviest weather on mid-range phones.

## Edge cases
| Case | Handling |
|---|---|
| Low tier can't render volumetric fog | Distance fog + same server visibility rule |
| Weather change mid-match | Smooth 30 s transition |

## Safety, privacy & owner rules
No cost. Photosensitivity: lightning flashes limited and respect reduced motion.

## Tech notes
`server/src/world/weather.ts`, `game/fx/weather/`.

## Telemetry
Weather time per type, deaths by weather, forecast checks.

## Test plan
Weather schedule determinism tests; perf capture per weather type.

## Out of scope
Avalanches and survival rules (DR-027).

## Gap plan (2026-12-11, D-1173)
Built: weather engine, match effects, forecast app (D-1167–D-1169). **Still to build:** the allocator passes each World's region weather to the match server (Agent B, B-44; the server's `--weather` flag exists). Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (D-1188, L-150):** a match starts with its World's coast weather at that moment (find_match sends the World; the matchmaker passes the weather to the game server).
