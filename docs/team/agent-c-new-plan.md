# Agent C: read this first (new plan, 2026-12-23)

Written by the Lead. **The owner decided on 2026-12-23: the plan is finished and understood by both of us before anyone builds.**
This page replaces the ticket order in `agent-c-tasks.md`. The rules there (cost, own art, safety, git, tests, pictures) still hold.

## 1. What changed
The game has a new shape and a new name, **KAALVANSH**. The old one was a set of places (LAST CALL, heists, prison, fight club). The new one is **one living island at night**, 40 minutes at a time, where nothing lies on the ground, everybody has a mystery of their own, and solving it makes islands collide.

The owner says today's picture is "1% of BGMI" and must be **replaced, not polished**. That isn't a judgement of your tickets. It means we stop adding detail to places the new game doesn't use.

| Your work so far | In the new game |
|---|---|
| C-02, C-03 cockpits and handlebar; C-04 guns; C-11 loot | **Kept.** Vehicles, guns and things move over. Each still passes the new gates |
| C-12 props, C-13 surfaces, shutters and posters of C-07 | **Kept**, as the first shelf of the town-making machine |
| C-05 draw checks, C-09 no rain indoors, C-10 one moon | **Kept** as rules and tests |
| C-06, C-08, C-14, C-15: Night Market, LAST CALL halls, prison, towers | Stay in today's game. Their *parts* may be reused, the places aren't |
| C-16 to C-19 | **On hold.** They come back rewritten after the plan is finished |

**Now:** finish C-15 (commit, push, pull request, status). Don't start C-16. Then go to section 3. I'll review and merge your open pull requests.

## 2. The game in ten sentences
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

## 3. What to do now: understand, then plan your half
All of this is **documents only**. No game code, no models, no renders beyond quick sketches made by code.
Branch `agentc/P-01-understanding` from `origin/core/menu-look`. Your files: `docs/kaalvansh/agent-c/**` and `docs/team/status-agent-c.md`.

**Read, in this order** (`docs/kaalvansh/bible/`): 01 vision · 02 world rules · 04 atlas · **25 realism (yours)** · 05 levels, with 1–25 in full · 08 weather · 09 shelter · 13 city · 14 movement · 10 taking · 11 fighting · 16 the night · 27 and 29 architecture · 35 tests · 37 order of work · **45 how we work together**. Then look through the rest once, so you know where things are.

| Ticket | You write | Done when |
|---|---|---|
| **P-01 Understanding** | `understanding.md`: the 15 questions of section 4 in your own words, then everything that is unclear, impossible or wrong in the plan | I answered each point and we agree. **Nothing else starts before this** |
| **P-02 House maker** | `house-maker.md`: how a plot, a person, an income and a year become a building. Every step, the data it takes and gives, civil rules with numbers, how repeats are avoided, how three versions for phones are made, cost in ms and MB. Work through Rukmini's house (chapter 25) by hand from start to end | I could build it from your text without asking |
| **P-03 The first lane** | `first-lane.md`: a plan with measures of the lane for step 1: 14 plots, who lives in each, slope, drain, wires and meters, lamps with their reason, roof way, back alley, the player's room, tea stall, dry corners, three ways out. Every 60 m a decision | Each level 1–5 scene has its exact place |
| **P-04 Materials** | `materials.md`: the 180 surfaces as a list: name, where, dry/wet, three scales, what ages it, sound family, which of yours already fit | 24 for step 1 are chosen |
| **P-05 Water, weather, light** | `weather-look.md`: how rain, puddles, drains, fog, wet cloth edges and every lamp type are drawn on the mobile renderer, for three phone classes, with a budget each | The sum fits chapter 25's budget |
| **P-06 Vehicles and guns** | `machines.md`: 14 launch vehicles and 24 launch guns: parts, moving parts, sizes, how damage shows, what exists already, what is missing | Every one has a size and a cost |
| **P-07 Kalapur** | `kalapur.md`: the nine districts at street level: outline map, landmarks, heights, water levels, tram and train lines, how 900 enterable buildings are divided between the machine and handwork | Each launch level has a place that exists on the map |
| **P-08 Engine question** | `engine.md`: from what you saw, what the Godot mobile renderer can't do that chapter 25 asks for, with the best way round each. Facts from official documentation, with links | The look-off corner is defined: what is built, and what is compared |

P-02 and P-04 can overlap. Open one pull request per ticket to `core/menu-look`. Size each document to its use: tables and numbers, no filler.

## 4. The 15 questions (P-01)
Answer from understanding, not by copying.
1. A player opens the game for the first time. What do they see, hear and touch in the first four minutes?
2. Why does nothing lie on the ground, and what does that ask of the things **you** make?
3. What is the difference between what every player shares in level 7 and what only one player has?
4. A clue is behind a loose brick in a house. What must the building tell the mystery builder so that it can put it there?
5. Why must weak phones see exactly as far as strong ones? Give a case where a pretty choice would be cheating.
6. What happens in the world at 3:17, for the eyes and the ears?
7. The low lanes stay flooded after the first episode. What does that mean for how you build them on day one?
8. Two houses have the same plan. Show in ten differences that different people live there.
9. What makes a building look like stuck boxes even with much detail on it?
10. Which of the nine experts in chapter 25 would refuse your C-08 halls, and why?
11. Someone climbs a drainpipe onto a roof. What do you provide, what do I provide, and what happens when it rains?
12. What may you never put on a wall, a sign or a statue?
13. Which three things in the plan do you think will fail, and what would you do instead?
14. What do you need from me before you can begin, and by when?
15. What would you do **first** in step 1, and how would we know it's good?

## 5. How we talk
- Questions go in `docs/kaalvansh/agent-c/questions.md`: number, question, your own suggestion, "blocks me: yes/no". I answer in the same file.
- If something can't wait, send a message to the Lead's session.
- You may disagree. Say what you'd do instead. After an answer, we both follow it.
- Owner's questions go through me, so the owner gets one list and not two.
