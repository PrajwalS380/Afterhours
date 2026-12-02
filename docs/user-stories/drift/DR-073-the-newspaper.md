# DR-073 — The newspaper: investigate, write, publish

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 25 — Press, rumours and fame | Lead | B–C | P1 | DR-074 (tip feed, rumours, fame), DR-070/071 (business), text safety (built), Memory Book camera (built), DR-012 (Kalapur Times) | D-91, D-94 |

## Story
As a **player who runs or works for a newspaper**, I want **to chase tips from real World events to the scene, get the
photo and the facts under fire, interview players, and publish stories the whole city reads**, so that **reporting is an
active life where I'm in the middle of the action, and the World tells its own story**.

## Why it matters
Player journalism makes the World feel alive and gives a life to curious, social players. Under D-94 it must be field
work (chasing, photographing, investigating), not desk writing only.

## Detailed flow
1. **Tips:** the tip feed (DR-074) shows events nearby: "siege at the bridge", "a heist alarm at the customs vault",
   "the Mayor raised taxes". Each tip has a time window.
2. **Field work:** go to the scene (it's dangerous: crossfire, police lines); take photos with the Memory Book camera
   (press mode adds captions and timestamps); collect **facts** (verified from the World log by being present: who held
   the bridge, how long the siege lasted).
3. **Interviews:** a structured Q&A request to a player (they accept or decline); answers become quotes.
4. **Write:** a simple phone editor: headline, photo, 3–8 short paragraphs, facts inserted as verified chips.
5. **Publish:** small outlets publish instantly (with text safety); big outlets (top readership) go through a review
   queue; articles appear on the outlet's page and can be featured in the Kalapur Times (DR-012).
6. **Readers:** players read and rate trust; outlet reputation grows with readers and accuracy.

## Acceptance criteria
- **AC1:** Tips come only from DR-074's feed (World-log events, no private data).
- **AC2:** "Verified facts" can only be inserted if the reporter was present or has an interview quote; unverified claims
  are allowed as opinion text but labelled.
- **AC3:** Press photos come from the in-game camera; no uploads of outside images.
- **AC4:** Interviews require the interviewee's acceptance; they can decline or withdraw before publishing.
- **AC5:** All article text goes through text safety; big outlets have a review queue; reports remove articles.
- **AC6:** Articles can't include: real names, photos of real people, dating/relationship info without both players'
  consent, anything from reports/moderation.
- **AC7:** Outlet reputation updates from reads, trust ratings and proven-false claims (DR-074 rumours logic).
- **AC8:** The editor works on phones with a large-font option; publishing ≤ 3 articles per outlet per real day (data).
- **AC9:** Translations for the editor UI; articles in any of the supported languages.

## Edge cases
| Case | Handling |
|---|---|
| Articles used to harass players | Safety filters, reviews, reports; outlet penalties |
| Reporter caught in crossfire | Press vests reduce aggro from NPCs only; players can still shoot (it's a war zone) |
| Fake interview quotes | Quotes are captured from the interview flow only |
| An outlet becomes a crew's propaganda | Allowed; readers' trust ratings show it |

## Safety, privacy & owner rules
- Strict privacy for articles; consent for interviews and relationships.
- D-94: field work first; writing is quick.

## Tech notes
- **Client (Lead):** press mode for the camera, tip feed UI, interview flow, article editor, outlet pages.
- **Server:** articles as storage objects with moderation (DR-074 owner for feed/fame; article storage through B's
  social patterns).

## Telemetry
Articles per day; reads; tips followed; interviews accepted; reports per article.

## Test plan
- Privacy filter tests on article publishing; fact-chip verification tests.
- Flow test: tip → scene → photo → publish.
- Translations; compile check.

## Out of scope
Tip feed, rumours and fame (DR-074); pirate radio (DR-075).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** Press photos use the real in-game camera with lens effects (depth of field, grain) on high tier.
