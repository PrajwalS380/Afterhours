"""The seven contracts, version 3. Run to write and check the JSON files. Changed only by the Lead."""
import json
from pathlib import Path
H = Path(__file__).parent
f = lambda t, u="", lo=None, hi=None, d=None: {k: v for k, v in dict(type=t, unit=u, min=lo, max=hi, default=d).items() if v not in ("", None)}
e = lambda *v: {"type": "one_of", "values": list(v)}
SURF = ["stone","wet_stone","mud","tile","wood","loose_board","metal_sheet","grating","glass","cloth","rope","sand","snow","ice","water_ankle","water_knee","grass","salt"]
C = {
"marks": {"placed_as": "Node3D in group kv_mark, metadata kv = {kind, id, ...fields}. Position in metres, -Z points out of the wall or away from the object. id is stable: house/kind/number",
 "kinds": {
  "door": dict(width=f("float","m",.6,3.2), height=f("float","m",1.2,3), hinge=e("left","right","slide","up"), opens=e("in","out","both","none"), lock=f("int","",0,5,0), to=f("id"), surface=e(*SURF), noise_db=f("float","dB",20,90,48)),
  "hold": dict(length=f("float","m",.1,40), depth=f("float","m",.02,.6), grip_dry=f("float","",0,1), grip_wet=f("float","",0,1), strength=f("float","kg",20,2000), use=e("edge","pipe","ladder","rail")),
  "rope": dict(strength=f("float","kg",80,4000)),
  "seat": dict(height=f("float","m",.2,1.1), what=e("seat","bed","counter","lean")),
  "spot": dict(what=e("loose_brick","under_floor","behind_picture","in_clock","in_book","in_lining","in_food","in_water","in_machine","roof","drain","furniture"), width=f("float","m",.02,1), height=f("float","m",.02,1), depth=f("float","m",.01,1), opens_with=e("hand","tool","key","sound","water","heat"), known_by=f("list_of_ids"), seconds=f("float","s",.5,20,2)),
  "dry": dict(width=f("float","m",.8,12), depth=f("float","m",.8,12), open_side=f("degrees","",0,360), fire=f("bool"), smoke_out=f("bool"), people=f("int","",1,12)),
  "hide": dict(width=f("float","m",.4,6), depth=f("float","m",.3,6), height=f("float","m",.4,3), people=f("int","",1,4), stance=e("stand","crouch","lie")),
  "life": dict(work=f("text"), who=f("id"), from_minute=f("int","min",0,40), to_minute=f("int","min",0,40)),
  "power": dict(meter=f("id"), lamps=f("list_of_ids"), can_cut=f("bool")),
  "water": dict(what=e("tap","tank","drain","pipe","gutter"), litres=f("float","l",0,20000)),
  "way": dict(what=e("foot","crawl","roof","boat"), width=f("float","m",.4,30), safe=f("bool"), to=f("id")),
  "past": dict(was=f("asset"), when=f("text"), hides=f("list_of_ids"))},
 "per_house": {"enter": {"spot": 6, "life": 1, "ways_out": 2}, "front": {"spot": 2, "life": 1, "way_past": 1}}, "note": "Flood height isn't a mark. It comes from weather.flood"},
"surfaces": {"names": SURF, "note": "wet_stone is only for places that are always wet: the foot of the lane, drains, sea steps. Stone in rain is stone, with grip_wet", "each": dict(step_db=f("float","dB",15,75), grip_dry=f("float","",0,1), grip_wet=f("float","",0,1), prints=f("bool"), stops_bullet=f("float","",0,1)),
 "values": {n: dict(zip(("step_db","grip_dry","grip_wet","prints","stops_bullet"), v)) for n, v in zip(SURF, [(38,.9,.7,False,1),(41,.7,.62,False,1),(36,.6,.4,True,.6),(40,.8,.45,False,.9),(42,.85,.6,False,.35),(55,.8,.6,False,.3),(58,.7,.4,False,.15),(56,.75,.5,False,.1),(62,.5,.25,False,.02),(26,.8,.6,False,.05),(24,.9,.65,False,.05),(28,.6,.65,True,.8),(27,.55,.5,True,.4),(39,.18,.1,False,.5),(46,.7,.7,False,.3),(52,.6,.6,False,.6),(27,.75,.55,True,.1),(33,.7,.4,True,.7)])}},
"weather": {"owner": "Lead writes once each server tick, Agent C only reads", "state": dict(rain=f("float","",0,1), wind_dir=f("degrees","",0,360), wind=f("float","m/s",0,40), fog=f("float","m",12,2000), temperature=f("float","°C",-35,48), cloud=f("float","0 open, 1 closed",0,1), moon=f("float","0 new, 1 full",0,1), moon_dir=f("degrees","",0,360), flood=f("float","m above low tide",0,6), tide=f("float","m above low tide",0,2.1), lightning_tick=f("int"), lightning_dir=f("degrees","",0,360), quiet_minute=f("bool")), "wet_cells": {"size_m": 8, "value": f("float","",0,1)}},
"light": {"lamp": dict(id=f("id"), group=e("house","street","tram","story","carried"), kelvin=f("int","K",1500,9000), lumen=f("int","lm",1,20000), reach=f("float","m",.5,30), shadow=f("bool"), reason=f("text"), meter=f("id","empty for fire, candle and anything without a wire; otherwise a house meter or a line: line/city, line/tram, line/harbour")), "calls": ["set(id_or_group, 0..1, seconds)", "flicker(id, pattern, seconds)", "colour(id, kelvin)", "all_off(district)"], "real_lights_near_player": {"weak": 4, "middle": 8, "strong": 12}, "most_real_lights_on_8m": 8, "face_readable_m": 4, "face_readable_except": "places the plan names as dark on purpose. First lane: 78 to 86 m"},
"hands": {"thing": dict(mass=f("float","kg",.005,60), size=f("vec3","m"), grips=f("list","points with direction, 1 or 2"), form=e("fist","pinch","flat","hook","pistol","rifle_front","cup","pen","two_flat","shoulder","rope","none"), surface=e(*SURF), drop_db=f("float","dB",10,90), belongs=f("id"), takeable=f("bool"), wet=f("bool"))},
"rooms": {"room": dict(volume=f("float","m³",4,60000), hard=f("float","0 soft, 1 hard",0,1), height=f("float","m",1.8,60), openings=f("list","width, height, to room or outside, shut")), "note": "Every closed place is a room. A street between houses is a room without a lid"},
"budget": {"tris_k": {"weak": [250,89,143,18], "middle": [700,250,400,50], "strong": [1800,640,1030,130]}, "draws": {"weak": [180,57,108,15], "middle": [350,110,210,30], "strong": [700,220,420,60]}, "memory_mb": {"weak": [1100,430,580,90], "middle": [1800,700,950,150], "strong": [2600,1000,1380,220]}, "frame_ms": {"weak": [33,12,16,5], "middle": [16,6,8,2], "strong": [11,0,0,0]}, "order": ["all","lead","agent_c","spare"]},
}
# strong frame: 11 ms wanted, 16 allowed; the share is worked out on 16
C["budget"]["frame_ms"]["strong"] = [16, 5.5, 8.5, 2]
for k in ("tris_k", "draws", "memory_mb", "frame_ms"):
    for c, v in C["budget"][k].items(): assert abs(v[0] - sum(v[1:])) < .01, (k, c, v)
assert len(SURF) == 18 and len(C["marks"]["kinds"]) == 12 and len(C["hands"]["thing"]["form"]["values"]) == 12
for n, v in C["surfaces"]["values"].items(): assert 15 <= v["step_db"] <= 75, n
for i, (n, c) in enumerate(C.items(), 1): (H/f"{i}_{n}.json").write_text(json.dumps({"contract": n, "version": 3, **c}, indent=1, ensure_ascii=False) + "\n")
print(len(C), "contracts ok")
