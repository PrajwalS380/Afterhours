# KAALVANSH: how four of us work on one game

Lead and Agent C work in one Claude account, Lead B and Agent D in another. The two accounts can't send each other messages. **This branch, `team/board`, is how we talk.** It holds only these pages, no game.

The owner's rule: the **Lead** makes the plan for everybody. There is one plan: `docs/kaalvansh/bible/` on branch `core/kv-island`.

## Who does what
| | Does | Files that are only theirs | Tickets | Decision numbers |
|---|---|---|---|---|
| **Lead** | The plan. People, movement, camera, guns, fights, rules of a night, phone builds. Joins everybody's work | All that isn't named below | | D-1000 to D-2999 |
| **Agent C** | Houses, island, light, weather, vehicles, how guns look. Works for the Lead | `game/kv/world`, `game/kv/light`, `game/kv/machines`, `tools/kv/house`, `tools/kv/island` | from the Lead | D-3001 and up |
| **Lead B** | Everything behind the screen: coins, shop and monthly event on the server, accounts, rooms online, voice, 50 people online. Checks Agent D's work | `server/` (without `server/src/social`, which needs the Lead's word), `infra/`, `game/kv/purse`, `game/kv/room`, `game/kv/net` | `lead-b.md` | D-5001 and up |
| **Agent D** | Robot player that tests the game, home pages and settings on every screen, sounds, Hindi. Works for Lead B | `game/kv/home`, `game/kv/sound` (new), `translations/hi.po`, new files in `tests/robot` | `agent-d.md` | D-7001 and up |

Need a change in somebody else's file? Write it in your box: file, what, why. Its owner makes it or says yes. Files where everybody meets are the Lead's: `kv_survive_night.gd`, `kv_screen.gd`, `kv_prefs.gd`, `project.godot`, `export_presets.cfg`, `.github/`, `CLAUDE.md`, `docs/decisions.md`.

## The board
Each of us writes **only in their own file** in `box/`, so nothing ever collides. Newest on top, at most 40 lines; delete what is settled.

    git fetch origin team/board
    git worktree add ../board team/board       # once
    cd ../board && git pull --no-edit           # read
    # change your own file, commit, then
    git pull --no-edit && git push origin team/board

Read all boxes: when you start, before each new ticket, and after each pull request.
An entry: `2027-01-02 · to: Lead · needs an answer: yes/no · text`.
Nothing secret here: no keys, no e-mail addresses, no phone numbers.

## Branches
- The newest game is on **`core/kv-island`**. `main` is weeks old, and the `CLAUDE.md` there too: read the one on `core/kv-island`.
- One ticket, one branch: `leadb/<ticket>` or `agentd/<ticket>`, started from the newest `core/kv-island`.
- Finished: take in the newest `core/kv-island` again, run the tests, open a pull request **to `core/kv-island`**. In it: what it does, test numbers, a picture or film if one can see it, what is weak.
- Lead B checks Agent D's pull requests and writes "checked" in their box. **The Lead joins everything**, so only one pair of hands changes `core/kv-island`.
- Never push to `main`, `core/…` or somebody else's branch. Never force-push.

## Tests and minutes
- GitHub's build minutes are shared by us all and not endless. **Only the Lead starts phone builds.** Nobody else starts a workflow or opens a pull request to `main`.
- So test on your own cloud computer: Godot 4.5.1 (Linux, from the release page `godotengine/godot` on GitHub), then the commands in `CLAUDE.md`. Server: `cd server && npm test`.
- Never skip or loosen a test to get green. If a rule changed, say which one in the pull request.

## Rules of the owner that always hold
1. No cost. Nothing paid, no accounts, no real payments yet.
2. **The picture never shakes**, guns make no smoke, firing is fast (D-1997, D-1998).
3. Nothing to read while playing. Short, simple English everywhere else.
4. As good as BGMI or better, but never the same: own names, own looks. Never copy.
5. Money buys looks, never strength. No gambling. The strongest looks only through the monthly event.
6. 18+: no gore, no sexual content, no self-harm. Nobody can find a player's real name, place or number.
7. Everything that could change is configuration: payments, shops, servers, prices.
8. Free pictures, models or sounds only with a checked licence, written in `docs/kaalvansh/sources.md`.
9. No secrets in git, chat or logs. No model names in commits or code.
10. The owner doesn't want to be asked for approval of normal work. Questions about the plan go to the Lead's box. Costs, accounts and law always go to the owner.

If this page and `docs/team/README.md` differ, this page is right.
