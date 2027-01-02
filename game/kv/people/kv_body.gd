class_name KvBody
extends Node3D
## A person of Kaalvansh, moved by where the feet are (chapter 37, pieces 8 and 10; chapter 25).
## KvSteps says where each foot stands. Here the hips find a height both legs can reach, the knees and ankles follow,
## the chest turns against the hips, the arms swing against the legs, the head stays level and the eyes wander.
## Put the node anywhere: every tick call move(). It draws; PlayerBody decides where the person is.

## The knee of the leg that carries, in degrees, over the share of its time on the ground: as measured on people.
const KNEE_WALK := [[0.0, 6.0], [0.20, 16.0], [0.45, 9.0], [0.68, 5.0], [0.85, 16.0], [1.0, 38.0]]
const KNEE_JOG := [[0.0, 17.0], [0.25, 34.0], [0.45, 40.0], [0.70, 30.0], [1.0, 20.0]]
const KNEE_SPRINT := [[0.0, 24.0], [0.35, 36.0], [0.60, 32.0], [1.0, 22.0]]
const DIR := "res://game/kv/people/models/"
const SkinShader := preload("res://game/kv/people/kv_skin.gdshader")
const EyeShader := preload("res://game/kv/people/kv_eye.gdshader")
const ClothShader := preload("res://game/kv/people/kv_cloth.gdshader")
const HairShader := preload("res://game/kv/people/kv_hair.gdshader")
const BrowShader := preload("res://game/kv/people/kv_brow.gdshader")
const WEAR := {
	"arjun": {"coat": Color(0.115, 0.120, 0.085), "tone": Color(0.90, 0.80, 0.73), "dye": Color(0.13, 0.10, 0.085), "hair": "hair_short04", "lashes": "eyelashes_eyelashes02", "shirt": Color(0.36, 0.42, 0.42), "trousers": Color(0.24, 0.21, 0.19)},
	"meera": {"tone": Color(0.90, 0.81, 0.74), "dye": Color(0.12, 0.09, 0.08), "hair": "hair_culturalibre_hair_01", "lashes": "eyelashes_eyelashes03", "shirt": Color(0.50, 0.28, 0.20), "trousers": Color(0.20, 0.21, 0.25)},
	"kale": {"tone": Color(0.90, 0.80, 0.73), "dye": Color(0.40, 0.385, 0.365), "hair": "hair_short01", "lashes": "eyelashes_eyelashes02", "shirt": Color(0.48, 0.45, 0.38), "trousers": Color(0.38, 0.35, 0.30), "cloth": "male_casualsuit03", "thigh": 0.128},
	"farid": {"tone": Color(0.86, 0.76, 0.68), "dye": Color(0.17, 0.155, 0.145), "hair": "hair_short04", "lashes": "eyelashes_eyelashes02", "shirt": Color(0.24, 0.30, 0.27), "trousers": Color(0.22, 0.21, 0.20), "cloth": "male_casualsuit03"},
	"dsouza": {"tone": Color(0.92, 0.83, 0.77), "dye": Color(0.30, 0.285, 0.275), "hair": "hair_rehmanpolanski_hair_bun_brown", "lashes": "eyelashes_eyelashes03", "shirt": Color(0.27, 0.20, 0.27), "trousers": Color(0.20, 0.18, 0.22), "cloth": "male_casualsuit03", "thigh": 0.138},
	"javed": {"coat": Color(0.075, 0.095, 0.125), "tone": Color(0.84, 0.73, 0.65), "dye": Color(0.09, 0.07, 0.07), "hair": "hair_short01", "lashes": "eyelashes_eyelashes02", "shirt": Color(0.40, 0.33, 0.21), "trousers": Color(0.24, 0.23, 0.22), "cloth": "male_casualsuit05"},
	"rukmini": {"tone": Color(0.88, 0.77, 0.70), "dye": Color(0.10, 0.08, 0.07), "hair": "hair_long01", "lashes": "eyelashes_eyelashes03", "shirt": Color(0.17, 0.28, 0.29), "trousers": Color(0.36, 0.30, 0.24), "cloth": "male_casualsuit03", "thigh": 0.132},
	"sohan": {"coat": Color(0.26, 0.17, 0.065), "tone": Color(0.80, 0.68, 0.60), "dye": Color(0.25, 0.235, 0.225), "hair": "hair_short01", "lashes": "eyelashes_eyelashes02", "shirt": Color(0.40, 0.16, 0.12), "trousers": Color(0.26, 0.24, 0.22), "cloth": "male_casualsuit01"},
	"sen": {"tone": Color(0.93, 0.85, 0.80), "dye": Color(0.13, 0.115, 0.11), "hair": "hair_ponytail01", "lashes": "eyelashes_eyelashes03", "shirt": Color(0.50, 0.52, 0.50), "trousers": Color(0.25, 0.27, 0.32), "cloth": "male_casualsuit03", "thigh": 0.131},
	"bharucha": {"coat": Color(0.12, 0.055, 0.05), "tone": Color(0.97, 0.89, 0.83), "dye": Color(0.21, 0.20, 0.19), "hair": "hair_short04", "lashes": "eyelashes_eyelashes02", "shirt": Color(0.22, 0.15, 0.12), "trousers": Color(0.13, 0.115, 0.11), "cloth": "male_casualsuit05"},
	"gopi": {"coat": Color(0.17, 0.155, 0.125), "tone": Color(0.78, 0.66, 0.57), "dye": Color(0.10, 0.08, 0.07), "hair": "hair_short04", "lashes": "eyelashes_eyelashes02", "shirt": Color(0.27, 0.28, 0.33), "trousers": Color(0.30, 0.26, 0.21), "cloth": "male_casualsuit01"},
	"hari": {"coat": Color(0.055, 0.055, 0.052), "tone": Color(0.76, 0.64, 0.56), "dye": Color(0.46, 0.445, 0.42), "hair": "hair_short04", "lashes": "eyelashes_eyelashes02", "shirt": Color(0.16, 0.20, 0.27), "trousers": Color(0.40, 0.37, 0.32), "cloth": "male_casualsuit02"},
	"p_ishan": {"coat": Color(0.115, 0.120, 0.085), "tone": Color(0.80, 0.69, 0.61), "dye": Color(0.09, 0.07, 0.065), "hair": "hair_short01", "beard": Color(0.17, 0.135, 0.115), "lashes": "eyelashes_eyelashes02", "shirt": Color(0.34, 0.30, 0.24), "trousers": Color(0.20, 0.21, 0.24)},
	"p_tara": {"coat": Color(0.115, 0.120, 0.085), "tone": Color(0.82, 0.71, 0.63), "dye": Color(0.09, 0.07, 0.065), "hair": "hair_ponytail01", "lashes": "eyelashes_eyelashes03", "shirt": Color(0.42, 0.33, 0.14), "trousers": Color(0.19, 0.19, 0.21)},
	"p_dev": {"coat": Color(0.115, 0.120, 0.085), "tone": Color(0.95, 0.87, 0.81), "dye": Color(0.11, 0.085, 0.075), "hair": "hair_short04", "lashes": "eyelashes_eyelashes02", "shirt": Color(0.24, 0.27, 0.34), "trousers": Color(0.27, 0.24, 0.20)},
	"p_zoya": {"coat": Color(0.115, 0.120, 0.085), "tone": Color(0.95, 0.87, 0.81), "dye": Color(0.12, 0.085, 0.07), "hair": "hair_rehmanpolanski_hair_bun_brown", "lashes": "eyelashes_eyelashes03", "shirt": Color(0.20, 0.31, 0.27), "trousers": Color(0.22, 0.20, 0.20)},
}
## Who a player can be (D-1741). In a shared night the seat decides, so everybody sees the same.
const SIGNS := {"wave": 2.2, "come": 2.4, "hush": 2.2, "hands_up": 6.0}      ## what hands can say, and for how long (s)
const PLAYERS := ["arjun", "p_tara", "p_ishan", "meera", "p_dev", "p_zoya"]
const FINE := {"lashes": 5.0, "edge": 5.0, "brows": 9.0, "beard": 24.0}      ## m: what nobody can see from farther isn't drawn. The skin's picture has its shade
const WALLS := 1                           ## what nobody falls through
const LIFT := 0.13                         ## × the hips' height they rise to walk crouched: recorded people never drag a knee
const RUN := [[0.0, 0.0], [2.2, 0.0], [3.4, 0.7], [5.8, 1.0]]      ## how much of a runner this speed is

@export var who := "arjun"

var steps := KvSteps.new()
var crouch := 0.0                            ## 0 upright … 1 low
var look_at_point := Vector3.INF             ## what the person looks at, INF = around
var cold := 0.0                              ## 0…1 shoulders up, arms close (piece 17 sets it)
var hands_up := 0.0                          ## 0…1, open hands beside the head
var hush := 0.0                              ## 0…1, the right hand's first finger on the lips
var wave := 0.0                              ## 0…1, one hand up beside the head, to and fro
var _slung := [null, null]                   ## what hangs on the back (sling)
var _sling_what := [["", 0], ["", 0]]
var held: MeshInstance3D                     ## what the right hand holds (hold)
var held_kind := ""
var other_hand := -0.3                       ## m along it from the right hand to the left
var held_way := Vector3.ZERO                 ## in the world: where it points. ZERO = carried
var held_top := Vector3.UP                   ## in the world: what is up for it (a gun is turned to load it)
var held_at := Vector3.INF                   ## in the world: where its handle should be
var held_true := 0.0                         ## 0…1: exactly where it was said (over the sights a finger's width counts)
var cups := 0.0                               ## 1: the left hand is a fist with the thumb up, round the right one, a handle or a magazine; 0: a long gun lies in it
var _palm := Vector3.ZERO                    ## the middle of the right palm, in the body's space
var fight := 0.0                             ## 0…1, stands to fight: one foot before the other, fists before the chin
var guard := 0.0                             ## 0…1, the arms are up before the face
var twist := 0.0                             ## rad, hips and shoulders turn a blow: + brings the right one forward
var dip := 0.0                               ## −1…1, the upper body slips aside: + to the own right
var lie := 0.0                               ## 0…1, falls and lies. Whoever sets it takes about 0.9 s for it
var fall_way := Vector3.BACK                 ## in the world: where to. Found when the fall begins
var _falls := false
var _low_walk := 0.0                         ## 0…1: goes along crouched
var _struck := Vector3.ZERO                  ## where the last blow or shot pushed, and when
var _shoved_s := 0.0                      ## s: shoved while standing or walking, the feet open to that side first (D-1977)
var _struck_t := -INF
## In the same picture, not in the next one: the lens is fast.
func see_from_eyes(yes: bool) -> void:
	from_eyes = yes
	skeleton.set_bone_pose_scale(_id["head"], Vector3.ONE * (0.01 if yes else 1.0))


var from_eyes := false                       ## the lens stands where this head is: chest, hands and feet stay, the head isn't in the way
var close_up := false                        ## before it enters the tree: a lens comes near this face
var phone := 0.0                             ## 0…1, a handset at the ear (KvCall), in the right hand
var come := 0.0                              ## 0…1, a hand in front that beckons
var aim := 0.0                               ## 0…1, both hands forward along aim_way
var kneel := 0.0                             ## 0…1, one knee on the ground
var knee_down := 0                           ## which: 0 the left, 1 the right
var peek := 0.0                              ## −1…1, leans out past an edge (KvLean): + to the own right
var rise := 0.0                              ## 0…1, low behind a wall, up far enough to see over it (KvLean, D-1834)
var flat := 0.0                              ## 0…1, lies on the belly and crawls (D-1825)
var slid := 0.0                              ## 0…1, slides on one hip, the left leg in front
## What swings on somebody (chapter 74). Driven by how the body really moves, and only where somebody sees it.
const LOOSE_M := 16.0                        ## m from the eye
var loose := KvBounce.new(3.4, 0.20, 0.030)  ## what is soft above the belt: shoulders, arms, the gun in the hands
var cloth := KvBounce.new(4.6, 0.13, 0.045)  ## jackets, hoods, hair
var carried := Vector3.ZERO                  ## m, in the world: how far this step takes the hands from where they are on the whole
var carried_turn := 0.0                      ## rad: the shoulders turn with each step, and what the hands hold with them
var loose_k := 0.0                           ## 0…1 somebody sees it
var _chest_mean := Quaternion.IDENTITY
var _hand_mean := Vector3.INF
var _loose_in := 0
signal slides                                ## just went down on one hip
var _spray: CPUParticles3D
var _crawl := 0.0                            ## 0…1 through one crawl of both arms
var _slides := false
var _crawls := 0.0                           ## 0…1, how much of it is seen
var sit := 0.0                               ## 0…1, on the ground, knees up, the hands on them
var asleep := 0.0                            ## 0…1, sitting: the head sinks, the eyes are shut
var weep := 0.0                              ## 0…1, head down, the shoulders shake
var reach: Array[Vector3] = [Vector3.INF, Vector3.INF]      ## in the world: what the left and the right hand touch. INF = nothing
var reach_k: Array[float] = [0.0, 0.0]       ## 0…1
var push_at := Vector3.INF                   ## in the world: where a flat hand pushes (a door), when it has nothing else to do
var push_k := 0.0                            ## 0…1
var grip := 0.0                              ## 0…1, the reaching hand is closed
var sunk := 0.0                              ## 0…1, the knees give after a landing. Goes back by itself
var off_ground := 0.0                        ## 0…1, climbing or in the air: hands go to `reach`, soles to `foot_at`
var foot_at: Array[Vector3] = [Vector3.INF, Vector3.INF]      ## in the world
var aim_way := Vector3.BACK                  ## in the world
var air_temperature := 20.0                  ## °C, for the breath you can see
var out_of_breath := 0.0
var skeleton: Skeleton3D
var _shirt: MeshInstance3D
var hip_height := 0.9

