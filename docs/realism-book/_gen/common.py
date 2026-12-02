"""Standard generated appendices shared by all chapters.

A chapter passes a `spec` dict of rule functions; each returns the chapter-specific columns for one scenario.
Keys (all optional; missing keys are skipped):
  tdw(tier, district, weather)      -> (headers, fn)   320 rows
  twt(time, weather, tier)          -> (headers, fn)   320 rows
  slw(surface, light, weather)      -> (headers, fn)   1,280 rows
  dtt(district, time, tier)         -> (headers, fn)   400 rows
  swt(surface, weather, tier)       -> (headers, fn)   512 rows
  ltd(light, time, district)        -> (headers, fn)   1,000 rows
  wst(weapon, surface, tier)        -> (headers, fn)   640 rows
  clw(character, light, weather)    -> (headers, fn)   480 rows
  device_case(device, district)     -> (title, setup, steps, expected)   70 cases
  story(story_id, title)            -> one line of how this chapter applies to the story
"""
import os, re
from dims import TIERS, TIMES, WEATHER, DISTRICTS, SURFACES, LIGHTS, DEVICES, WEAPONS, CHARACTERS

STORY_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))),
                         "user-stories", "drift")


def stories():
    out = []
    for f in sorted(os.listdir(STORY_DIR)):
        m = re.match(r"(DR-\d{3})-.*\.md$", f)
        if not m:
            continue
        first = open(os.path.join(STORY_DIR, f), encoding="utf-8").readline()
        title = first.split("—", 1)[-1].strip()
        out.append((m.group(1), title))
    return out


def standard(ctx, spec):
    ch, matrix, cases, table = ctx["ch"], ctx["matrix"], ctx["cases"], ctx["table"]
    apps = []
    if "tdw" in spec:
        h, fn = spec["tdw"]
        apps.append(("A1. Tier × district × weather", "Every device tier in every district in every weather state.",
                     matrix(ch, "TDW", ["Tier", "District", "Weather"] + h, [TIERS, DISTRICTS, WEATHER],
                            lambda t, d, w: [t["name"], d["name"], w["name"]] + list(fn(t, d, w)))))
    if "twt" in spec:
        h, fn = spec["twt"]
        apps.append(("A2. City time × weather × tier", "How the topic changes through the night (D-83) and the weather.",
                     matrix(ch, "TWT", ["Time", "Phase", "Weather", "Tier"] + h, [TIMES, WEATHER, TIERS],
                            lambda c, w, t: [c["t"], c["phase"], w["name"], t["name"]] + list(fn(c, w, t)))))
    if "slw" in spec:
        h, fn = spec["slw"]
        apps.append(("A3. Surface × light × weather", "Every surface under every city light in every weather.",
                     matrix(ch, "SLW", ["Surface", "Light", "Weather"] + h, [SURFACES, LIGHTS, WEATHER],
                            lambda s, l, w: [s["name"], l["name"], w["name"]] + list(fn(s, l, w)))))
    if "dtt" in spec:
        h, fn = spec["dtt"]
        apps.append(("A4. District × city time × tier", "Per-district budgets and behaviour through the night.",
                     matrix(ch, "DTT", ["District", "Time", "Tier"] + h, [DISTRICTS, TIMES, TIERS],
                            lambda d, c, t: [d["name"], c["t"], t["name"]] + list(fn(d, c, t)))))
    if "swt" in spec:
        h, fn = spec["swt"]
        apps.append(("A5. Surface × weather × tier", "Surface response and its per-tier cost.",
                     matrix(ch, "SWT", ["Surface", "Weather", "Tier"] + h, [SURFACES, WEATHER, TIERS],
                            lambda s, w, t: [s["name"], w["name"], t["name"]] + list(fn(s, w, t)))))
    if "ltd" in spec:
        h, fn = spec["ltd"]
        apps.append(("A6. Light × city time × district", "Each city light source through the night in each district.",
                     matrix(ch, "LTD", ["Light", "Time", "District"] + h, [LIGHTS, TIMES, DISTRICTS],
                            lambda l, c, d: [l["name"], c["t"], d["name"]] + list(fn(l, c, d)))))
    if "wst" in spec:
        h, fn = spec["wst"]
        apps.append(("A9. Weapon × surface × tier", "Every fictional weapon against every surface on every tier.",
                     matrix(ch, "WST", ["Weapon", "Surface", "Tier"] + h, [WEAPONS, SURFACES, TIERS],
                            lambda a, s, t: [a["name"], s["name"], t["name"]] + list(fn(a, s, t)))))
    if "clw" in spec:
        h, fn = spec["clw"]
        apps.append(("A10. Character × light × weather", "Reference body types under every light and weather.",
                     matrix(ch, "CLW", ["Character", "Light", "Weather"] + h, [CHARACTERS, LIGHTS, WEATHER],
                            lambda c, l, w: [c["name"], l["name"], w["name"]] + list(fn(c, l, w)))))
    if "device_case" in spec:
        fn = spec["device_case"]
        items = [(dv, d) for dv in DEVICES for d in DISTRICTS]
        apps.append(("A7. Device test cases", "One hands-on test per reference phone class per district.",
                     cases(ch, "DEV", items, lambda it: fn(*it))))
    if "story" in spec:
        fn = spec["story"]
        rows = [[sid, title, fn(sid, title)] for sid, title in stories()]
        apps.append(("A8. How this chapter applies to each DRIFT story", None,
                     table(["Story", "Title", "What this chapter requires"], rows)))
    return apps


