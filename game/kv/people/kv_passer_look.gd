class_name KvPasserLook
extends RefCounted
## The fifteen strangers of the lane (K-26): whose body, what they wear and what they carry. The light figure for far away
## (KvPassers) is made from this, and the real body for near (KvBody) is dressed by it, so that nobody changes at 8 m.
## Everybody comes for a reason: `job` says which errands suit them (KvPasserPlan).

## body: whose; shirt, trousers, hair, tone: our own colours; coat: a = 0 none; cold: how drawn up they walk;
## load: what they carry; on: rain sheet over head and shoulders; under: walks below somebody else's umbrella.
const ALL := [
	{"id": "sack_head", "body": "p_dev", "shirt": Color(0.36, 0.15, 0.09), "trousers": Color(0.30, 0.27, 0.22), "tone": Color(0.78, 0.66, 0.57), "hair": Color(0.09, 0.07, 0.06), "load": "sack_head", "on": "ring", "cold": 0.1, "pace": 1.15, "job": "porter"},
	{"id": "sack_shoulder", "body": "arjun", "shirt": Color(0.16, 0.30, 0.31), "trousers": Color(0.34, 0.31, 0.26), "tone": Color(0.76, 0.64, 0.55), "hair": Color(0.10, 0.08, 0.07), "load": "sack_shoulder", "cold": 0.0, "pace": 1.05, "job": "porter"},
	{"id": "cart", "body": "p_ishan", "shirt": Color(0.40, 0.33, 0.22), "trousers": Color(0.18, 0.17, 0.16), "tone": Color(0.78, 0.66, 0.57), "hair": Color(0.09, 0.07, 0.065), "load": "cart", "on": "sheet_jute", "cold": 0.2, "pace": 0.85, "job": "cart"},
	{"id": "plum_coat", "body": "p_tara", "coat": Color(0.17, 0.055, 0.10), "shirt": Color(0.42, 0.33, 0.14), "trousers": Color(0.13, 0.13, 0.15), "tone": Color(0.84, 0.73, 0.65), "hair": Color(0.09, 0.07, 0.065), "load": "umbrella_black", "cold": 0.2, "pace": 1.3, "job": "walk"},
	{"id": "pair_tall", "body": "p_dev", "coat": Color(0.10, 0.13, 0.17), "shirt": Color(0.30, 0.30, 0.30), "trousers": Color(0.17, 0.16, 0.16), "tone": Color(0.90, 0.81, 0.74), "hair": Color(0.11, 0.085, 0.075), "load": "umbrella_wide", "cold": 0.1, "pace": 1.0, "job": "pair", "side": -0.27},
	{"id": "pair_small", "body": "p_zoya", "shirt": Color(0.50, 0.34, 0.09), "trousers": Color(0.24, 0.10, 0.11), "tone": Color(0.90, 0.82, 0.75), "hair": Color(0.10, 0.075, 0.065), "load": "", "under": "pair_tall", "cold": 0.55, "pace": 1.0, "job": "pair", "side": 0.27},
	{"id": "green_umbrella", "body": "p_ishan", "coat": Color(0.19, 0.16, 0.10), "shirt": Color(0.30, 0.28, 0.24), "trousers": Color(0.20, 0.21, 0.24), "tone": Color(0.84, 0.74, 0.66), "hair": Color(0.20, 0.185, 0.175), "load": "umbrella_green", "cold": 0.15, "pace": 1.1, "job": "walk"},
	{"id": "blue_sheet", "body": "arjun", "shirt": Color(0.20, 0.20, 0.21), "trousers": Color(0.27, 0.24, 0.20), "tone": Color(0.82, 0.71, 0.63), "hair": Color(0.10, 0.08, 0.07), "load": "", "on": "sheet_blue", "cold": 0.7, "pace": 1.45, "job": "hurry"},
	{"id": "fish_crate", "body": "p_zoya", "shirt": Color(0.33, 0.07, 0.10), "trousers": Color(0.14, 0.17, 0.21), "tone": Color(0.76, 0.64, 0.55), "hair": Color(0.08, 0.065, 0.06), "load": "crate_head", "on": "ring", "cold": 0.0, "pace": 1.1, "job": "fish"},
	{"id": "brown_coat", "body": "p_dev", "coat": Color(0.20, 0.105, 0.045), "shirt": Color(0.38, 0.36, 0.30), "trousers": Color(0.14, 0.13, 0.13), "tone": Color(0.86, 0.76, 0.69), "hair": Color(0.17, 0.155, 0.145), "load": "bag", "cold": 0.65, "pace": 1.25, "job": "wait"},
	{"id": "clear_sheet", "body": "p_tara", "shirt": Color(0.13, 0.27, 0.19), "trousers": Color(0.36, 0.31, 0.22), "tone": Color(0.82, 0.71, 0.63), "hair": Color(0.09, 0.07, 0.065), "load": "lunch_tin", "on": "sheet_pale", "cold": 0.6, "pace": 1.2, "job": "wait"},
	{"id": "trunk", "body": "p_ishan", "shirt": Color(0.34, 0.11, 0.08), "trousers": Color(0.36, 0.33, 0.27), "tone": Color(0.76, 0.64, 0.55), "hair": Color(0.09, 0.07, 0.065), "load": "trunk_head", "on": "ring", "cold": 0.0, "pace": 1.0, "job": "porter"},
	{"id": "red_umbrella", "body": "p_zoya", "coat": Color(0.23, 0.21, 0.17), "shirt": Color(0.20, 0.31, 0.27), "trousers": Color(0.17, 0.16, 0.18), "tone": Color(0.92, 0.84, 0.78), "hair": Color(0.12, 0.085, 0.07), "load": "umbrella_red", "cold": 0.2, "pace": 1.2, "job": "walk"},
	{"id": "shut_umbrella", "body": "arjun", "coat": Color(0.075, 0.08, 0.085), "shirt": Color(0.42, 0.42, 0.40), "trousers": Color(0.12, 0.12, 0.13), "tone": Color(0.92, 0.83, 0.77), "hair": Color(0.36, 0.345, 0.33), "load": "umbrella_shut", "cold": 0.3, "pace": 0.9, "job": "wait"},
	{"id": "on_the_step", "body": "p_tara", "shirt": Color(0.30, 0.17, 0.26), "trousers": Color(0.28, 0.26, 0.23), "tone": Color(0.78, 0.67, 0.58), "hair": Color(0.32, 0.305, 0.295), "load": "", "on": "sheet_jute", "cold": 0.5, "pace": 0.9, "job": "sit"},
]

