# 27. Architecture: the big picture (HLD)

## What it has to do
| Quality | Target | Because |
|---|---|---|
| Players on one island | 50, plus 1,500 residents of whom 120 are awake | The game's promise |
| Delay | Good under 90 ms, playable under 200 ms | Indian mobile networks |
| Server step | 33 ms, with 95% under 28 ms | Even movement |
| Losing progress | At most 60 seconds, and never a paid thing | Trust |
| Start to play | 15 s from the door to walking | Two-second rule |
| Available | 99.5% in beta, 99.9% after launch | |
| Changing a company | A setting, or one small plug | Owner's rule |
| Cost now | ₹0 | Owner's rule |

## The parts
| # | Part | Job | Technology now | Holds secrets? |
|---|---|---|---|---|
| 1 | **Phone app** | Picture, sound, input, guess of own movement | Godot 4.5 | Never |
| 2 | **Island server** | The truth of one island | The same Godot project without picture | Only the clues now in play |
| 3 | **Game brain** | Accounts, cases, coins, homes, people, rules, settings | Nakama 3 with TypeScript modules | Answers |
| 4 | **Case factory** | Builds and proves cases ahead of time | A worker beside the brain | Case secret |
| 5 | **Allocator** | Finds or starts an island | Inside the brain; later Agones or similar | No |
| 6 | **Database** | Everything that must live | PostgreSQL 16 | Yes, encrypted copies |
| 7 | **Shelf** | Packs, pictures, sounds | Any S3-style storage with a CDN | No |
| 8 | **Voice relay** | Moves voices, never stores | Our UDP relay, later LiveKit | No |
| 9 | **Shop service** | Orders and receipts through plugs | A module in the brain | Keys in the vault |
| 10 | **Watch room** | Errors, speed, cost, alarms | Sentry, Grafana | No personal data |
| 11 | **Makers' desk** | Web page for items, episodes, settings, reports | Static page and brain calls | Staff only |
| 12 | **Pipeline** | Tests, builds, packs, releases | GitHub Actions | Signing keys |

## Who may talk to whom
| From | To | Way | Protection |
|---|---|---|---|
| Phone | Brain | HTTPS and one WebSocket | Session token, 1 h, renewed |
| Phone | Island server | UDP with DTLS, 30/s | Ticket signed for one person and one island |
| Phone | Voice | UDP encrypted | Room ticket, 2 min to join |
| Phone | Shelf | HTTPS | Fingerprint of each pack from the brain |
| Island server | Brain | HTTPS, private network | Server key, never on a phone |
| Brain | Database | Private | Password from the vault |
| Brain | Companies | HTTPS through plugs | Keys from the vault, 5 s limit, retry with the same order number |
| Payment company | Brain | Webhook | Signature checked, then **asked again** by us |

## How an island lives
**Asked for → starting (6 s) → warm (world ready, no people) → open (1–50) → full → closing (no new people) → saving → gone.** A small number of warm islands always waits, set per hour from yesterday's numbers. One processor core per island, about 900 MB. An island that hasn't said "alive" for 5 s is replaced, and its people come back to the last save.

## A bigger world without a bigger server
- The land is cut into **cells of 128 m**. The server fully runs only cells with people within 200 m. The others are a timetable.
- Every phone receives only what it could see or hear: normally 25–40 of the 170 awake beings.
- Each being is sent at a rate by importance: aiming at you 30/s, near 15/s, far 4/s.
- Budget per phone: 60 KB/s down at the worst, 25 KB/s on average, 6 KB/s up. A 40-minute night is about 60 MB with voice off.
- Packs stream by cell and by floor: low version first, full within 2 s.

## Making the picture and the truth from one project
Movement rules, items and maps are one shared code and data set. The phone build leaves out server rules and all answers. A test opens every phone build and searches for server-only words. If one is found, the build fails.

## Engines: what I now recommend
| Question | What we know |
|---|---|
| Is Unreal better looking on phones? | Usually yes: lighting, characters, tools. But Epic's own pages call Lumen on Android *experimental* and for high-end phones, not available on iOS, and list Nanite as unsupported on mobile. So its most famous features wouldn't carry us on a ₹12,000 phone |
| What limits us today? | Mostly models, materials, animation and light, and only partly the engine |
| What would a change cost? | A strong PC or a rented one, slower builds, C++ or visual scripts. About 60% of game code would be rewritten. The brain, cases, content data and shelf would stay |
| Decision | Keep Godot for step 1. Build **one corner of one lane** to the full standard in both, on the same three phones, before step 2. Ten BGMI players choose without knowing |
| Rule | If Unreal wins by 7 of 10 or more, we move before more content is made. Otherwise the question is closed for two years |

*To keep this choice cheap, all content is stored in open formats (glTF, PNG, WAV, JSON) and all game rules are described as data and tests, not only as code.*

## If something is down
| Down | Players notice | What we do |
|---|---|---|
| Island server | 5–10 s black, then home with last save | Replacement starts by itself |
| Brain | Can finish tonight, can't start a new one | Island keeps results for 30 min and sends them later |
| Database | As above | Spare takes over in 60 s (from stage "launch") |
| Shelf | No new looks. The game runs | Older packs stay |
| Voice | A symbol. Phrases still work | |
| One payment company | Others are offered | |
| Everything | A friendly page with a live reason and time | |
