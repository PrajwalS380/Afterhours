class_name ViewModel
extends Node3D
## First-person gun and hands (realism pass, D-1212). Shown on the local camera whenever the view is first person
## (FPP, or aiming down sights from TPP) and a gun is out. It is the same part-built gun the body holds
## (GunLook, with its attachments), held in the player's own hands and sleeves (RealHands; gloves on Low).
##   hip  — the gun low and to the right, angled a little in;
##   ADS  — the gun's real sight line on the eye: the iron sights' post in the notch, the red dot's lit dot in its
##          window, a scope's reticle in its eyepiece (with the dark ring round it);
##   life — it lags behind fast turns, bobs with each step, kicks back and up on every shot, dips and rolls while
##          reloading, drops away while sprinting and comes up when a gun is drawn.
## Built at 0.35 scale and that much nearer the eye, so it looks the same size but sits inside the player's own
## capsule and doesn't poke through walls. Looks only: aim, spread and recoil rules don't read it (T-19).

const SCALE := 0.35
const LAYER := 11                    ## render layer of the first-person gun (its own fill light reaches only this layer)
## Where the sight point sits at the hip (camera space, metres at full scale), and how the gun is angled.
const HIP := Vector3(0.12, -0.115, -0.44)
const HIP_ROT := Vector3(0.02, 0.015, -0.06)
const RELIEF := 0.2                  ## eye to the rear sight / dot window when aiming
const SCOPE_RELIEF := 0.16           ## eye to a scope's eyepiece

## The eye line through each gun's own sights (gun frame, P(f, y)): the iron sights or built-in optic.
const SIGHTS := {
	"kestrel_ar": [0.005, 0.09], "mamba": [0.093, 0.092], "vesper9": [0.01, 0.047],
	"breaker": [0.0, 0.043], "longshot": [-0.05, 0.08], "volt_t2": [0.03, 0.05],
}
const SCOPED := {"longshot": true}   ## guns whose own sight is a scope

var body: PlayerBody
var camera: Camera3D
var shown := false

var _gun: GunLook
var _gun_id := ""
var _atts := {}
var _hands: Node3D
var _dressed: StandInHuman           ## whose skin and sleeves the hands wear (rebuilt when the look changes)
var _dot: MeshInstance3D            ## the red dot's lit dot (unshaded, so it glows at night)
var _reticle: Node3D                 ## a scope's crosshair and the dark ring round the eyepiece
var _sight := Vector3.ZERO           ## the eye line point now in use (gun frame)
var _scope := false
var _relief := RELIEF

var _kick := 0.0
var _kick_v := 0.0
var _raise := 0.0                    ## 0 = just drawn (low), 1 = up
var _bob := 0.0
var _sway := Vector2.ZERO
var _last_basis := Basis()
var _reload := 0.0
var _sprint := 0.0


func _ready() -> void:
	_last_basis = global_basis


func attach(to_body: PlayerBody, cam: Camera3D) -> void:
	body = to_body
	camera = cam
	if body and not body.fired.is_connected(_on_fired):
		body.fired.connect(_on_fired)
	if body and body.human and MatchPerson.usable():
		RealHands.warm(body.human)


func _on_fired(_o: Vector3, _d: Vector3, _id: String) -> void:
	_kick_v += 30.0


## True when the hands should show a gun: first person, a gun out, on foot and free.
func wants_gun(first_person: bool) -> bool:
	if not first_person or body == null or body.current_weapon() == null or body.current_weapon().data == null:
		return false
	return (body.using_med == "" and not body.helping() and body.climb_kind() == "" and body.vehicle == null and not body.swimming and not body.cuffed
		and not body.surrendered and body.stun_left <= 0.0 and body.vitals.life == Vitals.Life.ALIVE)


func update(first_person: bool, delta: float) -> void:
	shown = wants_gun(first_person)
	_first_aid(first_person)
	_climb(first_person)
	visible = shown or _care != null or _climbing != null
	if _gun:
		_gun.visible = shown
	if not shown:
		if _reticle:
			_reticle.visible = false
		_raise = 0.0
		return
	var w := body.current_weapon()
	if w.data.id != _gun_id or _dressed != body.human:
		_build(w.data.id)
		_raise = 0.0
	if w.attachments != _atts:
		_atts = w.attachments.duplicate()
		_gun.set_attachments(_atts)
		_style(_gun)
		_pick_sight()
	_animate(delta, w)


