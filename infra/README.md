# infra/

The dev server stack (OPS-005). Same files run on the Oracle VM and in CI.

| Path | What |
|---|---|
| `docker-compose.yml` | Postgres, Nakama, the game server and Caddy. |
| `.env.example` | Every setting the stack needs. Copy to `.env` (never committed). On the VM `setup.sh` generates it (OPS-006). |
| `nakama/config.yml`, `nakama/start.sh` | Nakama settings (non-secret) and start script (reads secrets from env). |
| `caddy/Caddyfile` | Public HTTPS entry → Nakama. Free certificate for the DuckDNS name (D-24). |
| `setup.sh` | Turns a plain Ubuntu 24.04 VM into a stack host: Docker, firewall, DuckDNS updater, generated secrets in `/opt/afterhours/.env`. Idempotent; run by the deploy workflow (OPS-006/007, T-17). |
| `activate_release.sh` | Runs on the server: starts a release, keeps the previous one for rollback, auto-reverts if unhealthy, prunes old releases (OPS-007, T-18). |
| (allocator) | `game-server-1/2` check in with Nakama (`server_heartbeat`); players get a server from `find_match` (OPS-008, T-28). |
| `game-server/Dockerfile` | Wraps the CI-exported Godot dedicated server (OPS-004, D-30). |

Ports open to the internet: **80/443 TCP** (Caddy) and **7777–7780 UDP** (game servers; 7779 and 7780 are Kaalvansh's islands). Nakama's admin console listens on the VM only (`127.0.0.1:7351`). One command for all of it: `tools/deploy/free_server.sh`, see `docs/ops/free-server.md`.

Run locally (needs Docker): `cd server && npm run build`, export the Linux server, then `tools/ci/stack_smoke.sh`.
