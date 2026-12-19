# SYS-W15 — Realistic avatar v1: believable people

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| W15 (vision §19.3) | Lead (+ paid art only if approved) | A → B | P0 | AVA-001/002/010 (quick avatar built), realism plan P5 | D-60, D-65, D-02, T-46 |

## Story
As a **player**, I want **my character and everyone else to look like real people (skin, hair, clothes, faces,
natural animation)**, not blocky stand-ins, so that **the game matches the realism of the city and dates and crews
feel human**.

## Why it matters
The review found people are the biggest gap to BGMI-level realism. Every social feature depends on avatars looking good.

## Detailed flow
1. **Base bodies:** 2 base meshes (female, male) with shape keys for height/build, from a CC0/CC-BY base (e.g.
   MakeHuman CC0 exports) so we pay nothing; one shared skeleton.
2. **Faces:** shape keys for 20–30 face controls; skin materials (subsurface on high tier); 8–12 skin tones.
3. **Hair:** card-based hair with alpha; 10 styles v1; facial hair.
4. **Clothes:** fitted to the base body; Indian street fashion and night wear; fictional brands.
5. **Animation:** locomotion set (walk, run, crouch, prone, slide, vault), weapon holds, revive, emotes; free
   mocap libraries with permissive licences (licence recorded) or retargeted CC0 sets.
6. **Recipe sync** (AVA-010 built) carries the new parameters; old recipes map to the nearest new look.
7. Quality tiers: LODs; budget phones get simpler skin and hair.

## Acceptance criteria
- **AC1:** In-engine hero renders of 6 different characters pass the owner's realism review on the phone.
- **AC2:** 12 visible characters stay within the mid-range frame budget (AVA-011).
- **AC3:** Every asset has a licence record; any paid art is priced first (D-02).
- **AC4:** No real celebrities' likeness; moderation rules from DR-006.
- **AC5:** The animation set covers every movement state in `apply_command` (no T-pose anywhere).

## Edge cases
| Case | Handling |
|---|---|
| A free asset's licence is unclear | Not used |
| Old quick-avatar recipe | Mapped to the closest look; player prompted to update |

## Safety, privacy & owner rules
18+ game but no nudity; underwear layer always on. Selfie processing stays on the phone (DR-004/006).

## Tech notes
`game/actors/avatar/`; build scripts that assemble characters from text-described parts (phone-only workflow).

## Telemetry
Creator completion time, look changes, frame time with N characters.

## Test plan
Hero renders in CI (artifacts), perf capture with 12 avatars, recipe migration test.

## Out of scope
"Use my face" (DR-004, P1 per review §4.5).

## Gap plan (2026-12-11, D-1173)
**Realism, after the Build list.** One shared body; skin shader with per-tier detail; 10+ hair-card styles; modular clothes; inside the people draw-call budget per tier (covers AVA-004/005/007/011). Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built, part 1 (2026-12-11, D-1191):** one shaped body skin (`BodyLoft`) replaces the capsules: real measurements, joints weighted to two bones, hands with a thumb, shaped shoes, hems and cuffs; same skeleton, animation and 2 draw calls. Hero renders: `tests/tools/people_render.tscn` (six people: standing, walking, waving, armed, crouched, laughing). Next: skin material per tier, hair cards, fabric detail; a downloaded CC0 body stays possible later behind the same skeleton (needs a desktop once).

**Built, part 2 (2026-12-11, D-1192):** skin, tops, trousers, shoes and hair each shade their own way in the body's one draw call (PEOPLE shader; Low tier keeps a plain material).

**Built, part 3 (2026-12-11, D-1193):** hair cards over the cap with a strand texture made in code; 11 styles (side part, wavy, ponytail, undercut and braid added at the end of the list, so old codes keep their hair); drawn within 18 m only, no shadows. Left for v1: clothes as layers (AVA-007) and the owner's review of six hero renders (AC1).

**Built, part 4 (2026-12-11, D-1194):** clothes have a real cut (jacket, tee, hoodie, kurta) and shoes have soles, on the same body (AVA-007).
