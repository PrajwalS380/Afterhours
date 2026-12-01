# infra/

| Path | What |
|---|---|
| `game-server/Dockerfile` | Wraps the CI-exported Godot dedicated server (OPS-004). Build context = folder holding `afterhours_server.amd64` / `.arm64`. Token via `GAME_SERVER_TOKEN`. |

Docker Compose stack (Nakama, Postgres, game server, Caddy) arrives in OPS-005; server setup scripts in OPS-006.
