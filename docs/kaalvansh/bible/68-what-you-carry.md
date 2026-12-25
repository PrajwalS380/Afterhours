# 68. What you carry: two guns, the roll, and what lies in its pockets

Asked for by the owner on 25 December 2026: a takedown message inside a card, two guns side by side at the lower edge that you take or put away there, single or automatic on them, everything else in the bag, all of it found, and none of it like other games. **This chapter stands above chapters 19, 20 and 65 where they say something else.**

## What makes it ours

| Other games | KAALVANSH |
|---|---|
| A list of names with numbers covers half the screen | **A roll of oiled cloth** falls open over the lower middle. Real things lie in sewn pockets. No names |
| A weight limit in numbers | **Pockets are full when they're full.** You see it |
| Rounds are a number | They stand in rows, one by one. The bright ones are in the gun. The number is small beside them |
| Drop button, use button, half button | **Pull it out of the cloth: it lies on the ground.** Stay on a bandage with your finger: you tie it |
| Things nearby are a second list | They lie on the stones above the cloth. Touch one, and it's yours |
| Guns are boxes with labels | **Two leather cards on one strap.** The one in your hand hangs higher and glows. The other hangs on your back, and everybody sees it |

The night goes on while the roll is open. You can walk and be shot. Firing shuts it.

## The two cards

- Touch a card: that gun comes into your hand. Touch it again: it's put away and your hands are free.
- The right end of the card is its own switch: **one round or many**. Each gun remembers it.
- Low rounds turn red. Empty gun, and the other has rounds: computer players change over, you do it yourself.
- An empty card opens the roll.

| You pick up | You have | What happens |
|---|---|---|
| A gun | A free place | It comes into your hand, the other one goes on your back |
| A third gun | Two guns | The one in your hand is laid down. Hands free: the first one |
| A gun | A gun and a stick | The stick is laid down, never the gun |
| The same gun again | It hangs on you | Only its rounds and parts |
| A stick | A stick in hand | One for the other |

## What is in the pockets

Nothing of it is given at the start. **All of it comes from crates and from the trunks of the fallen.**

| Thing | Most | What it does | Time | From level |
|---|---|---|---|---|
| Bandage | 5 | 45 life | 2 s | 1 |
| Medkit: green tin with a leather strap | 2 | All life | 5 s | 1 |
| Hot tea in a flask | 2 | 55 warmth | 3 s | 1 |
| **Tin Thunder**, from a fireworks maker | 3 | Goes off 3.2 s after it leaves your hand. Hurts up to 6.5 m, less farther out | | 4 |
| **Fog jar** | 2 | Fog 4 m around for 15 s. Nobody sees through it, computer players neither | | 3 |

No red cross on anything: the medkit has a heart. Running stops a bandage. A tin or jar shows its sign beside the fire button only when you have one.

**Throwing.** Hold the sign, look: a row of small lights shows its way to the first floor. Let go: it flies. Slide down to the crouch sign and let go: it stays with you. It bounces off walls and shut doors, one hears each bounce, and its fuse glows. **A wall between is a wall between:** whoever stands behind it isn't hurt. It hurts you as well.

## Edge cases

| What happens | What the game does |
|---|---|
| Two reach for the same tin | The server gives it to who was first |
| A phone asks for something out of a shut crate, from far away, or that isn't there | Nothing happens |
| A phone says it's healed at once | The server has counted the time itself |
| You fall with a tin in your hand | It stays in your trunk, with both guns and every pocket |
| You fall after throwing | It still goes off, and the takedown is yours |
| It goes off by yourself | No takedown for anybody. The sign says so |
| Time stands still at 3:17 | Nobody throws, and nothing hurts |
| You climb | It doesn't throw you off the wall |
| A pocket is full | The thing stays where it is, and the hand sign doesn't offer it |
| Line gone and back | Both places and all pockets come from the server again |
| A tablet | The cards are shorter, so that they don't touch the bag |

## Decisions

D-1903 to D-1907. Built as S-35: `KvBag`, `KvSupplies`, `KvTosses`, `KvFists.slung`. Tests: `test_kv_bag`, `test_the_server_rules_the_bag`.

**Still open:** the hand that really takes the bandage and winds it, a throwing arm others see, steam over the tea, loose magazines in crates (S-23), and how often each thing should lie in a crate, after three real nights with people.