var _care: CareHands                 ## the hands at work while a med is used (D-1610)


func _first_aid(first_person: bool) -> void:
	var kind := body.using_med if first_person and body and body.human and body.vehicle == null and MatchPerson.usable() \
		and body.vitals.life == Vitals.Life.ALIVE else ""
	if _care and _care.kind != kind:
		_care.queue_free()
		_care = null
	if kind == "":
		return
	if _care == null:
		_fill()
		_care = CareHands.build(kind, body.human)
		add_child(_care)
		_style(_care)
		scale = Vector3.ONE * SCALE
		position = Vector3.ZERO
	_care.pose(body.med_progress())


var _climbing: ClimbHands            ## the hands on a ledge or a ladder (D-1612)


func _climb(first_person: bool) -> void:
	var kind: String = body.human.climb.get("kind", "") if first_person and body and body.human and MatchPerson.usable() else ""
	if _climbing and _climbing.kind != kind:
		_climbing.queue_free()
		_climbing = null
	if kind == "":
		return
	if _climbing == null:
		_fill()
		_climbing = ClimbHands.build(kind, body.human)
		add_child(_climbing)
		_style(_climbing)
		scale = Vector3.ONE * SCALE
		position = Vector3.ZERO
	_climbing.pose(camera.global_transform, body.get_global_transform_interpolated().origin, body.human.climb)


## The left arm through a throw, `u` 0 … 1 (the grenade leaves at once, so it starts with the arm coming over): from up
## beside the head, out ahead, then down across and away. Camera space.
static func throw_path(u: float) -> Vector3:
	var a := Vector3(-0.2, 0.14, -0.3)
	var b := Vector3(-0.05, 0.06, -0.62)
	var c := Vector3(0.02, -0.5, -0.42)
	return a.lerp(b, smoothstep(0.0, 0.28, u)) if u < 0.28 else b.lerp(c, smoothstep(0.28, 1.0, u))


func _build(id: String) -> void:
	_gun_id = id
	_dressed = body.human
	for c in get_children():
		if c.name != "Fill" and c != _care and c != _climbing:
			c.queue_free()
	_gun = GunLook.build(id, true)
	add_child(_gun)
	_gun.set_attachments(_atts)
	# the player's own hands and sleeves (D-1607); moulded gloves on the Low tier
	_hands = RealHands.build(id, body.human) if MatchPerson.usable() and body.human else ViewHands.build(id)
	_gun.add_child(_hands)
	_dot = MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 0.0009
	dm.height = 0.0018
	dm.radial_segments = 8
	dm.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.12, 0.08)
	dm.material = mat
	_dot.mesh = dm
	_gun.add_child(_dot)
	_reticle = _make_reticle()
	add_child(_reticle)                   # not under the gun: it stays when the gun hides behind the scope view
	_style(_gun)
	_pick_sight()
	_fill()


func _fill() -> void:
	if get_node_or_null("Fill") == null:
		# a soft light near the eye, lighting only the hands' gun, so it reads at night as in any shooter
		var l := OmniLight3D.new()
		l.name = "Fill"
		l.light_cull_mask = 1 << (LAYER - 1)
		l.omni_range = 1.2
		l.light_energy = 0.28
		# flat over its range (D-1302): the view model is built at 0.35 scale, so its hands sit ~10 cm from this light,
		# and the usual 1/distance fall-off made it ~10x too bright there: dark gloves and sleeves came out pale grey
		l.omni_attenuation = 0.0
		l.light_color = Color(0.85, 0.88, 1.0)
		l.shadow_enabled = false
		l.position = Vector3(-0.08, 0.12, 0.05)
		add_child(l)


## Close to the eye: no shadows, never culled by distance.
func _style(n: Node) -> void:
	for m in n.find_children("*", "GeometryInstance3D", true, false):
		var g := m as GeometryInstance3D
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.visibility_range_end = 0.0
		g.extra_cull_margin = 0.5
		g.layers = 1 << (LAYER - 1)
		g.lod_bias = 8.0                   # tiny and close: always the full-detail version


