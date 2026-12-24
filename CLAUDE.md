# AFTERHOURS — working rules for Claude

Product owner: Prajwal (works from an Android phone via Claude Code; no PC assumed).

**The game's new name is KAALVANSH** (D-1560, Confirmed by the owner 2026-12-22). The app and code still say AFTERHOURS:
the owner wants realism in the entire game finished first (docs/plans/realism-detail-pass.md, Round 3), then the rename
everywhere. Don't start new things under the old name.

## The goal (fixed, D-1620)
More realistic and more cinematic than BGMI. Read `docs/goal.md` and the approved plan `docs/kaalvansh/README.md`. The plan and the pace may change; the goal may not, unless the owner says so.

## Before doing anything
1. Read `docs/decisions.md`. Only items marked **Confirmed** are fixed. Never present a recommendation or assumption as confirmed.
2. Never silently make an important product or technical decision. Propose it, add it to `docs/decisions.md` as **Open** or **Recommended**, and ask.
3. Explain technical choices in simple English.

## What the game is (24 December 2026, D-1789)
Kaalvansh is a **survival game**: read `docs/kaalvansh/bible/58` to `62` first, they stand above all other chapters. Clues and
mysteries have left the game. Don't build anything for them. The player's experience comes first (chapter 61).

## Three agents work on this repo
**Agent C** (vehicles, guns, props, places, sky and light) follows `docs/team/agent-c-tasks.md`, works from and opens PRs to
`core/menu-look`, and reports in `docs/team/status-agent-c.md`. Its decision IDs start at D-3001. The newest code is on `core/menu-look`, not `main`.
Read `docs/team/README.md` first. **Lead (Agent A)** is tech lead: it owns the game client, CI, shared files and
**all user stories** (writes, reviews, approves) and reviews all code. **Agent B** is a developer: it builds server code
in `server/src/social/`, `server/src/mystery/` and `server/src/world/` from Lead-approved stories, follows
`docs/team/agent-b-tasks.md` and reports in `docs/team/status-agent-b.md`. Agent B's decision IDs start at D-100 / T-100.

## Constraints that always apply
- Budget (D-02, Confirmed): month 1 ₹2,000; from month 2 **₹1,000/month maximum**. Stage 0–1 infrastructure must be **₹0**. Google Play Console is bought only near Stage 2 with approval. Flag any change that adds recurring cost.
- Repo is private (D-21): keep CI lean — cache downloads, arm64 only, APK builds only on PRs to `main`.
- Development happens from a phone: prefer text-authored assets (GDScript, `.tscn`, `.tres`, scripts) and CI builds over anything that needs a desktop editor.
- 18+ product. Safety, consent and privacy rules in `docs/safety-and-compliance.md` are non-negotiable.
- Never sell competitive advantage, ranks, or access to other people.
- **No reading to play (D-1761, Confirmed, the owner said it twice):** never put sentences or paragraphs on the screen that a player needs to continue. Use pictures, faces, signs, light, sound and movement. One word under a button is the most. `say.line` needs signs, clues go through `KvPicture`. Judge every piece by how it looks and feels to the player first.
- Use fictional weapon, vehicle and brand names. No real firearm trademarks.

## Repo conventions
- Docs in `docs/`, user stories in `docs/user-stories/` with IDs like `LC-012`.
- One branch per story (`stage0/ops-001-skeleton`), one PR each (D-28). Every PR must produce an installable APK. Commit messages in imperative mood.
- Project layout: Godot project at repo root; game code in `game/`, tests in `tests/` (runner: `tests/test_runner.tscn`, T-12). `docs/`, `infra/`, `server/`, `tools/` have `.gdignore` so Godot skips them.
- Run tests locally: `tools/ci/unit_tests.sh 4` (all, in 4 parts at once), or `godot --headless --path . --import` then `godot --headless --fixed-fps 30 --path . res://tests/test_runner.tscn` (tests may `await get_tree().physics_frame`).
- LAST CALL (D-38, T-23): tuning in `game/modes/last_call/last_call_config.gd`; full-match sim `godot --headless --fixed-fps 30 --path . res://tests/integration/last_call_sim.tscn -- --seed 11` (deterministic; CI runs seeds 11 and 7 with `--allow-wipe` and needs an extraction across both, T-30). Map check: `res://tests/tools/map_check.tscn`.
- KAALVANSH survival night (D-1796): `game/kv/survive/`; the Play button of the lab starts it. Rules and numbers in `kv_survive.gd` and `SKY` in `kv_survive_night.gd`. `tools/ci/kv_survive.sh 3` plays a whole night with 11 bots. After houses change, run `tests/tools/kv_eye_blocks.gd` (what the camera must not pass).
- KAALVANSH first night (D-1782): `tools/ci/kv_first_night.sh` lets a scripted player walk the whole night (right name, three wrong names, hands off) and tells when nothing happens for long. Run it after touching `game/kv/play`.
- Online (T-26): server `GAME_SERVER_TOKEN=t godot --headless --path . -- --server --port 7792 --humans 2`; clients `res://tests/integration/net_client_sim.tscn`; whole thing `tools/ci/net_match_smoke.sh 40`. Only `authority` bodies deal damage/pick up; `predicted`/`puppet` bodies never do. Traffic is DTLS-encrypted (T-32): the server prints `SERVER CERT <base64>`, and test clients pass `--cert-b64`.
- Compile check: `godot --headless --path . --script res://tests/tools/compile_all.gd`.
- Translations (UX-007): after adding or changing on-screen text, run `python3 tools/i18n/extract.py` and commit `translations/` (CI checks it). Text with `%` needs `tr("...") % args` to be translatable. Hindi lives in `translations/hi.po` (empty = English).
- Bots (T-21): `BotBrain` only produces InputCommands; tune with `godot --headless --fixed-fps 30 --path . res://tests/integration/bot_sim.tscn -- --seconds 120`.
- Gameplay rules (T-19): intent = `InputCommand`; movement = `PlayerBody.apply_command()` only. Don't add movement logic anywhere else.
- Screenshots without a phone: `xvfb-run -a godot --path . --resolution 1280x720 res://tests/tools/screenshot.tscn -- --out <dir> --view tpp|fpp` (Mesa software Vulkan: `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json`).
- Run a game server from source: `GAME_SERVER_TOKEN=dev godot --headless --path . -- --server --port 7777`. Same project, two roles: `NetService.is_server_mode()` (OPS-004, T-13).
- Nakama server logic: TypeScript in `server/src/` (`cd server && npm test`; every `src/**/*.ts` is compiled and every `test/*.test.js` runs automatically). Social RPCs register inside the `AGENT B BLOCK` in `InitModule` (`server/src/main.ts`); Nakama can't resolve functions registered from helpers. Registered functions must be top-level named functions (Nakama finds them by name).
- Whole stack locally: `cd server && npm run build`, export the server, then `tools/ci/stack_smoke.sh` (needs Docker). Stack lives in `infra/docker-compose.yml`.
- Dev server: owner guide `docs/ops/oracle-setup.md`; `infra/setup.sh` must stay idempotent and must never print or overwrite existing secrets.
- Deploy/rollback: `.github/workflows/deploy-dev.yml` / `rollback-dev.yml` use `tools/deploy/remote.sh`. Test locally against an SSH server with `DEPLOY_HOST/DEPLOY_PORT/DEPLOY_USER/SSH_KEY_FILE`.
- Godot output in release builds only appears in logs because `application/run/flush_stdout_on_print=true` — keep it.
