# The shore of home (D-1852)

The pictures in `game/ui/home/cove/` are ours: we put a scene together from free scans and lit it with Blender's film renderer.

1. A Python 3.13 environment with `bpy openexr pillow numpy`, about 5 GB of disk and 12 GB of memory.
2. `python get.py lib 2k <models>` and `python get.py lib8 8k <skies>` bring the scans (names in `LICENSE.txt` beside the pictures; the pebbles in 8k, the fire pit and the boulders in 4k).
3. `python cove.py --ground 1` writes how high the stones are. `python cove.py --s 20` is a small trial picture (`set.py` is the scene).
4. `bash all.sh` makes the six big pictures (about 10 minutes each on four cores), then `python bake.py <repo>/game/ui/home/cove storm first clear snow`.
5. `python3 tools/kv/phone_pictures.py`, then import.
