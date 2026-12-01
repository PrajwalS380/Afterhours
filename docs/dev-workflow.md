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
| Server admin | Phone | Termux SSH or Actions workflows ("restart server" buttons) |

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

## Testing strategy
- **Unit tests:** GUT (Godot Unit Test) run headless in CI.
- **Simulation tests:** headless server + bot clients play full matches in CI (catches netcode and rules bugs without people).
- **Device tests:** owner's phone + playtest group; later Firebase Test Lab free quota for device coverage.