## What it is made of: a thing of KvThings, a machine, or cut here (KvPasserThing). `tint` multiplies a KvThings colour.
const THINGS := {
	"ring": {"cut": "ring", "dye": Color(0.33, 0.10, 0.07)},
	"sheet_jute": {"cut": "sheet", "dye": Color(0.30, 0.235, 0.145)}, "sheet_blue": {"cut": "sheet", "dye": Color(0.040, 0.120, 0.25)}, "sheet_pale": {"cut": "sheet", "dye": Color(0.42, 0.44, 0.40)},
	"umbrella_black": {"cut": "umbrella", "dye": Color(0.022, 0.023, 0.026), "wide": 0.54}, "umbrella_wide": {"cut": "umbrella", "dye": Color(0.035, 0.045, 0.075), "wide": 0.66},
	"umbrella_green": {"cut": "umbrella", "dye": Color(0.025, 0.085, 0.055), "wide": 0.56}, "umbrella_red": {"cut": "umbrella", "dye": Color(0.15, 0.020, 0.018), "wide": 0.50},
	"sack_head": {"thing": "sack"}, "sack_shoulder": {"thing": "sack"}, "trunk_head": {"thing": "trunk"}, "crate_head": {"thing": "fish_crate"},
	"bag": {"thing": "bag"}, "lunch_tin": {"thing": "lunch_tin"}, "umbrella_shut": {"thing": "umbrella"}, "cart": {"machine": "hand_cart"},
}
const CROWN := 0.155                     ## m from the head's joint to the top of the hair


static func of(id: String) -> Dictionary:
	for p: Dictionary in ALL:
		if p.id == id:
			return p
	return {}


## Everything this person carries, by name.
static func carried(look: Dictionary) -> Array:
	return [look.get("on", ""), look.load].filter(func(t: String) -> bool: return t != "")


static func arms_up(look: Dictionary) -> bool:
	return str(look.load).ends_with("_head") or look.load == "sack_shoulder" or str(look.load).begins_with("umbrella_") and look.load != "umbrella_shut" or look.load == "cart"


## Clothes, hair and skin in this person's colours.
static func dress(b: KvBody, look: Dictionary) -> void:
	b.put_on(look.get("coat", Color(0, 0, 0, 0)))
	b.cold = look.cold
	for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		var mat := m.material_override as ShaderMaterial
		var part := String(m.name)
		if mat == null:
			continue
		if part.begins_with("cloth"):
			mat.set_shader_parameter("top", look.shirt)
			mat.set_shader_parameter("bottom", look.trousers)
		elif part.begins_with("body"):
			mat.set_shader_parameter("tone", look.tone)
		elif part.begins_with("hair") or part.begins_with("edge"):
			mat.set_shader_parameter("dye", look.hair)
		elif part.begins_with("beard"):
			mat.set_shader_parameter("dye", (look.hair as Color).lerp(Color(0.17, 0.135, 0.115), 0.4))


