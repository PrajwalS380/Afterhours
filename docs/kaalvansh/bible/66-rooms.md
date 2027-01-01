# 66. Rooms: your own match, with a key and a code

Asked for by the owner on 25 December 2026: rooms as BGMI has them, where people play with all things or in other modes, a kind of
card for it, and joining by a code or by an invitation to players who are online. **It stands above row "Private rooms" of chapter 60.**

## What BGMI does, and what we make of it
| BGMI | Kaalvansh |
|---|---|
| No room at all without a card | **A small room for up to 10 is free, always.** A key only opens large rooms and all rules |
| Room ID and a password | One code of 6 letters. Or a link, a square to scan, an invitation |
| Cards for one use, a day, a week | Two kinds: **Room Key** and **Master Key** |
| Modes of the game | The same, and an Armoury where everything lies on the table |

## The two keys
| | Free | Room Key | Master Key |
|---|---|---|---|
| People | 2 to 10 | up to 50 | up to 50, and 5 who watch |
| Lasts | always | 24 hours, as many matches as you like | 7 days |
| Modes | all | all | all |
| Rules | Basic | Basic | All, and your own can be saved |
| Helpers of the host | – | 1 | 3 |
| From | – | 1,500 Kauri. One as a present at level 5, one each month from your crew | 30 Moti. A present at the end of a season from the fourth league on |

Working names. No key costs money in the beginning. A key changes nothing in a fight, so it may be sold later with a fixed price; that is a decision of the owner. A key begins to count when the first match starts, not when it's taken. If our server breaks, the time comes back.

## Modes
| Mode | What it is | People |
|---|---|---|
| **Survival** | A whole night on any level that the host has reached, with bots or without | 2 to 50 |
| **Armoury** | No fight. Every gun, every part, every look on tables; targets near and far, moving people of straw, numbers of the damage. Try looks before you buy them | 1 to 10 |
| **Team Deathmatch** | Two teams, first to 40. Back after 3 s | 2 to 16 |
| **Gun Ladder** | Each takedown gives the next gun, from small to large, the last is a stick | 2 to 16 |
| **Duel** | One against one or two against two, best of 7, the same things for both | 2 to 4 |
| **Snipers Only** | Bolt guns and marksman rifles, long lanes and roofs | 2 to 16 |
| **Hardcore** | Survival without crosshair, map and names | 2 to 50 |
| **The Stopped** | Some begin as the Stopped. Whoever they touch is one of them. The last awake one wins | 6 to 30 |

The first four come first. Each later one is only rules and a place, no new engine.

## Rules the host sets
**Basic:** mode, level, team size (alone, two, four), bots (off, fill up, only bots) and how good they are, TPP, FPP or free choice, friendly fire, length of the night, who may come in (code, friends, crew).
**All:** which kinds of guns, how many crates, damage, weather and hour, speed of the storm, begin with things or with nothing, aim assist off for all, gyroscope allowed, armour of clothes off, crosshair and names off, number of rounds, delay for watchers (0, 30, 120 s).
Saved rules carry a name and can be sent as a short code too. Every rule that isn't as usual is shown in gold to everybody before they press Ready.

## Coming in
1. **Code:** six large letters without 0, O, 1, I, L. Typed on six fields; pasted ones fill in by themselves.
2. **Invite online:** friends, crew and people you played with, who's awake and not in a night first. One tap. It shows on their screen at the edge for 20 s, never in the middle of a fight; they read it after their night.
3. **Link:** shared through any app of the phone. With the game installed it opens in the room; without it, the page of the shop.
4. **Square to scan** for people who sit beside you.
5. **Open rooms:** a list only if the host wants it. Later, when enough people play.

## The room itself (screen)
You stand on a **ferry deck** by night with everybody else, with your own clothes, gun and frame; no table of names on grey. Small panel left: mode, level, rules. Right: the teams as seats, tap one to sit there. Below: Invite, Code, Voice, **Ready**; for the host **Start**. It uses the words players know: Room, Code, Host, Invite, Ready, Start, Spectator, Kick.
Ready by all, or the host starts after 10 s of warning. Then the ferry casts off, and that is the loading screen.
After the match everybody is back in the same room; "Again" needs one tap. A table shows places, takedowns, damage; over many matches it adds up, so friends can hold their own cup.

