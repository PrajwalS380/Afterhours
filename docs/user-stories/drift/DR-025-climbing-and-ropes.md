# DR-025 — Climbing and ropes

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 9 — The Crossing | Lead | C | P0 | `PlayerBody.apply_command()` (T-19), movement CBT-001 (built), DR-026 (Crossing state), DR-027 (stamina, injuries), Himavat map C7 | D-73, D-65, D-94, T-19 |

## Story
As a **player crossing the Himavat Range with my crew**, I want **real climbing (hand-holds, ice axes, crampons) and
ropes that tie me to a partner who must hold me if I fall**, so that **the mountain is a skill challenge and trust
becomes physical**.

## Why it matters
Climbing is the Crossing's core verb. Roped partners turn trust into gameplay (a "Two Keys" moment), and climbing
under fire creates new kinds of fights: snipers on ledges, ambushes at the top of a pitch.

## Detailed flow
1. **Climbable surfaces:** rock faces, ice walls and ledges are marked by the map data (subtle chalk marks, cracks,
   ice texture). Approaching one and pushing forward starts climbing.
2. **Climbing controls (phone-first):** the move stick picks a direction; the character reaches for the nearest
   hand-hold in that direction. Each reach costs **grip stamina** (DR-027). **Ice axes** and **crampons** let the
   player climb ice and overhangs; without them those surfaces can't be climbed.
3. **Resting:** ledges and placed anchors (pitons) restore grip; a climber can hang one-handed to **shoot a sidearm** at
   reduced accuracy.
4. **Ropes:** two partners **rope up** (both accept). While roped:
   - the rope has a max length (e.g. 20 m) and pulls them together if stretched;
   - if one falls, the other gets a **hold prompt** (a short timing press). Success → the faller dangles and can climb
     back; failure → both slide until the next anchor catches them (damage, not death, if anchored).
   - **Belaying:** a partner standing on a ledge can belay, making the climber's falls automatic catches.
5. **Rappelling:** descending with a rope is fast and can be done under fire (a classic escape).
6. **Cutting a rope:** only the two partners can cut their own rope; cutting while the other hangs is logged and
   reported automatically (griefing rule).

## Acceptance criteria
- **AC1:** Climbing is a movement state inside `PlayerBody.apply_command()` driven by InputCommand (T-19); prediction
  and server reconciliation work like other movement.
- **AC2:** Hand-holds come from map data (climb volumes and hold points), not per-frame physics searches, so it stays
  cheap on phones.
- **AC3:** Ice and overhang surfaces require ice axes and crampons; the HUD shows why a surface can't be climbed.
- **AC4:** Grip stamina drains per reach and while hanging; resting on ledges and anchors restores it (values from DR-027 data).
- **AC5:** One-handed sidearm fire while hanging works with an accuracy penalty; rifles can't be used while climbing.
- **AC6:** Roping up needs both players' consent; a blocked player can never rope to the person who blocked them.
- **AC7:** Rope physics is a server-authoritative distance constraint; the hold prompt timing window is fair under
  the lag-compensation budget (tested at 150 ms).
- **AC8:** A failed hold slides both to the nearest anchor; with no anchor, both take fall damage but are not killed
  outright if the fall is less than the lethal height (data value).
- **AC9:** Rappelling is available on any anchor with a rope; speed and controls as data.
- **AC10:** Cutting a rope while the partner hangs creates an automatic report entry and a reputation hit.
- **AC11:** Disconnect mid-climb: the rope auto-anchors and the disconnected character hangs safely (invulnerable)
  until reconnect or a 2-min timeout, then is moved to the last camp.
- **AC12:** Full realism (hand IK on holds, snow on clothes, breath fog) on strong phones; automatic fallback (D-65).

## Edge cases
| Case | Handling |
|---|---|
| Two ropes tangle | Ropes don't collide with each other (simplification) |
| Partner far below when the other climbs over a ridge | The rope pulls; at max length the leader can't advance |
| A sniper targets climbers | Allowed: climbing under fire is part of the design; anchors offer cover spots |
| Phone without gyro | Climbing doesn't need gyro |
| Fear of heights / motion sickness | Camera options: steadier climb camera, reduced motion |

## Safety, privacy & owner rules
- Consent to rope up; block rules; rope-cut griefing auto-reported.
- D-94: climbing is active skill; no auto-climb.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** `PlayerBody` gains `climb` and `rappel` states; `ClimbVolume` and `HoldPoint` map nodes;
  `RopeLink` server-side constraint with snapshot fields (anchor, length, holder).
- **Animation:** hand/foot IK to hold points; fallback tier uses simpler poses.
- **Protocol:** rope state in snapshots (PROTOCOL_VERSION bump).

## Telemetry
Climb time per pitch; falls and holds (success rate); rope use; rope cuts; rappel escapes.

## Test plan
- Unit: climb state transitions; stamina drain; hold timing under simulated latency.
- Bot sim: two bots rope up and climb a test wall; a forced fall triggers a hold.
- Net sim (net_client_sim) with 150 ms latency for rope fairness.

## Out of scope
Cold/oxygen/injuries and weather (DR-027); routes, camps and convoys (DR-026).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P4 animation: hand and foot IK onto real hold points; rope as a physics rope with sag; breath fog and frost on clothes.
