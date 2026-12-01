# Technical Architecture

Status: **Delegated** (owner: "Tech stack you decide"). Re-checked at gate G1. See [decisions.md](decisions.md).

## 1. Requirements that drive the architecture
1. **Real-time, lethal multiplayer** — fair hit registration on Indian mobile networks (30–150 ms, packet loss, 4G/5G switching).
2. **Realistic visuals** that scale from ₹10k phones to flagships.
3. **Social platform features** — friends, chat, parties, crews, calls, consent gates, moderation.
4. **One developer, phone-only, ₹2,000–3,000/month.**
5. **Grow without rewrites** — from 12 players to 100-player modes and thousands of concurrent users.

## 2. Engine choice

| | Godot 4 | Unity 6 | Unreal Engine 5 |
|---|---|---|---|
| Cost | Free, MIT, no royalty | Free (Personal) under revenue cap; paid seats above | Free until $1M revenue, then 5% royalty |
| Develop on an Android phone | **Yes** — official Android editor; GABE companion app does full Android builds on-device | No — desktop editor only | No — needs a powerful Windows PC |
| Build in free CI | **Yes**, small headless export | Possible (license activation, large images) | Not practical on free runners (engine is 100 GB+) |
| Project files AI can author as text | **Yes** — `.gd`, `.tscn`, `.tres` are readable text | Partly (YAML scenes are hard to hand-author) | Mostly binary assets |
| Mobile realism ceiling | Good, below Unity/Unreal | Very good | Best (BGMI runs on Unreal) |
| Asset ecosystem | Smaller; uses standard glTF | Huge Asset Store | Huge (Fab/Megascans) |
| Multiplayer | High-level multiplayer API, ENet/WebRTC; we build authoritative server logic ourselves | Netcode/Fusion | Built-in replication (strong) |

**Choice: Godot 4.** It is the only option that meets "develop from a phone" and "₹2–3k/month" at the same time. Unity and Unreal require a desktop editor; renting a GPU cloud PC every day would exceed the budget.

**The honest trade-off:** Unreal would look better. "More realistic than BGMI" is a long-term target. Gate **G1** (end of the vertical slice) checks whether Godot reaches the realistic look on real phones. If it doesn't, we switch *before* most content exists, while switching is still cheap.

## 3. System overview

```
 Android client (Godot)
   │  HTTPS/WebSocket ─────────────► Nakama (auth, profiles, friends, chat, parties,
   │                                  matchmaking, wallet, inventory, purchases,
   │                                  leaderboards, groups/crews, server modules in TypeScript)
   │                                        │
   │                                        ├── PostgreSQL (all persistent data)
   │                                        └── Match allocator → starts game server process
   │  UDP (ENet) ──────────────────► Godot headless dedicated server (one per match,
   │                                  authoritative simulation, lag compensation)
   │  WebRTC ──────────────────────► LiveKit (voice in squad, calls, video in phone app)
   │  HTTPS ───────────────────────► Cloudflare R2 (downloadable content packs)
   └─ crash/errors ────────────────► Sentry
```

## 4. Components

### 4.1 Client (Godot 4, GDScript)
- **What it does:** rendering, input, prediction, UI, avatar, audio.
- **Rendering tiers:** Low (Compatibility renderer, baked lighting, 30 fps), Medium (Mobile renderer, baked GI + dynamic sun, 30/60 fps), High (Mobile renderer, more shadows, reflection probes, 60 fps). Auto-detected, user-overridable.
- **Content packs:** base APK small (< 150 MB goal); maps and cosmetic packs downloaded as `.pck` from R2.
- **Alternatives:** C# (no — Android C# support is less mature), C++ GDExtension (only for hot spots later).

### 4.2 Game server (authoritative)
- Same Godot project exported for **Linux (arm64/x86_64) headless**.
- Server owns truth: movement validation, hit registration with **lag compensation (rewind)**, damage, loot, zone, extraction.
- Clients use **prediction + reconciliation** for own movement and **interpolation** for others.
- Tick rate: 30 Hz to start; 60 Hz considered later for high-tier.
- One process per match. 12-player match ≈ small CPU share; Oracle free VM runs several at prototype scale.
- **Growth:** move to paid VMs in Mumbai; later a fleet manager (Agones on Kubernetes, or a hosted fleet such as Edgegap) when concurrency demands it.

