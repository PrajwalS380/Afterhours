# Live tuning for LAST CALL and Clue Hunt (LC-014, D-1057)

Put a file called `last_call.json` here to change match tuning without a new game build. Both game servers read it
at the start of **every** match. No file = the built-in values.

- Example with every kind of value: `docs/ops/tuning-example.json`. The full list of what can change (and the
  allowed ranges) is `SCHEMA` in `game/modes/last_call/last_call_tuning.gd`.
- One bad value and the **whole file is ignored**; the server log says why
  (`SERVER tuning file ignored, using built-in values: …`). The match start line shows the tuning in use
  (`SERVER match … tuning 85a4857f`, or `tuning default`).
- Try a file first: `godot --headless --fixed-fps 30 --path . res://tests/integration/last_call_sim.tscn -- --seed 11 --tuning <file>`
  prints the extractions and eliminations with it.
- To ship it from the phone: add or edit `infra/tuning/last_call.json` on GitHub, then run the **Deploy dev server**
  workflow. Phones need no update: the server sends them the values for each match.
- Tuning is the same for every player in a match. It can never sell an advantage (ECO-006), change match length,
  team size, XP or the quick-chat phrases, or add new items.
