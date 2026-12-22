# Show, don't tell (UX-009, D-1613)

The owner's note (2026-12-22): "No users will read this, they need to understand by look and feel itself."

## The problem, measured
The game had **about 730 sentences of eight words or more** on its screens. The worst are the menus (312) and the
game modes (201). Big shooters teach with pictures, light, sound and movement; words are names and numbers.

## The rules, for every screen
1. **One glance.** Before you tap anything: icons, people and things only. No sentences over the 3D world.
2. **One word when you tap.** A name and one button. (`CREW` + `GO`.)
3. **People look like who they are.** Clothes, what they carry, how they stand, the light on them.
4. **Things look usable.** What you can use glows softly, moves or makes a sound. Used once, it rests.
5. **Hints are pictures, at the moment you need them, once.** They go away when you do the thing.
6. **Numbers and bars, not sentences.** `₹2,000`, `3/5`, a bar that fills.
7. **Details wait behind a small "i"** for the few who want them.
8. **Words for whoever wants them.** Settings → "Words under icons"; screen readers always get the names.

**What keeps its words.** Age check, consent, privacy, reporting and blocking someone, deleting an account, and anything
that costs money. The law and people's safety need the exact words there. They still get shorter: one short sentence a
step, an icon beside it, the rest behind "i".

## The plan, in the order a player meets it
| # | Screens | Today | After | Status |
|---|---|---|---|---|
| 1 | My room | word labels on everything | a breathing icon on each thing | with D-1613 |
| 2 | The lane, "who do you go with" | three paragraphs | a fixer with a bag of cash, an inspector in khaki by a flashing roadblock, a reporter with her camera; tap, one word, GO | with D-1613 |
| 3 | Go out (choosing what to play) | 10+ buttons of two lines each | big picture cards with one name each | done (D-1614) |
| 4 | First match and tutorial | sentences at the top of the screen | a glowing button, a ghost finger, a light on the way to go | done (D-1615) |
| 5 | In a match | long messages | icon + number, a sound and a flash; one line at most | words and feed icons done (D-1616); sound and flash next |
| 6 | Loading | tip sentences | a full picture of the place; one tip of six words at most | done (D-1616) |
| 7 | Results | lines of explanation | big numbers, a medal, your best moment | score bar and short lines done (D-1616); medal next |
| 8 | Prison, heist, siege, fight club, last train, contracts | rules in paragraphs | three picture steps the first time, then symbols in the world | done (D-1616, D-1617) |
| 9 | Crew, business, bank, store, police desk | descriptions under every button | tiles: picture, name, number; the rest behind "i" | words cut (D-1616); tiles next |
| 10 | People, dates, connections | guide texts | faces, icons, one line; safety words stay | after 9 |
| 11 | Safety, privacy, account | long pages | short steps with icons, the exact words kept | last, checked against `docs/safety-and-compliance.md` |

## How we know it works
- `tools/ci/check_words.py` counts long sentences in each part of the game and fails when a part goes over its limit.
  Limits only go down. **Goal: under 150 in all, nearly all of them safety and legal text.**
- For each screen: one picture before and one after.
- The real test is people: give the phone to someone who has never seen the game, say nothing, and watch. If they stop to
  read or ask "what is this?", that screen isn't done.
