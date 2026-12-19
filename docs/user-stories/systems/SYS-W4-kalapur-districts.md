# SYS-W4 — Kalapur districts: building the city, block by block

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| W4 (vision §19.3) | Lead (+ art later) | A (Docks) → B (more districts) | P0 | SYS-W3, CC0 asset pipeline (built, R3), Realism Book | D-53, D-60, D-65, T-46, D-02 |

## Story
As a **player**, I want **Kalapur to look and feel like a real Indian port city at night (docks, chawls, market,
station, Fort)**, so that **I believe in the place and want to explore it**.

## Why it matters
The city is the stage for everything. The Docks hero block proved the look (R3, PR #193); now the same recipe has to
be repeated for every district without losing quality.

## Detailed flow
1. **Recipe per district** (from R3): blockout greybox → collision + gameplay pass (cover, routes, clue spawn tags)
   → materials (master shader) → props (CC0 first) → lights → rain/wet → probes → quality tiers → streaming cells.
2. Order: **Docks** (Stage A, done as hero block) → **Market** → **Chawls & rooftops** → **Station** → **Fort &
   clock tower** (Stage B). Each district is one PR series.
3. Each district ships with a **hero render set** (`tests/tools/hero_render.tscn` style) so the owner can review
   real screenshots on the phone.
4. Gameplay check: `map_check.tscn` (reachability, spawn safety), bot sim runs on it, LAST CALL / Clue Hunt playable.

## Acceptance criteria
- **AC1:** Every district passes the realism review gate (GFX-007 G1 bar) on the owner's phone screenshots.
- **AC2:** Frame budget on the mid-range target (GFX-003) and memory budget (SYS-W3) met.
- **AC3:** Only CC0 or self-made assets; every third-party asset has a licence record (like `polyhaven_fetch.py`).
  Any paid asset or artist is priced first and owner-approved (D-02).
- **AC4:** Fictional names on every sign; Hindi/English signs where natural.
- **AC5:** Every district has clue spawn tags (SYS-M3), cover and at least 3 routes between key points.

## Edge cases
| Case | Handling |
|---|---|
| CC0 assets missing for an Indian-specific prop (auto-rickshaw, chai stall) | Build from simple meshes in code/`.tscn`, or flag for paid art |
| Download host blocked | Assets stay git-ignored and fetchable; CI skips missing assets (as in R3) |

## Safety, privacy & owner rules
Fictional city; no real religious sites used as combat areas; no real brands.

## Tech notes
Per district: `game/scenes/<district>/`, manifest entries in `tools/assets/polyhaven.manifest.json`.

## Telemetry
Time in district, deaths per area (balance), frame time per district.

## Test plan
map_check + bot sim + hero renders per district in CI (renders as artifacts).

## Out of scope
Other islands (SYS-C7, SYS-C9).

## Gap plan (2026-12-11, D-1173)
**Realism.** Harbour sectors after the Docks, one by one: Old Port, Fish Market, Container Yard, Cliffs (covers LC-002). Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built, part (2026-12-11, D-1196):** a review of all nine Harbour sectors; lived-in detail added (roof water tanks, AC units, lit hoardings with fictional brands, overhead wires), looks only. The sectors still read empty because of the layout; a denser ring of shop-house fronts along the roads is recommended and waits for the owner (it changes cover and sightlines).
