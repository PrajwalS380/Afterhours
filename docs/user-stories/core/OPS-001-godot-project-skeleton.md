# OPS-001 — Godot project skeleton

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 01 Platform & DevOps | Lead | 0 | P0 | ✅ Built | — | T-11, D-21 |

## Story
As **the developer**, I want **a clean Godot 4 project structure with shared autoloads**, so that **all future work (client, server, tests, tools) has one consistent home**.

## Why it matters
The same Godot project runs as the phone app and as the game server (T-13). A clear layout keeps two agents from colliding and lets a phone-only workflow find files quickly.

## Detailed flow
1. Godot project at repo root; game code in `game/`, tests in `tests/`, Nakama code in `server/`, infra in `infra/`, scripts in `tools/`, docs in `docs/`.
2. `docs/`, `infra/`, `server/`, `tools/` carry `.gdignore` so Godot skips them.
3. Autoloads registered in `project.godot`: `BackendService`, `NetService`, `Settings`, `EventBus`, `Graphics`, `LiveOps`, `ErrorReporter`.
4. A licence record for third-party assets lives next to each asset (CC0 fetch tool writes `LICENSE.txt`).

## Acceptance criteria
- **AC1:** Folder layout as in the flow; `.gdignore` present in the four non-game folders.
- **AC2:** Autoloads load headless without errors (`compile_all.gd` passes).
- **AC3:** `godot --headless --path . --import` finishes with no errors on a clean checkout.
- **AC4:** Every third-party asset has a licence record; no asset without one is committed.
- **AC5:** The project opens in the Godot Android editor without errors.

## Edge cases
| Case | Handling |
|---|---|
| Downloaded assets not present (git-ignored) | Scenes skip missing assets; CI still passes |
| New top-level folder needed | Lead decides and records it in CLAUDE.md conventions |

## Safety, privacy & owner rules
- No secrets in the repo (`.env` templates only).
- Fictional names in all assets.

## Tech notes
- `project.godot`, `game/autoload/*.gd`, `.gdignore` files.
- Compile check: `godot --headless --path . --script res://tests/tools/compile_all.gd`.

## Telemetry
CI import/compile time per PR (build logs only).

## Test plan
- `tests/unit/test_project_config.gd` checks autoloads and key settings.
- CI import + compile check on every PR.

## Out of scope
Build pipelines (OPS-002, OPS-004).

## Status
✅ Built — #1
