# DR-014 — Crew offers and the trial job

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 5 — Finding your crew | Agent B | A | P0 | crews.ts (built), recent.ts, connections.ts, DR-015 | D-69 |

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As **a player without a crew**, I want **offers only from crews that actually played with me or saw my stats, and a trial job where both sides decide afterwards**, so that **I find a crew that fits without spam or being stuck**.

## Why it matters
Crews are the main reason to return. Offers must feel earned and safe, and the trial avoids bad fits on both sides.

## Detailed flow
1. A crew officer opens the 'Recruit' list: players they recently played with (recent.ts) or who opted in to 'open to offers' with visible stats.
2. The officer sends an offer: a one-line pitch, the crew's colours, turf and rank.
3. The player sees offers on the hideout phone; can accept (start a trial), decline, or switch offers off.
4. The trial: the next crew job (or a scheduled one within 72 h) with the player as a trial member (no access to the vault or armoury).
5. After the job, both sides choose 'keep' or 'part ways'; both keep → member; otherwise no penalty and no public record.

## Acceptance criteria
- **AC1:** Offers can only be sent to players in the crew members' recent list (last 7 days, the same window as recently played, D-106) or who opted in to offers.
- **AC2:** Max offers per crew per day and per player per day (data).
- **AC3:** Blocked pairs: a crew can't offer to anyone who blocked or was blocked by any officer sending it; blocked players can't be in the same crew.
- **AC4:** Switching offers off stops all offers immediately.
- **AC5:** Trial members have restricted crew permissions (no vault, no armoury withdrawals, read-only plans); they can read and write crew chat during the trial to coordinate the job.
- **AC6:** Trial expires after 72 h if no job happened.
- **AC7:** The decision is mutual; declined trials leave no visible record.
- **AC8:** All pitch text through `safetyCheck`.

## Edge cases
| Case | Handling |
|---|---|
| A player accepts many trials | One active trial at a time |
| A crew spams offers | Daily caps; reports |
| Player joins and a blocked person is in the crew | Join is refused; the player is told 'this crew isn't available' |

## Safety, privacy & owner rules
- All user text through `safetyCheck`; every action between two players checks `isBlocked`.
- No public rejection records.

## Tech notes
- Extends `crews.ts` with `crew_offer_send`, `crew_offers_list`, `crew_offer_respond`, `crew_trial_decide`.

## Telemetry
Offers sent/accepted; trial outcomes; time to join a crew.

## Test plan
- `social_crew_offers.test.js`: eligibility, caps, blocks, trial permissions, expiry, mutual decision.

## Out of scope
The HQ (DR-013); tonight's plan (DR-015).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