## Before KvBody.move: where the hands are, in the world. `rest` 1: the load is put down (somebody waits or sits).
static func hold(b: KvBody, look: Dictionary) -> void:
	var left := -b._right()                                      # +x or −x
	var tall := b.hip_height / 0.93
	var bob := (b.bone_local("spine01") - b._rest[b._id["spine01"]]) * Vector3(1, 1, 0)
	var at := [Vector3.INF, Vector3.INF]
	match str(look.load):
		"sack_head", "crate_head":
			at[1] = b.bone_local("head") + Vector3(-left * 0.31, 0.20, -0.09)
		"trunk_head":
			at[0] = b.bone_local("head") + Vector3(left * 0.36, 0.17, -0.09)
			at[1] = b.bone_local("head") + Vector3(-left * 0.36, 0.17, -0.09)
		"sack_shoulder":
			at[1] = b.bone_local("head") + Vector3(-left * 0.24, 0.02, 0.20)
		"cart":
			at[0] = Vector3(left * 0.23, 0.81, 0.36)
			at[1] = Vector3(-left * 0.23, 0.81, 0.36)
			bob = Vector3.ZERO
		"umbrella_black", "umbrella_wide", "umbrella_green", "umbrella_red":
			at[1] = Vector3(-left * 0.13, 1.16 * tall, 0.25) + bob
	for i in 2:
		b.reach[i] = b.global_transform * (at[i] as Vector3) if at[i] != Vector3.INF else Vector3.INF
		b.reach_k[i] = 1.0 if at[i] != Vector3.INF else 0.0
	b.grip = 0.8 if look.load == "cart" or str(look.load).begins_with("umbrella") else 0.35


## After KvBody.move: where a carried thing is, in the body's own space.
static func place(b: KvBody, look: Dictionary, what: String) -> Transform3D:
	var left := -b._right()
	var head := b.bone_local("head")
	var turn: Basis = b._turn[b._id["head"]]
	var steady := Basis(Vector3.UP, turn.get_euler().y * 0.35)      # a load on the head lies still, the neck does the work
	var chest: Basis = b._turn[b._id["spine01"]]
	var palm := b.bone_local("wrist_R").lerp(b.bone_local("finger3-1_R"), 0.8)
	match what:
		"ring":
			return Transform3D(turn, head + turn * Vector3(0, CROWN, 0.0))
		"sheet_jute", "sheet_blue", "sheet_pale":
			var crown := head + turn * Vector3(0, CROWN + 0.012, 0.0)
			var sits := smoothstep(0.0, 1.0, b.sit)              # then it hangs from the head to the ground, and lies in folds
			var falls := clampf((crown.y - 0.03) / 0.95, 0.4, 1.0)
			return Transform3D(chest.slerp(turn, 0.45).orthonormalized().slerp(Basis(Vector3.RIGHT, -0.12), lerpf(0.7, 1.0, sits)) * Basis.from_scale(Vector3.ONE.lerp(Vector3(1.22, falls, 1.30), sits)), crown)
		"sack_head":
			return Transform3D(steady, head + Vector3(0, CROWN + 0.030, 0.01))
		"trunk_head":
			return Transform3D(steady, head + Vector3(0, CROWN + 0.035, 0.0))
		"crate_head":
			return Transform3D(steady, head + Vector3(0, CROWN + 0.035, 0.0))
		"sack_shoulder":
			return Transform3D(chest * Basis(Vector3.UP, PI / 2 + 0.12) * Basis(Vector3.RIGHT, left * 0.10), b.bone_local("upperarm01_R") + chest * Vector3(left * 0.03, 0.065, -0.05))
		"umbrella_black", "umbrella_wide", "umbrella_green", "umbrella_red":
			var lean := Basis(Vector3.BACK, -left * (0.06 if what != "umbrella_wide" else 0.30)) * Basis(Vector3.RIGHT, 0.05 if what != "umbrella_wide" else 0.0)
			return Transform3D(lean, palm)
		"umbrella_shut":
			return Transform3D(chest.slerp(Basis.IDENTITY, 0.5) * Basis(Vector3.RIGHT, 0.10), palm - Vector3(0, 0.875, 0))
		"bag":
			return Transform3D(Basis(Vector3.UP, PI / 2) * Basis(Vector3.BACK, clampf((palm.z - 0.04) * 0.4, -0.2, 0.2)), palm - Vector3(0, 0.415, 0))
		"lunch_tin":
			return Transform3D(Basis(Vector3.UP, PI / 2), palm - Vector3(0, 0.225, 0))
		"cart":
			return Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 1.44))
	return Transform3D.IDENTITY
