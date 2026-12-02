# AVA-001 — Base body pipeline

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 04 Avatar | Lead | 2 | P0 | ➡️ Replaced | SYS-W15 | D-60, T-46 |

> **Replaced by SYS-W15 realistic avatar v1.** This file is kept as the complete record of the original intent; build the replacement story, which supersedes it where they differ.

## Story
As **the developer**, I want **realistic base bodies built by scripts, not by hand in a desktop editor**, so that **we get many body types without an artist and a phone-only workflow still works**.

## Why it matters
Realistic people are the biggest realism gap (review §4.6). A scripted pipeline is the only way to build them from a phone.

## Detailed flow
1. A CI job runs headless Blender with an open human generator (CC0 output) to build base meshes with one shared skeleton.
2. Presets across genders, heights and builds are exported to glTF.
3. LOD0–LOD3 are generated automatically; meshes are imported into Godot.
4. The avatar system (SYS-W15) assembles characters from these bases.

## Acceptance criteria
- **AC1:** Base meshes generated in CI from a script; no hand editing.
- **AC2:** One shared skeleton for all bodies and clothes.
- **AC3:** LOD0–LOD3 generated automatically.
- **AC4:** Licence of every source recorded.
- **AC5:** Body variety: at least 2 bases × 6 builds.

## Edge cases
| Case | Handling |
|---|---|
| Blender version change | Pinned version, cached in CI |
| Generator licence unclear | Not used |

## Safety, privacy & owner rules
- No real celebrities' likeness; no hate symbols; fictional brands only.
- Cosmetic only: no look ever changes hitboxes or gameplay.

## Tech notes
- `tools/avatars/build_bases.py` (headless Blender), output `game/art/characters/bases/`.
- See SYS-W15 for the full avatar v1.

## Telemetry
Build time and mesh/LOD sizes per CI run (build log, not player data).

## Test plan
- CI job checks mesh count, bone names, LOD triangle budgets.

## Out of scope
Faces, skin, hair, clothes (SYS-W15, AVA-003 … AVA-007).

## Status
➡️ Replaced — SYS-W15 realistic avatar v1
