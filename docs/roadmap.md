# Roadmap

Timeline is flexible (D-03). Each stage ends when its exit criteria are met, not on a date. Every stage must be playable.

## Stage 0 — Foundation
Repo, CI, Godot project skeleton, headless Android export, Nakama + Postgres on Oracle free VM (Docker Compose), dedicated server build, one always-running game server, deploy workflow. Device-ID sign-in for dev builds only (D-27). Sentry and the match allocator move to Stage 1 (D-27).
**Exit:** an APK built by CI installs on the owner's phone and connects to the dev server (Nakama signed in + game server reachable over UDP).
**Status (2026-12-01):** all Stage 0 stories merged. APK installs and runs on the owner's phone. The connect path is verified end to end in CI on every PR; the live dev server is postponed until playtests (D-31).

## Stage 1 — Combat vertical slice (LAST CALL core)
Match allocator (OPS-008), Sentry (OPS-010), one part of Harbour District, movement, 4–5 weapons, damage/downed/revive, server-authoritative netcode, bots, extraction, basic HUD and controls, rain-night lighting at 3 quality tiers.
**Exit:** 12-player match (humans + bots) is fun and fair on mid-range phones. **Gate G1** (engine & realism review).
**Status (2026-12-01):** all Stage 1 features are built and merged:
- allocator, error reporting and encrypted (DTLS) game traffic;
- the Harbour District LAST CALL match vs bots and online;
- full movement (prone, slide, vault);
- 5 weapons, downed/revive, loot and meds;
- customizable buttons;
- stand-in people;
- night look at 3 quality tiers.

Still open for the exit:
- playtests on real mid-range phones (D-20) once the dev server is live (D-31);
- the owner running the **G1 tests** (start menu) and the G1 decision (D-43);
- D-33 (TPP/FPP in matches).

Engine-independent Stage 2 safety groundwork has started early: text safety (D-44), block/mute/report (D-45).

## Stage 2 — Social prototype
Google login, 18+ gate, basic avatar creator, profile, lobby/city hub room, duo matchmaking, full LAST CALL map, Afterparty, Vouches, connections, friends, text chat, Chemistry v1.
**Exit:** closed playtest with friends; people send real connections.

## Stage 3 — Date Night & the phone
In-game phone (chats, voice calls), Slow Reveal levels 1–3, selfie liveness, Rooftop date spot + conversation games, number sharing, safety stack (filters, scam warnings, reports, admin console v1).
**Exit:** two connected testers can date in-game safely end to end.

## Stage 4 — Closed beta
Progression & ranks, Night Pass (free track), crews v1, Night Shift and The Heist, full avatar creator, more date spots, store in test mode, analytics, paid Mumbai VPS (gate G2).
**Exit:** D1/D7 retention and safety metrics meet targets.

## Stage 5 — Public launch (India)
Store live (gate G4), AFTERHOURS+ decision, avatar video calls, Hindi localization, legal review complete (gate G3).

## Stage 6+ — Growth
Real video calls, squad voice, iOS, The Insider, Two Keys, Last Train, Territory Zero, Blackout 32 → 60 → 100, Crew Hideouts, Our Place, City Takeover, Creator Mode, partner venues, global expansion.
