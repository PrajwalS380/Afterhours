# Agent C: read this first (new plan, 2026-12-23)

Written by the Lead. **The owner's rule: the Lead plans everything. You build, test and do what the tickets say.** An earlier version of this page asked you to plan your half (P-01 to P-08). That's withdrawn. The planning is done for you.
This page replaces the ticket order in `agent-c-tasks.md`. The rules there (cost, own art, safety, git, tests, pictures) still hold.

## Now
1. Finish C-15 and its pull request. C-16 to C-19 are **cancelled**. Their useful parts are in the new tickets.
2. Read the list below.
3. Write only what's **unclear, impossible or contradictory** into `docs/team/questions-agent-c.md`: number, chapter, what's wrong, blocks which ticket. One pull request. No essays, no plans.
4. Then **wait for "start"**. No game code before it. I'll send you a message.

## What changed
The game is now **KAALVANSH**: one living island at night, 40 minutes at a time, where nothing lies on the ground, everybody has a mystery of their own, and solving it makes islands collide. The owner says today's picture must be **replaced, not polished**.

| Your work so far | In the new game |
|---|---|
| Cockpits, guns, loot, props, surfaces, shutters, posters (C-02, C-03, C-04, C-07, C-11, C-12, C-13) | **Kept** where they pass the new tests (chapters 48, 50) |
| Draw checks, no rain indoors, one moon (C-05, C-09, C-10) | **Kept** as rules |
| Market, halls, prison, towers (C-06, C-08, C-14, C-15) | Stay in today's game. Parts may be reused, places aren't |

## Read, in this order (`docs/kaalvansh/bible/`)
**53 your tickets** · 45 who does what · `../contracts/*.json` · 46 house maker · 47 first lane · 48 materials · 49 weather and light · 50 machines · 52 engine · 25 realism · 44 the first night · 02 world rules · 51 the map. The rest when a ticket names it.

## The game in ten sentences
1. The sun stopped rising at 3:17, because somebody who loved you stopped the great clock.
2. Up to 50 people share an island for a night of 40 minutes; computer-led people fill the rest.
3. Nothing lies on the ground. Money, coats, guns and clues belong to somebody.
4. Your next clue is in a stranger's pocket, and you carry somebody else's.
5. You can ask, trade, trick, lift, hold up, fight or help. A fight is one answer out of many.
6. Rain, cold and floods are real, so you need clothes, fire and a dry corner.
7. Every danger and every answer gives a sign first.
8. Each solved level gives the clock one minute. 720 levels, twelve lands.
9. When an hour is full, the next island strikes and mountains rise.
10. Money buys looks, never power, answers or people.

## My answers to your "Asks for the Lead"
| You asked | Answer |
|---|---|
| Nine downloaded surfaces and twelve models: mark test-only | Yes. Do it in the C-15 pull request if it's only the manifest, else leave it. None of them enters `game/kv/` |
| Two wrong moons (`intro.gd:629`, `hero_docks.gd:170`), shadows on for all directional lights (`graphics.gd:259`) | Old game, leave. In the new one: one moon, one shadow, K-16 |
| `weather.indoors` lines | Leave. The height picture of K-14 replaces them |
| Flaky `test_heist_building`, order-dependent weather test | Leave the tests as they are and name them in your status. I'll repair them |
| `particle_flag_align_y` | Don't change. K-14 makes new rain |
| Shop signs with names of gods | You're right. Rule D-1639. Never in new work |
| Draw-call step for each phone class in CI | Good. I'll add it before `main` |
| Wet guns indoors, thin scope lines, Low-tier hands, rower's hair | Not in the old game. Gun points are in chapter 50; hands and hair are mine |
| Garuda is an off-road car, the brief was wrong | Right. It's called Gainda now |
| Your ideas C-18 (Dabba driving position), C-19 (LAST CALL on Low) | No. The Dabba comes with chapter 50's rules, LAST CALL isn't developed further |

## How we talk
Something unclear: `docs/team/questions-agent-c.md`, and a message to the Lead's session if it blocks you. You may say "this will fail, because…" at any time. I decide, and change the plan if you're right. Questions to the owner go through me.