## Which sight the eye looks through: a fitted optic, else the gun's own.
func _pick_sight() -> void:
	var own: Array = SIGHTS.get(_gun_id, [0.0, 0.06])
	_sight = GunLook.P(own[0], own[1])
	_scope = SCOPED.has(_gun_id)
	var optic := str(_atts.get("optic", ""))
	var m: Dictionary = GunLook.MOUNTS.get(_gun_id, {})
	var has_dot := _gun_id == "mamba"
	if optic != "" and m.has("optic") and _gun.attachments_shown().has("optic"):
		var at: Array = m.optic
		var o := GunLook.optic_eye(optic)
		_sight = GunLook.P(at[0], at[1]) + o
		_scope = optic != "optic_reddot"
		has_dot = optic == "optic_reddot"
	_relief = SCOPE_RELIEF if _scope else RELIEF
	_dot.visible = has_dot
	_dot.position = _sight + GunLook.P(0.012, 0.0)
	_reticle.visible = _scope


## A crosshair with a thicker lower post, and a black ring out to the screen edge round the eyepiece.
func _make_reticle() -> Node3D:
	var n := Node3D.new()
	n.name = "Reticle"
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.0, 0.0, 0.0)
	var lines := [[Vector3(0, 0, 0), Vector3(0.03, 0.00012, 0.0001)], [Vector3(0, 0, 0), Vector3(0.00012, 0.03, 0.0001)],
		[Vector3(0, -0.009, 0), Vector3(0.0005, 0.012, 0.0001)]]
	for l: Array in lines:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = l[1]
		b.material = mat
		mi.mesh = b
		mi.position = l[0]
		n.add_child(mi)
	var ring := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r0 := 0.018
	var r1 := 0.3
	for i in 48:
		var a0 := TAU * i / 48.0
		var a1 := TAU * (i + 1) / 48.0
		var p := [Vector3(cos(a0) * r0, sin(a0) * r0, 0), Vector3(cos(a0) * r1, sin(a0) * r1, 0),
			Vector3(cos(a1) * r1, sin(a1) * r1, 0), Vector3(cos(a1) * r0, sin(a1) * r0, 0)]
		for idx: int in [0, 2, 1, 0, 3, 2]:
			st.add_vertex(p[idx])
	ring.mesh = st.commit()
	var rm := mat.duplicate() as StandardMaterial3D
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = rm
	n.add_child(ring)
	return n


## D-1609: the reload, by how far through it is (0 … 1). The support hand leaves the fore-end, draws the magazine down out
## of sight, brings a full one back and seats it with a knock; then the bolt goes home as the hand returns. A shotgun is
## fed shell by shell. Returns {hand: 0 on the fore-end … 1 on the magazine, off: how far the magazine is from its well,
## mag: is it to be seen, jolt: the gun knocked}.
static func reload_step(u: float, shells: bool) -> Dictionary:
	var away := Vector3(-0.1, -0.36, 0.1)
	if u <= 0.0 or u >= 1.0:
		return {"hand": 0.0, "off": Vector3.ZERO, "mag": not shells, "jolt": 0.0}
	if shells:
		var each := clampf((u - 0.06) / 0.8, 0.0, 0.999) * 4.0
		var c := fmod(each, 1.0)
		var near := smoothstep(0.1, 0.6, c) - smoothstep(0.82, 1.0, c) if u < 0.86 else 0.0
		return {"hand": smoothstep(0.0, 0.08, u) - smoothstep(0.86, 0.95, u), "off": away * 0.6 * (1.0 - near), "mag": c > 0.05 and c < 0.78 and u < 0.86,
			"jolt": _bump(c, 0.78, 0.1) * 0.5 * (1.0 if u < 0.86 else 0.0) + _bump(u, 0.96, 0.04)}
	var out := smoothstep(0.17, 0.32, u) - smoothstep(0.46, 0.63, u) * 0.9 - smoothstep(0.65, 0.69, u) * 0.1
	return {"hand": smoothstep(0.02, 0.13, u) - smoothstep(0.73, 0.86, u), "off": away * out, "mag": true,
		"jolt": _bump(u, 0.18, 0.04) * 0.5 + _bump(u, 0.69, 0.05) + _bump(u, 0.9, 0.04) * 1.2}


static func _bump(u: float, at: float, width: float) -> float:
	return maxf(0.0, 1.0 - absf(u - at) / width)


