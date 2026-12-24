class_name KvStoppedLook
extends RefCounted
## The Stopped (K-34, chapter 58): people who were standing outside when time stopped. Ten kinds of clothes and twenty
## poses: what somebody was doing in that very moment.

const SKIN := Color(1.07, 1.41, 1.72)             ## times the brown of the photo skin: nothing warm is left (kv_passers_make)
const HAIR := Color(0.34, 0.35, 0.36)
## As in KvPasserLook. Washed out by a hundred nights of rain.
const ALL := [
	{"id": "s_coat_grey", "body": "p_dev", "coat": Color(0.25, 0.26, 0.27), "shirt": Color(0.40, 0.39, 0.36), "trousers": Color(0.24, 0.24, 0.24), "tone": SKIN, "hair": HAIR, "load": "", "cold": 0.0, "pace": 0.62, "job": "walk"},
	{"id": "s_shirt_white", "body": "arjun", "shirt": Color(0.56, 0.56, 0.53), "trousers": Color(0.29, 0.28, 0.27), "tone": SKIN, "hair": HAIR, "load": "", "cold": 0.0, "pace": 0.58, "job": "walk"},
	{"id": "s_kurta_blue", "body": "p_zoya", "shirt": Color(0.33, 0.39, 0.44), "trousers": Color(0.31, 0.30, 0.29), "tone": SKIN, "hair": HAIR, "load": "", "cold": 0.0, "pace": 0.60, "job": "walk"},
	{"id": "s_umbrella", "body": "p_tara", "coat": Color(0.30, 0.27, 0.27), "shirt": Color(0.42, 0.40, 0.36), "trousers": Color(0.22, 0.22, 0.23), "tone": SKIN, "hair": HAIR, "load": "umbrella_black", "cold": 0.0, "pace": 0.55, "job": "walk"},
	{"id": "s_vest", "body": "p_ishan", "shirt": Color(0.42, 0.37, 0.31), "trousers": Color(0.36, 0.34, 0.30), "tone": SKIN, "hair": HAIR, "load": "", "cold": 0.0, "pace": 0.66, "job": "walk"},
	{"id": "s_rose", "body": "meera", "shirt": Color(0.45, 0.35, 0.34), "trousers": Color(0.27, 0.27, 0.29), "tone": SKIN, "hair": HAIR, "load": "", "cold": 0.0, "pace": 0.60, "job": "walk"},
	{"id": "s_bag", "body": "gopi", "coat": Color(0.31, 0.29, 0.25), "shirt": Color(0.36, 0.36, 0.37), "trousers": Color(0.30, 0.29, 0.27), "tone": SKIN, "hair": HAIR, "load": "umbrella_shut", "cold": 0.0, "pace": 0.55, "job": "walk"},
	{"id": "s_green", "body": "farid", "shirt": Color(0.31, 0.37, 0.33), "trousers": Color(0.28, 0.27, 0.26), "tone": SKIN, "hair": HAIR, "load": "", "cold": 0.0, "pace": 0.57, "job": "walk"},
	{"id": "s_old", "body": "sen", "shirt": Color(0.47, 0.48, 0.47), "trousers": Color(0.31, 0.32, 0.34), "tone": SKIN, "hair": Color(0.42, 0.42, 0.42), "load": "", "cold": 0.0, "pace": 0.50, "job": "walk"},
	{"id": "s_dark", "body": "javed", "shirt": Color(0.27, 0.27, 0.28), "trousers": Color(0.21, 0.21, 0.22), "tone": SKIN, "hair": HAIR, "load": "", "cold": 0.0, "pace": 0.64, "job": "walk"},
]
## look: where the eyes go, from the head. l, r: where the wrists are, in the body's space (+x is their left), for somebody
## 0.93 m high at the hips. Everything else is a value of KvBody. `wall`: stands with the face to a wall.
const POSES := [
	{"id": "sky", "wear": 0, "look": Vector3(0.5, 9, 5)},
	{"id": "cover", "wear": 1, "look": Vector3(0, -1.2, 3), "l": Vector3(0.10, 1.74, 0.15), "r": Vector3(-0.12, 1.77, 0.12), "crouch": 0.28},
	{"id": "point", "wear": 2, "look": Vector3(-1.4, 0.3, 4), "r": Vector3(-0.16, 1.44, 0.68)},
	{"id": "umbrella", "wear": 3, "look": Vector3(0, -0.6, 4)},
	{"id": "watch", "wear": 4, "look": Vector3(0.1, -2.6, 2.2), "l": Vector3(-0.04, 1.17, 0.31), "r": Vector3(-0.17, 1.14, 0.27)},
	{"id": "stride", "wear": 5, "look": Vector3(0, 0, 4), "l": Vector3(0.24, 1.02, -0.30), "r": Vector3(-0.17, 1.24, 0.34), "feet": [Vector3(0.09, 0.0, 0.44), Vector3(-0.09, 0.16, -0.50)], "grip": 0.7},
	{"id": "pick", "wear": 7, "look": Vector3(-0.3, -3, 2), "r": Vector3(-0.10, 0.30, 0.46), "crouch": 0.95},
	{"id": "kneel", "wear": 9, "look": Vector3(0, -2, 3), "kneel": 1.0, "l": Vector3(0.20, 0.62, 0.40), "r": Vector3(-0.22, 0.12, 0.42)},
	{"id": "sit", "wear": 1, "look": Vector3(0, -1.6, 3), "sit": 1.0, "weep": 0.35},
	{"id": "arms", "wear": 0, "look": Vector3(0.5, -0.9, 4), "cold": 0.8, "l": Vector3(-0.13, 1.17, 0.21), "r": Vector3(0.12, 1.12, 0.25), "grip": 0.5},
	{"id": "mouth", "wear": 2, "look": Vector3(1.8, 0.4, 3), "l": Vector3(0.03, 1.42, 0.17), "r": Vector3(-0.20, 1.05, 0.20)},
	{"id": "wave", "wear": 1, "look": Vector3(-1.0, 0.4, 4), "wave": 1.0},
	{"id": "come", "wear": 5, "look": Vector3(0.8, 0, 4), "come": 1.0},
	{"id": "up", "wear": 4, "look": Vector3(0, 1.0, 4), "hands_up": 1.0},
	{"id": "door", "wear": 6, "look": Vector3(0, -0.4, 3), "l": Vector3(0.22, 1.36, 0.42), "wall": true},
	{"id": "back", "wear": 7, "look": Vector3(6, 0, -1.5), "twist": -0.45, "l": Vector3(0.30, 1.0, 0.10)},
	{"id": "hat", "wear": 9, "look": Vector3(0, -1.0, 4), "dip": 0.35, "r": Vector3(-0.13, 1.75, 0.04)},
	{"id": "child", "wear": 8, "look": Vector3(0, -2.6, 2.4), "crouch": 0.45, "l": Vector3(0.14, 0.72, 0.52), "r": Vector3(-0.14, 0.72, 0.52)},
	{"id": "call", "wear": 6, "look": Vector3(0, 0.7, 4), "l": Vector3(0.10, 1.44, 0.20)},
	{"id": "fend", "wear": 3, "look": Vector3(0.3, 0.5, 4), "dip": -0.3, "crouch": 0.30, "l": Vector3(0.20, 1.38, 0.46)},
]
const KEEPS_ON := 0.45                   ## of the arms' pose stays when they walk


