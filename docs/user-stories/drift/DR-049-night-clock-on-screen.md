# DR-049 — The night clock on screen: sky, phases, the bell and the night report

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 17 — One night, hour by hour | Lead | B | P0 | DR-050 (phase engine), night look (built), World service W1/W2, DR-012 (Times), notifications rules | D-83, D-65, D-94, D-48 |

> **Open (owner, before Stage B):** how long a night lasts in real time (every real evening 8 PM–4 AM, or repeating 2-hour nights with a daily Prime Night) — see `../REVIEW-2026-12.md` §6, D-55/D-83. This story uses city time, so it works either way; only the schedule changes.

## Story
As a **player in a live World**, I want **to always see the city time, the current phase and what's coming next, with
the sky, the radio and the clock-tower bell changing through the night, and a night report at dawn**, so that
**every night has a rhythm I can feel and plan around**.

## Why it matters
A 2-hour city night with phases only works if players can read it at a glance. The client turns the server's clock into
a living city: light, sound, HUD cues, and a satisfying summary at dawn.

## Detailed flow
1. **The clock:** a small city-time display on the HUD and in the hideout (e.g. "11:42 PM · Working night"), with the
   next phase and a countdown ("Midnight event in 18 min").
2. **8 PM wake-up:** the city lights come on district by district; the radio (Meera or Kabir) gives a 15-second
   briefing: weather, the Heat map, open bounties, crew messages, tonight's midnight event type.
3. **Phases and their feel:**
   - **Briefings (8:30):** HQ planning tables glow; the role call (DR-015) is prominent.
   - **Working night (9–11:59):** normal city sound, police patrols visible.
   - **Midnight:** the **clock-tower bell** rings across the city (heard everywhere, spatialised); the event location
     reveal (30 s before, DR-050).
   - **Peak hours (0–2:59):** sirens increase, the music in vehicles gets tense, HUD shows ×1.5 rewards / ×2 Heat.
   - **The Last Run (3:00–3:16):** a countdown ring; caches appear on the map (DR-051).
   - **LAST CALL (3:17):** the siren; lockdown lighting.
   - **Dawn (4:00):** the sky goes blue; the night report.
4. **The night report:** a short, animated card: money earned, Heat change, turf held, clues found, contacts made, a
   highlight moment; shareable as an image without private data.
5. **Joining mid-night:** a 10-second "what's happening now" card (current phase, the big event, your crew's plan).

## Acceptance criteria
- **AC1:** The client city time comes only from the server clock (DR-050); drift between clients ≤ 1 s.
- **AC2:** The HUD shows city time, phase name and next-phase countdown, and can be minimised to a tiny clock
  (HUD editor CBT-010).
- **AC3:** Sky, street lights and ambient sound follow the phase using the night-look system; transitions are smooth (≥ 30 s).
- **AC4:** The midnight bell plays once at midnight on every server, spatialised from the clock tower.
- **AC5:** The radio briefing at 8 PM is ≤ 15 s, skippable, translated, built from templates with tonight's data.
- **AC6:** Phase multipliers shown on the HUD match the server's phase table exactly (tested).
- **AC7:** The night report appears at dawn (or next login) with only the player's own and public data; sharing
  exports an image with no names of other players unless public.
- **AC8:** The join-mid-night card appears when joining after 8:30 PM city time and is ≤ 10 s.
- **AC9:** Healthy play: after 3 nights in a row, the report includes a gentle "The city will still be here tomorrow";
  no streak counters or loss warnings (D-48).
- **AC10:** Full realism (sky gradients, wet reflections of the changing light) on strong phones; automatic fallback (D-65).

## Edge cases
| Case | Handling |
|---|---|
| Server restart mid-night | Clock resumes from saved city time; the HUD shows a short "Back online" note |
| Device clock wrong | Ignored; server time only |
| Player in a match when a phase changes | The match keeps its rules until its end, then the new phase applies |
| Player plays only 20 minutes | The night report still appears next login with what they did |

## Safety, privacy & owner rules
- Night report and shares: no private data; others' names only if public.
- No pressure mechanics (D-48). D-94: phases point to actions, not idle time.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Client (Lead):** `NightClock` autoload (reads server time and phase), HUD widget, phase-driven environment
  controller (extends the night-look), bell audio, `NightReport` scene.
- **Server:** phase engine and report data (DR-050).

## Telemetry
Phase-time logins; report views and shares; join-mid-night card views; HUD clock minimised rate.

## Test plan
- Unit: client clock sync and phase display from fake server data; multiplier display equals the table.
- Headless: run a full simulated night at ×60 speed and check every phase transition and the bell.
- Screenshots at 8 PM, midnight, 3 AM and dawn at both tiers.

## Out of scope
Phase rules, events and report data (DR-050); contracts and the Last Run (DR-051).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P2 light: the sky and city lighting follow the real night phases (dusk blue → sodium night → pre-dawn); wet surfaces reflect it.