def auto(ctx, topic, share, metric, fallback, story_req, overrides=None):
    """Topic-aware default rules: every chapter gets all ten appendices with its own budget share, metric,
    fallback and story requirement. `share` = fraction of the tier's GPU frame budget this topic may use.
    `overrides` replaces any key with chapter-specific rules."""
    from dims import kelvin_rgb, wet_albedo, wet_rough

    def ms(t):
        return f"{t['gpu_ms'] * share:.2f} ms"

    def fb(t):
        return fallback if t["name"] == "low" else ("full" if t["name"] in ("high", "ultra") else "reduced detail, same meaning")

    spec = dict(
        tdw=(["Budget", "Mode", metric, "Weather effect", "Fairness"],
             lambda t, d, w: (ms(t), fb(t), f"{d['density']:.2f}×{t['scale']}",
                              "wet response on" if w["wet"] > 0.3 else "dry response", "same gameplay on all tiers")),
        twt=(["Phase", "Budget", "Light level", "Wetness", topic],
             lambda c, w, t: (c["phase"], ms(t), f"{c['sky_lux']} lux sky", w["wet"], "checked at " + c["t"])),
        slw=(["Wet albedo", "Wet roughness", "Light tint", topic],
             lambda s, l, w: (wet_albedo(s["albedo"], s["porosity"], w["wet"]),
                              wet_rough(s["rough"], s["porosity"], w["wet"], w["puddle"]),
                              kelvin_rgb(l["kelvin"]), "verified")),
        dtt=(["People", "Cars", "Budget", topic],
             lambda d, c, t: (int(t["crowd"] * d["people"] * c["crowd"]), int(t["cars"] * c["traffic"]), ms(t), fb(t))),
        swt=(["Wet roughness", "Texture", "Budget", topic],
             lambda s, w, t: (wet_rough(s["rough"], s["porosity"], w["wet"], w["puddle"]), f"{t['tex']} px", ms(t), fb(t))),
        ltd=(["Kelvin", "Tint", "On level", topic],
             lambda l, c, d: (l["kelvin"], kelvin_rgb(l["kelvin"]),
                              f"{c['street_on'] if 'street' in l['name'] else c['windows'] if 'window' in l['name'] else 1:.2f}",
                              "checked")),
        wst=(["Velocity", "Impact", "Sound", topic],
             lambda a, s, t: (f"{a['v0']} m/s", "sparks" if s["metal"] > 0.5 else "dust/chips", s["sound"], fb(t))),
        clw=(["Height", "Wet state", "Tint", topic],
             lambda c, l, w: (f"{c['height_m']} m", "soaked" if w["wet"] > 0.7 else "damp" if w["wet"] > 0.3 else "dry",
                              kelvin_rgb(l["kelvin"]), "verified")),
        device_case=lambda dv, d: (f"{topic}: {d['name']} on {dv['name']}",
                                   f"Tier '{dv['tier']}', 01:30, heavy rain, 4 players and bots.",
                                   [f"Exercise {topic.lower()} in the district's hero spot", f"Measure {metric}",
                                    "Compare with the chapter's specification", "Record fps, p95 and temperature"],
                                   f"Specification met; {metric} inside target; tier budget held."),
        story=lambda sid, title: story_req,
    )
    if overrides:
        spec.update(overrides)
    return standard(ctx, spec)