### 4.3 Nakama (platform backend)
- **Why:** gives us accounts, social graph, chat, parties, matchmaker, wallet/ledger, in-app purchase validation, leaderboards, groups (crews), notifications, storage — the parts that would otherwise take months.
- **Custom logic:** TypeScript server modules (consent gates, Chemistry, Vouches, Slow Reveal levels, match allocation, economy rules).
- **Free/paid:** open source, self-hosted free; Heroic Cloud (managed) is paid and an option later.
- **Lock-in:** moderate. Data in our own Postgres; client SDK abstraction layer `BackendService` in the game so we can replace pieces.
- **Alternatives considered:** Supabase/Firebase (no matchmaker/real-time game features), PlayFab (Azure-tied, costs at scale), custom Spring Boot (months of work before gameplay).

### 4.4 PostgreSQL
- All persistent data: accounts, profiles, inventory, wallet ledger, connections, reveal levels, reports, match history.
- Nightly `pg_dump` backups to R2 (encrypted). Retention per [safety-and-compliance.md](safety-and-compliance.md).

### 4.5 LiveKit (voice & video)
- Squad voice (later), 1:1 voice calls, avatar video and real video calls in the in-game phone.
- Self-hosted open source on the same infra at first; TURN for strict mobile networks.
- **Cost risk:** video bandwidth. Real video ships last and may need paid hosting (LiveKit Cloud or a larger VM).
- **Integration:** Godot needs an Android plugin wrapping the LiveKit Android SDK (Kotlin). This is real work — scheduled for Stage 3.

### 4.6 Content delivery
- Cloudflare R2: 10 GB free storage, no egress fees. Versioned `.pck` packs + manifest.

### 4.7 Purchases
- Google Play Billing via Godot's official Android billing plugin → Nakama validates receipts server-side → wallet ledger credit. Refunds via Play Real-time Developer Notifications revoke coins.

### 4.8 Anti-cheat
- Game traffic encrypted with DTLS; phones pin each server's certificate from `find_match` (T-32).
- Server authority (biggest win), movement/rate sanity checks, damage only from server, encrypted session tokens, **Play Integrity API** check at login, replay/telemetry flags, report-driven review.

### 4.9 Observability
- Sentry (client + server errors), Prometheus + Grafana on the VM (or Grafana Cloud free), Nakama metrics, uptime checks.

## 5. Environments
| Env | Where | Purpose |
|---|---|---|
| local-ci | GitHub Actions | Unit tests, headless simulation tests, builds |
| dev | Oracle free VM (Docker Compose) | Owner + playtesters |
| prod | Paid Mumbai VPS (from gate G2) | Real players |

All infra is defined as Docker Compose + scripts in `infra/` so it can be rebuilt anywhere.

## 6. Cost projection (₹/month, approximate)

Budget (D-02, Confirmed): **month 1 ₹2,000; from month 2 ₹1,000/month maximum.** Stage 0–1 infra must be ₹0.

| Stage | Infra | Notes |
|---|---|---|
| 0–1 (foundation, vertical slice) | **₹0 (required)** | Oracle Always Free only (D-25), DuckDNS (D-24), GitHub free private repo (D-21), Sentry free |
| 2 (social prototype, playtests) | ₹0 target | Same stack |
| One-time, near Stage 2 | ~₹2,200 | Google Play Console ($25) — **only with owner approval** |
| One-time (optional) | ~₹800/yr | Own domain — not needed while DuckDNS works |
| Closed beta (~50–200 CCU) | ≤ ₹1,000/month | Paid VPS Mumbai for latency. A small VPS may fit ₹1,000; if not, needs explicit approval (gate G2) |
| Public launch (1k+ CCU) | ₹15,000–60,000+ | Game servers, video calls, moderation. Requires revenue or funding (gate G2/G4) |
| iOS | $99/yr + Mac CI minutes | Later stage |

Within the ₹1,000/month cap, spending priority: (1) Mumbai VPS for latency (only once real players need it), (2) paid asset packs for realistic weapons/characters (one-off purchases, each approved), (3) AI 3D generation credits.

## 7. What happens as players grow
- **1k CCU:** several game-server VMs, Nakama + Postgres on separate machine, CDN packs.
- **10k CCU:** Nakama cluster (or Heroic Cloud), managed Postgres, autoscaled game-server fleet, LiveKit cluster, moderation staff.
- **100-player modes:** require optimized netcode (interest management, relevancy, delta compression) — designed in from the start, tested in Stage 4.