func _reload_step(w: WeaponState) -> Dictionary:
	var u := 1.0 - w.reload_left / maxf(w.data.reload_time, 0.01) if w.is_reloading() else 0.0
	var step := reload_step(u, _gun_id == "breaker")
	if _gun.mag == null:
		return step
	_gun.mag.visible = step.mag
	_gun.mag.position = step.off
	var hands := _hands as RealHands
	if hands:
		var m: Array = GunLook.MAG_AT.get(_gun_id, [0.1, -0.12])
		var at := hands.support_at.lerp(GunLook.P(m[0], m[1]) + (step.off as Vector3), step.hand)
		var loading: bool = step.hand > 0.5
		hands.support.visible = not loading
		hands.loader.visible = loading
		hands.support.position = at
		hands.loader.position = at
	return step


func _animate(delta: float, w: WeaponState) -> void:
	var ads := clampf(body.ads_amount, 0.0, 1.0)
	var e := ads * ads * (3.0 - 2.0 * ads)           # eased
	_raise = minf(1.0, _raise + delta * 3.5)
	_reload = move_toward(_reload, 1.0 if w.is_reloading() else 0.0, delta * 5.0)
	_sprint = move_toward(_sprint, 1.0 if body.is_sprinting else 0.0, delta * 4.0)
	# recoil: a spring, kicked by each shot
	_kick_v += (-_kick * 300.0 - _kick_v * 20.0) * delta
	_kick += _kick_v * delta
	_kick = clampf(_kick, -0.3, 1.5)
	# sway: the gun lags behind turns
	var b := global_basis
	var f0 := -_last_basis.z
	var f1 := -b.z
	var turn_yaw := f0.cross(f1).y                   # > 0 turning left
	var turn_pitch := f1.y - f0.y                    # > 0 looking up
	_last_basis = b
	_sway = _sway.lerp(Vector2(clampf(-turn_yaw * 2.5, -0.06, 0.06), clampf(-turn_pitch * 2.5, -0.05, 0.05)),
		clampf(delta * 12.0, 0.0, 1.0))
	_sway = _sway.lerp(Vector2.ZERO, clampf(delta * 6.0, 0.0, 1.0))
	# bob: with each step
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	_bob += delta * speed * 2.1
	var bob_amt := clampf(speed / 5.0, 0.0, 1.0) * lerpf(1.0, 0.12, e)
	var bob := Vector3(sin(_bob) * 0.008, -absf(cos(_bob)) * 0.01, 0.0) * bob_amt
	# where the sight point goes, and how the gun is turned
	var eye := Vector3(0.0, 0.0, -_relief)
	var p := HIP.lerp(eye, e) + bob
	var rot := HIP_ROT.lerp(Vector3.ZERO, e)
	rot += Vector3(_sway.y, _sway.x, _sway.x * 0.6) * lerpf(1.0, 0.3, e)
	p += Vector3(-_sway.x * 0.1, _sway.y * 0.1, 0.0) * lerpf(1.0, 0.3, e)
	rot.x += _kick * lerpf(0.06, 0.025, e)
	p.z += _kick * lerpf(0.035, 0.022, e)
	var step := _reload_step(w)
	rot.x += float(step.jolt) * 0.09
	p += Vector3(0, 0.012, 0.018) * float(step.jolt)
	# reload: up and rolled so its magazine well faces you; sprint: down and turned in; drawing: up from below
	rot += Vector3(0.22, 0.12, -0.42) * _reload + Vector3(-0.45, 0.65, 0.25) * _sprint
	p += Vector3(-0.05, 0.02, -0.02) * _reload + Vector3(-0.06, -0.08, 0.06) * _sprint
	p.y -= (1.0 - _raise) * (1.0 - _raise) * 0.25
	var basis := Basis.from_euler(rot)
	var origin := p - basis * _sight
	_gun.transform = Transform3D(basis, origin)
	_throw()
	scale = Vector3.ONE * SCALE
	position = Vector3.ZERO
	var through := _scope and ads > 0.85
	_reticle.visible = through
	_reticle.transform = _gun.transform * Transform3D(Basis(), _sight + GunLook.P(-0.001, 0.0))
	_gun.visible = not through            # fully aimed through a scope: only the scope's view (ring + reticle)


## While a grenade is thrown the left arm leaves the gun and comes over (D-1612).
func _throw() -> void:
	var h := _hands as RealHands
	if h == null:
		return
	var u := body.throw_progress()
	h.thrower.visible = u > 0.0
	if u <= 0.0:
		return
	h.support.visible = false
	h.loader.visible = false
	h.thrower.global_transform = global_transform * Transform3D(Basis(Vector3.RIGHT, lerpf(0.7, -0.5, u)), throw_path(u))
