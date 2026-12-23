# Agent C: status of the KAALVANSH tickets (K-01 to K-25)

The old game's tickets (C-01 to C-16) stay in `status-agent-c.md`. This page has only the new ones.

| Ticket | State | Pictures and numbers | The weakest thing |
|---|---|---|---|
| K-03 Reading marks | in review | `renders/K-03.webp`: Rukmini's house as 24 marks of all 12 kinds | The marks of the example house are placed by hand from chapter 46. No real house has been read yet |

## How to use it (for the Lead)
```gdscript
var marks := KvMarks.read(lane)                     # or KvMarks.from_json(list)
for m in marks.near(player_position, 10.0, "spot"): # nearest first
	print(m.data.id, m.away, m.at.origin)           # -m.at.basis.z points out of the wall
```
`KvContracts.check_mark / check_marks / check_lamp / check_thing / check_room / check_weather` return plain sentences. Empty means right.

- When a contract changes, copy its file from `docs/kaalvansh/contracts/` to `game/kv/contracts/`. A test fails until they're the same. The copy is needed because `docs/` isn't in the phone build.
- "Missing unit" is checked in the contract files: every number needs one, except a count, degrees and a share from 0 to 1.
- **A clash in contract 1:** a mark has a `kind`, and `seat`, `spot`, `water` and `way` have their own field `kind` too. Both can't be in one list, so the second one is called **`what`** here (question 27).
