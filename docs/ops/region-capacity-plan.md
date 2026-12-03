# Capacity plan for a second region (SYS-C10 AC1)

**Status:** draft for the owner. Nothing here is switched on. The region code is built (`server/src/world/regions.ts`),
but `region_open` refuses until remote config `regions.capacity_approved` is `true` (decision D-1021, Open).

## What a second region adds
A World with Kalapur and Al Sahra runs **two sets of match servers** (one pool per region; players match only inside
their region). The World service itself (Nakama + Postgres) stays one machine: regions add a little storage and a
few RPCs (travel, the region tick, the map). The scaling report (`docs/team/scaling-report.md`) shows RPC load is small.

| Part | Extra load | Extra cost |
|---|---|---|
| World service (Nakama, Postgres) | One more region record, arrivals list, travel writes (≈ 3 storage calls per trip) | ₹0 on the same machine |
| Match servers | A second pool: the same number of servers as Kalapur needs for its players there | Depends on where they run (below) |
| Storage | ≈ 1 KB per region, ≈ 200 bytes per traveller | ₹0 |

## Options for the second match-server pool (₹ per month, approximate)
| Option | Fits | ₹/month | Notes |
|---|---|---|---|
| Same Oracle Always Free machine as Kalapur (4 Arm cores, 24 GB) | Small Worlds (up to a few hundred players online across both regions) | **₹0** | Recommended first. Both pools share the machine; watch CPU in monitoring (OPS-014). |
| A second small paid VPS in India | More players | ≈ ₹700–1,000 | Uses the whole ₹1,000 monthly cap (D-02). Only with owner approval. |

## Recommendation
Open Al Sahra on the existing free machine first (₹0). Turn on `regions.capacity_approved` only after the owner reads
this plan. Move to a paid pool only when monitoring shows the free machine is full, and only after a new approval.
