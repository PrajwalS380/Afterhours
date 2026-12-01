# Epic 01 — Platform, Infrastructure & DevOps (OPS)

### OPS-001 — Godot project skeleton
As the developer, I want a clean Godot 4 project structure so that all future work has a consistent home.
- Priority: P0 · Stage: 0
- AC:
  - Folders: `game/` (client+server shared), `server/` (Nakama modules), `infra/`, `tools/`, `assets/`, `docs/`.
  - Autoloads for `BackendService`, `NetService`, `Settings`, `EventBus`.
  - `assets/LICENSES.md` exists.
  - Project opens in the Godot Android editor without errors.

### OPS-002 — CI: Android debug build
As the owner, I want every PR to produce an installable APK so that I can test on my phone.
- Priority: P0 · Stage: 0
- AC:
  - GitHub Actions exports a debug APK headless using a pinned Godot version (T-11), on every PR to `main` (D-21).
  - APK is arm64-only (D-26) and signed with the shared debug key (D-23), so new builds install over old ones.
  - APK attached as a workflow artifact and downloadable from the phone.
  - Build fails visibly if export fails.

### OPS-003 — CI: release AAB with signing
As the owner, I want signed release bundles so that I can upload to Google Play.
- Priority: P1 · Stage: 2
- AC:
  - Keystore stored as GitHub encrypted secret; never committed.
  - Workflow on tag `v*` builds a signed AAB.
  - Version code auto-increments.

### OPS-004 — Dedicated server build
As the developer, I want the same project exported as a Linux headless server so that matches run on our infrastructure.
- Priority: P0 · Stage: 0
- AC:
  - CI exports linux arm64 and x86_64 headless server binaries.
  - Docker image published to GitHub Container Registry. *(Proposed change D-30, Recommended: images are built and tested in CI on every PR but not pushed; the VM builds the image from the CI-built binary during deploy, to stay inside the free 500 MB private storage.)*
  - CI test: a client connects with the right token and gets a ping; a wrong token is rejected (binary and Docker container).
  - Server starts with `--port`, `--match-id`, `--token` arguments.

### OPS-005 — Nakama + Postgres stack
As the developer, I want Nakama and Postgres running via Docker Compose so that the backend can be rebuilt anywhere.
- Priority: P0 · Stage: 0
- AC:
  - `infra/docker-compose.yml` runs Nakama, Postgres and one always-running game server (the allocator itself is OPS-008, Stage 1 — D-27).
  - Secrets via `.env` (template committed, real file not).
  - Health endpoint checked by CI deploy.
  - CI end-to-end test: the headless app signs in (device ID, dev only), passes the health check, gets the game server address from Nakama and pings it over UDP (`tools/ci/stack_smoke.sh`).

### OPS-006 — Oracle free VM provisioning
As the owner, I want scripted setup of the dev server so that I can recreate it from my phone.
- Priority: P0 · Stage: 0
- AC:
  - Script installs Docker, firewall rules (Nakama ports, UDP range for game servers), and the stack.
  - Stays within Always Free limits (2 OCPU / 12 GB total A1); no Pay-As-You-Go upgrade (D-25).
  - Server can be destroyed and fully rebuilt from scripts alone (Oracle may reclaim idle free VMs).
  - HTTPS name via DuckDNS (D-24).
  - README step-by-step doable from phone (OCI web console + Termux/Actions). → `docs/ops/oracle-setup.md` (no Termux needed, T-17).
  - `infra/setup.sh` is idempotent: re-running keeps existing secrets; CI runs it twice on Ubuntu 24.04.

### OPS-007 — Deploy workflow
As the owner, I want merging to `main` to deploy to the dev server so that I never deploy by hand.
- Priority: P0 · Stage: 0
- AC:
  - Actions deploys via SSH with a deploy key secret. (`.github/workflows/deploy-dev.yml`, T-18; skips cleanly until the server is configured.)
  - After deploying, CI verifies the live server from outside: HTTPS sign-in → game server address → UDP ping.
  - A release that does not become healthy is replaced by the previous one automatically; database data survives releases.
  - Rolling restart without killing in-progress matches. *(Delivered with OPS-008 in Stage 1 — no matches exist in Stage 0, D-27.)*
  - Manual "rollback to previous" workflow button. (`.github/workflows/rollback-dev.yml`; can also target a named release.)

### OPS-008 — Match allocator
As the backend, I want to start a game server process per match so that each match is isolated.
- Priority: P0 · Stage: 1
- AC:
  - Nakama module requests a server; allocator returns host/port/token.
  - Processes cleaned up after match end or 25 min max.
  - Allocation failure returns players to queue with message. *(Done — T-28: Nakama check-ins + `find_match`, per-match tokens, one match per process, 25-min watchdog, two servers in the dev stack.)*

### OPS-009 — BackendService abstraction
As the developer, I want all backend calls behind one client interface so that we can swap providers later.
- Priority: P1 · Stage: 1
- AC:
  - No direct Nakama SDK calls outside `BackendService`.
  - Mock implementation for offline/unit tests.

### OPS-010 — Error tracking
As the owner, I want crashes and errors reported automatically so that I can fix them from my phone.
- Priority: P1 · Stage: 1
- AC:
  - Sentry integrated in client and server with release tags.
  - No personal data (names, chat text) in error payloads. *(Done in code (T-27); switched on when the owner adds `SENTRY_DSN` — `docs/ops/sentry-setup.md`. Native crash capture later.)*

### OPS-011 — Automated tests
As the developer, I want unit and simulation tests in CI so that changes don't break the game.
- Priority: P0 · Stage: 1
- AC:
  - GUT unit tests run headless on every PR.
  - Simulation test: headless server + 12 bot clients complete a LAST CALL match. *(Step 1.5a: full 16-minute 12-bot LAST CALL simulation in CI. Step 1.7: online version in CI — server + 3 headless phones over real UDP.)*
  - PR blocked if tests fail.

### OPS-012 — Content packs on R2
As a player, I want maps and cosmetics to download separately so that the first install is small.
- Priority: P1 · Stage: 4
- AC:
  - Packs versioned with a manifest; checksum verified.
  - Resume on interrupted download; Wi-Fi-only option.
  - Base APK under 150 MB.

### OPS-013 — Backups
As the owner, I want nightly encrypted database backups so that we never lose player data.
- Priority: P0 · Stage: 2
- AC:
  - Nightly `pg_dump`, encrypted, uploaded to R2; 14 daily + 8 weekly kept.
  - Monthly restore test documented.

### OPS-014 — Monitoring & alerts
As the owner, I want alerts on my phone when servers are down so that I can react fast.
- Priority: P1 · Stage: 2
- AC:
  - Uptime check for Nakama and allocator; alert via email/Telegram.
  - Dashboard: CCU, matches running, CPU/RAM.

### OPS-015 — Environment separation
As the owner, I want dev and prod environments so that testing never affects real players.
- Priority: P1 · Stage: 4
- AC:
  - Separate configs, databases and secrets.
  - Client build flavor selects environment.

### OPS-016 — Paid Mumbai VPS migration
As a player in India, I want low ping so that combat feels fair.
- Priority: P0 · Stage: 4
- AC:
  - Stack migrated to a Mumbai-region VPS within approved budget (gate G2).
  - Median ping from major Indian cities measured and logged.