var _id := {}
var _rest: Array[Vector3] = []
var _parent: PackedInt32Array = []
var _turn: Array[Basis] = []                 ## how every bone is turned from its rest, in the body's space
var _at: Array[Vector3] = []
var _m: KvMotion                             ## a recorded person's whole body, while it moves as one
var struck := 0.0                             ## 0…: the stock has just struck the shoulder
var at_ease := 0.0                          ## 0…1: the gun is carried, not pointed (KvGun says so)
var _their_legs := 0.0                       ## 0…1: the legs of somebody with a rifle, but no rifle in the hands (D-2015)
var _rifle := 0.0                            ## 0…1, how much of the chest, arms and gun of somebody with a rifle is seen
var _rifle_low := 0.0                        ## 0…1, the same crouched: then the bent knees and back are the recorded ones
var _live := 0.0                             ## 0…1, how much of that is seen
const FAR_OFF := 24.0                    ## m from the camera
const MANY := 8                          ## this many at once, then the circle gets smaller
static var _near_by := FAR_OFF
static var _closest := 0
var whole := true                            ## hips, legs, back and arms from one recorded person (KvMotion)
var recorded := true                         ## moves as real people were recorded (KvGait). false: worked out, as before
var _real := 0.0                             ## 0…1, how much of that is seen
var _gait := {}
var leap := {}                               ## KvLeap.at(): how trunk and arms go in a leap
var leap_k := 0.0                            ## 0…1
var _hips_y := 0.0
var _carry := 0.9
var _goes := 0.0                             ## 0…1, on their way: the legs carry as in walking
var _hips_v := 0.0
var _hips_xz := Vector3.ZERO
var _swing := 0.0
var _lean := Vector2.ZERO
## Stopping as recorded people do it (chapter 72, M-4; CMU 16_08, 16_57): trunk back by two or three degrees and no more, hips
## 5% of a leg lower until they stand, and the arms swing on for once and come to rest within half a second.
var brake := 0.0                             ## 0…1
var hang := 0.0                              ## rad the arms hang before the chest, for what they weigh
var _hang_v := 0.0
var _snap := Vector2.ZERO                    ## the head, just after a blow
## Off balance after a blow, as somebody recorded while stumbling (CMU 104_13): hips 9% of a leg lower, free arms out to the sides,
## the one away from the fall more. There in a tenth of a second, gone in half a second.
var reel := 0.0                              ## 0…1
var _reel_to := 0.0
var _reel_side := 0.0                        ## − the blow pushes to the right, + to the left
var _climb := 0.0                            ## m/s the ground takes the body up or down
var _last_y := 0.0
var _last_vel := Vector3.ZERO
var _t := 0.0
var _run := 0.0
var _look := Vector2.ZERO
var _look_to := Vector2.ZERO
var _look_in := 1.0
var _eye := Vector2.ZERO
var _eye_in := 0.3
var _pain := 0.0                             ## 0…1, just struck. Goes by itself
var strain := 0.0                            ## 0…1, all their strength: a blow, a leap. Goes by itself
var _blink := 0.0
var _blink_in := 2.0
var _faces: Array[MeshInstance3D] = []
var _teeth: KvTeeth
var _mats: Array[ShaderMaterial] = []
var _kurta: ShaderMaterial
var _sign := ""
var _sign_s := 0.0
var _rng := RandomNumberGenerator.new()
var _wet := 0.0
var _shiver := 0.0
var _around: KvBreath
var unseen := false                      ## on a server: nobody ever looks, so nothing is cut and sewn for it (LB-10)
var worn: KvWorn                             ## found clothes, null = none
var _parts := {}                             ## name → drawing
var coat: KvCoat                             ## null = none
static var wind := Vector3.ZERO              ## m/s, for all coats of the place
static var still := false                    ## 3:17: the water on faces and coats hangs too
static var _clock := 0.0
static var _ticked := -1
static var rain := 0.0                       ## 0…1, the same


func _ready() -> void:
	_build()
	_rng.seed = hash(who)
	_t = _rng.randf() * 10.0
	place(global_position, rotation.y)


## Another person in the same place, in the same step.
func become(other: String) -> void:
	if other == who:
		return
	who = other
	if not is_node_ready():
		return
	put_on(Color(0, 0, 0, 0))
	if worn:
		remove_child(worn)
		worn.queue_free()
		worn = null
	_parts.clear()
	skeleton.owner.queue_free()
	for list: Array in [_rest, _parent, _turn, _at, _faces, _mats]:
		list.clear()
	_id.clear()
	_kurta = null
	_build()
	set_wet(_wet)
	place(global_position, rotation.y)


func _build() -> void:
	var scene: Node = (load(DIR + who + ".glb") as PackedScene).instantiate()
	add_child(scene)
	skeleton = scene.find_children("*", "Skeleton3D", true, false)[0]
	for i in skeleton.get_bone_count():
		_id[skeleton.get_bone_name(i)] = i
		_rest.append(skeleton.get_bone_global_rest(i).origin)
		_parent.append(skeleton.get_bone_parent(i))
		_turn.append(Basis.IDENTITY)
		_at.append(_rest[i])
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		m.material_override = _material(String(m.name))
		m.extra_cull_margin = 0.6
		_parts[String(m.name)] = m
		if m.mesh.get_blend_shape_count() > 0:
			_faces.append(m)
		if m.name == "cloth":
			_shirt = m
		m.visibility_range_end = FINE.get(String(m.name), 0.0)
	var hook := BoneAttachment3D.new()
	skeleton.add_child(hook)
	hook.bone_name = "head"
	_teeth = KvTeeth.new()
	_teeth.setup(who, _parts["body"].mesh, _rest[_id["head"]])
	_teeth.basis = skeleton.get_bone_global_rest(_id["head"]).basis.inverse()
	hook.add_child(_teeth)
	hip_height = _rest[_id["upperleg01_L"]].y
	steps.size = sqrt(_leg() / 0.83)
	steps.leg = _leg()
	steps.hip_out = absf(_rest[_id["upperleg01_L"]].x) + 0.012
	var toes := _rest[_id["toes_L"]] - _rest[_id["foot_L"]]
	steps.ball = Vector2(toes.x, toes.z).length()
	if KvShade.wanted:
		KvShade.join(self)
	if WEAR[who].has("coat"):
		put_on(WEAR[who].coat)


## A coat over the shirt, or none (alpha 0).
func put_on(dye: Color) -> void:
	if coat:
		remove_child(coat)
		coat.queue_free()
		coat = null
		_shirt.material_overlay = null
		(_shirt.material_override as ShaderMaterial).set_shader_parameter("slim", 0.0)
		(_shirt.material_override as ShaderMaterial).set_shader_parameter("tuck", 0.0)
	if dye.a == 0.0 or _shirt == null:
		return
	coat = KvCoat.new()
	coat.setup(who, _shirt.mesh, (_rest[_id["upperleg01_L"]] + _rest[_id["upperleg01_R"]]) * 0.5, [_rest[_id["upperleg01_L"]], _rest[_id["lowerleg01_L"]]], _rest[_id["neck01"]], dye)
	_shirt.material_overlay = coat.top
	(_shirt.material_override as ShaderMaterial).set_shader_parameter("slim", 0.30)
	add_child(coat)


var set_when := "coat"                   ## when the set of `looks` shows: "coat" over the first thing found, "always" at home, "never" where coats tell sides
var _found: Array = []

## Another set over what they wear, "" = none.
func set_over(id: String) -> void:
	if str(looks.get("set", "")) == id:
		return
	if id == "":
		looks.erase("set")
	else:
		looks["set"] = id
	wear(_found)


## Clothes found on the island (K-32): pieces of KvWardrobe, one for each part of the body. Takes off what isn't named.
## A set lies over them: whoever has nothing yet stands there in a shirt like everybody (D-1963).
func wear(kinds: Array) -> void:
	_found = kinds.duplicate()
	if unseen:
		return
	var own: Array = KvSet.kinds(str(looks.get("set", "")))
	if own and (set_when == "always" or set_when == "coat" and kinds.any(func(k: String) -> bool: return k != "")):
		kinds = KvSet.over(kinds, own)
	var slots := {}
	for k: String in kinds:
		if not KvWardrobe.of(k).is_empty():
			slots[KvWardrobe.of(k).slot] = k
	if slots.is_empty() and worn == null:
		put_on(Color(0, 0, 0, 0))
		return
	var main: String = slots.get("body", "")
	if worn == null or worn.on.get("body", "") != main or (main == "" and coat):
		put_on(Color(0, 0, 0, 0))
		if main != "":
			var piece := KvWardrobe.of(main)
			if piece.shape == "cape":
				var cape := KvCape.new()
				cape.setup_cape(who, _shirt.mesh, _rest[_id["neck01"]], [_rest[_id["upperleg01_L"]], _rest[_id["lowerleg01_L"]]], main)
				coat = cape
				(_shirt.material_override as ShaderMaterial).set_shader_parameter("tuck", 0.022)
			else:
				(_shirt.material_override as ShaderMaterial).set_shader_parameter("tuck", 0.014)      # else it looks out under a lifted arm
				coat = KvCoat.new()
				coat.setup(who, _shirt.mesh, hip_mid(), [_rest[_id["upperleg01_L"]], _rest[_id["lowerleg01_L"]]], _rest[_id["neck01"]], piece.dye, main)
				(_shirt.material_override as ShaderMaterial).set_shader_parameter("slim", 0.30 if piece.long > 0.3 else 0.0)
				(coat.material_override as ShaderMaterial).set_shader_parameter("trim", piece.get("trim", false))
			add_child(coat)
	if worn == null:
		worn = KvWorn.new()
		worn.setup(self)
		add_child(worn)
	var had: int = worn.pack.get_instance_id() if worn.pack else 0
	for slot: String in KvWardrobe.SLOTS:
		worn.wear(slot, slots.get(slot, ""))
	if (worn.pack.get_instance_id() if worn.pack else 0) != had:                                          # the guns move over to the pack, or back to the straps
		for i in 2:
			sling(i, _sling_what[i][0], _sling_what[i][1])
	if coat and not coat is KvCape:
		coat.over(0.030 if slots.has("feet") or slots.has("legs") else 0.0)
	if slots.get("legs", "") == "lungi":
		(_shirt.material_override as ShaderMaterial).set_shader_parameter("slim", 0.30)


func part(what: String) -> MeshInstance3D:
	return _parts[what]


func mesh_of(what: String) -> Mesh:
	return _parts[what].mesh


func bone_rest(bone: String) -> Vector3:
	return _rest[_id[bone]]


## A spot of the resting body, gone along with that bone; in the body's own space.
func carried_by(bone: String, spot: Vector3) -> Vector3:
	var i: int = _id[bone]
	return _at[i] + _turn[i] * (spot - _rest[i])


func turn_of(bone: String) -> Basis:
	return _turn[_id[bone]]


func hip_mid() -> Vector3:
	return (_rest[_id["upperleg01_L"]] + _rest[_id["upperleg01_R"]]) * 0.5


func hair() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for k: String in _parts:
		if k.begins_with("hair") or k.begins_with("edge"):
			out.append(_parts[k].material_override)
	return out


## From the body's space now to the resting head.
func head_back() -> Transform3D:
	var h: int = _id["head"]
	return Transform3D(Basis.IDENTITY, _rest[h]) * Transform3D(_turn[h], _at[h]).affine_inverse()


## A point on the back, `down` m under the neck, at rest.
func back_at(down: float) -> Vector3:
	var y := _rest[_id["neck01"]].y - down
	var z := 0.0
	for v: Vector3 in _shirt.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(v.y - y) < 0.10 and absf(v.x) < 0.10:
			z = minf(z, v.z)
	return Vector3(0, y, z)


## A blow from somewhere: the chest gives way that way and comes back by itself. `way` in the world.
func jolt(way: Vector3) -> void:
	var v := Basis(Vector3.UP, steps.yaw).inverse() * way
	_lean += Vector2(v.z, v.x).limit_length(3.5) * 0.16
	_snap += Vector2(v.z, -v.x).limit_length(3.6) * 0.17
	_pain = minf(_pain + 0.35 + 0.30 * way.length(), 1.0)
	_reel_to = maxf(_reel_to, smoothstep(0.4, 3.4, Vector2(v.x, v.z).length()) * 1.25)
	_reel_side = clampf(v.x / 2.5, -1.0, 1.0)
	_struck = way * Vector3(1, 0, 1)
	_struck_t = _t
	if steps.speed < 2.4 and absf(v.x) > 0.8:
		_shoved_s = 0.8


