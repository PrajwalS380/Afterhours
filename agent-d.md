# Agent D: your tickets

You build and test; the plan comes from the Lead, and Lead B checks your work. Read `README.md` first, then on `core/kv-island`: `CLAUDE.md` and in `docs/kaalvansh/bible/` chapters 58, 61, 65, 24, 30.

| No. | Ticket | Done when |
|---|---|---|
| AD-1 | **The robot player** (S-12). It plays like a person: real touches on the real screen, no secret help. First level 1, then the big island (level 6). It walks into houses, up and down every stair, jumps from roofs, fires every gun, opens the bag, swims, turns in every doorway | One command, about a minute for each part. It prints every place where it is stuck, falls through the ground, or the camera is in a wall, with the exact place. First list goes in your box |
| AD-2 | **Home pages and settings on every screen.** Six sizes from a small old phone to a wide new one, with a notch, both languages | No text cut off, nothing under the notch, every button at least 48 dp. Each settings row really does what it says: a test for every one |
| AD-3 | **Sounds of the island.** Feet on its grounds, rooms that sound like rooms, sea, palms, far shots between houses. Make them yourself or take free ones with a checked licence | Nothing crackles, nothing repeats so that one hears it, at most 3 MB |
| AD-4 | **Hindi.** All lines of KAALVANSH in `translations/hi.po`, as people speak, not as books write. The owner has a native speaker read them later | `python3 tools/i18n/extract.py` is clean. If the file collides with somebody's change: take theirs, run it again |

Start with AD-1: everybody's work gets better from it. You find faults; the one who owns the file mends them.
