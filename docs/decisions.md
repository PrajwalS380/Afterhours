# Decision Log

Status key:
- **Confirmed** — approved by the product owner.
- **Delegated** — product owner asked Claude to decide; Claude's choice stands until the owner changes it.
- **Recommended** — Claude's proposal, awaiting approval.
- **Assumed** — working assumption; correct it if wrong.
- **Open** — not decided.

## Product

| ID | Decision | Status | Notes |
|---|---|---|---|
| D-01 | Project name: AFTERHOURS. Do not rename unless asked. | Confirmed | |
| D-02 | Budget: **Month 1 = ₹2,000. From month 2 onward = ₹1,000/month maximum.** Stage 0–1 infrastructure must cost **₹0**. Google Play Console ($25 ≈ ₹2,200 one-time) is **not** bought now — only as Stage 2 approaches, with owner approval. | Confirmed | Confirmed 2026-12-01. Replaces the earlier "₹2,000 + ₹1,000 = ₹3,000 ceiling" assumption. Any recurring cost must be flagged first. |
| D-03 | Timeline is flexible. Quality and the game come first; stages extend if needed. | Confirmed | |
| D-04 | Positioning: social & dating-focused gaming platform for Gen Z adults (18+); gameplay is how people meet. Game must be complete without dating. | Confirmed | |
| D-05 | Visual target: **realistic**, aiming beyond BGMI over time. | Confirmed (target) | Not achievable on day one at this budget/team. Achieved progressively; engine re-checked at gate G1. |
| D-06 | Combat: **lethal, realistic gunplay**. Long-term ambition: bigger battles than BGMI. | Confirmed | Scale is staged: 12-player first mode → 32 → 60 → 100. |
| D-07 | Launch market India first; built for global expansion (localization-ready, regional pricing). | Confirmed | |
| D-08 | ~80% multiplayer / ~20% single-player; shared progression; capped offline rewards. | Confirmed | |
| D-09 | Inclusive discovery: every adult sets their own gender/orientation and discovery preferences. | Confirmed | |
| D-10 | Never sell romantic attention, visibility, access to people, competitive advantage or ranks. No loot boxes. | Confirmed | |
| D-11 | Social systems: Afterparty, Chemistry, Vouches, Slow Reveal, Date Night. | Confirmed | Agreed in discovery chat. |
| D-12 | In-game phone app with chat, voice calls and video calls between mutual connections only. | Confirmed | |
| D-13 | Phone numbers are never collected at signup and are shared only when both people accept inside the in-game phone. | Confirmed | |
| D-14 | First multiplayer mode: **LAST CALL** (duos extraction, 12 players). | Delegated | Owner asked Claude to design it. See game-design/last-call.md. |
| D-15 | Voice chat: important long-term; text, quick chat and pings first; voice after safety tools exist. | Recommended | |
| D-16 | Fictional weapon, vehicle and brand names only. | Recommended | Avoids trademark claims. |
| D-17 | Real-world meetups: app prepares and protects (checklists, check-ins); never auto-shares location. Partner venues later. | Recommended | |
| D-18 | Name of the in-game phone app. | Open | Suggestions: **Nightline**, **AH Phone**, **Signal Flare**. |
| D-19 | Languages at launch: English first, Hindi next, regional later. | Assumed | |
| D-20 | Playtest group: owner's friends with Android phones (4–12 people). | Open | Needed from Stage 1. **Recommended addition:** the group must include at least one **mid-range** phone (≈6 GB RAM, Snapdragon 6/7-series or Dimensity 7000-class) and one **budget** phone (≈4 GB RAM), because the owner's phone is flagship-class (D-29) and gate G1 must judge performance on phones players actually own. |
| D-21 | Repository is **private** (safety logic, anti-cheat and dating design stay non-public). Builds kept lean to fit GitHub's 2,000 free private-repo minutes/month: cached Godot templates, arm64 only, APK built only on PRs to `main`. | Confirmed | Repo switched to private by the owner on 2026-12-01 (verified via GitHub API). |
| D-22 | Android application ID: **`com.afterhoursgame.app`** (release); dev builds **`com.afterhoursgame.app.dev`**. | Confirmed | Permanent once published on Google Play. Checked 2026-12-01: Google Play returns "not found" (404) for both IDs (control `com.whatsapp` returned 200). Re-check just before the first Play upload (Stage 2). |
| D-23 | A **debug-only** signing key is committed (`tools/android/afterhours-debug.keystore`) so every CI APK installs over the previous one. The release key will only ever be a GitHub secret. | Confirmed | Debug keys cannot publish to Google Play. `.gitignore` blocks all other keystores. CI checks every APK is signed with this key. |
| D-24 | Dev server HTTPS name via **DuckDNS** (free). The name stays the same if the server IP changes. | Confirmed | ₹0. Owner creates a free DuckDNS account (sign in with GitHub/Google) in OPS-006. |
| D-25 | Oracle Cloud: **Always Free tier only**, no Pay-As-You-Go upgrade, no live card charges. Accept that Oracle may reclaim an idle VM; therefore the server must be **fully rebuildable from scripts** (OPS-006) and get nightly backups once there is data worth keeping (OPS-013). | Confirmed | Revisit when playtests start. |
| D-26 | Android builds are **64-bit (arm64-v8a) only**. | Confirmed | Smaller APK; Google Play requires 64-bit anyway. Excludes rare 32-bit-only Android Go phones. CI enforces it. |
| D-27 | Stage 0 scope: device-ID sign-in (**dev builds only**; Google sign-in stays Stage 2, ACC-002); one always-running game server instead of an allocator; **allocator (OPS-008) and Sentry (OPS-010) in Stage 1**. | Confirmed | OPS-007's "restart without killing matches" is delivered with OPS-008, since no matches exist in Stage 0. |
| D-28 | One branch per story (e.g. `stage0/ops-001-skeleton`), one PR each, tests in CI, every PR produces an installable APK. | Confirmed | Exception: OPS-001 + OPS-002 share one PR because the first APK needs both the project and the build pipeline. |
| D-30 | Game-server Docker images are **not pushed to GitHub Container Registry** (revisit when the game runs on several servers — allocator fleet / gate G2). CI builds and tests the images on every PR; the deploy (OPS-007) copies the CI-built arm64 server binary to the VM and builds the image there. | Recommended | Changes OPS-004's "publish to GHCR" criterion. Why: private repos get 500 MB free package/artifact storage; each server version adds ~140 MB (two architectures), so GHCR would fill up after ~3 merges and then either fail or need a paid plan. Building on the VM costs ₹0 and takes seconds (the image has no build steps). |
| D-31 | **Live dev server postponed.** Oracle declined the owner's debit card (2026-12-01); the owner has no credit card. Stage 0 exit is accepted as **verified in CI** (every PR starts the full stack and a headless app signs in → gets the game server → pings it). A live server is needed only when people play together over the internet (playtests, end of Stage 1). Before then, choose: (a) Oracle verified with a family member's credit card (with their consent), or (b) a small paid VPS that accepts UPI/debit (needs an exception to the Stage 0–1 ₹0 rule in D-02). All server scripts are provider-neutral (any Ubuntu 24.04 VM). | Recommended | Don't retry the declined card on Oracle (repeated declines can block sign-up). DuckDNS name `afterhours-sumanix.duckdns.org` already exists. |
| D-32 | Camera: **both third-person (TPP, over the right shoulder) and first-person (FPP)**, chosen by the player (VIEW button / setting, remembered). | Confirmed | Owner chose option C on 2026-12-01. Own body hidden in FPP. |
| D-33 | How TPP and FPP players meet in competitive matches: (a) separate TPP/FPP queues, (b) camera mode fixed per match/playlist (e.g. LAST CALL = TPP, FPP playlist later), (c) free choice + server-side anti-peek checks. | Open | TPP lets players see around corners that FPP players can't (unfair if mixed). Needed by LC-003 (Step 1.5). Free choice is fine for training and bot practice. |
| D-34 | Aiming & control defaults: **ADS is a toggle** (tap to aim, tap again to stop); aiming always shows the **first-person sight view, also in TPP**; **two FIRE buttons** (left + right) and dragging on FIRE also aims; **sprint stops while firing or aiming**; **gyro off by default** with modes Always / Only when aiming; empty trigger pull auto-reloads. | Recommended | Common mobile-shooter conventions so players feel at home. Each can become a setting later. |
| D-35 | First weapon numbers (Vesper 9: 26 dmg, 400 rpm, 15 rounds; Kestrel AR: 30 dmg, 600 rpm, 30 rounds; head ×2.2, limbs ×0.75; armor 30/40/55 %). Unarmored torso time-to-kill with the Kestrel ≈ 0.3 s. | Recommended | Starting point only — tuned from playtests (LC-014). Values live in `game/data/weapons/*.tres`. |
| D-36 | **Bot Practice** mode (single-player, ~20 % share, D-08): you + an AI partner vs two bot duos in a container-yard greybox; everyone respawns (you 4 s, bots 6 s). Downed rules as in LAST CALL: 0 HP → downed (crawl 0.9 m/s, can't shoot), revive 5 s → 30 HP, bleed-out 30 s, finishing possible, a team with nobody standing is out. Friendly fire off. Partner bot has a "Partner" nameplate; enemies have no nameplates (realism). | Recommended | Precursor to SP-003 (LAST CALL vs Bots, Stage 2). XP caps arrive with progression. |
| D-37 | Loot & inventory rules: **2 primary weapons + 1 sidearm**; walking over **ammo for your guns, meds you have room for, better armor and Cash picks them up automatically**; weapons need **PICK UP** (revive has priority on the same button). Meds: bandage +15 HP up to 75 (3 s, carry 10), medkit to 100 (6 s, carry 2), adrenaline +40 over 15 s (4 s, carry 2); using a med halves move speed and is cancelled by shooting or sprinting. **Vest protects the torso, helmet the head** (levels 1–3 absorb 30/40/55 %), no durability yet. Ammo carry limits 9mm 180 · rifle 180 · marksman 60 · shells 40. New guns: Mamba SMG (900 rpm), Longshot DMR (one-shot headshot without helmet), Breaker shotgun (9 pellets). Bot Practice start kit: Kestrel + Vesper, 90 rifle + 45 9mm, 3 bandages. | Recommended | All numbers in `game/data/item_table.gd` and `game/data/weapons/*.tres`; tuned with playtests (LC-014). Armor durability, swipe-to-drop and a full inventory screen later. |
| D-29 | Main test device: owner's **iQOO Neo9 Pro** (model I2304) — Snapdragon 8 Gen 2, 8 GB RAM (+8 GB virtual), 256 GB, OriginOS 6 / **Android 16** (software PD2338CF_EX_A_16.2.16, security patch 2026-10-01). Reference device for the **High** quality tier. | Confirmed | Flagship-class: good for building the realistic look, but NOT representative of most Indian players — see D-20. |

## Technology (delegated to Claude: "Tech stack you decide")

| ID | Decision | Status | Notes |
|---|---|---|---|
| T-01 | Engine: **Godot 4 (latest stable 4.x)**, GDScript, Mobile (Vulkan) renderer for mid/high tier, Compatibility renderer for low tier. | Delegated | Only engine that can be fully developed, edited and packaged from an Android phone + CI at ₹0. See architecture.md §2. |
| T-02 | Backend platform: **Nakama** (open source) + PostgreSQL. | Delegated | Auth, matchmaking, friends, groups, chat, wallet, purchase validation, leaderboards. |
| T-03 | Game servers: **authoritative Godot headless dedicated servers**, one process per match. | Delegated | Server decides hits, damage, loot, extraction. |
| T-04 | Hosting: **Oracle Cloud Always Free** (Ampere A1, 2 OCPU / 12 GB) at Stage 0–2; paid VPS in Mumbai region when real players arrive. | Delegated | Free tier was halved in June 2026; it may change again — keep infra reproducible (Docker Compose). Free tier only (D-25). A paid VPS must fit the ₹1,000/month cap (D-02) or get explicit approval. |
| T-05 | Voice & video: **LiveKit** (open source, self-hosted). | Delegated | Needs an Android plugin for Godot. Video ships last. |
| T-06 | Asset delivery: **Cloudflare R2** (10 GB free, no egress fees) for downloadable content packs. | Delegated | |
| T-07 | CI/CD: **GitHub Actions** — tests, headless Android export (APK/AAB), Linux server build, Docker images. | Delegated | |
| T-08 | Error tracking: **Sentry** (free tier) for client and server. | Delegated | |
| T-09 | Admin & moderation console: **Spring Boot (Java)** service talking to Nakama + Postgres. | Recommended | Stage 3+. Optional; aligns with owner's Java goals. |
| T-11 | Godot version pinned to **4.5.1-stable** in `tools/ci/godot-version.env`. | Delegated | Full pipeline (import → tests → boot → export → verify) verified locally with 4.5.1 on 2026-12-01. Upgrading to a newer stable 4.x is its own PR. |
| T-12 | Unit tests use a **small built-in test runner** (`tests/test_runner.gd`, no plugin) instead of GUT for now. | Delegated | Fewer moving parts in Stage 0. Re-evaluate GUT at OPS-011 (Stage 1). Tests are written in a GUT-like style so switching is easy. |
| T-13 | Game-server networking: Godot **ENet (UDP)** via SceneMultiplayer. Peers must authenticate within 5 s with a JSON hello (protocol version + match token) or are dropped; `server_relay` off so clients can never message each other; token passed via `GAME_SERVER_TOKEN` env var (not the command line). Docker image on `debian:bookworm-slim`, runs as user `nobody`. | Delegated | Stage 0 uses one shared dev token; the allocator (OPS-008, Stage 1) issues a fresh token per match through Nakama. Encrypted transport (DTLS) to be evaluated in Stage 1. |
| T-14 | The app talks to Nakama through its **REST API with Godot's HTTPRequest** (inside `BackendService`), not the Nakama Godot SDK plugin. | Delegated | Stage 0 needs only sign-in + RPC calls: ~150 lines, no third-party plugin to vendor or update. Re-evaluate when realtime features (chat, parties, matchmaker sockets) arrive in Stage 2 — swapping is contained to `BackendService` (OPS-009). |
| T-15 | Pinned server images: Nakama **3.42.0**, Postgres **16.16**, Caddy **2.11.8**. Official images pulled from **public.ecr.aws** (AWS mirror of Docker official images); Nakama from Docker Hub. | Delegated | Docker Hub limits anonymous downloads and returned "429 Too Many Requests" during development; shared CI machines hit the same limit. Version bumps get their own PR. |
| T-16 | Nakama admin console is bound to the VM only (`127.0.0.1:7351`), opened through an SSH tunnel; console login and signing key are generated per server; device sign-in is refused unless `AH_ALLOW_DEVICE_AUTH=true` (dev only, D-27). | Delegated | CI fails if Nakama logs an "insecure default parameter" warning. |
| T-17 | Server provisioning without cloud-init or manual SSH: the owner only creates a plain Ubuntu 24.04 VM, adds 3 firewall rules and 4 GitHub settings (`DEPLOY_HOST`, `DEPLOY_SSH_KEY`, `DUCKDNS_TOKEN` secrets; `AH_DOMAIN` variable). The deploy workflow runs the idempotent `infra/setup.sh` before every deploy; server secrets are generated on the server and never leave it. APKs get the server URL from `AH_DOMAIN` at build time. | Delegated | Fewest phone steps, and a lost VM is rebuilt by re-running the deploy (D-25). Guide: `docs/ops/oracle-setup.md`. |
| T-18 | Deploys: on every merge to `main` (and by hand) the **Deploy dev server** workflow builds the release for the server's CPU, runs `infra/setup.sh`, uploads the release to `/opt/afterhours/releases/<id>` over SSH and activates it; if it does not become healthy the previous release is started again automatically. Then it verifies from outside (HTTPS sign-in → game server → UDP ping). **Rollback dev server** button goes back to the previous (or a named) release. Database volumes survive every release. Skips (green) until the server is configured. | Delegated | SSH host key is trusted on first use unless secret `DEPLOY_KNOWN_HOSTS` is set. Restarting the game server ends any running match — acceptable until OPS-008 (D-27). |
| T-19 | **One shared rule set for gameplay:** player intent is an `InputCommand` (15 bytes per 30 Hz tick); `PlayerBody.apply_command()` is the only movement rule and is used offline (training, bots) and — from Step 1.3 — by the authoritative server. Physics runs at **30 ticks/s with physics interpolation** for smooth rendering at any frame rate. | Delegated | Offline and online movement can't drift apart; prediction (CBT-002) replays the same rule. Tests check determinism (same inputs → same result). |
| T-20 | Shooting rules: bullets start at the eyes; in TPP the client aims the eye-ray at whatever the crosshair covers. Spread is random but **seeded by (shooter, tick, shot number)** so the server can reproduce every bullet. Bullets follow a **ballistic path with gravity** (drop), checked instantly — flight time is not simulated yet (revisit with lag compensation, CBT-003). Hit zones are separate hitboxes on physics layer 3. | Delegated | |
| T-21 | **Bots drive bodies through InputCommands** (same rules as humans, T-19). Senses: line of sight, 130° view, 12 m hearing, reacting to being shot. Difficulty is one dial (0–1) setting reaction time (0.75→0.25 s), aim wobble cone (2.4°→0.7°, never 0), turn speed and recoil control; short bursts at range. A headless all-bot simulation (`tests/integration/bot_sim.tscn`) runs in CI and reports shots/accuracy/downs/revives (≈ 20 % accuracy at medium). | Delegated | Without the wobble fix bots hit walls 92 % of the time; tuned with the simulation. Bots use straight-line steering for now; navigation meshes come with the LAST CALL map (Step 1.5). |
| T-22 | Items: one readable data table (`ItemTable`); `Inventory` is pure logic; ground loot is a `LootItem` node found by distance (no physics), picked up inside `apply_command` so the server can run the same rules. `InputCommand` grows to **16 bytes** with a one-shot `action` byte (use bandage/medkit/adrenaline). Shotgun pellets use the same seeded spread as bullets. | Delegated | |
| T-10 | Asset processing: **Blender run headless in CI** via Python scripts (Claude writes scripts, CI runs them). | Delegated | Lets us generate LODs, rigs, atlases without a desktop. |

## Gates (re-check points)

| ID | Gate | When | Question |
|---|---|---|---|
| G1 | Engine & realism review | End of Stage 1 (vertical slice) | Does Godot deliver the realistic look on target phones? If not, evaluate Unreal Engine with a funded PC/cloud setup before content scales. Switching later is very costly. |
| G2 | Infra upgrade | First 200 concurrent players or Oracle free limits hit | Move to paid Mumbai VPS; must fit ₹1,000/month (D-02) or needs explicit budget approval. |
| G3 | Public launch readiness | Before any public release | Safety, age assurance, privacy policy, grievance officer, legal review done. |
| G4 | Monetization on | After retention data from closed beta | Price points, membership, store live. |

## Change history
- 2026-12-01 — Initial log created from discovery conversation.
- 2026-12-01 — Owner answers to Stage 0 questions: D-02 confirmed (new budget), D-21 to D-28 added as Confirmed, D-29 Open; T-11, T-12 added; T-04 and G2 notes updated for the ₹1,000/month cap.
- 2026-12-01 — D-22 availability verified on Google Play. Claude cloud sessions use the personal environment `afterhours` (adds github.com release downloads, dl.google.com, play.google.com) so builds can be verified before pushing.
- 2026-12-01 — OPS-004: D-30 (Recommended) and T-13 (Delegated) added.
- 2026-12-01 — OPS-005: T-14, T-15, T-16 (Delegated) added.
- 2026-12-01 — OPS-006: T-17 (Delegated) added.
- 2026-12-01 — OPS-007: T-18 (Delegated) added.
- 2026-12-01 — Step 1.4: D-37 recommended (loot/inventory/meds/armor/new guns), T-22 delegated (item data + 16-byte command).
- 2026-12-01 — Step 1.3: D-36 recommended (Bot Practice, downed rules), T-21 delegated (bot AI + simulation).
- 2026-12-01 — Step 1.2: D-34, D-35 recommended (aim/control defaults, first weapon numbers); T-20 delegated (shooting rules).
- 2026-12-01 — Step 1.1: D-32 confirmed (TPP + FPP), D-33 opened (TPP/FPP fairness in matches), T-19 delegated (shared gameplay rules, 30 Hz).
- 2026-12-01 — D-31 recommended: live dev server postponed (Oracle declined debit card); Stage 0 exit verified in CI.
- 2026-12-01 — D-29 confirmed (owner's iQOO Neo9 Pro, Android 16). D-20 mid-range/budget phone requirement recommended. D-30 revisit point noted.
