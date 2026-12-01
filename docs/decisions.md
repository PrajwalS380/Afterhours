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
| D-02 | Budget: ₹2,000/month baseline; owner can approve an extra ₹1,000/month (ceiling ₹3,000/month). | Assumed | Owner said "Yes" to ₹2,000/month and "I can approve 1000/month". Read as ₹1,000 extra on top. Confirm. |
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
| D-20 | Playtest group: owner's friends with Android phones (4–12 people). | Open | Needed from Stage 1. |

## Technology (delegated to Claude: "Tech stack you decide")

| ID | Decision | Status | Notes |
|---|---|---|---|
| T-01 | Engine: **Godot 4 (latest stable 4.x)**, GDScript, Mobile (Vulkan) renderer for mid/high tier, Compatibility renderer for low tier. | Delegated | Only engine that can be fully developed, edited and packaged from an Android phone + CI at ₹0. See architecture.md §2. |
| T-02 | Backend platform: **Nakama** (open source) + PostgreSQL. | Delegated | Auth, matchmaking, friends, groups, chat, wallet, purchase validation, leaderboards. |
| T-03 | Game servers: **authoritative Godot headless dedicated servers**, one process per match. | Delegated | Server decides hits, damage, loot, extraction. |
| T-04 | Hosting: **Oracle Cloud Always Free** (Ampere A1, 2 OCPU / 12 GB) at Stage 0–2; paid VPS in Mumbai region when real players arrive. | Delegated | Free tier was halved in June 2026; it may change again — keep infra reproducible (Docker Compose). |
| T-05 | Voice & video: **LiveKit** (open source, self-hosted). | Delegated | Needs an Android plugin for Godot. Video ships last. |
| T-06 | Asset delivery: **Cloudflare R2** (10 GB free, no egress fees) for downloadable content packs. | Delegated | |
| T-07 | CI/CD: **GitHub Actions** — tests, headless Android export (APK/AAB), Linux server build, Docker images. | Delegated | |
| T-08 | Error tracking: **Sentry** (free tier) for client and server. | Delegated | |
| T-09 | Admin & moderation console: **Spring Boot (Java)** service talking to Nakama + Postgres. | Recommended | Stage 3+. Optional; aligns with owner's Java goals. |
| T-10 | Asset processing: **Blender run headless in CI** via Python scripts (Claude writes scripts, CI runs them). | Delegated | Lets us generate LODs, rigs, atlases without a desktop. |

## Gates (re-check points)

| ID | Gate | When | Question |
|---|---|---|---|
| G1 | Engine & realism review | End of Stage 1 (vertical slice) | Does Godot deliver the realistic look on target phones? If not, evaluate Unreal Engine with a funded PC/cloud setup before content scales. Switching later is very costly. |
| G2 | Infra upgrade | First 200 concurrent players or Oracle free limits hit | Move to paid Mumbai VPS; budget approval. |
| G3 | Public launch readiness | Before any public release | Safety, age assurance, privacy policy, grievance officer, legal review done. |
| G4 | Monetization on | After retention data from closed beta | Price points, membership, store live. |

## Change history
- 2026-12-01 — Initial log created from discovery conversation.
