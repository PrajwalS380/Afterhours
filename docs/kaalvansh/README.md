# KAALVANSH master plan

The owner approved the world on 2026-12-22 (D-1621 to D-1627) and changed the game to **survival** on 2026-12-24 (D-1789). **Read chapters 58 to 63 first: they stand above all others.** The goal is in `docs/goal.md`.

| File | What it is |
|---|---|
| `bible/NN-*.md` | **The full plan, 63 chapters. Edit here.** Start with 58 (the game), 59 (fighting), 60 (BGMI list), 61 (player first), 62 (order of work and tickets), 63 (levels 6 to 25) |
| `bible/survival.py`, `levels_*.txt`, `guns.csv` | The 720 levels as nights of survival (numbers, weather, dangers), their names, and the 56 guns. `detail.txt` holds the old mystery scenes and isn't used any more |
| `bible/make_extra.py`, `ep*.txt`, `suits*.txt` | Make chapters 41 to 43 (60 episodes, 120 suits, screen drawings) |
| `bible/lane.py`, `make_world.py`, `make_tickets.py`, `materials.txt`, `tickets.txt` | Make chapters 46 to 53 and refuse wrong numbers |
| `bible/make_books.py`, `lands.txt`, `cases.txt`, `screens.txt` | Make chapters 54 to 56 (every land, launch case sheets, all 118 screens in five states) |
| `contracts/` | The seven shared files between Lead and Agent C, made by `contracts/make.py` |
| `bible/checks_*.py` | Scripts that prove the numbers: guns, vault, economy, cases, capacity |
| `content.py` | Kalapur's levels, 110 ideas, first 76 stories and hard cases, case pieces |
| `page.src.html` | The illustrated part |
| `build.py` | Makes `page.html` (everything in one page, with search) and `levels.md`. Run it after every edit and commit the results |
| `art/`, `img/` | Our own painter (`node render.js <scene> 1600 900 3`) and its pictures. They set the mood, they are not game screenshots |

## Order of work
Chapter 62: one whole level, fights that feel right, real people, the first island, the collision.

Today's graphics are to be **replaced, not polished**. The backlog's "Today" column says what already exists underneath.
