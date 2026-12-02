# OPS-004 — Dedicated server build

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 01 Platform & DevOps | Lead | 0 | P0 | ✅ Built | OPS-001 | T-13, D-30 |

## Story
As **the developer**, I want **the same project exported as a Linux headless game server**, so that **matches run on our own servers with the exact same rules as the phone**.

## Why it matters
One codebase, two roles (`NetService.is_server_mode()`): offline and online play can never drift apart.

## Detailed flow
1. CI exports a Linux headless server binary.
2. A Docker image is built from it and smoke-tested in CI (not pushed, D-30).
3. The server starts with `--server --port --match-id --token` and requires `GAME_SERVER_TOKEN`.
4. `tools/ci/server_smoke.sh` connects a client with the right token (ping) and a wrong one (rejected).

## Acceptance criteria
- **AC1:** Server binary builds on every code PR.
- **AC2:** Correct token connects; wrong token is rejected, for the binary and the container.
- **AC3:** Server prints its DTLS certificate (`SERVER CERT`) for clients to pin (T-32).
- **AC4:** Image builds in CI; the VM builds its own image from the CI binary during deploy.

## Edge cases
| Case | Handling |
|---|---|
| Missing token env | Server refuses to start with a clear message |
| Port in use | Exits with an error; allocator picks another port |

## Safety, privacy & owner rules
- Per-match tokens; DTLS-encrypted traffic.

## Tech notes
- `game/server/server_main.gd`, `server_heartbeat.gd`, `tools/ci/server_smoke.sh`.

## Telemetry
Server start failures (logs).

## Test plan
- `server_smoke.sh` in CI.

## Out of scope
Allocator (OPS-008).

## Status
✅ Built — #2
