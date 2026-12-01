# Phone-First Development Workflow

Goal: the owner builds AFTERHOURS from an Android phone. No PC assumed.

## What happens where

| Task | Where | How |
|---|---|---|
| Plan, write docs, user stories | Phone | Claude Code (this chat) → repo |
| Write game code (GDScript), scenes (`.tscn`), resources | Phone | Claude Code writes text files, opens PRs |
| Review & merge changes | Phone | GitHub app / web |
| Build Android APK/AAB | Cloud | GitHub Actions headless Godot export |
| Build game server + Docker image | Cloud | GitHub Actions |
| Deploy servers | Cloud | Actions → SSH deploy to VM (Docker Compose) |
| Install & test the game | Phone | Download APK from Actions artifact / Firebase App Distribution (free) |
| Visual tweaks: lighting, placement, materials | Phone | **Godot Android editor** (official, Play Store) |
| On-device builds when needed | Phone | Godot Android editor + **GABE** build companion |
| Asset processing (LODs, retargeting, atlases) | Cloud | **Blender headless in CI**, Python scripts written by Claude |
| Debugging crashes | Phone | Sentry dashboard + logs in Actions |
| Server admin | Phone | Actions workflows (Deploy / Rollback buttons); Termux SSH only for rare cases |
| Dev server setup (once) | Phone | Oracle console + GitHub settings: `docs/ops/oracle-setup.md` |

## What genuinely needs a bigger screen
- Detailed level art and lighting passes are slow on a phone screen. Options in order of cost:
  1. Godot Android editor on the phone (₹0).
  2. Android tablet or a phone with DeX/desktop mode + Bluetooth keyboard/mouse (one-time purchase, optional).
  3. Rented cloud PC by the hour, only for occasional heavy sessions (stays inside ₹3k ceiling only if used a few hours a month).
- Being honest: an AI coding assistant cannot replace an editor for *art decisions*. The editor-on-phone covers this at prototype quality; more art polish later may need option 2 or 3.

## Daily loop
1. Owner picks a user story from `docs/user-stories/`.
2. Claude implements it on a branch, adds tests, opens a PR.
3. CI runs tests and produces an APK.
4. Owner installs the APK, plays, comments on the PR.
5. Merge → auto-deploy to dev server.

## Installing a build on your phone
1. Open the PR on github.com in your phone browser (signed in) → **Checks** → **CI** → **Summary** (or the direct run link Claude posts).
2. Under **Artifacts**, tap `afterhours-dev-build-<number>` — it downloads a `.zip`.
3. Open the `.zip` in your Files app → tap `afterhours-dev.apk` → **Install** (allow "install unknown apps" once for your Files app or browser).
4. The app is called **AFTERHOURS Dev**. Its boot screen shows the build number, so you always know which build you are testing.
- New builds install over old ones (same debug key, D-23). Going back to an *older* build needs an uninstall first.
- Artifacts are kept 7 days to stay inside GitHub's free storage (D-21).
- The GitHub mobile app does not show artifacts — use the browser.

## Testing strategy
- **Unit tests:** a small built-in runner (`tests/test_runner.tscn`, T-12) runs headless in CI; GUT re-evaluated in Stage 1.
- **Bot simulation:** CI runs Bot Practice with every seat played by a bot for 2 simulated minutes (≈3 s real) and checks that fights, downs and eliminations happen without errors.
- **Training Range smoke test:** CI runs the Training Range scene for 150 frames and fails on any error.
- **Screenshots:** Claude renders scenes on a virtual screen (software Vulkan) to check the look before you install (`tests/tools/screenshot.tscn`).
- **Boot smoke test:** CI runs the real first screen for 120 frames and fails on any script error.
- **Nakama module tests:** the TypeScript server module is compiled and its functions run against fake Nakama objects (`server/test/`).
- **Full stack test:** CI starts Postgres + Nakama + game server + Caddy with throwaway secrets and runs the real Stage 0 path end to end (`tools/ci/stack_smoke.sh`).
- **Server connection test:** CI exports the dedicated server, starts it (as a binary and as a Docker container) and checks that a client with the right token connects and gets a ping, and a wrong token is rejected (`tools/ci/server_smoke.sh`).
- **Simulation tests:** headless server + bot clients play full matches in CI (catches netcode and rules bugs without people).
- **Device tests:** owner's phone + playtest group; later Firebase Test Lab free quota for device coverage.
