# System stories (SYS)

Stories for the **45 systems** in the vision's systems map (`docs/vision-the-drift.md` §19). The player-journey
stories (`../drift/`) depend on these. Where a Drift story already describes a system fully, the map points to it
instead of repeating it. Added after the story review (`../REVIEW-2026-12.md` §4.2). Same template as the Drift stories.

- **Stage A** (₹0) is approved: D-50, D-51, D-52, D-63 Confirmed on 2026-12-02.
- **Stage B+** starts only after the owner approves the priced plan (D-02); the World service (SYS-W1) is the first recurring cost.
- **All stories are written and approved by the Lead (tech lead).** "Owner" means who builds it. Agent B builds its stories as written and asks questions in its status file.

| Stage | System | Title | Story | Owner |
|---|---|---|---|---|
| A | M1 | Mystery builder | [SYS-M1](SYS-M1-mystery-builder.md) | Agent B |
| A | M2 | Solvability checker | [SYS-M2](SYS-M2-solvability-checker.md) | Agent B |
| A | M3 | Clue items in the world | [SYS-M3](SYS-M3-clue-items.md) | Lead |
| A | M4 | Clue Hunt match | [SYS-M4](SYS-M4-clue-hunt-match.md) | Lead |
| A | M5 | Crew evidence board | [SYS-M5](SYS-M5-evidence-board.md) | Lead + B |
| A | M6 | Accusation & answer checking | [SYS-M6](SYS-M6-answer-checking.md) | Agent B |
| A | M7 | Case Files v1 | [SYS-M7](SYS-M7-case-files-v1.md) | Lead + B |
| B | M8 | Escalating hints | covered by [DR-023](../drift/DR-023-final-accusation-time-locks-hints.md) | Agent B |
| B | W1 | World service (first recurring cost) | [SYS-W1](SYS-W1-world-service.md) | Agent B |
| B | W2 | Night clock | covered by DR-049 + DR-050 | Lead + B |
| B | W3 | World streaming | [SYS-W3](SYS-W3-world-streaming.md) | Lead |
| A→B | W4 | Kalapur districts | [SYS-W4](SYS-W4-kalapur-districts.md) | Lead |
| B | W5 | Character persistence | [SYS-W5](SYS-W5-character-persistence.md) | Agent B |
| B | W6 | Lives (roles) | covered by DR-020 | Agent B |
| B | W7 | Crew turf in Kalapur | [SYS-W7](SYS-W7-crew-turf.md) | B + Lead |
| B | W8 | Heat & bounties | covered by DR-017 | Agent B |
| B | W9 | Cops vs Crews | covered by DR-058 … DR-063 | both |
| B | W10 | Economy v1 | [SYS-W10](SYS-W10-economy-v1.md) | Agent B |
| B | W11 | City life: crowds, traffic, train | [SYS-W11](SYS-W11-city-life.md) | Lead |
| B | W12 | Vehicles | [SYS-W12](SYS-W12-vehicles.md) | Lead |
| B | W13 | Great Mystery v1 | [SYS-W13](SYS-W13-great-mystery.md) | Lead + B |
| B | W14 | World event log + "While you were gone" | [SYS-W14](SYS-W14-event-log.md) | Agent B |
| A→B | W15 | Realistic avatar v1 | [SYS-W15](SYS-W15-realistic-avatar.md) | Lead |
| C | C1 | Crash-safe Drift event | [SYS-C1](SYS-C1-crash-safe-drift.md) | Lead + B |
| C | C2 | Survival model | covered by DR-027 | Lead |
| C | C3 | Climbing & ropes | covered by DR-025 | Lead |
| C | C4 | Weather engine | [SYS-C4](SYS-C4-weather-engine.md) | Lead + B |
| C | C5 | Avalanches / terrain events | covered by DR-027 | Lead |
| C | C6 | Base camps | covered by DR-026 | B + Lead |
| C | C7 | Himavat Range map | [SYS-C7](SYS-C7-himavat-map.md) | Lead |
| C | C8 | Convoys & guides | covered by DR-026 | B + Lead |
| C | C9 | Al Sahra map | [SYS-C9](SYS-C9-al-sahra-map.md) | Lead + B |
| C | C10 | Multi-island World | [SYS-C10](SYS-C10-multi-island-world.md) | Agent B |
| C | C11 | Elections & governance | covered by DR-032 | Agent B |
| C | C12 | Catch-up, mentors, newcomer protection | covered by DR-035 + DR-036 | Agent B |
| C | C13 | Syndicate squads | covered by DR-039 | Lead |
| D | D1 | World manager | [SYS-D1](SYS-D1-world-manager.md) | Agent B |
| D | D2 | Lava/gas, tides, water, diving | covered by DR-037 + DR-043 | Lead |
| D | D3 | Boats & canals | [SYS-D3](SYS-D3-boats.md) | Lead |
| D | D4 | Disguise & NPC suspicion | covered by DR-040 | Lead |
| D | D5 | Family reputation & hidden faction | covered by DR-041 | Agent B |
| D | D6 | Vertical city: grapple, wall-run | covered by DR-045 | Lead |
| D | D7 | Cross-World arenas & esports | covered by DR-044 + DR-085/086 | both |
| D | D8 | Creator tools for Case Files | [SYS-D8](SYS-D8-creator-tools.md) | Lead + B |
| D | D9 | The ending, Legend Worlds, new Chain | covered by DR-046 … DR-048 | both |

**Count:** 26 SYS stories written here + 19 systems covered by Drift stories = all 45 systems.

## Stage A build order
A1 (SYS-M1, M2, M6: Agent B) and A2 (SYS-M3: Lead) in parallel → A3 (M4) → A4 (M5) → A5 (M7), then the first-launch
stories DR-001 … DR-009 and realistic avatar v1 (SYS-W15).
