# Test room

A private page for the owner with a film of every played run. Not live.

1. Play: `godot --path . --fixed-fps 30 --resolution 1066x480 res://tests/tools/play_by_hand.tscn -- --dir <dir>`; the orders are in the head of `tests/tools/play_by_hand.gd`. `rec` … `cut` makes the pictures, `say words` the line under them.
2. Film: `python3 docs/testroom/film.py <dir>/film run-NNN.mp4`
3. Add the run at the top of `runs.json` (newest first), with every problem found, fixed or open.
4. Publish `index.html`, `runs.json`, the film and its poster to the same page. Films stay out of git.

The page: artifact slug `abbb9ad3-8d0b-4f08-b60c-84b945a7257b` (private to the owner). Republish to the same slug.
