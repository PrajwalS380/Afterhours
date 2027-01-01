#!/usr/bin/env python3
"""Makes every picture under game/kv/ ready for the phone's graphics chip: compressed in its memory, with smaller copies
for the distance. Run it after adding a picture, then import, then commit the .import files (CI checks them).

    python3 tools/kv/phone_pictures.py && godot --headless --path . --import
"""
import importlib.util
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
spec = importlib.util.spec_from_file_location("ph", os.path.join(ROOT, "tools", "assets", "polyhaven_fetch.py"))
ph = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ph)


HALF = ("painted_steel", "patched_concrete")      # bars, boxes and sills: never more than a hand wide, so half the dots are enough (K-12)

## The relief of these at half the dots: lit from the side beside the full one nobody finds a difference (K-57). Brick keeps
## all of its dots, its joints get soft. The colour pictures keep all of theirs.
FORM_HALF = ("beam_adze", "kerb", "slab", "lime_wash", "granite_sett", "blue_over_green", "boards", "grindstone", "teak_door", "rusted_tin", "tin")

## Drawn finer than every other wall (2.5 mm a dot, the others 4): half the dots for their colour too.
COLOUR_HALF = ("beam_adze", "teak_door")


STREET_HALF = ("paint", "mossy", "roof", "wavy_iron", "painted_iron", "concrete")      # of the streets: walls, roofs and tin (K-55)


def settings(path):
    p = ph.import_params(path)
    name = os.path.basename(path)
    if os.path.basename(os.path.dirname(path)) == "living" and name.endswith("_shape.webp"):
        return None                              # four greys in one, unfolded by KvLiving.picture(): the app keeps the file as it is
    if p and ("_form" in name or name.startswith("grain_") or "_colour" in name or "_skin" in name or "_face" in name):
        p["compress/high_quality"] = "true"      # walls and skin: the simple format makes pink spots in grey stone (measured, D-1713)
    if p and os.sep + "street" + os.sep in path and "_colour" in name:
        p["compress/high_quality"] = "false"     # photographed surfaces: half the size, and their own grain hides what that costs (K-55)
    if p and os.sep + "street" + os.sep in path and name.rsplit("_", 1)[0] in STREET_HALF:
        p["process/size_limit"] = "512"          # KvStreet.WIDE_ONES
    if p and name.endswith("_form.webp") and name[:-10] in FORM_HALF and os.sep + "surfaces" + os.sep in path:
        p["process/size_limit"] = "512"
    if p and name.endswith("_colour.webp") and name[:-12] in COLOUR_HALF and os.sep + "surfaces" + os.sep in path:
        p["process/size_limit"] = "512"
    if p and name.startswith(HALF):
        p["process/size_limit"] = "512"
    return p


def main():
    n = 0
    for d, _dirs, files in os.walk(os.path.join(ROOT, "game", "kv")):
        for f in files:
            path = os.path.join(d, f)
            want = settings(path)
            if want is None:
                continue
            imp = path + ".import"
            old = open(imp).read() if os.path.exists(imp) else ""
            if 'importer="keep"' in old:
                continue                         # unfolded by our own code: the app keeps the file as it is
            if all(f"{k}={v}\n" in old for k, v in want.items()):
                continue
            uid = [x for x in old.splitlines() if x.startswith("uid=")]
            with open(imp, "w") as out:
                out.write("\n".join(['[remap]', '', 'importer="texture"', 'type="CompressedTexture2D"', *uid, '', '[params]', '', *[f"{k}={v}" for k, v in want.items()]]) + "\n")
            n += 1
    print(f"PHONE PICTURES: {n} changed")


if __name__ == "__main__":
    main()