## Stands here at once.
func place(at: Vector3, facing: float) -> void:
	steps.reset(at, facing)
	_hips_y = _ground_under() + hip_height
	_hips_v = 0.0
	_hips_xz = Vector3.ZERO
	move(0.0001, at, facing, Vector3.ZERO)


## Where somebody falls: away from the blow or the shot; else on as they ran; else to where they look. Never through a
## wall: then the nearest way that has room.
func _falls_to(at: Vector3, facing: float, v: Vector3) -> Vector3:
	var way := Vector3(sin(facing), 0, cos(facing))
	if _t - _struck_t < 0.5 and _struck.length() > 0.1:
		way = _struck
	elif Vector2(v.x, v.z).length() > 1.0:
		way = Vector3(v.x, 0, v.z)
	way = way.normalized()
	if not is_inside_tree():
		return way
	var space := get_world_3d().direct_space_state
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.5, -2.5, PI]:
		var w := way.rotated(Vector3.UP, turn)
		var from := at + Vector3.UP * 0.55
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + w * 1.75, WALLS)).is_empty():
			return w
	return way


## One tick: where the body is (on the ground), which way it faces (forward = sin, cos) and how fast it goes.
## Recorded legs are for who can be seen well: the nearest few. Farther away the worked-out ones cost half (D-1981).
func _close(at: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var is_close := cam == null or cam.global_position.distance_to(at) < _near_by + (3.0 if steps.motion else 0.0)
	_closest += int(is_close and steps.motion != null)
	return is_close


func move(dt: float, at: Vector3, facing: float, velocity: Vector3) -> void:
	steps.stance = fight * (1.0 - lie)
	_shoved_s = maxf(_shoved_s - dt, 0.0)
	steps.rifle = held != null and KvGuns.is_gun(held_kind) and str(KvGuns.KINDS[held_kind].get("class", "")) != "pistol"
	steps.low = crouch > (0.4 if steps.low else 0.6)
	steps.real = whole and recorded and _close(at) and _shoved_s <= 0.0 and lie <= 0.0 and sit < 0.1 and kneel < 0.1
	if lie > 0.0:                                       # the knees go first
		if not _falls:
			_falls = true
			fall_way = _falls_to(at, facing, velocity)
		var behind := maxf(-fall_way.dot(Vector3(sin(facing), 0, cos(facing))), 0.0)
		crouch = smoothstep(0.0, 0.30, lie) * (1.0 - 0.86 * smoothstep(0.42, 1.0, lie)) * (1.0 - 0.55 * behind)      # backwards the knees hardly bend, as recorded
		_lean *= exp(-6.0 * dt)
		velocity = Vector3.ZERO
	else:
		_falls = false
	_spray_step(slid > 0.5, velocity, at)
	var low := maxf(flat, slid)
	if flat > 0.0 and lie <= 0.0:                       # down over the knees and hands, not like a plank
		crouch = maxf(crouch, 0.95 * sin(PI * clampf(flat, 0.0, 1.0)))
	if low > 0.35 and lie <= 0.0:                       # the soles don't carry now
		var part := floori(_crawl * 2.0)
		_crawl = fposmod(_crawl + velocity.length() * dt / 0.80, 1.0)
		_crawls = move_toward(_crawls, clampf(velocity.length() / 0.35, 0.0, 1.0), dt * 5.0)
		steps.reset(at, facing)
		if flat > 0.8 and floori(_crawl * 2.0) != part:
			steps.stepped.emit(part, at + Vector3(sin(facing), 0, cos(facing)) * 0.7, 0.4)
	else:
		_crawls = 0.0
		steps.step(dt, at, facing, velocity)
	_t += dt
	_snap *= exp(-9.0 * dt)
	reel = lerpf(reel, minf(_reel_to, 1.0), 1.0 - exp(-20.0 * dt))
	_reel_to *= exp(-5.0 * dt)
	if _ticked != Engine.get_process_frames():          # one clock for all bodies
		_ticked = Engine.get_process_frames()
		_near_by = clampf(_near_by + (0.3 if _closest < MANY else -0.6), 6.0, FAR_OFF)
		_closest = 0
		_clock = fmod(_clock + (0.0 if still else dt), 3600.0)
		RenderingServer.global_shader_parameter_set("kv_clock", _clock)
	global_transform = Transform3D(Basis(Vector3.UP, facing), at)
	if lie > 0.0:
		var down := pow(clampf(inverse_lerp(0.10, 0.80, lie), 0.0, 1.0), 2.2) - 0.05 * sin(PI * clampf(inverse_lerp(0.80, 1.0, lie), 0.0, 1.0))
		var over := Vector3.UP.cross((fall_way * Vector3(1, 0, 1)).normalized())
		global_transform = Transform3D(Basis(over, down * 1.53), at + Vector3.UP * 0.11 * down) * Transform3D(Basis(Vector3.UP, facing), Vector3.ZERO)
	elif flat > 0.0:                                    # the middle of the body stays over the place
		var k := smoothstep(0.15, 1.0, flat)
		var fw := Vector3(sin(facing), 0, cos(facing))
		global_transform = Transform3D(Basis(Vector3.UP.cross(fw), k * 1.50), at + Vector3.UP * 0.125 * k - fw * 0.80 * k) * Transform3D(Basis(Vector3.UP, facing), Vector3.ZERO)
	_signs(dt)
	_loosely(dt)
	_hips(dt)
	_mind(dt)
	_pose()
	for i in _turn.size():
		var p := _parent[i]
		var up := _turn[p] if p >= 0 else Basis.IDENTITY
		skeleton.set_bone_pose_rotation(i, (up.inverse() * _turn[i]).get_rotation_quaternion())
	skeleton.set_bone_pose_position(0, _at[0])
	see_from_eyes(from_eyes)
	if worn and worn.pack:
		worn.pack.ride()
	if held:
		held.global_transform = global_transform * KvArms.in_palm(held_kind, _palm.lerp(global_transform.affine_inverse() * held_at, held_true) if held_true > 0.0 and held_at.is_finite() else _palm, _held_dir(), global_basis.inverse() * held_top)
	_swing_slung(dt)
	if loose_k > 0.0:
		_hair_goes(dt)
	if _kurta:
		var legs := PackedVector3Array()
		for b in ["upperleg01_L", "lowerleg01_L", "foot_L", "upperleg01_R", "lowerleg01_R", "foot_R"]:
			legs.append(_at[_id[b]])
		_kurta.set_shader_parameter("legs", legs)
	if coat or worn:
		var soaks := maxf(_wet, rain)
		var legs := PackedVector3Array()
		for b in ["upperleg01_L", "lowerleg01_L", "foot_L", "upperleg01_R", "lowerleg01_R", "foot_R"]:
			legs.append(_at[_id[b]])
		var neck := _id["neck01"] as int
		var pelvis := Transform3D(_turn[0], (legs[0] + legs[3]) * 0.5)
		var chest := Transform3D(_turn[_id["spine01"]], _at[neck] - _turn[_id["spine01"]] * _rest[neck])
		(_shirt.material_override as ShaderMaterial).set_shader_parameter("legs", legs)
		if coat:
			coat.wind = wind
			coat.wet = move_toward(coat.wet, soaks, dt * (0.05 if soaks > coat.wet else 0.004))
			var limbs := legs
			if coat is KvCape:
				coat.legs = legs
				limbs = PackedVector3Array()
				for e in ["_L", "_R"]:
					var hand := _at[_id["wrist" + e]]
					limbs.append_array([_at[_id["upperarm01" + e]], _at[_id["lowerarm01" + e]], hand + (hand - _at[_id["lowerarm01" + e]]).normalized() * 0.10])
			coat.step(dt, global_transform, pelvis, chest, limbs, -9.0 if off_ground > 0.2 else 0.0)
		if worn:
			worn.step(dt, soaks, wind, legs, pelvis, chest)
	if is_visible_in_tree() and DisplayServer.get_name() != "headless":
		if _around == null:
			_around = KvBreath.new()
			add_child(_around)
		var ahead := global_basis * _turn[_id["head"]] * Vector3.BACK
		_around.run(dt, bone_at("head") + ahead * 0.13 + Vector3.UP * 0.005, ahead, bone_at("spine05"), velocity,
			maxf(smoothstep(13.0, 3.0, air_temperature), 0.6 * smoothstep(0.35, 0.8, cold)), smoothstep(0.45, 0.9, _wet), maxf(_run * 0.7, out_of_breath))


## Water that flies from under somebody who slides over wet stones.
func _spray_step(on: bool, velocity: Vector3, at: Vector3) -> void:
	if on and not _slides:
		slides.emit()
	_slides = on
	if not on or rain < 0.1 or not is_visible_in_tree() or DisplayServer.get_name() == "headless":
		if _spray:
			_spray.emitting = false
		return
	if _spray == null:
		_spray = KvRuin.puffs(26, 0.42, Color(0.72, 0.80, 0.86, 0.34), 0.13)
		_spray.emission_box_extents = Vector3(0.16, 0.02, 0.35)
		_spray.gravity = Vector3(0, -7.0, 0)
		_spray.spread = 38.0
		_spray.top_level = true
		add_child(_spray)
	_spray.global_position = at + Vector3.UP * 0.05
	_spray.direction = (velocity.normalized() * 0.7 + Vector3.UP).normalized()
	_spray.initial_velocity_min = velocity.length() * 0.25
	_spray.initial_velocity_max = velocity.length() * 0.55
	_spray.emitting = velocity.length() > 2.6


## A sign with the hands. It ends by itself.
func gesture(what: String) -> void:
	if what in SIGNS:
		_sign = what
		_sign_s = SIGNS[what]


func _signs(dt: float) -> void:
	if _sign == "":
		return
	_sign_s -= dt
	var k := move_toward(float(get(_sign)), 1.0 if _sign_s > 0.0 else 0.0, dt * 3.5)
	for other: String in SIGNS:
		if other != _sign and float(get(other)) > 0.0:
			set(other, move_toward(float(get(other)), 0.0, dt * 3.5))
	set(_sign, k)
	if _sign_s <= 0.0 and k <= 0.0:
		_sign = ""


## The springs, from where the chest was in the last picture.
func _loosely(dt: float) -> void:
	_loose_in -= 1
	if _loose_in <= 0:
		_loose_in = 10
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		_seen_near = cam != null and cam.global_position.distance_to(global_position) < LOOSE_M
	loose_k = move_toward(loose_k, 1.0 if _seen_near and lie <= 0.0 and sit <= 0.0 else 0.0, dt * 3.0)
	if loose_k <= 0.0:
		carried = Vector3.ZERO
		carried_turn = 0.0
		_hand_mean = Vector3.INF
		return
	var at := bone_at("spine01")
	loose.step(dt, at)
	cloth.step(dt, bone_at("spine03"))
	var mine := _at[_id["spine01"]]
	if not _hand_mean.is_finite():
		_hand_mean = mine
	_hand_mean = _hand_mean.lerp(mine, 1.0 - exp(-2.2 * dt))
	carried = (global_basis * (mine - _hand_mean).limit_length(0.07) + loose.o * 0.8) * loose_k
	var across := _turn[_id["spine01"]] * Vector3.BACK
	var turn := atan2(across.x, across.z)
	_turn_mean = lerp_angle(_turn_mean, turn, 1.0 - exp(-2.2 * dt))
	carried_turn = clampf(angle_difference(_turn_mean, turn), -0.35, 0.35) * loose_k

var _seen_near := false
var _turn_mean := 0.0


# ---------------------------------------------------------------- the hips

func _hips(dt: float) -> void:
	var s := steps
	_run = lerpf(_run, KvSteps.along(RUN, s.speed), 1.0 - exp(-8.0 * dt))
	_low_walk = lerpf(_low_walk, smoothstep(0.2, 0.9, s.speed) * (1.0 - lie), 1.0 - exp(-6.0 * dt))
	var walk := clampf(s.speed / 1.4, 0.0, 1.0) * (1.0 - _run)
	var mid := cos(TAU * (s.phase - s.down * 0.5))                       # +1 on the left leg, −1 on the right
	var sway := mid * (0.022 * walk + 0.012 * _run) if s.moving else 0.0
	var centre := (s.feet[0].spot + s.feet[1].spot) * 0.5 - s.pos
	centre.y = 0.0
	var idle := 1.0 - clampf(s.speed / 0.5, 0.0, 1.0)
	var shift := sin(_t * 0.31) * smoothstep(0.2, 0.9, absf(sin(_t * 0.31)))          # weight on one leg, then on the other
	var upright := 1.0 - clampf(maxf(maxf(maxf(crouch * (1.0 - _rifle_low), flat), maxf(slid, sit)), maxf(maxf(lie, kneel), off_ground)), 0.0, 1.0)
	_live = move_toward(_live, 1.0 if s.motion else 0.0, dt * 6.0)
	var armed: bool = s.motion != null and s.motion.armed()
	_rifle = move_toward(_rifle, 1.0 if armed and s.rifle else 0.0, dt * 5.0)
	_their_legs = move_toward(_their_legs, 1.0 if armed and not s.rifle else 0.0, dt * 5.0)
	_rifle_low = move_toward(_rifle_low, 1.0 if s.motion and s.motion.book == KvMotion.LOW else 0.0, dt * 5.0)
	if s.motion:
		_m = s.motion
	elif _live <= 0.0:
		_m = null
	_real = lerpf(_real, clampf(s.speed / 0.7, 0.0, 1.0) * upright * (1.0 - 0.6 * s.on_stairs) * (1.0 - fight) if s.moving and recorded else 0.0, 1.0 - exp(-10.0 * dt))
	_gait = KvGait.at(s.phase, s.speed, s._backs) if _real > 0.01 else {}
	if _m:
		_real = maxf(_real, _live * upright * (1.0 - fight))
		_gait = {"armL": _m.arm(0), "foreL": _m.arm(1), "armR": _m.arm(2), "foreR": _m.arm(3)}
	var left := Vector3(cos(s.yaw), 0, -sin(s.yaw))
	if _gait and _m == null:
		sway = lerpf(sway, clampf(_gait.sway.x * hip_height, -0.05, 0.05), _real)
	var want := centre.limit_length(0.12) * idle + left * (sway + 0.030 * shift * idle - 0.13 * peek)
	if _m:                                    # the hips go over the feet as they did
		var h := _m.hip()
		want = want.lerp(Basis(Vector3.UP, _m.heading) * Vector3(h.x, 0.0, h.z) - left * 0.13 * peek, _live)
	_hips_xz = _hips_xz.lerp(want, 1.0 - exp(-(5.0 + 9.0 * (1.0 - idle) + 26.0 * _live) * dt))
	# Going up or down stairs the hips go with the way at once and only the rest swings. They were held to 1.3 m/s before, stairs
	# lift a runner faster than that, and everybody ran up them in a squat (D-1868).
	var steep := s.on_stairs
	for f in s.feet:
		steep = maxf(steep, smoothstep(0.999, 0.985, f.normal.y))
	_climb = lerpf(_climb, clampf((s.pos.y - _last_y) / maxf(dt, 0.001), -3.5, 3.5) * steep if s.moving else 0.0, 1.0 - exp(-14.0 * dt))
	_last_y = s.pos.y
	# height: as tall as this gait stands, but never higher than the planted legs reach
	var tall := _ground_under() + hip_height - 0.003 - (0.36 - LIFT * _low_walk) * crouch * hip_height - 0.065 * fight - 0.15 * absf(dip) - 0.17 * sunk - (0.055 * brake + 0.09 * reel) * hip_height * (1.0 - s.on_stairs)
	sunk = move_toward(sunk, 0.0, dt / 0.34)
	_goes = lerpf(_goes, smoothstep(0.15, 0.7, s.speed) * (1.0 - s.on_stairs) if s.moving else 0.0, 1.0 - exp(-14.0 * dt))
	_goes = minf(_goes, 1.0 - s.on_stairs)        # on stairs the treads say how far a knee bends
	var goes := _goes if _goes > 0.01 else 0.0
	var plain := tall
	tall -= (0.022 * walk + 0.060 * _run) * (1.0 - goes) * (1.0 - 0.7 * s.on_stairs)
	if goes > 0.0:                            # the leg that carries says how high they are, not the other way round (D-1862)
		tall += (_carried(dt) - (_ground_under() + hip_height - 0.003)) * goes
	if _m:
		tall = lerpf(tall, plain + (_m.hip().y - 1.0 + (0.36 - LIFT * _low_walk) * crouch * _rifle_low) * hip_height, _live)
	tall = lerpf(tall, _ground_under() + 0.42 * hip_height, smoothstep(0.0, 1.0, kneel))
	tall = lerpf(tall, _ground_under() + 0.135, smoothstep(0.0, 1.0, sit))
	var lead := tall
	var stretch := INF
	for i in 2:
		var f := s.feet[i]
		if f.planted:
			lead = minf(lead, _reach(f, 0.988))
		else:                                 # sink or rise with the foot that is coming down, not after it
			var later := steps.vel * (1.0 - f.t) * f.time
			lead = minf(lead, lerpf(maxf(tall, _hips_y), _reach_to(f, later) - _climb * (1.0 - f.t) * f.time, smoothstep(0.0, 0.42, f.t)))
		if f.planted:
			stretch = minf(stretch, _reach(f, 0.9995))
	lead = lerpf(lead, minf(tall, stretch), maxf(goes, _live))
	if _live > 0.0:                           # a foot that stays too far behind leaves the ground, it doesn't pull them down
		var give := (0.05 + 0.10 * steep) * hip_height
		lead = lerpf(lead, maxf(lead, tall - give), _live)
		stretch = lerpf(stretch, maxf(stretch, tall - give), _live)
	for i in 2:                               # down a step: the body goes down with the foot, not after it
		var f := s.feet[i]
		if not f.planted and s.moving and _m == null:
			var drop := smoothstep(0.04, 0.12, s.feet[1 - i].spot.y - f.to.y)
			if drop > 0.0:
				lead = lerpf(lead, minf(lead, _reach_land(f, s.vel * (1.0 - f.t) * f.time) - _climb * (1.0 - f.t) * f.time), drop * smoothstep(0.05, 0.6, f.t))
	if fight > 0.3:                           # a step into a blow is long and quick: the knees bend, they don't reach the ground
		lead = maxf(lead, tall - 0.11)
		stretch = maxf(stretch, tall - 0.11)
	var k := 300.0 + 90.0 * s.speed + (800.0 + 1600.0 * _run) * goes + 500.0 * s.on_stairs + 2600.0 * _live
	var parts := ceili(minf(dt, 0.034) / 0.009)
	for _i in parts:                          # small parts: a slow phone walks like a fast one
		var h := minf(dt, 0.034) / parts
		_hips_v += ((lead - _hips_y) * k - _hips_v * 2.0 * sqrt(k)) * h
		_hips_v = clampf(_hips_v, -1.2 - (0.25 + 0.65 * minf(s.on_stairs * 2.0, 1.0)) * s.speed, 1.3 + 0.8 * _run)
		_hips_y += (_hips_v + _climb) * h
	if dt > 0.034:
		_hips_y = lerpf(_hips_y, lead, 1.0 - exp(-16.0 * (dt - 0.034)))
	if _hips_y > stretch:                     # never a visible drop: the last centimetres take two or three pictures
		_hips_y = maxf(stretch, _hips_y - lerpf(0.4 + 0.9 * s.speed, 1.3, _live) * dt)
		_hips_v = minf(_hips_v, -0.8)
	# leaning into starts, stops and speed
	var acc := (s.vel - _last_vel) / maxf(dt, 0.001)
	_last_vel = s.vel
	var into := Vector2(s.vel.dot(Vector3(sin(s.yaw), 0, cos(s.yaw))), s.vel.dot(left))
	var push := Vector2(acc.dot(Vector3(sin(s.yaw), 0, cos(s.yaw))), acc.dot(left)).limit_length(8.0)
	brake = lerpf(brake, clampf(-push.x * signf(into.x) / 7.0, 0.0, 1.0) if into.length() > 0.3 else 0.0, 1.0 - exp(-(16.0 if push.x * into.x < 0.0 else 5.0) * dt))
	var h_ := minf(dt, 0.034)
	_hang_v += (-hang * 46.0 - _hang_v * 5.2 - push.x * 1.15) * h_
	hang = clampf(hang + _hang_v * h_, -0.4, 0.4)
	push.x *= 1.0 if push.x * into.x >= 0.0 else 0.45
	_lean = _lean.lerp((into * 0.024 + into.normalized() * 0.16 * _run + push * 0.018) * (1.0 - 0.8 * _live), 1.0 - exp(-5.0 * dt))


## How high the hips are when the leg under them bends as people's do: nearly straight in the middle of a walking step, a
## spring when they run. While both feet are down the weight goes over from one to the other.
func _carried(dt: float) -> float:
	var s := steps
	var high: Array[float] = [NAN, NAN]
	for i in 2:
		var f := s.feet[i]
		if f.planted:
			var q := clampf(fposmod(s.phase + 0.5 * i, 1.0) / s.down, 0.0, 1.0)
			high[i] = _reach(f, _long(bend_at(q, s.speed)) / _leg())
	if is_nan(high[0]) and is_nan(high[1]):    # both in the air: a flat bow to where the next one lands
		var f := s.feet[0] if s.feet[0].t > s.feet[1].t else s.feet[1]
		_carry = lerpf(_carry, _reach_to(f, s.vel * (1.0 - f.t) * f.time) - 0.01, 1.0 - exp(-9.0 * dt))
	elif is_nan(high[0]) or is_nan(high[1]):
		_carry = high[1] if is_nan(high[0]) else high[0]
	else:
		var p := fposmod(s.phase, 1.0)
		var both := maxf(s.down - 0.5, 0.02)
		var w := smoothstep(0.0, both, p) if p < 0.5 else 1.0 - smoothstep(0.5, 0.5 + both, p)      # +1: the left one has it
		_carry = lerpf(high[1], high[0], w)
	# Down to where the coming foot will stand and the leaving one can still touch, before it happens and not at that moment.
	var out := _carry
	for i in 2:
		var f := s.feet[i]
		if f.planted:
			out = minf(out, _reach(f, 0.9985))
		elif f.t > 0.45 and s.feet[1 - i].planted:
			out = lerpf(out, minf(out, _reach_land(f, s.vel * (1.0 - f.t) * f.time)), smoothstep(0.45, 0.95, f.t))
	return out


## The height of the hip at the moment this foot comes down, with the knee as it is then.
func _reach_land(f: KvSteps.Foot, later: Vector3) -> float:
	var on := (Basis(Quaternion(Vector3.UP, f.to_normal)) if f.to_normal.y < 0.9999 else Basis.IDENTITY) * Basis(Vector3.UP, f.yaw)
	var pivot := Vector3(0, 0, steps.ball if f.land > 0.0 else -steps.heel)
	var a := f.to + on * (pivot + Basis(Vector3.RIGHT, f.land) * (Vector3(0, _rest[_id["foot_L"]].y, 0) - pivot))
	var hip := steps.pos + later + _hips_xz + Vector3(cos(steps.yaw), 0, -sin(steps.yaw)) * f.side * (steps.hip_out - 0.012)
	var l := _long(bend_at(0.0, steps.speed))
	return a.y + sqrt(maxf(l * l - Vector2(a.x - hip.x, a.z - hip.z).length_squared(), 0.09))


## The knee of the leg that stands, in radians, `q` of its time on the ground.
static func bend_at(q: float, speed: float) -> float:
	var walk := KvSteps.along(KNEE_WALK, q)
	var jog := KvSteps.along(KNEE_JOG, q)
	var out := lerpf(walk * clampf(speed / 1.3, 0.4, 1.0), jog, smoothstep(1.9, 2.9, speed))
	return deg_to_rad(lerpf(out, KvSteps.along(KNEE_SPRINT, q), smoothstep(3.6, 5.6, speed)))


## From hip to ankle with the knee bent so far.
func _long(knee: float) -> float:
	var h := _rest[_id["upperleg01_L"]]
	var k := _rest[_id["lowerleg01_L"]]
	var l1 := h.distance_to(k)
	var l2 := k.distance_to(_rest[_id["foot_L"]])
	return sqrt(l1 * l1 + l2 * l2 + 2.0 * l1 * l2 * cos(knee))


## The height of the hip joint at which this leg would be `share` of its length.
func _reach(f: KvSteps.Foot, share: float) -> float:
	var a := _ankle(f)
	var hip := steps.pos + _hips_xz + Vector3(cos(steps.yaw), 0, -sin(steps.yaw)) * f.side * (steps.hip_out - 0.012)
	var d := Vector2(a.x - hip.x, a.z - hip.z).length()
	var l := _leg() * share
	return a.y + sqrt(maxf(l * l - d * d, 0.09))


## The same for where the foot will land and the body will be then.
func _reach_to(f: KvSteps.Foot, later: Vector3) -> float:
	var hip := steps.pos + later + _hips_xz + Vector3(cos(steps.yaw), 0, -sin(steps.yaw)) * f.side * (steps.hip_out - 0.012)
	var up := _rest[_id["foot_L"]].y + (0.035 if f.land > 0.1 else 0.0)
	var d := Vector2(f.to.x - hip.x, f.to.z - hip.z).length()
	var l := _leg() * 0.985
	return f.to.y + up + sqrt(maxf(l * l - d * d, 0.09))


func _leg() -> float:
	var h := _rest[_id["upperleg01_L"]]
	var k := _rest[_id["lowerleg01_L"]]
	return h.distance_to(k) + k.distance_to(_rest[_id["foot_L"]])


## The ground the body stands over: between the feet, nearer to the one that carries.
func _ground_under() -> float:
	var a := steps.feet[0]
	var b := steps.feet[1]
	var ya := a.spot.y if a.planted else lerpf(b.spot.y, a.to.y, a.t)
	var yb := b.spot.y if b.planted else lerpf(a.spot.y, b.to.y, b.t)
	return minf((ya + yb) * 0.5, minf(ya, yb) + lerpf(0.12, 0.30, steps.on_stairs * _run))


## The foot's own turn in the world: on the slope, pointing its way, rolled over ball or heel.
func _foot_basis(f: KvSteps.Foot) -> Basis:
	var on := Basis(Quaternion(Vector3.UP, f.normal)) if f.normal.y < 0.9999 else Basis.IDENTITY
	return on * Basis(Vector3.UP, f.yaw) * Basis(Vector3.RIGHT, f.roll)


func _ankle(f: KvSteps.Foot) -> Vector3:
	var on := Basis(Quaternion(Vector3.UP, f.normal)) if f.normal.y < 0.9999 else Basis.IDENTITY
	on = on * Basis(Vector3.UP, f.yaw)
	var pivot := Vector3(0, 0, steps.ball + KvSteps.tip(f.roll) if f.roll > 0.0 else -steps.heel)
	var up := Vector3(0, _rest[_id["foot_L"]].y, 0)
	return f.spot + Vector3.UP * f.lift + on * (pivot + Basis(Vector3.RIGHT, f.roll) * (up - pivot))


# ---------------------------------------------------------------- the pose

func _pose() -> void:
	var s := steps
	var home := Basis(Vector3.UP, -s.yaw)                                 # world → the body's own space
	var fw := home * (s.feet[0].spot - s.feet[1].spot)
	var half := maxf(s.stride * s.down * 0.5, 0.25)
	fw = Basis(Vector3.UP, -s.turned) * fw
	var apart := clampf(fw.z / half, -1.3, 1.3) * clampf(s.speed / 0.8, 0.0, 1.0)       # +1: the left foot is in front
	_swing = lerpf(_swing, apart, 0.35)
	var walk := clampf(s.speed / 1.4, 0.0, 1.0)
	var mid := cos(TAU * (s.phase - s.down * 0.5)) if s.moving else 0.0
	var shift := sin(_t * 0.31) * (1.0 - walk)
	var breath := sin(_t * (1.5 + 2.2 * _run))
	# Shivering comes in waves, stops for a moment when somebody pulls himself together, and is smaller while walking.
	_shiver = smoothstep(0.45, 0.9, cold) * smoothstep(-0.35, 0.5, sin(_t * 0.9) + 0.6 * sin(_t * 2.3)) * (1.0 - 0.6 * walk)
	var made := 1.0 - _real                                                # what is worked out makes room for what was recorded
	var hips := Basis(Vector3.UP, s.turned * (1.0 - maxf(flat, slid)) * (1.0 - off_ground) - 0.10 * _swing * (1.0 + 0.6 * _run) + 0.55 * twist - 0.22 * fight) * Basis(Vector3.BACK, 0.045 * mid * walk * made + 0.035 * shift) \
		* Basis(Vector3.RIGHT, _lean.x * 0.45 + 0.42 * crouch * (1.0 - flat) + 0.40 * kneel - 0.30 * sit - 0.75 * slid) \
		* Basis(Vector3.BACK, (0.13 * sin(TAU * _crawl) * _crawls) * flat + 0.22 * slid * _right())
	if _m:
		hips = hips.slerp(Basis(Vector3.UP, _m.heading - s.yaw) * _m.turn_of(KvMotion.HIPS) * Basis(Vector3.RIGHT, 0.42 * crouch * (1.0 - _rifle_low)), _live * clampf(_real, 0.0, 1.0))
	elif _gait:
		var own: Vector3 = (_gait.hips as Basis).get_euler() * _real      # only a little of the tilt: the turn belongs to where the feet are, or the knees jerk
		hips = hips * Basis.from_euler(Vector3(own.x * 0.15, 0.0, own.z * 0.1))
	_turn[0] = hips
	var hip_mid := (_rest[_id["upperleg01_L"]] + _rest[_id["upperleg01_R"]]) * 0.5
	var here := home * _hips_xz
	if off_ground > 0.0:                                                  # the hips hang from the hands and don't ask the ground
		_hips_y = lerpf(_hips_y, s.pos.y + hip_height * 0.94, smoothstep(0.0, 1.0, off_ground))
		_hips_v *= 1.0 - off_ground
		here = here.lerp(Vector3(0, 0, -0.05), off_ground)
	_at[0] = Vector3(here.x, _hips_y - s.pos.y, here.z) + hips * (_rest[0] - hip_mid)
	if flat > 0.0:                                                        # straight along the ground, the hips roll with each pull
		var k := smoothstep(0.15, 1.0, flat)
		_hips_y = lerpf(_hips_y, s.pos.y + hip_height, k)
		_at[0] = _at[0].lerp(Vector3(0.025 * sin(TAU * _crawl) * _crawls, hip_height, 0) + hips * (_rest[0] - hip_mid), k)
	if slid > 0.0:                                                        # on one hip, just above the stones
		_hips_y = lerpf(_hips_y, s.pos.y + 0.19, smoothstep(0.0, 1.0, slid))
		_hips_v = 0.0
		_at[0] = Vector3(here.x, _hips_y - s.pos.y, here.z) + hips * (_rest[0] - hip_mid)
	# the back: takes the hips' turn back and turns the shoulders the other way
	var props := 1.0 if held and KvGuns.is_gun(held_kind) else 0.0      # with a gun one lies on both elbows, the chest off the ground and the left shoulder ahead
	var out := -0.30 * flat * props * _right() * (1.0 - 0.6 * _crawls) + 0.64 * peek + absf(peek) * twist * (0.09 + 0.24 * crouch)      # side on to a long gun, the bent back is already to the right
	var chest := Basis(Vector3.BACK, out) * Basis(Vector3.UP, 0.11 * _swing * made * (1.0 + 0.9 * _run) + 1.05 * twist - 0.30 * fight) * Basis(Vector3.BACK, 0.50 * dip -0.020 * mid * walk * made - 0.025 * shift - _lean.y * 0.5) \
		* Basis(Vector3.RIGHT, 0.045 + 0.10 * fight + 0.10 * guard + _lean.x + 0.30 * crouch * (1.0 - flat) - lerpf(0.40, 0.72, props) * flat - 0.38 * slid + 0.92 * kneel + 0.22 * sit + (0.20 + 0.03 * sin(_t * 1.35)) * asleep + 0.28 * weep + 0.05 * weep * maxf(sin(_t * 9.0), 0.0) * smoothstep(-0.2, 0.6, sin(_t * 1.7)) + 0.10 * cold - 0.012 * breath + 0.006 * _shiver * sin(_t * 58.0))
	if _m:
		var turned := _m.turn_of(KvMotion.CHEST).get_rotation_quaternion()
		if loose_k > 0.0:                         # the same turning as in the recording, each step a little farther round its middle
			_chest_mean = _chest_mean.slerp(turned, 1.0 - exp(-1.6 * get_process_delta_time()))
			var step_ := (_chest_mean.inverse() * turned).normalized()
			step_ = step_ if step_.w >= 0.0 else -step_
			turned = (turned * Quaternion.IDENTITY.slerp(step_, (0.35 + 0.45 * _run) * loose_k * (1.0 - 0.75 * _rifle))).normalized()
		var all_ := smoothstep(0.0, 1.0, _rifle) * at_ease * _live * _real      # carried: chest and gun as they were; pointed: only what each step does to them
		var own_ := chest * Basis.IDENTITY.slerp(Basis(turned), _live * _real * (1.0 - _rifle) * (0.85 if held else 1.0) * (1.0 - 0.75 * aim))
		if _their_legs > 0.0:                     # of their chest only what each step does to it: they hold it for a rifle
			own_ = own_.slerp(chest * Basis.IDENTITY.slerp(Basis((_step_mean.inverse() * turned).normalized()), 0.85 * _live * _real), _their_legs)
		if _rifle > 0.0 or _their_legs > 0.0:
			_step_mean = _step_mean.slerp(turned, 1.0 - exp(-3.0 * get_process_delta_time()))
			own_ = own_ * Basis.IDENTITY.slerp(Basis((_step_mean.inverse() * turned).normalized()), 0.5 * _rifle * _live * _real)
			own_ = own_.slerp(Basis(Vector3.UP, _m.heading - s.yaw) * Basis(turned), all_)
		else:
			_step_mean = turned
		chest = own_
	elif _gait:                                                             # a gun or a stick in both hands keeps the shoulders quieter
		chest = chest * Basis.IDENTITY.slerp(_gait.chest, _real * (0.45 if held else 1.0) * (1.0 - 0.8 * aim))
	if leap_k > 0.0 and leap:
		chest = chest * Basis.IDENTITY.slerp(leap.chest, smoothstep(0.0, 1.0, leap_k) * (0.6 if held else 1.0) * (1.0 - 0.8 * aim) * (1.0 - lie))
	if struck > 0.001:                                                        # a shot: the right shoulder goes back, the head after it, and all that hangs on them
		chest = chest * Basis(Vector3.UP, -0.13 * struck) * Basis(Vector3.RIGHT, -0.075 * struck)
	var bones := ["spine05", "spine04", "spine03", "spine02", "spine01"]
	for i in bones.size():
		_put(bones[i], hips.slerp(chest, (i + 1) / 5.0))
	# the head: level, looking where it wants
	var look := Basis(Vector3.BACK, _snap.y + 0.25 * dip + 0.20 * peek) * Basis(Vector3.RIGHT, _snap.x) * Basis(Vector3.UP, _look.x) * Basis(Vector3.RIGHT, 0.10 * fight + 0.16 * guard -_look.y + 0.03 + _lean.x * 0.15 + 0.55 * weep + 0.35 * kneel + 0.78 * asleep - 1.32 * flat + 0.12 * slid) * Basis(Vector3.BACK, 0.22 * asleep)
	if loose_k > 0.0:                                                     # the head is heavy: it nods with every landing and comes after the shoulders
		var n := global_basis.inverse() * loose.o * loose_k
		look = look * Basis(Vector3.RIGHT, clampf(-n.y * 2.2 + n.z * 1.2, -0.09, 0.09)) * Basis(Vector3.BACK, clampf(-n.x * 2.4, -0.08, 0.08))
	if struck > 0.001:
		look = look * Basis(Vector3.RIGHT, -0.05 * struck) * Basis(Vector3.BACK, -0.035 * struck)
		struck *= exp(-20.0 * get_process_delta_time())                       # the gun says it anew each time
	for i in 3:
		_put("neck0%d" % (i + 1), chest.slerp(look, 0.2 + 0.2 * i))
	_put("head", look)
	for b in ["jaw", "eye_L", "eye_R"]:
		_put(b, look * Basis(Vector3.RIGHT, 0.030 * _shiver * maxf(sin(_t * 66.0), 0.0)) if b == "jaw" else look * Basis(Vector3.UP, _eye.x) * Basis(Vector3.RIGHT, -_eye.y))
	for i in 2:
		_leg_pose(i, home, hips)
		_arm_pose(i, chest)


var _step_mean := Quaternion.IDENTITY


## Where somebody with a rifle has the palm at its trigger, and where the barrel points, in the world. [] when that isn't shown.
func carries() -> Array:
	if _m == null or _rifle <= 0.0 or _m.palm() == Vector3.ZERO:
		return []
	var b := Basis(Vector3.UP, _m.heading)
	var mid := (bone_at("upperarm01_L") + bone_at("upperarm01_R")) * 0.5
	return [mid + b * _m.palm(), b * _m.barrel(), smoothstep(0.0, 1.0, _rifle) * _live * _real]


func _leg_pose(i: int, home: Basis, hips: Basis) -> void:
	var e := "_L" if i == 0 else "_R"
	var f := steps.feet[i]
	_put("pelvis" + e, hips)
	var hip := _place("upperleg01" + e)
	var foot := home * _foot_basis(f)
	var ankle := home * (_ankle(f) - steps.pos)
	var bend := f.bend
	var out_ := Vector3.ZERO                  ## where the knee goes when the foot doesn't say it
	if kneel > 0.0:                          # one foot flat in front, the other on its toes behind, its knee on the ground
		var k := smoothstep(0.0, 1.0, kneel)
		var down := i == knee_down
		var x := (1.0 if i == 0 else -1.0) * signf(_rest[_id["foot_L"]].x) * 0.12
		var y := _ground_under() - steps.pos.y
		ankle = ankle.lerp(Vector3(x, y + (0.155 if down else _rest[_id["foot_L"]].y), -0.30 if down else 0.17), k)
		foot = Basis(foot.get_rotation_quaternion().slerp(Quaternion(Vector3.RIGHT, 1.15 if down else 0.0), k))
		bend = lerpf(bend, 1.1 if down else 0.0, k)
	if sit > 0.0:
		var k := smoothstep(0.0, 1.0, sit)
		var x := (1.0 if i == 0 else -1.0) * signf(_rest[_id["foot_L"]].x)
		ankle = ankle.lerp(Vector3(x * 0.15, _ground_under() - steps.pos.y + _rest[_id["foot_L"]].y, 0.50 + 0.05 * i), k)
		foot = Basis(foot.get_rotation_quaternion().slerp(Quaternion(Vector3.UP, x * 0.15), k))
		bend = lerpf(bend, 0.0, k)
	if flat > 0.0:                           # toes behind; the knee of the pulling side comes up beside the body
		var k := smoothstep(0.15, 1.0, flat)
		var x := (1.0 if i == 0 else -1.0) * signf(_rest[_id["foot_L"]].x)
		var u := pow(0.5 + 0.5 * sin(TAU * _crawl + PI * i), 1.6) * _crawls      # one leg pushes while the other is long
		ankle = ankle.lerp(Vector3(x * (0.19 + 0.10 * u), 0.05 + 0.30 * u, -0.01), k)
		foot = Basis(foot.get_rotation_quaternion().slerp(Quaternion(Vector3.UP, x * (0.35 + 0.8 * u)) * Quaternion(Vector3.RIGHT, 1.05), k))
		bend = lerpf(bend, 0.25, k)
		out_ = Vector3(x, 0.0, 0.35) * k
	if slid > 0.0:                           # the left leg long, its heel on the stones; the other one folded under
		var k := smoothstep(0.0, 1.0, slid)
		var x := (1.0 if i == 0 else -1.0) * signf(_rest[_id["foot_L"]].x)
		var y := _ground_under() - steps.pos.y
		ankle = ankle.lerp(Vector3(x * 0.10, y + 0.10, 0.80) if i == 0 else Vector3(-x * 0.06, y + 0.12, 0.26), k)
		foot = Basis(foot.get_rotation_quaternion().slerp(Quaternion(Vector3.RIGHT, -0.55) if i == 0 else Quaternion(Vector3.UP, -x * 0.9) * Quaternion(Vector3.RIGHT, 0.95), k))
		bend = lerpf(bend, 0.0, k)
		out_ = Vector3(0.0, 1.0, 0.4) * k if i == 0 else Vector3(x * 1.2, 0.15, 0.6) * k
	if off_ground > 0.0 and foot_at[i] != Vector3.INF:
		var k := smoothstep(0.0, 1.0, off_ground)
		ankle = ankle.lerp(global_transform.affine_inverse() * foot_at[i] + Vector3(0, _rest[_id["foot_L"]].y, 0), k)
		foot = Basis(foot.get_rotation_quaternion().slerp(Quaternion(Vector3.UP, f.side * 0.25) * Quaternion(Vector3.RIGHT, lerpf(0.10, leap.tilt[i], leap_k) if leap else 0.10), k))
		bend = lerpf(bend, 0.15, k)
	var rh := _rest[_id["upperleg01" + e]]
	var rk := _rest[_id["lowerleg01" + e]]
	var ra := _rest[_id["foot" + e]]
	var l1 := rh.distance_to(rk)
	var l2 := rk.distance_to(ra)
	var way := ankle - hip
	var d := clampf(way.length(), absf(l1 - l2) + 0.05, (l1 + l2) * 0.9999)
	if _live > 0.0:                           # nearly straight the knee would snap: the last centimetre comes softly
		var l := l1 + l2
		var from := l * 0.990
		if way.length() > from:
			d = lerpf(d, from + (l * 0.9995 - from) * (1.0 - exp(-(way.length() - from) / (l * 0.9995 - from))), _live)
	var dir := way.normalized()
	# knees point where the foot points, a little toward where the hips point
	var front := (foot * Vector3.BACK * Vector3(1, 0, 1)).normalized() * lerpf(0.6, 0.25, _live) + (hips * Vector3.BACK) * lerpf(0.4, 0.75, _live)
	if out_ != Vector3.ZERO:
		front = front.lerp(out_.normalized(), minf(out_.length(), 1.0))
	var side := (-dir).cross(front).normalized()
	var pole := side.cross(-dir).normalized()
	var a := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
	var knee := hip + dir * cos(a) * l1 + pole * sin(a) * l1
	var upper := _frame(knee - hip, side) * _frame(rk - rh, Vector3.RIGHT).inverse()
	_put("upperleg01" + e, upper)
	_put("upperleg02" + e, upper)
	var lower := _frame(hip + dir * d - knee, side) * _frame(ra - rk, Vector3.RIGHT).inverse()
	_put("lowerleg01" + e, lower)
	_put("lowerleg02" + e, lower)
	var rt := _rest[_id["toes" + e]] - ra
	var square := Basis(Vector3.UP, -atan2(rt.x, rt.z))                    # the rest foot points outward by itself
	_put("foot" + e, foot * square)
	_put("toes" + e, foot * Basis(Vector3.RIGHT, -bend) * square)


func _arm_pose(i: int, chest: Basis) -> void:
	var e := "_L" if i == 0 else "_R"
	var side := 1.0 if i == 0 else -1.0
	var walk := clampf(steps.speed / 1.6, 0.0, 1.0)
	var go := -_swing * side                                               # against the leg of the same side
	var swing := go * lerpf(0.34 * walk, 0.70, _run) + lerpf(0.02, -0.22, _run)
	var bend := lerpf(0.22 + 0.16 * walk * maxf(go, 0.0), 1.75 + 0.35 * go, _run) + 0.5 * cold + 0.45 * crouch
	bend += 0.022 * _shiver * sin(_t * 61.0 + i * 1.7)
	var out := lerpf(0.15, 0.20, _run) - 0.08 * cold
	if _gait:
		swing *= 1.0 - 0.5 * _real
	var give := clampf((global_basis.inverse() * loose.o).y * 5.5, -0.15, 0.15) * loose_k      # the shoulders hang on the neck: down with each landing, up after it
	_put("clavicle" + e, chest * Basis(Vector3.BACK, side * (give + 0.012 * sin(_t * 1.5) + 0.12 * cold)) * Basis(Vector3.UP, -side * 0.10 * swing))
	_put("shoulder01" + e, _turn[_id["clavicle" + e]])
	var body := chest
	var dir := Vector3(side * out, -cos(swing + 0.25 * crouch), sin(swing + 0.25 * crouch)).normalized()
	var fore := (dir.rotated(Vector3.RIGHT, -bend) + Vector3(-side * (0.05 + 0.20 * _run + 0.25 * cold), 0, 0)).normalized()
	if _gait:
		var mine: Array = [_gait.armL, _gait.foreL] if i == 0 else [_gait.armR, _gait.foreR]
		var k := _real * (1.0 - 0.7 * cold)
		dir = dir.slerp(mine[0], k).normalized()
		fore = fore.slerp(mine[1], k).normalized()
	if absf(hang) > 0.004:
		var on := -hang * (1.0 if (i == 0) == (steps.phase < 0.5) else 0.6) * (1.0 - lie) * (1.0 - cold)
		dir = dir.rotated(Vector3.RIGHT, on)
		fore = fore.rotated(Vector3.RIGHT, on * 1.25)
	if reel > 0.01:
		var k := reel * (0.55 - 0.25 * side * _reel_side) * (1.0 - lie) * (1.0 - cold)
		dir = dir.slerp(Vector3(side * 0.86, -0.42, 0.28).normalized(), k).normalized()
		fore = fore.slerp(Vector3(side * 0.62, -0.10, 0.78).normalized(), k).normalized()
	if leap_k > 0.0 and leap:
		var k := smoothstep(0.0, 1.0, leap_k) * (1.0 - lie)
		dir = dir.slerp(leap["armL" if i == 0 else "armR"], k).normalized()
		fore = fore.slerp(leap["foreL" if i == 0 else "foreR"], k).normalized()
	var a := body * dir
	var f := body * fore
	var thumb := body * Vector3(-side * 0.35, 0.0, 1.0)
	if hands_up > 0.0:                                                     # tired arms sink and tremble a little
		var k := smoothstep(0.0, 1.0, hands_up)
		var tired := 0.05 * sin(_t * 1.3 + i) + 0.012 * sin(_t * 23.0 + i * 2.0)
		a = a.slerp(body * Vector3(side * 0.90, -0.10 + tired, 0.32).normalized(), k)
		f = _by_way_of(f, body * Vector3(side * 0.12, 1.0, 0.16).normalized(), body * Vector3.BACK, k)
		thumb = thumb.lerp(body * Vector3(-side, 0.0, 0.1), k)
	if wave > 0.0 and side == _right():
		var k := smoothstep(0.0, 1.0, wave)
		a = a.slerp(body * Vector3(side * 0.78, 0.02, 0.52).normalized(), k)
		f = _by_way_of(f, body * Vector3(side * (0.10 + 0.34 * sin(_t * 9.5)), 1.0, 0.20).normalized(), body * Vector3.BACK, k)
		thumb = thumb.lerp(body * Vector3(-side, 0.0, 0.1), k)
	if come > 0.0 and side == _right():
		var k := smoothstep(0.0, 1.0, come)
		var pull := 0.5 + 0.5 * sin(_t * 7.0)
		a = a.slerp(body * Vector3(side * 0.30, -0.70 + 0.10 * pull, 0.62 - 0.22 * pull).normalized(), k)
		f = f.slerp(body * Vector3(-side * 0.05, 0.25 + 0.95 * pull, 1.0 - 0.55 * pull).normalized(), k)
		thumb = thumb.lerp(body * Vector3(side, 0.3, 0.0), k)
	if aim > 0.0:
		var k := smoothstep(0.0, 1.0, aim)
		var way := (global_basis.inverse() * aim_way).normalized()
		a = a.slerp((way + body * Vector3(-side * (0.10 if side < 0.0 else 0.30), -0.22, 0.0)).normalized(), k)
		f = f.slerp((way + body * Vector3(-side * (0.16 if side < 0.0 else 0.42), 0.05, 0.0)).normalized(), k)
		thumb = thumb.lerp(Vector3.UP + body * Vector3(-side * 0.3, 0, 0), k)
	if sit > 0.0:                                                         # forearms on the knees, the hands hang
		var k := smoothstep(0.0, 1.0, sit)
		a = a.slerp(body * Vector3(side * 0.16, -0.72, 0.68).normalized(), k)
		f = f.slerp(body * Vector3(-side * 0.22, -0.02, 1.0).normalized(), k)
		thumb = thumb.lerp(Vector3(-side * 0.8, 0.5, 0.0), k)
	var hand := Vector3.ZERO
	if hush > 0.0 and side == _right():
		var k := smoothstep(0.0, 1.0, hush)
		var wrist := bone_local("head") + body * Vector3(side * 0.030, -0.185, 0.150)
		var two := _two_bones(_at[_id["upperarm01" + e]], wrist, (_rest[_id["lowerarm01" + e]] - _rest[_id["upperarm01" + e]]).length(),
			(_rest[_id["wrist" + e]] - _rest[_id["lowerarm01" + e]]).length(), body * Vector3(side * 0.55, -1.0, 0.1))
		a = a.slerp(two[0], k).normalized()
		f = _by_way_of(f, two[1], body * Vector3.BACK, k)
		thumb = thumb.lerp(body * Vector3(-side * 0.35, 0.0, -1.0), k)
		hand = f.slerp(body * Vector3(-side * 0.10, 1.0, -0.12).normalized(), k)
	if phone > 0.0 and side == _right():
		var k := smoothstep(0.0, 1.0, phone)
		var wrist := bone_local("head") + body * Vector3(side * 0.142, -0.125, 0.000)
		var two := _two_bones(_at[_id["upperarm01" + e]], wrist, (_rest[_id["lowerarm01" + e]] - _rest[_id["upperarm01" + e]]).length(),
			(_rest[_id["wrist" + e]] - _rest[_id["lowerarm01" + e]]).length(), body * Vector3(side * 0.7, -1.0, 0.35))
		a = a.slerp(two[0], k).normalized()
		f = _by_way_of(f, two[1], body * Vector3.BACK, k)
		thumb = thumb.lerp(body * Vector3(side * 0.05, 0.7, -0.7), k)      # the fingers close round it
		hand = f.slerp(body * Vector3(-side * 0.16, 0.70, 0.70).normalized(), k)
	if lie > 0.0:                                                         # they fall open
		var k := smoothstep(0.25, 0.9, lie)
		a = a.slerp(body * (Vector3(0.80, -0.55, 0.10) if i == 0 else Vector3(-0.90, 0.25, 0.05)).normalized(), k)
		f = f.slerp(body * (Vector3(0.45, -0.85, 0.25) if i == 0 else Vector3(-0.35, 0.90, 0.20)).normalized(), k)
	if flat > 0.0 and lie <= 0.0:                                         # on the elbows, one arm after the other
		var k := smoothstep(0.15, 1.0, flat)
		var sh := _at[_id["upperarm01" + e]]
		var pull := sin(TAU * _crawl + PI * (1 - i)) * _crawls
		var there := global_transform * Vector3(side * (0.15 + 0.03 * pull), sh.y + 0.17 + 0.15 * pull, 0.0)
		there.y = steps.pos.y + 0.05 + 0.05 * maxf(cos(TAU * _crawl + PI * (1 - i)), 0.0) * _crawls
		var two := _two_bones(sh, global_transform.affine_inverse() * there, (_rest[_id["lowerarm01" + e]] - _rest[_id["upperarm01" + e]]).length(),
			(_rest[_id["wrist" + e]] - _rest[_id["lowerarm01" + e]]).length(), Vector3(side * 0.75, -0.45, 0.8))
		a = a.slerp(two[0], k).normalized()
		f = f.slerp(two[1], k).normalized()
		thumb = thumb.lerp(Vector3(-side, 0.2, 0.0), k)
		hand = f.slerp(Vector3(-side * 0.25, 1.0, 0.0).normalized(), k)
	if slid > 0.0 and lie <= 0.0:                                         # one hand brakes behind, the other one keeps the balance
		var k := smoothstep(0.0, 1.0, slid)
		var y := _ground_under() - steps.pos.y
		var wrist := Vector3(side * 0.40, y + 0.09, -0.26) if side == _right() else Vector3(side * 0.40, y + 0.50, 0.30)
		var two := _two_bones(_at[_id["upperarm01" + e]], wrist, (_rest[_id["lowerarm01" + e]] - _rest[_id["upperarm01" + e]]).length(),
			(_rest[_id["wrist" + e]] - _rest[_id["lowerarm01" + e]]).length(), Vector3(side * 0.7, 0.1, -1.0))
		a = a.slerp(two[0], k).normalized()
		f = f.slerp(two[1], k).normalized()
		thumb = thumb.lerp(Vector3(-side * 0.6, 0.0, 0.8), k)
	if fight > 0.0 and lie <= 0.0:                                         # fists before the chin, elbows at the ribs
		var k := smoothstep(0.0, 1.0, fight)
		var bob := Vector3(0.0, 0.010 * sin(_t * 5.2 + i), 0.008 * sin(_t * 3.7 + i * 2.0))
		var face := bone_local("head")
		var wrist := face + bob + Vector3(side * lerpf(0.125, 0.075, guard), lerpf(-0.13, -0.005, guard), (0.31 if i == 0 else 0.22) - 0.07 * guard)
		var two := _two_bones(_at[_id["upperarm01" + e]], wrist, (_rest[_id["lowerarm01" + e]] - _rest[_id["upperarm01" + e]]).length(),
			(_rest[_id["wrist" + e]] - _rest[_id["lowerarm01" + e]]).length(), Vector3(side * 0.35, -1.0, 0.0))
		a = a.slerp(two[0], k).normalized()
		f = _by_way_of(f, two[1], body * Vector3.BACK, k)
		thumb = thumb.lerp(Vector3(-side * 0.55, 0.35, -1.0), k)      # knuckles up and out, the palms look at each other
	var goal := reach[i]
	var much := reach_k[i]
	var pushes := push_k > 0.0 and much <= 0.0 and i == (1 if held == null else 0) and push_at.is_finite() and fight < 0.3
	if pushes:
		goal = push_at
		much = push_k
	if held and side != _right() and KvArms.KINDS[held_kind].two > 0.0 and fight > 0.0 and _palm != Vector3.ZERO:
		var there := _palm + _held_dir() * other_hand                       # the left one closes round the same stick
		goal = global_transform * (there - (there - _at[_id["upperarm01" + e]]).normalized() * 0.092)
		much = fight * (1.0 - lie)
	var gun := held != null and KvGuns.is_gun(held_kind)
	var points := Vector3.ZERO                                            # how the hand itself lies on a gun
	var top := Vector3.ZERO
	if gun and (side == _right() or much > 0.0):
		points = _held_dir()
		top = global_basis.inverse() * held_top
		if side == _right() and KvGuns.KINDS[held_kind].has("straight"):      # no handle: the hand comes up from below round the thin of the wood
			points = (points + top.normalized() * 0.80).normalized()
		if side != _right():
			points = (points + points.cross(top).normalized() * lerpf(0.35, 0.75, cups)).normalized()
			top = (0.25 * top - points.cross(top).normalized()).normalized().slerp(top.normalized(), cups)      # open: the thumb on its left side
		top = (top - points * top.dot(points)).normalized()
	if gun and much > 0.0:                                                # said for the palm: the wrist is behind it
		goal -= global_basis * _palm_from_wrist(e, _hand_basis(e, top, points))
	if much > 0.0 and goal != Vector3.INF:
		var k := smoothstep(0.0, 1.0, much)
		var wrist := global_transform.affine_inverse() * goal
		var two := _two_bones(_at[_id["upperarm01" + e]], wrist, (_rest[_id["lowerarm01" + e]] - _rest[_id["upperarm01" + e]]).length(),
			(_rest[_id["wrist" + e]] - _rest[_id["lowerarm01" + e]]).length(), Vector3(side * 0.40, -1.0, 0.0).lerp(Vector3(side * 0.55, -0.35, 1.0), flat) if gun else Vector3(side * 0.9, 0.1, -0.5).lerp(Vector3(side * 0.75, -0.6, -0.2), fight))
		a = a.slerp(two[0], k).normalized()
		f = f.slerp(two[1], k).normalized()
		thumb = thumb.lerp(Vector3(-side, 0.0, 0.25), k)
		hand = f.slerp(Vector3(-side * 0.15, -0.35 - 0.3 * grip, 1.0).normalized(), k * (1.0 - weep) * (1.0 - fight))
		if pushes:                                                        # the palm on the wood, fingers up
			hand = f.slerp(Vector3(-side * 0.10, 1.0, 0.25).normalized(), k)
	if gun:                                                               # the hand points where it points, the thumb is on top
		if points != Vector3.ZERO:
			var all_ := 1.0 if side == _right() else smoothstep(0.0, 0.7, much)
			hand = (hand if hand != Vector3.ZERO else f).slerp(points, all_)
			thumb = thumb.lerp(top, all_)
		else:
			thumb = global_basis.inverse() * held_top
	elif held and (side == _right() or KvArms.KINDS[held_kind].two > 0.0 and fight > 0.5):
		thumb = _held_dir()                                                # the stick goes through the fist, the wrist gives way
		hand = (f - thumb * f.dot(thumb) * 0.75).normalized()
	_aim_arm(e, a, f, thumb, hand if hand != Vector3.ZERO else f)


## Puts a thing in the right hand, "" = empty.
var looks := {}                          ## gun → the look it has in these hands (KvGunLook)

func _dressed(kind: String, x: int) -> Node3D:
	var n := KvArms.make(kind, x)
	if looks.has(kind) and n is KvGunShape:
		KvGunLook.dress(n, looks[kind])
	return n


## The Living gun in these hands, or null.
func living() -> KvLiving:
	var g := held as KvGunShape
	return g.living if g else null


func hold(kind: String, x := 0) -> void:
	if held:
		held.queue_free()
	held = null
	held_kind = kind
	held_way = Vector3.ZERO
	held_top = Vector3.UP
	held_true = 0.0
	held_at = Vector3.INF
	if kind != "":
		held = _dressed(kind, x)
		held.top_level = true
		add_child(held)


## What hangs on the strap over the back, one to the left, one to the right. "" = none. Everybody can see it.
func sling(i: int, kind: String, x := 0) -> void:
	if is_instance_valid(_slung[i]):
		_slung[i].queue_free()
	_slung[i] = null
	_sling_what[i] = [kind, x]
	if kind == "":
		return
	var up := Vector3(0.50 if i == 0 else -0.50, 0.86, 0.0).normalized()
	var out := Vector3(0, 0, -1)
	var n := _dressed(kind, x)
	if worn and worn.pack:                                                  # it stands in the side pocket, beside the blanket, and goes with the pack
		var side := 1.0 if i == 0 else -1.0
		var high := Vector3(side * 0.05, 1.0, -0.02).normalized()
		var top := Vector3(side, 0, 1).slide(high).normalized()           # half to the side: its flat side is seen from behind, the magazine lies free of the sack and of the arms
		n.transform = Transform3D(Basis(high.cross(top), high, top), KvPack.POCKET * Vector3(side, 1, 1) + high * float(KvArms.BACK.get(kind, 0.1)))
		worn.pack.guns.add_child(n)
		_slung[i] = n
		return
	var hook := BoneAttachment3D.new()
	hook.bone_name = "spine02"
	skeleton.add_child(hook)
	_slung[i] = hook
	var mid := back_at(0.27) + out * ((0.055 if worn == null else 0.085) + 0.055 * i)
	n.transform = skeleton.get_bone_global_rest(skeleton.find_bone("spine02")).affine_inverse() * Transform3D(Basis(out, up, out.cross(up)), mid - up * (KvArms.LONG[kind] - KvArms.BACK.get(kind, 0.1)) / 2.0)
	hook.add_child(n)


var _slings: Array[KvBounce] = [KvBounce.new(2.5, 0.13, 0.050), KvBounce.new(2.8, 0.13, 0.050)]

var _hairs: Array[ShaderMaterial] = []
var _hairs_of := ""
var _hair_spring := KvBounce.new(2.6, 0.16, 0.040)

func _hair_goes(dt: float) -> void:
	if _hairs_of != who or _hairs.is_empty():
		_hairs_of = who
		_hairs = hair()
		for m in _hairs:
			m.set_shader_parameter("hangs", _rest[_id["eye_L"]].y - 0.02)
	var j := global_basis.inverse() * _hair_spring.step(dt, bone_at("head")) * loose_k
	j.z = minf(j.z, 0.006)                                                    # never into the neck
	var back := head_back()                  # what hangs is said of the resting head: without this all the hair of who bends down "hung", and slid off sideways (D-2011)
	for m in _hairs:
		m.set_shader_parameter("head_back", back)
		m.set_shader_parameter("jig", j)


## Guns on their straps lag behind, lift at the top of a step and knock back.
func _swing_slung(dt: float) -> void:
	for i in 2:
		if worn and worn.pack or not is_instance_valid(_slung[i]) or _slung[i].get_child_count() == 0:
			continue
		var n: Node3D = _slung[i].get_child(0)
		if not n.has_meta("calm"):
			n.set_meta("calm", n.transform)
		var calm: Transform3D = n.get_meta("calm")
		if loose_k <= 0.0:
			n.transform = calm
			continue
		var o: Vector3 = (_slung[i].global_basis.inverse() * _slings[i].step(dt, bone_at("spine02"))) * loose_k
		o.z = minf(o.z, 0.006)                                              # never into the back
		var mid := calm.origin + calm.basis.y * 0.3
		var swing := Basis(Vector3.BACK, -o.x * 2.6) * Basis(Vector3.RIGHT, -o.z * 2.2)
		n.transform = Transform3D(swing * calm.basis, mid + swing * (calm.origin - mid) + o)


## Where the thing points, in the body's own space: as somebody wants it, else forward and a little down beside the leg.
func _held_dir() -> Vector3:
	return (global_basis.inverse() * held_way).normalized() if held_way != Vector3.ZERO else Vector3(_right() * 0.10, -0.42 - 0.10 * _run, 0.90).normalized()


## m that the body is lower than it stands on the flat, going down stairs: the treads under the feet are lower than what the
## player stands on. What is carried goes down with it (D-2011).
func sunk_on_stairs() -> float:
	return minf(_hips_y - steps.pos.y - hip_height, 0.0) * smoothstep(0.0, 1.0, steps.on_stairs)


## The same for whoever crouches: what stands still before the chest goes down with it (D-2014).
func sunk_low() -> float:
	return minf(_hips_y - steps.pos.y - hip_height, 0.0) * smoothstep(0.0, 1.0, maxf(steps.on_stairs, crouch)) * (1.0 - flat)


## −1…1: how far the right arm is ahead while one crawls, and 0…1, how much one crawls.
func crawls() -> Vector2:
	return Vector2(sin(TAU * _crawl) * _crawls, _crawls)


## A bone's place in the body's own space.
func bone_local(bone: String) -> Vector3:
	return _at[_id[bone]]


## Where a handset is while `phone` holds it: from the right ear towards the mouth.
func at_ear() -> Transform3D:
	var side := _right()
	var ear := bone_local("head") + Vector3(side * 0.098, 0.050, 0.020)
	var mouth := bone_local("head") + Vector3(side * 0.050, -0.055, 0.130)
	var x := (mouth - ear).normalized()
	var y := Vector3(side, 0.0, 0.25)                    # its bow away from the cheek
	y = (y - x * y.dot(x)).normalized()
	return global_transform * Transform3D(Basis(x, y, x.cross(y)), (ear + mouth) * 0.5 + y * 0.012)


## Which `side` value is the right arm (the model's right is −x).
func _right() -> float:
	return signf(_rest[_id["shoulder01_R"]].x)


## Directions of upper arm and forearm so that the wrist gets to `to`. `elbow` is where the elbow points.
static func _two_bones(from: Vector3, to: Vector3, l1: float, l2: float, elbow: Vector3) -> Array:
	var gap := to - from
	var d := clampf(gap.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.005)
	var way := gap.normalized()
	var off := (elbow - way * elbow.dot(way)).normalized()
	var c := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var up := (way * c + off * sqrt(1.0 - c * c)).normalized()
	return [up, (way * d - up * l1).normalized()]


## From one direction to nearly the opposite one, over a third: the forearm goes round the front, not through the body.
static func _by_way_of(from: Vector3, to: Vector3, over: Vector3, k: float) -> Vector3:
	return from.slerp(over, k).slerp(over.slerp(to, k), k).normalized()


func _hand_basis(e: String, thumb: Vector3, along_hand: Vector3) -> Basis:
	var rt := _rest[_id["finger2-1" + e]] - _rest[_id["finger5-1" + e]]
	return (_frame(along_hand, thumb) * _frame(_rest[_id["wrist" + e]] - _rest[_id["lowerarm01" + e]], rt).inverse()).orthonormalized()


## m from the shoulder to the wrist, stretched.
func arm_long() -> float:
	return (_rest[_id["lowerarm01_L"]] - _rest[_id["upperarm01_L"]]).length() + (_rest[_id["wrist_L"]] - _rest[_id["lowerarm01_L"]]).length()


## From the wrist to the middle of what this hand closes round.
func _palm_from_wrist(e: String, hand: Basis) -> Vector3:
	var along := (_rest[_id["finger3-1" + e]] - _rest[_id["wrist" + e]]).normalized()
	var rt := _rest[_id["finger2-1" + e]] - _rest[_id["finger5-1" + e]]
	var across := (rt - along * rt.dot(along)).normalized()
	return hand * (along * 0.088 + along.rotated(across, (-1.0 if e == "_L" else 1.0) * PI / 2.0) * 0.030)


## Upper arm and forearm along two directions; `thumb` is where the thumb's side of the hand points.
func _aim_arm(e: String, dir: Vector3, fore: Vector3, thumb: Vector3, along_hand: Vector3) -> void:
	var rs := _rest[_id["upperarm01" + e]]
	var re := _rest[_id["lowerarm01" + e]]
	var rw := _rest[_id["wrist" + e]]
	var hinge := (re - rs).cross(rw - re)
	var upper := _frame(dir, dir.cross(fore)) * _frame(re - rs, hinge).inverse()
	_put("upperarm01" + e, upper)
	_put("upperarm02" + e, upper)
	var lower := _frame(fore, dir.cross(fore)) * _frame(rw - re, hinge).inverse()
	lower = lower.orthonormalized()
	_put("lowerarm01" + e, lower)
	var rt := _rest[_id["finger2-1" + e]] - _rest[_id["finger5-1" + e]]
	var hand := _hand_basis(e, thumb, along_hand)
	var turn := (hand * lower.inverse()).get_rotation_quaternion()      # the forearm twists with the hand, it doesn't bend: the wrist stays where it was sent
	var along_it := (fore.normalized() * Vector3(turn.x, turn.y, turn.z).dot(fore.normalized()))
	var twist_ := Quaternion(along_it.x, along_it.y, along_it.z, turn.w)
	if twist_.length_squared() > 0.0001:
		_put("lowerarm02" + e, Basis(Quaternion.IDENTITY.slerp(twist_.normalized(), 0.6)) * lower)
	else:
		_put("lowerarm02" + e, lower)
	_put("wrist" + e, hand)
	# fingers hang a little curled, the small one most
	var along := (_rest[_id["finger3-1" + e]] - rw).normalized()
	var across := (rt - along * rt.dot(along)).normalized()
	var s := 1.0 if e == "_L" else -1.0
	var fist := smoothstep(0.0, 0.6, fight * (1.0 - lie))
	if recorded:                           # runners close their hands loosely
		fist = maxf(fist, 0.62 * _run * (1.0 - lie) * (1.0 - reach_k[0 if e == "_L" else 1]))
	var palm := along.rotated(across, -s * PI / 2.0)
	if s * _rest[_id["shoulder01_L"]].x * _right() > 0.0:
		_palm = _at[_id["wrist" + e]] + hand * (along * 0.088 + palm * 0.030)
		if held:
			fist = maxf(fist, 1.0 - lie)
	for f in range(1, 6):
		var b := hand
		if f > 1:                          # the resting hand of the model is spread: bring the fingers together
			var own := _rest[_id["finger%d-2%s" % [f, e]]] - _rest[_id["finger%d-1%s" % [f, e]]]
			var mid := _rest[_id["finger3-2" + e]] - _rest[_id["finger3-1" + e]]
			b = hand * Basis(Quaternion(own.normalized(), own.normalized().slerp(mid.normalized(), 0.75)))
		else:                              # the thumb rests against the first finger
			var own := (_rest[_id["finger1-3" + e]] - _rest[_id["finger1-1" + e]]).normalized()
			b = hand * Basis(Quaternion(own, own.slerp(along, 0.45)))
		for j in range(1, 4):
			var c := (0.10 + 0.045 * f) * (1.0 if j == 1 else 1.4) * (1.0 + 2.6 * _run + 1.2 * cold) if f > 1 else 0.10
			if hush > 0.0 and s * _rest[_id["shoulder01_L"]].x * _right() > 0.0:
				c = lerpf(c, 0.04 if f == 2 else 1.35 if f > 2 else 0.35, smoothstep(0.0, 1.0, hush))      # one finger straight
			if phone > 0.0 and f > 1 and s * _rest[_id["shoulder01_L"]].x * _right() > 0.0:
				c = lerpf(c, 0.62, smoothstep(0.0, 1.0, phone))
			if reach_k[0 if e == "_L" else 1] > 0.0 and f > 1:
				c = lerpf(c, lerpf(0.06, 1.25, grip), reach_k[0 if e == "_L" else 1] * (1.0 - fist))
			b = b * Basis(across, -s * c)
			if fist > 0.0:                    # a real fist: four fingers rolled in side by side, the thumb across them
				var bone := _rest[_id["finger%d-%d%s" % [f, mini(j + 1, 3), e]]] - _rest[_id["finger%d-%d%s" % [f, mini(j, 2), e]]]
				var to: Vector3
				if f == 1:
					to = [along * 0.85 + palm * 0.60 + across * 0.05, along * 0.45 + palm * 0.45 - across * 0.75, along * 0.05 - across + palm * 0.05][j - 1]
				else:
					to = along.rotated(across, -s * ([1.40, 3.05, 4.10][j - 1] + 0.04 * (f - 2)))
				var shut := hand * Basis(Quaternion(bone.normalized(), to.normalized()))
				_put("finger%d-%d%s" % [f, j, e], b.orthonormalized().slerp(shut.orthonormalized(), fist))
				continue
			_put("finger%d-%d%s" % [f, j, e], b)


## A turn whose y axis lies against `dir` and whose x axis is as near as possible to `side`.
static func _frame(dir: Vector3, side: Vector3) -> Basis:
	var y := -dir.normalized()
	var x := (side - y * side.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


func _put(bone: String, turn: Basis) -> void:
	var i: int = _id[bone]
	_turn[i] = turn.orthonormalized()
	_place(bone)


func _place(bone: String) -> Vector3:
	var i: int = _id[bone]
	var p := _parent[i]
	if p >= 0:
		_at[i] = _at[p] + _turn[p] * (_rest[i] - _rest[p])
	return _at[i]


## Where a bone is now, in the world.
func bone_at(bone: String) -> Vector3:
	return global_transform * _at[_id[bone]]


# ---------------------------------------------------------------- the face

func _mind(dt: float) -> void:
	_look_in -= dt
	if look_at_point.is_finite():
		var d := global_transform.affine_inverse() * look_at_point - _at[_id["head"]]
		_look_to = Vector2(clampf(atan2(d.x, d.z), -1.1, 1.1), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.5))
	elif _look_in <= 0.0:
		_look_in = _rng.randf_range(1.6, 5.0)
		_look_to = Vector2(_rng.randf_range(-0.45, 0.45), _rng.randf_range(-0.12, 0.10)) if _rng.randf() < 0.6 and steps.speed < 3.0 else Vector2.ZERO
	_look = _look.lerp(_look_to * 0.8, 1.0 - exp(-5.0 * dt))
	_eye_in -= dt
	if _eye_in <= 0.0:                                                     # eyes jump every 200–800 ms, and go first
		_eye_in = _rng.randf_range(0.2, 0.8)
		_eye = (_look_to - _look).limit_length(0.4) + Vector2(_rng.randf_range(-0.04, 0.04), _rng.randf_range(-0.02, 0.02))
	_blink_in -= dt
	if _blink_in <= 0.0:
		_blink_in = _rng.randf_range(2.0, 5.5)
		_blink = 1.0
	_blink = move_toward(_blink, 0.0, dt * 7.0)
	if asleep > 0.0:
		_blink = lerpf(_blink, 0.5, smoothstep(0.1, 0.4, asleep))      # shut
		_look_to *= 1.0 - asleep
	_pain = move_toward(_pain, 0.0, dt / 1.3)
	strain = move_toward(strain, 0.0, dt / 0.45)
	var face := feelings(_t)
	face.blink = maxf(face.blink, sin(_blink * PI))
	_teeth.visible = face.mouth_open > 0.06 and not from_eyes
	for m in _faces:
		for s: String in face:
			_shape(m, s, face[s])


## What the face shows (D-1829): pain, effort, no breath, cold, rain in the eyes, a fight. A pure sum of what the body goes through.
func feelings(t: float) -> Dictionary:
	var gone := smoothstep(0.35, 0.9, lie)                       # knocked out: everything slack, the eyes shut
	var awake := 1.0 - gone
	var pant := clampf(maxf(0.45 * _run, smoothstep(0.25, 0.85, out_of_breath)), 0.0, 1.0)
	var gasp := pant * (0.30 + 0.24 * sin(t * lerpf(3.7, 6.4, pant)))
	var teeth := smoothstep(0.45, 0.9, cold) * 0.10 * maxf(sin(t * 41.0), 0.0)
	var wet_eyes := rain * 0.22 * smoothstep(0.2, 0.9, _wet)
	return {"blink": maxf(maxf(0.12, wet_eyes), maxf(0.70 * smoothstep(0.45, 1.0, _pain), 0.95 * gone)),
		"wince": awake * clampf(0.35 * cold + 0.95 * _pain + 0.55 * strain + 0.28 * fight + 0.20 * out_of_breath + 0.5 * wet_eyes, 0.0, 1.0),
		"mouth_open": clampf(awake * (gasp + 0.55 * strain + 0.60 * smoothstep(0.2, 0.7, _pain) + teeth) + 0.16 * gone, 0.0, 0.85),
		"brow_up": awake * clampf(0.75 * hands_up - _pain, 0.0, 1.0)}


func _shape(m: MeshInstance3D, shape: String, w: float) -> void:
	var i := m.find_blend_shape_by_name(shape)
	if i >= 0:
		m.set_blend_shape_value(i, w)


func _material(part: String) -> Material:
	var w: Dictionary = WEAR[who]
	if part.begins_with("eyes"):
		var e := ShaderMaterial.new()
		e.shader = EyeShader
		e.set_shader_parameter("albedo_tex", load(DIR + "eyes.jpg"))
		e.set_shader_parameter("iris", w.get("iris", Color(0.16, 0.075, 0.035)))
		return e
	if part.begins_with("shoes"):
		var o := StandardMaterial3D.new()
		o.albedo_texture = load(DIR + "shoes_shoes02.jpg")
		o.albedo_color = Color(0.62, 0.52, 0.44)
		o.roughness = 0.6
		return o
	var m := ShaderMaterial.new()
	if part.begins_with("body"):
		m.shader = SkinShader
		m.set_shader_parameter("albedo_tex", load(DIR + who + "_skin.jpg"))
		m.set_shader_parameter("face_tex", load(DIR + who + "_face.jpg"))
		m.set_shader_parameter("tone", w.tone)
	elif part.begins_with("cloth"):
		m.shader = ClothShader
		m.set_shader_parameter("folds", load(DIR + str(w.get("cloth", "male_casualsuit03")) + ".jpg"))
		var bumps := DIR + str(w.get("cloth", "male_casualsuit03")) + "_nor.jpg"
		if ResourceLoader.exists(bumps):
			m.set_shader_parameter("bumps", load(bumps))
		m.set_shader_parameter("top", w.shirt)
		m.set_shader_parameter("bottom", w.trousers)
		if w.has("thigh"):
			m.set_shader_parameter("thigh", w.thigh)
			_kurta = m
	else:
		m.shader = BrowShader if part.begins_with("brows") or (close_up and part.begins_with("beard")) else HairShader
		var own := part.begins_with("brows") or part.begins_with("beard") or part.begins_with("edge")      # grown by us (kv_face.py)
		m.set_shader_parameter("strands", load(DIR + ("tufts" if own else str(w[part.get_slice("_", 0)])) + ".png"))
		m.set_shader_parameter("grown", own)
		# Hair turns grey first, brows later, lashes never.
		var dark := Color(0.13, 0.10, 0.085)
		m.set_shader_parameter("lively", 0.2 if own else 0.45 if part.begins_with("hair") and str(w.hair).begins_with("hair_short") else 0.12)
		m.set_shader_parameter("dye", w.dye if part.begins_with("hair") or part.begins_with("edge") else w.get("beard", w.dye) if part.begins_with("beard") else (w.dye as Color).lerp(dark, 0.6 if part.begins_with("brows") else 1.0) * (0.62 if part.begins_with("brows") else 1.0))
		m.set_shader_parameter("cut", 0.42 if part.begins_with("hair") else 0.30)
	_mats.append(m)
	return m


## Rain on skin, hair and cloth, 0 dry … 1 soaked.
func set_wet(share: float) -> void:
	_wet = clampf(share, 0.0, 1.0)
	for m in _mats:
		m.set_shader_parameter("wet", clampf(share, 0.0, 1.0))