static func look_of(i: int) -> Dictionary:
	return ALL[POSES[i].wear]


## Before KvBody.move(). `k` 1: exactly the pose, 0: walks. Then only the arms remember it.
static func pose(b: KvBody, i: int, k: float) -> void:
	var p: Dictionary = POSES[i]
	var look := look_of(i)
	KvPasserLook.hold(b, look)
	var s := smoothstep(0.0, 1.0, k)
	b._t = i * 2.17 if k >= 1.0 else b._t             # no breath, no weight from one leg to the other
	b._rng.seed = i
	b.crouch = lerpf(0.10, float(p.get("crouch", 0.0)), s)
	b.cold = lerpf(0.42, float(p.get("cold", 0.0)), s)
	b.twist = lerpf(0.12, float(p.get("twist", 0.0)), s)
	b.dip = lerpf(0.10 if i % 2 else -0.10, float(p.get("dip", 0.0)), s)
	b.weep = lerpf(0.50, float(p.get("weep", 0.0)), s)      # the head hangs
	b.kneel = float(p.get("kneel", 0.0)) * s
	b.sit = float(p.get("sit", 0.0)) * s
	var stays := lerpf(KEEPS_ON, 1.0, s)
	b.wave = float(p.get("wave", 0.0)) * s
	b.come = float(p.get("come", 0.0)) * stays
	b.hands_up = float(p.get("hands_up", 0.0)) * s
	b.off_ground = s if p.has("feet") else 0.0
	var at := b.global_transform
	b.look_at_point = at * (Vector3(0, 1.5, 0) + (p.look as Vector3).lerp(Vector3(0, -1.5, 4), 1.0 - s) * 3.0)
	for h in 2:
		var name_: String = "lr"[h]
		if p.has(name_):
			b.reach[h] = at * ((p[name_] as Vector3) * Vector3(1, b.hip_height / 0.93, 1))
			b.reach_k[h] = stays if h == 0 or look.load == "" else maxf(stays, b.reach_k[h])
			b.grip = float(p.get("grip", 0.1))
		if p.has("feet"):
			b.foot_at[h] = at * (p.feet[h] as Vector3)


static func dress(b: KvBody, i: int) -> void:
	var look := look_of(i).duplicate()
	look.tone = Color(0.86, 0.86, 0.86)
	KvPasserLook.dress(b, look)
	for m in b._mats + ([b.coat.material] if b.coat and "material" in b.coat else []):
		m.set_shader_parameter("pale", 1.0)
	b.air_temperature = 20.0                          # nobody breathes here
	b._around = KvBreath.new()
	b._around.visible = false
	b.add_child(b._around)
	for m: GeometryInstance3D in b.find_children("*", "GeometryInstance3D", true, false):
		for q: Material in [m.material_override, m.material_overlay]:
			if q is StandardMaterial3D:
				q.albedo_color = Color(0.55, 0.56, 0.58)
			if q is ShaderMaterial:
				q.set_shader_parameter("pale", 1.0)
				if String(m.name).begins_with("eyes"):
					q.set_shader_parameter("iris", Color(0.62, 0.66, 0.68))
