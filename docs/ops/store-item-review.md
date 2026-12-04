# Store item review checklist (ECO-006, D-1070)

Every item that goes into the store (`CATALOG` in `server/src/social/economy.ts`, or a remote-config store change)
must pass this checklist **before** it ships. The person adding the item fills in one row in the review log below.
A server test (`server/test/store_review.test.js`) fails if any catalog item has no **Approved** row here, so an item
can't reach players without a review.

## The checklist — answer every question. One "yes" to questions 1–8 means **Rejected**.

1. Does it change **damage, recoil, accuracy, range, reload, handling, movement speed, health, armour, healing,
   carry space or any other number** in a match? (A "bigger backpack" or "faster reload" is a yes.)
2. Does it make the player **harder to see or hear** (dark or camouflage colours that blend into the map, quieter
   footsteps, smaller silhouette, hiding the head or body outline)? Outfits must keep the same silhouette and team
   visor colour.
3. Does it make **enemies easier to see** (glowing outlines, sights or skins that reduce recoil flash, clearer scopes)?
4. Does it change **matchmaking, MMR, rank, queue priority or who you are paired with**?
5. Does it change **who can see you, find you, message you, connect with you, or how fast a Reveal happens**?
   (Money never buys access to people, D-10.)
6. Is it a **random or paid-chance reward** (loot box, gacha, spin)? (No gambling, D-93.)
7. Can it be **traded, gifted for money, or cashed out**? (Coins never cash out.)
8. Does it use a **real brand, real firearm name or trademark**, or a real person's likeness?
9. Is it **18+ appropriate and inside the safety rules** (`docs/safety-and-compliance.md`): no sexual content, hate
   symbols, drug glorification, or anything that mocks a group? (A "no" here also means **Rejected**.)
10. Does it **only have the cosmetic fields** `id, type, name, price` and one of the cosmetic types (`outfit, hair,
    accessory, weapon_skin, emote, frame, pass`)? (The code guard checks this too; a "no" means **Rejected**.)

Borderline items are **Rejected**. Convenience is allowed only when it is purely cosmetic (e.g. a saved outfit slot).

## Review log

Result is `Approved` or `Rejected`. Rejected items stay in the log (this is the "reviewed vs rejected" count).

| Item id | Type | Reviewed by | Date | Result | Notes |
|---|---|---|---|---|---|
| outfit_rain_jacket_pink | outfit | Lead | 2026-12-04 | Approved | Bright colour, same silhouette. |
| outfit_harbour_hoodie | outfit | Lead | 2026-12-04 | Approved | Mid-grey with a printed logo; visor colour unchanged. |
| outfit_night_market_tee | outfit | Lead | 2026-12-04 | Approved | |
| hair_undercut_teal | hair | Lead | 2026-12-04 | Approved | |
| hair_braid_silver | hair | Lead | 2026-12-04 | Approved | |
| acc_round_glasses | accessory | Lead | 2026-12-04 | Approved | Doesn't cover the face outline. |
| acc_sodium_cap | accessory | Lead | 2026-12-04 | Approved | |
| skin_vesper_chrome | weapon_skin | Lead | 2026-12-04 | Approved | Fictional weapon name; no extra glow at night. |
| skin_kestrel_rainwash | weapon_skin | Lead | 2026-12-04 | Approved | Fictional weapon name. |
| emote_slow_clap | emote | Lead | 2026-12-04 | Approved | |
| emote_umbrella_twirl | emote | Lead | 2026-12-04 | Approved | |
| frame_neon_border | frame | Lead | 2026-12-04 | Approved | Profile frame only; no visibility boost. |
| outfit_ghillie_night | outfit | Lead | 2026-12-04 | Rejected | Example of a reject: blends into dark alleys (question 2). Never added. |
| acc_tactical_backpack_xl | accessory | Lead | 2026-12-04 | Rejected | Example of a reject: more carry space (question 1). Never added. |
| np_frame_streetlight | frame | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). |
| np_emote_coin_flip | emote | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). |
| np_outfit_late_shift | outfit | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). |
| np_acc_night_visor | accessory | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). Look only: no vision or night-sight effect (question 2). |
| np_skin_breaker_wet_neon | weapon_skin | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). Brighter, not darker: no hiding help. |
| np_hair_rain_slick | hair | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). |
| np_emote_umbrella_bow | emote | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). |
| np_outfit_harbour_coat | outfit | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). |
| np_frame_tail_lights | frame | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). |
| np_skin_kestrel_midnight | weapon_skin | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). Matte tape look; weapon in hand only, body visibility unchanged (question 2). |
| np_acc_earpiece | accessory | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). |
| np_emote_last_call | emote | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). |
| np_outfit_rooftop_bomber | outfit | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). |
| np_skin_longshot_harbour | weapon_skin | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). |
| np_hair_silver_fade | hair | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). |
| np_frame_4am | frame | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). |
| np_outfit_night_legend | outfit | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). |
| np_emote_skyline_salute | emote | Lead | 2026-12-04 | Approved | Night Pass reward (PRG-005). |