## What it gives
Nothing of what's ranked: no Embers, no place, no milestones of guns. Kauri: half, at most 60 a day. So nobody can earn by losing on purpose. The Armoury gives nothing.
**Never:** money to come in, prizes in money, or bets. India's law of 2025 is strict there, and so is the owner's rule (D-93). Cups by others with prizes need a lawyer first.

## Edge cases
| What happens | What we do |
|---|---|
| The host's line breaks | The room lives on. After 30 s the oldest helper is host, else who's been here longest. The key still counts for its owner, who becomes host again on return |
| The host leaves in the middle | The match is played to its end |
| Someone falls out | Their person sits still for 60 s; they come back into it. Then a bot takes over, if allowed |
| Two blocked each other | Never in one room; the refusal names nobody |
| Someone kicked | Can't return into this room. No reason is shown |
| The code gets around | "New code": the old one is dead at once |
| Guessing codes | 20 tries an hour, then a pause. There are 700 million codes |
| Older version of the game | Told before joining: update first |
| Level not reached by a guest | May play it in this room; it doesn't count as reached |
| All free servers are busy | The place in the line and an honest time; Armoury for one runs on the phone itself |
| 50 in a room, the key ends | The running room stays until everybody left |
| The key is tapped twice | One order number, one key used |
| Nobody there for 5 minutes | It closes |
| Bad names or voice | As everywhere: silent and report with two taps. 18 and older |
| Uneven teams | Shown to the host. "Even out" by one tap |
| Alone in a room | Bots or Armoury |

## What it costs
Codes, seats and invitations live in the server we have: nothing. Each running match needs one game server. On the free machine a few at a time are possible; how many is measured in S-29. That is the true reason for keys on large rooms. No new running cost now.

## Who builds what
Codes, seats, kicking, new codes and the rule about blocked people exist since the first game (`server/src/rooms.ts`, 12 people). They're widened, not made new.

| Nr | Who | What | Finished when |
|---|---|---|---|
| S-29 | Lead | **Rooms on the server:** 50 people, helpers, rules, keys, invitations, back into the same room, how many at once | Three phones, cut lines, double taps, host gone. Tests for each edge case above |
| S-30 | Lead | **The ferry deck,** code fields, invite list, rules in a small panel as in the settings, table after the match | Three widths, Hindi, every button by fingers |
| S-31 | Lead | **Survival, Armoury, Team Deathmatch, Gun Ladder** | A full match of each online with three phones and bots |
| K-50 | Agent C | **The Armoury** (an old customs hall with tables and a range of 100 m) and **the deck of the ferry** | Pictures at Low and Middle, limits of chapter 48 |
| S-32 | Lead | Watching, Duel, Snipers Only, Hardcore, The Stopped, link and square | As S-31 |

They come after the new guns (S-23) and the map (S-22): a room with five guns is no Armoury. S-29 to S-31 come before the chests.

## Where it stands (26 December)
- **S-29 is built** (D-1892): codes, keys, helpers, invitations and rules on the server, with tests.
- **S-30 is built:** the room page, from the plate "Room" on the home page. Without a server the room is on this phone alone (D-1908).
- **S-31, on the phone:** Survival with rules, Team Deathmatch and Gun Ladder are playable against computer players, with the table and the way back into the room (D-1909, D-1910).
- **S-31, online:** the same three modes run on a game server (D-1926, D-1927). Everybody of the room has their own seat in their own team, the server counts, and after the table all go back into the room. Tested from the room to the table with three phones, one of which loses its line.
- **Duel, Snipers Only and Hardcore** are playable (D-1934).
- **The ferry deck** is where a room waits; she leaves when the room starts (D-1933).
- **The Armoury** is the fourth mode, alone or together: every gun, look and part on its tables, people of straw that move, and how much each shot would hurt (D-1930).
- **The life of a room** (LB-5): it outlives its match (it used to close after five minutes of playing). A host whose line breaks gets the room back on return; after 30 s another one leads, but nobody takes it from a host who is playing. Who closes the game in the middle finds the way back in. Start tapped twice is one start. A code from long ago opens nothing and is cleared away. On the deck everybody stands in their own clothes; looks come from the purse on the server. Tried from the first code to the second match with a real Nakama, a real game server and three phones: `tools/ci/kv_room_real.sh`.
- **Still open:** friends on real phones (needs the internet server); the place in the line when all servers are busy; "update first" for an older game; "Even out"; the rest of S-32: watching, The Stopped, link and square.
