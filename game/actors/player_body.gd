class_name PlayerBody
extends CharacterBody3D
## A player's body in the world — used for the local player, bots and (later) remote players.
## apply_command() is THE gameplay rule (T-19): movement, weapons and reviving all happen here from an
## InputCommand, so offline play, bots and the authoritative server behave identically.
## Health and the downed state live in `vitals` (CBT-004/005).

const Tuning := preload("res://game/sim/movement_tuning.gd")

enum Stance { STAND, CROUCH, PRONE }

const WORLD_LAYER := 1
const PLAYER_LAYER := 2
const OWN_BODY_RENDER_LAYER := 2   ## hidden from the first-person camera
const REVIVE_RANGE := 1.8          ## m between reviver and downed teammate
const HUMAN_RANGE := 40.0          ## m: closer than this you see the animated stand-in person, further the capsule

## Every bullet this body fires: where it went and what it hit (effects, hit markers, DPS readout).
signal shot_fired(result: Dictionary)
## The trigger was pulled (once per shot, at the muzzle, not when the bullet lands): muzzle flash and tracers (CBT-017).
signal fired(origin: Vector3, direction: Vector3, weapon_id: String)
## CBT-015: the last hit taken: {from: Node or null, cause: String, distance: m or -1}. Read by DeathRecap.
var last_hit := {}
## This body was hit. `from` is the shooter (for damage-direction arrows).
signal damaged(amount: float, from: Node)
signal downed(by: Node)
signal died(by: Node)
signal revived(by: Node)
## First night only (DR-007 AC6): a hit that would end the run leaves the player at `safety_health` instead.
signal saved_from_down(by: Node)
## Something was picked up (for the HUD), e.g. ("ammo_rifle", 30).
signal picked_up(item_id: String, amount: int)
## CBT-014: standing on something you have no room for (meds, throwables, ammo at the carry limit). Once per item.
signal pickup_full(item_id: String)
## A med finished (for the HUD).
signal healed(kind: String)
## Threw a grenade (CBT-009): the match's Throwables simulates it. Only the authority throws for real.
signal threw(kind: String, pos: Vector3, vel: Vector3)
## Left the match safely through an extraction (LAST CALL).
signal extracted_out
signal surrender_changed(on: bool)
signal stunned(by: Node)
signal cuffed_by(by: Node)
## A footstep (UX-001): surface "hard"/"metal", loudness 0–1 (sprint loud, crouch quiet).
signal footstep(surface: String, loudness: float)
signal came_down(deep: float)          ## leapt from an edge: so many metres (KvWays.hurts)

## Hit zones while standing: zone, box size, centre (feet at origin). Scaled down for crouch/downed.
const HITBOXES := [
	["head", Vector3(0.26, 0.28, 0.26), Vector3(0, 1.66, 0)],
	["torso", Vector3(0.48, 0.64, 0.30), Vector3(0, 1.20, 0)],
	["limb", Vector3(0.18, 0.86, 0.20), Vector3(-0.13, 0.44, 0)],
	["limb", Vector3(0.18, 0.86, 0.20), Vector3(0.13, 0.44, 0)],
	["limb", Vector3(0.14, 0.62, 0.16), Vector3(-0.34, 1.18, 0)],
	["limb", Vector3(0.14, 0.62, 0.16), Vector3(0.34, 1.18, 0)],
]

var display_name := "Player"
var team := 0
var tutorial_safety := false          ## offline first night: no game over, ever
var safety_health := 30.0
var fists_up := true                  ## false: hands down until a punch or guard (DR-061: inmates going about their day)
var outfit := {}                      ## {jacket: Color, trousers: Color} over the avatar (DR-061 jumpsuits and uniforms)
var is_bot := false                  ## bots never take part in social features (MM-003, LC rules)
var vitals := Vitals.new()
var pace: KvPace                     ## Kaalvansh: how fast people walk there (null = the match speeds). It also brings its own look, KvBody
var inventory := Inventory.new()
var using_med := ""                  ## med being applied right now ("" = none)
var use_left := 0.0                  ## s left on the current med
var _regen_left := 0.0               ## adrenaline: s of healing left
var _regen_rate := 0.0               ## HP per second
var stance: Stance = Stance.STAND
var is_sprinting := false
var _slide_left := 0.0               ## s of slide left (0 = not sliding)
var _slide_dir := Vector3.ZERO
var _mantle_path := PackedVector3Array()   ## climb path: start, up/over points, landing
var ways: KvWays                     ## Kaalvansh: pipes, gaps, ledges (null = only what matches have)
var way_now := ""                    ## which of them is being used: jump, drop, down, window (looks only)
var _mantle_times := PackedFloat32Array()  ## s at each point of the path; empty = one speed all along
var _then_ladder: Array = []         ## the ladder to hold when the path ends
var _mantle_done := 0.0              ## m travelled along the climb path
var _mantle_exit := Vector3.ZERO     ## velocity when the climb ends (vaults keep some speed)
var seated := false                  ## sitting on a seat (DATE-002): any move or JUMP stands up
var emote := ""                      ## looks only: "wave", "laugh", "shrug" (set by the scene, never by input)
var _ladder: Array = []              ## [bottom, top, out] of the ladder being climbed (empty = not on one)
var pitch := 0.0
var shooter_id := 1                  ## seeds bullet spread; unique per player in a match
var weapons: Array[WeaponState] = []
var current_slot := 0
var ads_amount := 0.0                ## 0 = hip, 1 = fully aiming down sights
var is_ads := false
var climb_seen := ""                 ## another player's: "climb", "ladder" or "" (from snapshots, looks only, D-1612)
var throw_left := 0.0                ## s of the throwing arm's movement left (looks only)
var tending := false                 ## the server says this body is reviving someone (looks only, D-1611)
var reviving: PlayerBody = null      ## teammate this body is reviving right now (for HUD)
## Spawn protection (DR-021/DR-052 AC4/AC5, D-1105): seconds left in which hits do nothing. Set and counted down by
## the mode's rules (the authority); 0 everywhere else.
var shield_left := 0.0
var extracted := false               ## left the match safely (LAST CALL extraction)
## Online roles (Step 1.7). authority = this copy decides damage, pickups, meds and revives (offline or
## the server). A predicted body (your own, on your phone) only moves/aims/shoots for feel; a puppet
## (everyone else on your phone) is placed from server snapshots and never simulated.
var authority := true
var puppet := false
var replaying := false               ## re-simulating old commands after a server correction: no effects
var interact_held := false           ## INTERACT held this tick (vault terminals, payphones)
var carried_tags: Array[PlayerBody] = []   ## eliminated teammates' tags (Payphone Rescue)
var carried_clues: Array = []              ## Clue Hunt (SYS-M3): [{id, kind, from_team}] picked up, not yet secured
var carry_slow := 0.0                ## carried-weight modifier (DR-016 loot bags): speed × (1 − carry_slow), max 0.6
## Police life (DR-058): hands up (the SURRENDER action), stunned by a taser, cuffed by an officer (then led by them).
var surrendered := false
var stun_left := 0.0
var melee: MeleeState                ## hand-to-hand (DR-019): set for fighters; used while no weapon is in hand
var cuffed := false
var escort: PlayerBody = null
var _trail: PackedVector3Array = []  ## where the officer walked: a cuffed person goes round the same corners
var _trail_of: PlayerBody = null
const SURRENDER_SPEED := 0.4         ## × walk speed with your hands up
const SLIPS := [0.03, 0.06, 0.10, 0.15, 0.21, 0.28, 0.36, 0.45]  ## m beside an edge one still slips past it: as deep as a door lies in its wall (D-2023)
const SLIP_SPEED := 2.0              ## m/s
const KNEE := 0.53                  ## m, as high a thing one steps onto without climbing (D-2002)
var stepped_up := 0.0               ## m, risen in this tick by stepping onto something low
const TRAIL_STEP := 0.6             ## m between two remembered footsteps of the officer who leads
const TRAIL_MAX := 500
const CAUGHT_S := 0.7               ## s a led person may push against a thing before the officer helps them past it
var _caught := 0.0
const ESCORT_GAP := 1.8              ## m: a cuffed suspect walks after the officer leading them, this far behind
const MAX_CLUES := 5
var _step_distance := 0.0
var _prev_buttons := 0
var _prev_buttons_before := 0
var _tick := 0
var _revive_frame := -10             ## physics frame when a teammate last worked on reviving us
var _hitboxes: Array[Hitbox] = []

@onready var _shape: CollisionShape3D = $CollisionShape3D
@onready var _visual: Node3D = $Visual
var _squash: Node3D                  ## the capsule look (squashed for crouch/downed); far-away stand-in
var human: StandInHuman              ## animated stand-in person (not on servers / headless runs)
var _own_view := false                ## the camera follows this body (set_own_view)
var avatar_code := ""                ## AvatarRecipe code (AVA-010); "" = default look
var shows_face := false              ## AVA-013: false = others see my chosen mask (strangers, Reveal Level 0)


func _ready() -> void:
	add_to_group("players")
	collision_layer = 1 << (PLAYER_LAYER - 1)
	collision_mask = 1 << (WORLD_LAYER - 1)
	floor_max_angle = deg_to_rad(46.0)
	_shape.shape = _shape.shape.duplicate()   # each body needs its own capsule (crouch resizes it)
	for h in HITBOXES:
		var hb := Hitbox.new()
		hb.zone = h[0]
		hb.target = self
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = h[1]
		cs.shape = box
		hb.add_child(cs)
		add_child(hb)
		_hitboxes.append(hb)
	_setup_visuals()
	_apply_height(Tuning.STAND_HEIGHT)
	damaged.connect(_flinch_from)


## A blow jolts the stand-in person on the side it came from (DR-019 realism: hit reactions). Only on screens.
func _flinch_from(amount: float, from: Node) -> void:
	if human == null or amount <= 0.0:
		return
	var side := 1.0
	if from is Node3D:
		var local := global_transform.basis.inverse() * ((from as Node3D).global_position - global_position)
		side = 1.0 if local.x >= 0.0 else -1.0
	human.flinch(clampf(amount / 18.0, 0.3, 1.0), side)


## Capsule parts go under one node that crouch/downed squash; a stand-in person (Step 1.11) is shown up close.
## Servers and headless tests never render, so they skip the person entirely.
func _setup_visuals() -> void:
	_squash = Node3D.new()
	_squash.name = "Squash"
	_visual.add_child(_squash)
	for part in _visual.get_children():
		if part != _squash and part is MeshInstance3D:
			part.reparent(_squash, false)
	set_own_view(_own_view)
	if pace:
		_squash.visible = false
		return
	if DisplayServer.get_name() == "headless":
		return
	_build_human()


## Puts this body's look on (AVA-010). Rebuilds the stand-in person; visuals only, hitboxes never change.
func set_avatar(code: String, face := false) -> void:
	avatar_code = code
	shows_face = face
	if human == null:
		return   # servers / headless: no visuals
	human.queue_free()
	human = null
	_build_human()
	if _team_accent.a > 0.0:   # a team colour outlives the new look; otherwise the look's own strap (D-1486)
		human.set_accent(_team_accent)


## D-1537: only the body the camera follows goes on its own render layer (hidden from the first-person camera, and
## the only one the camera's fill light reaches). Every body used to go there, so in first person other players up
## close were hidden too.
func set_own_view(on: bool) -> void:
	_own_view = on
	if human:
		human.set_layers(_view_layers())
	if _squash:
		for part in _squash.get_children():
			if part is MeshInstance3D:
				(part as MeshInstance3D).layers = _view_layers()


func is_own_view() -> bool:
	return _own_view


func _view_layers() -> int:
	return 1 << (OWN_BODY_RENDER_LAYER - 1) if _own_view else 1


func _build_human() -> void:
	human = StandInHuman.new()
	human.driven = true
	if avatar_code != "":
		AvatarRecipe.from_code(avatar_code).apply_to(human)
	if outfit.get("jacket") is Color:
		human.jacket = outfit.jacket
	if outfit.get("trousers") is Color:
		human.trousers = outfit.trousers
		var r := AvatarRecipe.from_code(avatar_code)
		if shows_face:
			r.apply_to(human)
		else:
			r.apply_masked(human)     # AVA-013: in a match everyone else is a stranger (D-1025)
	_visual.add_child(human)
	human.set_layers(_view_layers())
	human.set_far_range(HUMAN_RANGE)
	for part in _squash.get_children():
		(part as MeshInstance3D).visibility_range_begin = HUMAN_RANGE
		(part as MeshInstance3D).visibility_range_begin_margin = 2.0


func _process(_delta: float) -> void:
	if human == null or not visible:
		return
	human.emote = emote
	if puppet:
		swimming = in_water()                 # others drawn from snapshots: the pose follows where they are
	_sit_in_vehicle()
	human.pose = StandInHuman.Pose.SWIM if swimming else StandInHuman.Pose.SIT if seated or vehicle else StandInHuman.Pose.DOWNED if vitals.life == Vitals.Life.DOWNED else (
		StandInHuman.Pose.PRONE if stance == Stance.PRONE else (
		StandInHuman.Pose.CROUCH if stance == Stance.CROUCH else StandInHuman.Pose.STAND))
	human.armed = current_weapon() != null and using_med == "" and not helping() and climb_kind() == "" and (vehicle == null or _leaning_out())   # riding, the gun is slung (D-1606)
	if current_weapon() and current_weapon().data and human.gun_id != current_weapon().data.id:
		human.gun_id = current_weapon().data.id
	if current_weapon() and human.gun_attachments != current_weapon().attachments:
		human.set_gun_attachments(current_weapon().attachments)
	var gun := current_weapon()
	human.reload_u = clampf(1.0 - gun.reload_left / maxf(gun.data.reload_time, 0.01), 0.01, 0.99) if gun and gun.data and gun.is_reloading() else 0.0
	human.care = using_med
	human.care_u = med_progress()
	human.tending = helping()
	_climb_look()
	human.throw_u = throw_progress()
	human.set_gear(inventory.vest_level, inventory.helmet_level)
	human.restraint = "cuffed" if cuffed else ("stunned" if stun_left > 0.0 else ("hands_up" if surrendered else ""))
	human.aim_pitch = -0.7 if is_sprinting else pitch   # sprinting: gun held low
	human.fight = melee_pose() if _fists() else ""
	human.sprinting = is_sprinting
	var cam := get_viewport().get_camera_3d()
	human.animate = cam != null and cam.global_position.distance_to(global_position) < HUMAN_RANGE + 5.0


## D-1606: people are seen in cars too (cars drove about empty), seated in the vehicle as it leans and bounces, holding
## the wheel or the bars. Looks only: hitboxes and the seat's position don't change.
func _sit_in_vehicle() -> void:
	if vehicle == null or vehicle.look == null or not is_instance_valid(vehicle):
		if not human.seating.is_empty():
			VehicleLook.unseat(human)
		return
	vehicle.look.seat_person(human, vehicle_seat, vehicle)
	if _leaning_out():
		human.global_basis = Basis(Vector3.UP, rotation.y)


## Just in front of the eyes of the seated body, wherever the vehicle leans or bounces (the first-person camera, D-1606);
## Vector3.INF when not seated or turned to shoot (then the usual eye point, which shots are measured from, is right).
func seated_eye() -> Vector3:
	if human == null or human.seating.is_empty() or vehicle == null or _leaning_out():
		return Vector3.INF
	var tilt := Basis(Vector3.RIGHT, float(human.seating.recline))
	return human.global_transform * ((human.seating.hips as Vector3) + tilt * Vector3(0, 0.62, 0) + Vector3(0, 0.13, -0.15))


## Turned in the seat to shoot out of the window.
func _leaning_out() -> bool:
	return vehicle != null and absf(angle_difference(rotation.y, vehicle.global_rotation.y)) > 0.35


## Half the body's width: real shoulders with a pace of their own (narrow stairs, doors of 90 cm), wider in old matches.
func radius() -> float:
	return KvPace.RADIUS if pace else Tuning.RADIUS


# ---------------------------------------------------------------- the per-tick rule

func apply_command(cmd: InputCommand, dt: float) -> void:
	if vitals.life == Vitals.Life.DEAD or extracted or puppet:
		return
	blind_left = maxf(blind_left - dt, 0.0)
	var pressed := cmd.buttons & ~_prev_buttons   # buttons that went down this tick
	_prev_buttons_before = _prev_buttons
	_prev_buttons = cmd.buttons
	_tick = cmd.tick
	interact_held = cmd.is_held(InputCommand.Flag.INTERACT)
	var downed_now := vitals.life == Vitals.Life.DOWNED
	stun_left = maxf(stun_left - dt, 0.0)
	if cuffed or stun_left > 0.0:
		_restrained_tick(cmd, dt)
		return
	if cmd.action == InputCommand.Action.SURRENDER and not downed_now:
		set_surrender(not surrendered)

	pitch = clampf(cmd.pitch, -Tuning.MAX_PITCH, Tuning.MAX_PITCH)
	# In a vehicle (SYS-W12): the driver's command drives it; everyone stays in their seat until they get out.
	if vehicle:
		_vehicle_tick(cmd, dt, downed_now)
		return
	if cmd.action == InputCommand.Action.VEHICLE and not downed_now and not surrendered and _try_enter_vehicle():
		return
	# Sitting: the body stays put facing the way the seat faces (you can still look around); moving stands up.
	if seated:
		if cmd.move.length() > 0.3 or (pressed & InputCommand.Flag.JUMP) != 0 or downed_now:
			seated = false
		else:
			velocity = Vector3.ZERO
			return
	rotation.y = cmd.yaw
	if not replaying:                           # looks only: the arm coming over (D-1612), on the thrower's own phone at once
		throw_left = maxf(0.0, throw_left - dt)
		var thrown: String = THROW_FOR_ACTION.get(cmd.action, "")
		if thrown != "" and is_alive() and not surrendered and using_med == "" and climb_kind() == "" and inventory.throwable_count(thrown) > 0:
			throw_left = THROW_S
	if cmd.action == InputCommand.Action.SIT and not downed_now and _try_sit():
		return

	# Climbing over something: the body follows the climb path; no other movement or shooting until done.
	if is_mantling():
		_mantle_tick(dt)
		sync_hitboxes()
		return

	# On a ladder: climb, step off at the top or let go; no shooting or other moves until off it.
	if is_climbing():
		_ladder_tick(cmd, pressed, dt, downed_now)
		sync_hitboxes()
		return

	# In deep water: swim at the surface (SYS-D3). No weapons; out by a ladder or into a boat.
	swimming = in_water()
	if swimming:
		_swim_tick(cmd, dt, downed_now)
		sync_hitboxes()
		return

	var on_floor := is_on_floor()
	if downed_now and authority:
		var being_revived := Engine.get_physics_frames() - _revive_frame <= 1
		if vitals.tick(dt, being_revived) == Vitals.Life.DEAD:
			_die(null)
			return
	elif not downed_now:
		if cmd.action == InputCommand.Action.PRONE and on_floor:
			_toggle_prone()
		elif pressed & InputCommand.Flag.CROUCH and not _fists():   # with empty hands CROUCH is the dodge
			if is_sprinting and on_floor and horizontal_speed() >= Tuning.SLIDE_MIN_SPEED:
				_start_slide()
			else:
				_toggle_crouch()
		if ways and on_floor and stance != Stance.STAND and ways.under(self):    # nobody lies or sits below the water
			if stance == Stance.PRONE:
				_toggle_prone()
			else:
				_toggle_crouch()

	var wish := Vector3(cmd.move.x, 0.0, -cmd.move.y)
	if wish.length_squared() > 1.0:
		wish = wish.normalized()
	wish = Basis(Vector3.UP, cmd.yaw) * wish

	# Reviving: hold Interact next to a downed teammate, standing still and not shooting.
	reviving = null
	if authority and not downed_now and not surrendered and cmd.is_held(InputCommand.Flag.INTERACT) and not cmd.is_held(InputCommand.Flag.FIRE):
		var target := downed_teammate_in_reach()
		if target:
			reviving = target
			wish = Vector3.ZERO
			_slide_left = 0.0
			if target.receive_revive(dt, self):
				reviving = null

	if not downed_now and authority and not surrendered:
		_item_tick(cmd, pressed, dt)

	var weapon := current_weapon()
	var firing := weapon != null and cmd.is_held(InputCommand.Flag.FIRE) and not downed_now and not surrendered
	is_ads = weapon != null and not downed_now and not surrendered and cmd.is_held(InputCommand.Flag.ADS) and not weapon.is_reloading()
	is_sprinting = not downed_now and not surrendered and cmd.is_held(InputCommand.Flag.SPRINT) and stance == Stance.STAND \
		and cmd.move.y >= Tuning.SPRINT_MIN_FORWARD and not firing and not is_ads
	var speed := Tuning.WALK_SPEED
	if downed_now:
		speed = Tuning.CRAWL_SPEED
	elif is_sprinting:
		speed = Tuning.SPRINT_SPEED
	elif stance == Stance.CROUCH:
		speed = Tuning.CROUCH_SPEED
	elif stance == Stance.PRONE:
		speed = Tuning.PRONE_SPEED
	if weapon and ads_amount > 0.0:
		speed *= lerpf(1.0, weapon.data.ads_move_factor, ads_amount)
	if using_med != "":
		speed *= 0.5   # walk slowly while patching up
	if carry_slow > 0.0:
		speed *= 1.0 - clampf(carry_slow, 0.0, 0.6)   # loot bags (DR-016 AC5): only here, never in other movement code
	if surrendered:
		speed *= SURRENDER_SPEED
	var push := Vector3.ZERO
	if _fists() and not downed_now and not surrendered:   # strikes slow you; a dodge or a throw moves you (DR-019)
		var m := melee.motion() if replaying else melee.tick(cmd, pressed, dt)   # a replay moves, never re-throws
		speed *= float(m.speed)
		push = m.push
		is_sprinting = is_sprinting and melee.free_to_act() and not melee.blocking

	var accel := Tuning.GROUND_ACCEL if on_floor else Tuning.AIR_ACCEL
	if pace:
		speed = pace.speed(cmd.move.length(), is_sprinting, stance, dt) * KvPace.toward(cmd.move)      # a replay starts from the server's breath (KvLink)
		wish = wish.normalized()
		floor_snap_length = 0.24                                         # feet stay on the way over a kerb or a step, also at 6 m/s
		if on_floor and speed > 0.0:
			var n := get_floor_normal()
			speed = KvPace.climbs(speed, -n.dot(wish) / maxf(n.y, 0.5))
		var goes := Vector3(velocity.x, 0.0, velocity.z)
		accel = pace.accel(goes.length(), speed, goes.normalized().dot(wish) if goes.length() > 0.3 else 1.0) if on_floor else Tuning.AIR_ACCEL
	var target_velocity := wish * speed
	if ways:                                                         # the sea slows legs and carries one back to the steps (O-3)
		var sea := ways.sea(self)
		target_velocity = target_velocity * float(sea[1]) + (sea[0] as Vector3)
	if push != Vector3.ZERO:
		target_velocity = push
		accel = 1000.0 if on_floor else Tuning.AIR_ACCEL
	if _slide_left > 0.0:
		# Sliding: keep going the way you were running; speed fades to a crouch walk.
		_slide_left = maxf(_slide_left - dt, 0.0)
		var k := _slide_left / Tuning.SLIDE_TIME
		target_velocity = _slide_dir * lerpf(Tuning.CROUCH_SPEED, KvPace.SLIDE if pace else Tuning.SLIDE_SPEED, k)
		accel = 1000.0 if on_floor else Tuning.AIR_ACCEL
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(target_velocity, accel * dt)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if not downed_now and stance != Stance.PRONE and _slide_left <= 0.0 and cmd.move.y > 0.5 and _try_ladder():
		sync_hitboxes()
		return

	var jump_now := (pressed & InputCommand.Flag.JUMP) != 0 and not downed_now
	if ways and on_floor and stance != Stance.PRONE and not downed_now:
		var fwd := Basis(Vector3.UP, cmd.yaw) * Vector3.FORWARD
		if (jump_now and _take_way(ways.find(self, fwd))) or (is_sprinting and _take_way(ways.leap(self, fwd), 0.75)):
			_mantle_tick(dt)
			sync_hitboxes()
			return
		velocity = ways.hold_edge(self, velocity)
	if jump_now and stance != Stance.PRONE and _try_mantle():
		_mantle_tick(dt)
		sync_hitboxes()
		return
	if on_floor and jump_now:
		_slide_left = 0.0
		if stance == Stance.PRONE:
			_set_stance(Stance.CROUCH)   # jump while prone = get up to a crouch
		elif stance == Stance.CROUCH:
			_set_stance(Stance.STAND)    # jump while crouched = stand up first (common mobile-shooter habit)
		else:
			velocity.y = pace.jump() if pace else Tuning.JUMP_VELOCITY
	elif not on_floor:
		velocity.y -= Tuning.GRAVITY * dt

	var before := global_position
	var had := Vector2(velocity.x, velocity.z).length() * dt
	move_and_slide()
	stepped_up = 0.0
	if pace and on_floor and velocity.y <= 0.01 and not downed_now and stance != Stance.PRONE:
		_step_up(before, Vector3(target_velocity.x, 0.0, target_velocity.z) * dt)
		if stepped_up == 0.0 and stance == Stance.STAND:
			_slip_round(before, Vector3(target_velocity.x, 0.0, target_velocity.z).normalized(), had, dt)
	if ways and pace and velocity.y < -2.4 and not is_on_floor() and not downed_now:
		var hold: Array = ways.catch_edge(self)
		if not hold.is_empty():
			pace.breath = maxf(pace.breath - KvWays.CATCH_BREATH * 0.6, 0.02)
			_set_stance_forced(Stance.STAND)
			velocity = Vector3.ZERO
			_mantle_path = PackedVector3Array([global_position, hold[1] + hold[2] * (radius() + 0.12) + Vector3(0, -KvWays.HANG, 0)])
			_mantle_times = PackedFloat32Array([0.0, 0.2])
			_mantle_exit = Vector3.ZERO
			_mantle_done = 0.0
			_then_ladder = hold
			way_now = "down"
	_keep_personal_space()
	sync_hitboxes()
	if not replaying:
		_footsteps(before, downed_now)
	if not downed_now and using_med == "" and not replaying and not surrendered:
		_weapon_tick(cmd, pressed, dt)


## Something low holds the legs (the side of a door step, a kerb, a beam): one steps onto it, as anybody would, and doesn't stand there
## with the stick full over (D-2002). Only onto level ground, only where the whole body has room, and only up to the knee.
func _step_up(before: Vector3, wants: Vector3) -> void:
	var far := wants.length()
	if far < 0.008 or Vector2(global_position.x - before.x, global_position.z - before.z).length() > far * 0.6:
		return
	var held := false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		for k in c.get_collision_count():
			held = held or (c.get_normal(k).dot(wants) < -0.3 * far and c.get_normal(k).y < 0.72 and c.get_position(k).y < global_position.y + KNEE)
	if not held:
		return
	var goes := wants / far
	for i in get_slide_collision_count():                # along the wall, where there is one beside it
		var c := get_slide_collision(i)
		for k in c.get_collision_count():
			if c.get_position(k).y > global_position.y + KNEE and c.get_normal(k).y < 0.72:
				goes = goes.slide((c.get_normal(k) * Vector3(1, 0, 1)).normalized())
	if goes.length() < 0.3:
		return
	var from := global_transform
	if test_move(from, Vector3.UP * (KNEE + 0.03)):
		return
	var over := from.translated(Vector3.UP * (KNEE + 0.03))
	var onto := goes.normalized() * 0.14
	if test_move(over, onto):
		return
	var hit := KinematicCollision3D.new()
	if not test_move(over.translated(onto), Vector3.DOWN * (KNEE + 0.06), hit) or hit.get_normal().y < 0.72:
		return
	var up := KNEE + 0.03 + hit.get_travel().y
	if up < 0.03 or up > KNEE:
		return
	stepped_up = up + 0.002
	global_position += onto + Vector3.UP * stepped_up


## The edge of a door, a crate or a pillar stands square before the shoulder, and a hand's breadth beside it the way is free: nobody
## stops there, one turns the shoulder and goes past (D-2023). Only standing: whoever crouches behind something wants to stay there.
## `far` is what it had the speed for in this tick, not what it wishes: who only starts to run isn't held.
func _slip_round(before: Vector3, goes: Vector3, far: float, dt: float) -> void:
	if far < 0.008 or goes == Vector3.ZERO or Vector2(global_position.x - before.x, global_position.z - before.z).length() > far * 0.6:
		return
	var face := Vector3.ZERO                 # of what holds us: one slips along it
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		for k in c.get_collision_count():
			var n := c.get_normal(k) * Vector3(1, 0, 1)
			if absf(c.get_normal(k).y) < 0.7 and n.normalized().dot(goes) < -0.6 and c.get_collider() is not PlayerBody:
				face = n.normalized()
	var from := global_transform
	if face == Vector3.ZERO:                 # held, and the engine names only the floor: feel for it, a little above the ground
		var hit := KinematicCollision3D.new()
		if not test_move(from.translated(Vector3.UP * 0.03), goes * maxf(far, 0.05), hit):
			if velocity.dot(goes) * dt > far * 0.4 and is_on_floor() and test_move(from.translated(goes * 0.35), Vector3.DOWN * KNEE):
				# caught on a seam of the floor with the way free and all its speed: on it goes, set down on what lies there
				var onto := from.translated(goes * far + Vector3.UP * 0.03)
				test_move(onto, Vector3.DOWN * 0.06, hit)
				global_position = onto.origin + (hit.get_travel() if hit.get_collision_count() > 0 else Vector3.DOWN * 0.03)
			return
		if hit.get_collider() is PlayerBody:
			return
		face = (hit.get_normal() * Vector3(1, 0, 1)).normalized()
		if absf(hit.get_normal().y) > 0.7 or face.dot(goes) > -0.6:
			return
	var aside := face.cross(Vector3.UP)
	var over := from.translated(Vector3.UP * 0.05)      # boards and sills are no walls
	for by: float in SLIPS:
		for s: float in [1.0, -1.0]:
			var to := aside * by * s
			if not test_move(over, to) and not test_move(over.translated(to), goes * 0.35) \
					and test_move(from.translated(to + goes * 0.35), Vector3.DOWN * KNEE):      # never over the edge of a roof
				var part := aside * s * minf(by, SLIP_SPEED * dt)
				global_position += part + (Vector3.UP * 0.05 if test_move(from, part) else Vector3.ZERO)
				return


## One footstep every ~0.7 m on the ground (0.55 m sprinting). Containers ring like metal.
func _footsteps(before: Vector3, downed_now: bool) -> void:
	if not is_on_floor():
		return
	_step_distance += Vector2(global_position.x - before.x, global_position.z - before.z).length()
	var stride := 0.55 if is_sprinting else 0.7
	if _step_distance < stride:
		return
	_step_distance = 0.0
	var loud := 1.0 if is_sprinting else (0.35 if stance != Stance.STAND or downed_now else 0.6)
	if _slide_left > 0.0:
		loud = 0.8   # sliding on concrete is noisy
	var surface := "hard"
	var floor_col := get_last_slide_collision()
	if floor_col and floor_col.get_collider() is Node and str((floor_col.get_collider() as Node).name).contains("containers") and global_position.y > 2.0:
		surface = "metal"
	footstep.emit(surface, loud)


# ---------------------------------------------------------------- health (CBT-004/005)

## Called by a bullet. Damage already includes armor. Returns true if this hit downed or killed us.
## `cause` names what hit us for the death recap (CBT-015): a weapon or item name, or "blackout".
func take_hit(damage: float, _zone: String, from: Node, cause := "") -> bool:
	if vitals.life == Vitals.Life.DEAD or shield_left > 0.0:
		return false
	last_hit = {"from": from, "cause": cause,
		"distance": global_position.distance_to((from as Node3D).global_position) if from is Node3D else -1.0}
	if tutorial_safety and vitals.life == Vitals.Life.ALIVE and damage >= vitals.health:
		vitals.health = safety_health
		damaged.emit(damage, from)
		saved_from_down.emit(from)
		return true
	var before := vitals.life
	var after := vitals.take_damage(damage, has_standing_teammate())
	damaged.emit(damage, from)
	if after == before:
		return false
	if after != Vitals.Life.ALIVE:
		using_med = ""
		_regen_left = 0.0
	if after == Vitals.Life.DOWNED:
		_mantle_path = PackedVector3Array()
		_mantle_times = PackedFloat32Array()
		_slide_left = 0.0
		_apply_height(Tuning.DOWNED_HEIGHT)
		stance = Stance.STAND
		ads_amount = 0.0
		downed.emit(from)
	elif after == Vitals.Life.DEAD:
		_die(from)
	return true


# ---------------------------------------------------------------- police life (DR-058)

## Hands up or down. Only standing, free people can surrender.
func set_surrender(on: bool) -> void:
	if on == surrendered or (on and (not is_alive() or cuffed)):
		return
	surrendered = on
	if on:
		is_ads = false
		ads_amount = 0.0
		is_sprinting = false
		using_med = ""
	surrender_changed.emit(on)


## A taser hit: down on the floor and unable to act for `seconds`. Never hurts.
func stun(seconds: float, by: Node) -> void:
	if not is_alive() or cuffed:
		return
	var was := surrendered
	stun_left = maxf(stun_left, seconds)
	surrendered = false
	is_ads = false
	ads_amount = 0.0
	using_med = ""
	_slide_left = 0.0
	stunned.emit(by)
	if was:
		surrender_changed.emit(false)


## Only a downed, stunned or surrendered person can be cuffed (AC4).
func can_be_cuffed() -> bool:
	return not cuffed and not extracted and (is_downed() or (is_alive() and (surrendered or stun_left > 0.0)))


## Cuffs on (police rules call this after the officer's timed action). A downed suspect is patched up enough to walk.
func cuff(by: PlayerBody) -> void:
	if not can_be_cuffed():
		return
	if is_downed():
		vitals.life = Vitals.Life.ALIVE
		vitals.health = maxf(vitals.health, 20.0)
		_apply_height(Tuning.STAND_HEIGHT)
	cuffed = true
	surrendered = false
	stun_left = 0.0
	escort = by
	using_med = ""
	is_ads = false
	ads_amount = 0.0
	is_sprinting = false
	cuffed_by.emit(by)


func uncuff() -> void:
	cuffed = false
	escort = null
	_trail_of = null


## What the stand-in person shows for the hand-to-hand state (DR-019): guard, the move's two halves, block, dodge …
func melee_pose() -> String:
	if melee == null:
		return ""
	match melee.phase:
		MeleeState.Phase.KO: return "ko"
		MeleeState.Phase.DOWN: return "down"
		MeleeState.Phase.STAGGER: return "stagger"
		MeleeState.Phase.DODGE: return "dodge"
		MeleeState.Phase.WINDUP:
			return "jab" if melee.move == "light" else ("heavy_load" if melee.move == "heavy" else "grab")
		MeleeState.Phase.ACTIVE, MeleeState.Phase.RECOVER:
			match melee.move:
				"light": return "jab_hit"
				"heavy": return "heavy_hit"
				"grapple": return "grab"
	return "block" if melee.blocking else "guard"


## Fighting with empty hands: a fighter (melee set) with no weapon in hand.
func _fists() -> bool:
	return melee != null and current_weapon() == null and (fists_up or melee.phase != MeleeState.Phase.IDLE or melee.blocking)


## Neither cuffed, stunned nor with hands up: someone who can still fight back.
func is_restrained() -> bool:
	return cuffed or surrendered or stun_left > 0.0


## Cuffed or stunned: no shooting, items or reviving. A cuffed person walks after the officer leading them; a stunned
## one lies still. Part of apply_command (T-19): the only movement code.
func _restrained_tick(cmd: InputCommand, dt: float) -> void:
	interact_held = false
	reviving = null
	is_sprinting = false
	pitch = clampf(cmd.pitch, -Tuning.MAX_PITCH, Tuning.MAX_PITCH)
	var wish := Vector3.ZERO
	if cuffed and escort and is_instance_valid(escort) and not escort.is_out():
		var to := escort.global_position - global_position
		to.y = 0.0
		var far := to.length() > ESCORT_GAP
		_follow_trail(far)
		if far:
			to = _trail[0] - global_position
			to.y = 0.0
			wish = to.normalized()
			rotation.y = atan2(-to.x, -to.z)
			if _caught > CAUGHT_S and to.length() < ESCORT_GAP + 1.0:      # a box or a corner lies between them and that footstep
				global_position = global_position.move_toward(_trail[0], Tuning.WALK_SPEED * dt)
				velocity = Vector3.ZERO
				if to.length() < TRAIL_STEP * 0.5:
					_caught = 0.0
				sync_hitboxes()
				return
	var target_velocity := wish * Tuning.WALK_SPEED * 0.95
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(target_velocity, Tuning.GROUND_ACCEL * dt)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity.y -= Tuning.GRAVITY * dt
	move_and_slide()
	var gets := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	_caught = _caught + dt if wish != Vector3.ZERO and gets < 0.25 else 0.0
	sync_hitboxes()


## Keeps the officer's footsteps, oldest first, and drops those already reached. Never empty while somebody leads.
func _follow_trail(far: bool) -> void:
	if _trail_of != escort or not far:
		_trail_of = escort
		_trail = PackedVector3Array([escort.global_position])
		return
	if escort.global_position.distance_to(_trail[-1]) > TRAIL_STEP and not replaying:
		_trail.append(escort.global_position)
		if _trail.size() > TRAIL_MAX:
			_trail.remove_at(0)
	while _trail.size() > 1 and Vector2(_trail[0].x - global_position.x, _trail[0].z - global_position.z).length() < TRAIL_STEP * 0.7:
		_trail.remove_at(0)


func is_alive() -> bool:
	return vitals.life == Vitals.Life.ALIVE and not extracted


## Dead or extracted: no longer in the fight.
func is_out() -> bool:
	return vitals.life == Vitals.Life.DEAD or extracted


## Leaves the match safely (LAST CALL extraction): hidden, untouchable, still counted for results.
func extract() -> void:
	extracted = true
	collision_layer = 0
	for hb in _hitboxes:
		hb.collision_layer = 0
	visible = false
	velocity = Vector3.ZERO
	using_med = ""
	extracted_out.emit()


func is_downed() -> bool:
	return vitals.life == Vitals.Life.DOWNED


func is_dead() -> bool:
	return vitals.life == Vitals.Life.DEAD


func teammates() -> Array[PlayerBody]:
	var result: Array[PlayerBody] = []
	if not is_inside_tree():
		return result
	for n in get_tree().get_nodes_in_group("players"):
		var p := n as PlayerBody
		if p and p != self and p.team == team:
			result.append(p)
	return result


func has_standing_teammate() -> bool:
	return teammates().any(func(p: PlayerBody) -> bool: return p.is_alive())


func downed_teammate_in_reach() -> PlayerBody:
	for p in teammates():
		if p.is_downed() and p.global_position.distance_to(global_position) <= REVIVE_RANGE:
			return p
	return null


## A teammate worked on reviving us for `dt`. Returns true when we're back up.
func receive_revive(dt: float, by: PlayerBody) -> bool:
	_revive_frame = Engine.get_physics_frames()
	if vitals.add_revive(dt):
		_apply_height(Tuning.STAND_HEIGHT)
		revived.emit(by)
		return true
	return false


## Pushes the hit zones' current positions into the physics engine right now. Godot otherwise updates
## them at the end of the frame, so a shot in the same tick would test where the body USED to be —
## and lag compensation (which moves bodies back and forth inside one tick) would not work at all.
func sync_hitboxes() -> void:
	for hb in _hitboxes:
		PhysicsServer3D.body_set_state(hb.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, hb.global_transform)


## Online: apply the server's stance/life to a predicted or puppet body (Step 1.7). Your own predicted body
## passes apply_stance = false: its stance is checked during reconciliation instead (it runs ahead of the server).
func set_net_state(net_stance: int, life: int, now_extracted: bool, apply_stance := true) -> void:
	if now_extracted and not extracted:
		extract()
		return
	if extracted and not now_extracted:
		respawn(global_position)              # a pooled body put into play (DR-016 job: guards, police, rivals)
	var old_life := vitals.life
	vitals.life = life
	if life == Vitals.Life.DEAD:
		visible = false
		collision_layer = 0
		for hb in _hitboxes:
			hb.collision_layer = 0
		return
	if old_life == Vitals.Life.DEAD:
		visible = true
		collision_layer = 1 << (PLAYER_LAYER - 1)
		for hb in _hitboxes:
			hb.collision_layer = 1 << (Hitbox.LAYER - 1)
	if life == Vitals.Life.DOWNED:
		if old_life != Vitals.Life.DOWNED:
			_mantle_path = PackedVector3Array()
			_slide_left = 0.0
			_apply_height(Tuning.DOWNED_HEIGHT)
		return
	if old_life != Vitals.Life.ALIVE:
		stance = net_stance as Stance
		_apply_height(height_for(stance))
	elif apply_stance:
		_set_stance_forced(net_stance as Stance)


var _team_accent := Color(0, 0, 0, 0)   ## the team colour once set (the strap carries it through a change of look)


## Team colour on the visor so friends and enemies are easy to tell apart.
func set_visor_color(c: Color) -> void:
	_team_accent = c
	var visor := get_node_or_null("Visual/Squash/Visor") as MeshInstance3D
	if visor == null:
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.8
	visor.material_override = m
	if human:
		human.set_accent(c)


## Puts the body back in play with full health (practice modes, tests).
func respawn(at: Vector3) -> void:
	if vehicle:
		leave_vehicle(true)
	_ladder = []
	seated = false
	vitals.reset()
	extracted = false
	carried_tags.clear()
	carried_clues.clear()
	global_position = at
	velocity = Vector3.ZERO
	stance = Stance.STAND
	_slide_left = 0.0
	_mantle_path = PackedVector3Array()
	_mantle_times = PackedFloat32Array()
	_apply_height(Tuning.STAND_HEIGHT)
	for w in weapons:
		w.ammo = w.data.mag_size
		w.cancel_reload()
		w.recoil = Vector2.ZERO
	using_med = ""
	_regen_left = 0.0
	collision_layer = 1 << (PLAYER_LAYER - 1)
	for hb in _hitboxes:
		hb.collision_layer = 1 << (Hitbox.LAYER - 1)
	visible = true
	reset_physics_interpolation()


func _die(by: Node) -> void:
	if vehicle:
		leave_vehicle(true)
	_ladder = []
	seated = false
	vitals.life = Vitals.Life.DEAD
	collision_layer = 0
	for hb in _hitboxes:
		hb.collision_layer = 0
	visible = false
	velocity = Vector3.ZERO
	died.emit(by)
	# A team with nobody left standing is out: downed teammates can't be saved any more.
	if not has_standing_teammate():
		for p in teammates():
			if p.is_downed():
				p._die(null)


# ---------------------------------------------------------------- weapons (CBT-003/006)

## Adds a weapon respecting the slots (2 primary + 1 sidearm). If the slot is full, the weapon in
## hand (or the first primary) is replaced and returned so it can be dropped. Otherwise returns null.
## Attachments that came off the weapon the last give_weapon() replaced (they drop as loot).
var dropped_attachments: Array = []


func give_weapon(data: WeaponData) -> WeaponData:
	dropped_attachments = []
	var ws := WeaponState.new(data)
	ws.inventory = inventory
	var dropped: WeaponData = null
	if data.slot == "sidearm":
		for i in weapons.size():
			if weapons[i].data.slot == "sidearm":
				dropped = weapons[i].base
				dropped_attachments = weapons[i].attachments.values()
				weapons[i] = ws
				return dropped
		weapons.append(ws)
	else:
		var primaries := weapons.filter(func(w: WeaponState) -> bool: return w.data.slot == "primary")
		if primaries.size() < 2:
			weapons.insert(primaries.size(), ws)   # primaries first, sidearm last
		else:
			var idx := current_slot if weapons[current_slot].data.slot == "primary" else 0
			dropped = weapons[idx].base
			dropped_attachments = weapons[idx].attachments.values()
			weapons[idx] = ws
			current_slot = idx
	if current_slot >= weapons.size():
		current_slot = 0
	return dropped


func current_weapon() -> WeaponState:
	return weapons[current_slot] if current_slot < weapons.size() else null


## Where the bullet starts: the eyes (the crosshair is aligned to this point, see LocalInput).
func eye_position() -> Vector3:
	return global_position + Vector3(0.0, eye_height(), 0.0)


## Aim direction from body yaw + look pitch + current recoil kick.
func aim_direction() -> Vector3:
	var w := current_weapon()
	var kick := w.recoil if w else Vector2.ZERO
	var b := Basis(Vector3.UP, rotation.y + deg_to_rad(-kick.y)) * Basis(Vector3.RIGHT, pitch + deg_to_rad(kick.x))
	return -b.z


func _weapon_tick(cmd: InputCommand, pressed: int, dt: float) -> void:
	var w := current_weapon()
	if w == null:
		return
	if pressed & InputCommand.Flag.SWITCH and weapons.size() > 1:
		w.cancel_reload()
		current_slot = (current_slot + 1) % weapons.size()
		w = current_weapon()
		ads_amount = 0.0
	if pressed & InputCommand.Flag.RELOAD:
		w.start_reload()
	var ads_rate := dt / maxf(w.data.ads_time, 0.01)
	ads_amount = clampf(ads_amount + (ads_rate if is_ads else -ads_rate), 0.0, 1.0)

	var shots := w.tick(cmd.is_held(InputCommand.Flag.FIRE) and not is_sprinting and reviving == null, dt)
	if shots == 0:
		return
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = [get_rid()]
	for hb in _hitboxes:
		exclude.append(hb.get_rid())
	for i in shots:
		var spread := current_spread_deg()
		var seed := ShotResolver.shot_seed(shooter_id, _tick, w.shots_fired)
		var aim := ShotResolver.spread_direction(aim_direction(), spread, seed)
		for pellet in w.data.pellets:   # shotguns fire several pellets per shot
			var dir := aim if w.data.pellets == 1 else ShotResolver.spread_direction(aim, w.data.pellet_spread_deg, seed + pellet + 1)
			_fire_bullet(space, dir, w, exclude)
		if not replaying:
			fired.emit(eye_position(), aim, w.data.id)
		w.add_shot_recoil()


## Online: how many ticks behind the server this phone was looking when it fired (set by ServerMatch for lag
## compensation of bullets in flight, CBT-007 AC4). 0 offline.
var view_lag_ticks := 0


func _fire_bullet(space: PhysicsDirectSpaceState3D, dir: Vector3, w: WeaponState, exclude: Array[RID]) -> void:
	var bullet := ShotResolver.start(eye_position(), dir, w.data)
	var sim := BulletSim.find(self)
	var result := ShotResolver.fly(space, bullet, BulletSim.TICK if sim else INF, w.data, exclude)
	if result.is_empty():
		sim.launch(self, w.data, bullet, exclude, view_lag_ticks)   # still in the air: lands in a later tick
		return
	resolve_bullet(result, w.data, float(bullet.flown))


## Where a bullet landed (now or after its flight): damage only from the authority body, then shot_fired.
func resolve_bullet(result: Dictionary, data: WeaponData, flight_s := 0.0) -> void:
	result["origin"] = eye_position()
	result["weapon"] = data.id
	result["flight_s"] = flight_s
	result["damage"] = 0.0
	result["killed"] = false
	if result.hit and result.collider is Hitbox:
		var hb := result.collider as Hitbox
		var target := hb.target
		var friendly := target is PlayerBody and (target as PlayerBody).team == team
		if not friendly and authority:   # friendly fire is off in LAST CALL; only the authority deals damage
			var vest := 0
			var helmet := 0
			if target is PlayerBody:
				vest = (target as PlayerBody).inventory.vest_level
				helmet = (target as PlayerBody).inventory.helmet_level
			if data.stun_s > 0.0:   # a taser (DR-058): stuns, never hurts
				if target is PlayerBody:
					(target as PlayerBody).stun(data.stun_s, self)
				shot_fired.emit(result)
				return
			var dmg := DamageRules.damage_for(data, hb.zone, result.distance, vest, helmet)
			result["damage"] = dmg
			if target and target.has_method("take_hit"):
				result["killed"] = target.take_hit(dmg, hb.zone, self, data.display_name) if target is PlayerBody \
					else target.take_hit(dmg, hb.zone, self)
	elif result.hit and result.collider is Vehicle and authority and data.stun_s <= 0.0:
		# SYS-W12 part 4: bullets on the painted body wear the vehicle down (a wreck won't drive); no player damage.
		(result.collider as Vehicle).take_bullet(DamageRules.damage_for(data, "torso", result.distance, 0, 0))
	shot_fired.emit(result)


# ---------------------------------------------------------------- items (CBT-013/014)

const THROW_FOR_ACTION := {
	InputCommand.Action.THROW_FRAG: "frag",
	InputCommand.Action.THROW_SMOKE: "smoke",
	InputCommand.Action.THROW_FLASH: "flash",
}

## Seconds of flashbang white-out left (CBT-009). Bots can't see; the HUD goes white.
var blind_left := 0.0


## Blinded by a flashbang: keeps the longer of the current and the new white-out.
func blind(seconds: float) -> void:
	blind_left = maxf(blind_left, seconds)

const MED_FOR_ACTION := {
	InputCommand.Action.USE_BANDAGE: "bandage",
	InputCommand.Action.USE_MEDKIT: "medkit",
	InputCommand.Action.USE_ADRENALINE: "adrenaline",
}


## True if using this med now would do anything (you have one and it can still heal you).
func can_use_med(kind: String) -> bool:
	return is_alive() and inventory.med_count(kind) > 0 and vitals.health < float(ItemTable.MEDS[kind].cap)


## The weapon lying within reach, if any (for the PICK UP button).
func weapon_loot_in_reach() -> LootItem:
	for l in _loot_in_reach():
		if str(l.info().get("kind", "")) == "weapon":
			return l
	return null


func _item_tick(cmd: InputCommand, pressed: int, dt: float) -> void:
	# Adrenaline keeps healing in the background.
	if _regen_left > 0.0:
		_regen_left -= dt
		vitals.health = minf(vitals.health + _regen_rate * dt, Vitals.MAX_HEALTH)

	# Throw a grenade (one-shot action). Not while healing; only the authority spends it and throws.
	var throw_kind: String = THROW_FOR_ACTION.get(cmd.action, "")
	if throw_kind != "" and authority and is_alive() and using_med == "" and inventory.consume_throwable(throw_kind):
		var l := Throwables.launch(eye_position(), cmd.yaw, cmd.pitch)
		threw.emit(throw_kind, l.pos, l.vel)

	# Start a med (one-shot action), if it would help.
	if cmd.action != InputCommand.Action.NONE and using_med == "":
		var kind: String = MED_FOR_ACTION.get(cmd.action, "")
		if kind != "" and can_use_med(kind):
			using_med = kind
			use_left = float(ItemTable.MEDS[kind].time)
			is_ads = false
			ads_amount = 0.0
			var w := current_weapon()
			if w:
				w.cancel_reload()

	# Using a med: interrupted by shooting or sprinting (CBT-013).
	if using_med != "":
		if (pressed & InputCommand.Flag.FIRE) or cmd.is_held(InputCommand.Flag.SPRINT):
			using_med = ""
		else:
			use_left -= dt
			if use_left <= 0.0:
				_finish_med(using_med)
				using_med = ""

	# Drop an item (CBT-014): only the authority changes the inventory and puts it on the ground.
	var drop_id := InputCommand.drop_item_of(cmd.action)
	if drop_id != "" and authority:
		drop_item(drop_id)

	_auto_pickup(pressed)


const THROW_S := 0.55


## 0 = not throwing; else how far through (0 … 1).
func throw_progress() -> float:
	return clampf(1.0 - throw_left / THROW_S, 0.01, 1.0) if throw_left > 0.0 and is_alive() else 0.0


## What this body is climbing right now: "climb" (over something), "ladder" or "".
func climb_kind() -> String:
	return "climb" if is_mantling() else "ladder" if is_climbing() else climb_seen


## Tells the body's looks where the edge or the ladder is (once, when the climb starts).
func _climb_look() -> void:
	var kind := climb_kind()
	if kind == human.climb.get("kind", ""):
		return
	human.climb = {}
	if kind == "ladder":
		var d := _ladder
		if d.is_empty():                       # someone else's: the ladder they are against
			var best := 1.0
			for n in get_tree().get_nodes_in_group(Ladder.GROUP):
				var l := (n as Ladder).data()
				var off := Vector2(global_position.x - l[0].x, global_position.z - l[0].z).length()
				if off < best and global_position.y < l[1].y + 0.5 and global_position.y > l[0].y - 0.5:
					best = off
					d = l
		if not d.is_empty():
			human.climb = {"kind": kind, "base": d[0], "top": d[1], "out": d[2]}
	elif kind == "climb":
		var edge := Vector3.INF
		if is_mantling() and _mantle_path.size() >= 3:
			var along := _mantle_path[2] - _mantle_path[1]
			along.y = 0.0
			edge = _mantle_path[2] - along.normalized() * (0.2 if _mantle_path.size() == 4 else Tuning.RADIUS + 0.15)
			edge.y = _mantle_path[1].y - 0.08
		elif is_inside_tree():
			var fwd := -global_basis.z
			edge = ClimbPose.find_edge(get_world_3d().direct_space_state, global_position, Vector3(fwd.x, 0, fwd.z).normalized(),
				1 << (WORLD_LAYER - 1), [get_rid()])
		if edge != Vector3.INF:
			human.climb = {"kind": kind, "edge": edge}


func helping() -> bool:
	return reviving != null or tending


## How far through using a med (0 … 1; 0 = not using one).
func med_progress() -> float:
	if using_med == "":
		return 0.0
	return clampf(1.0 - use_left / maxf(float(ItemTable.MEDS[using_med].time), 0.01), 0.01, 0.99)


func _finish_med(kind: String) -> void:
	if not inventory.consume_med(kind):
		return
	var spec: Dictionary = ItemTable.MEDS[kind]
	if spec.has("over"):
		_regen_left = float(spec.over)
		_regen_rate = float(spec.heal) / float(spec.over)
	else:
		vitals.health = maxf(vitals.health, minf(vitals.health + float(spec.heal), float(spec.cap)))
	healed.emit(kind)


const DROP_DISTANCE := 1.0           ## m in front of the feet
const DROP_NO_PICKUP_MS := 4000      ## the dropper doesn't auto-pick it straight back up


## CBT-014 AC3: drops all of one carried item (a stack of ammo, meds or grenades) on the ground in front.
## Returns how many were dropped (0 = had none). Under the water line it is lost (edge case).
func drop_item(item_id: String) -> int:
	if not is_alive() or not InputCommand.DROP_ITEMS.has(item_id):
		return 0
	var info := ItemTable.item(item_id)
	var n := 0
	match str(info.get("kind", "")):
		"ammo":
			n = inventory.take_ammo(str(info.ammo), inventory.ammo_count(str(info.ammo)))
		"med":
			n = inventory.med_count(str(info.med))
			inventory.meds[str(info.med)] = 0
		"throwable":
			n = inventory.throwable_count(str(info.throwable))
			inventory.throwables[str(info.throwable)] = 0
	if n <= 0:
		return 0
	var ahead := Vector3(-sin(rotation.y), 0.0, -cos(rotation.y)) * DROP_DISTANCE
	var pos := global_position + ahead
	if not is_inside_tree():
		return n
	# Something to land on within a few metres? If not (off the pier, into the harbour) it is lost.
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 1.0, 0), pos - Vector3(0, DROP_FALL_LIMIT, 0), ShotResolver.WORLD_MASK)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return n
	var l := LootItem.spawn(get_parent(), item_id, hit.position, n)
	l.no_pickup_by = self
	# Counted in physics ticks, not the wall clock: the same on every machine and in sims that run faster than
	# real time (L-242).
	l.no_pickup_until_tick = Engine.get_physics_frames() + int(ceil(DROP_NO_PICKUP_MS / 1000.0 * Engine.physics_ticks_per_second))
	return n


const DROP_FALL_LIMIT := 4.0         ## m: no ground within this below the drop spot = the water
var _full_told := {}                 ## loot instance id → true: "no room" already said for it


func _loot_in_reach() -> Array[LootItem]:
	var result: Array[LootItem] = []
	if not is_inside_tree():
		return result
	for n in get_tree().get_nodes_in_group("loot"):
		var l := n as LootItem
		if l and l.global_position.distance_to(global_position) <= LootItem.PICKUP_RANGE and not l.blocked_for(self):
			result.append(l)
	return result


## Pickup rules (CBT-014): ammo for your guns, meds you have room for, better armor and Cash are taken
## automatically; a weapon only when you press PICK UP (INTERACT) and no teammate needs reviving.
func _auto_pickup(pressed: int) -> void:
	var interact := (pressed & InputCommand.Flag.INTERACT) != 0 and downed_teammate_in_reach() == null
	for l in _loot_in_reach():
		var info := l.info()
		var got := 0
		match str(info.get("kind", "")):
			"ammo":
				if weapons.any(func(w: WeaponState) -> bool: return w.data.ammo_type == info.ammo):
					got = inventory.add_ammo(info.ammo, l.count())
			"med":
				got = inventory.add_med(info.med, l.count())
			"throwable":
				got = inventory.add_throwable(info.throwable, l.count())
			"attachment":
				# Snaps onto the weapon in hand if it fits an empty slot, else onto another carried weapon.
				var order := weapons.duplicate()
				if current_weapon():
					order.erase(current_weapon())
					order.push_front(current_weapon())
				for w in order:
					if (w as WeaponState).can_attach(info.attachment):
						(w as WeaponState).attach(info.attachment)
						got = 1
						break
			"vest":
				if int(info.level) > inventory.vest_level:
					if inventory.vest_level > 0:
						LootItem.spawn(get_parent(), "vest_%d" % inventory.vest_level, global_position)
					inventory.vest_level = int(info.level)
					got = 1
			"helmet":
				if int(info.level) > inventory.helmet_level:
					if inventory.helmet_level > 0:
						LootItem.spawn(get_parent(), "helmet_%d" % inventory.helmet_level, global_position)
					inventory.helmet_level = int(info.level)
					got = 1
			"cash":
				inventory.cash += l.count()
				got = l.count()
			"tag":
				var owner := l.owner_body as PlayerBody
				if owner and owner.team == team and owner != self and owner.is_dead() and not carried_tags.has(owner):
					carried_tags.append(owner)
					got = 1
			"clue":
				# Only the authority picks up (CLAUDE.md net rule; _auto_pickup runs on the authority only).
				if carried_clues.size() < MAX_CLUES and l.clue_id != "":
					carried_clues.append({"id": l.clue_id, "kind": l.clue_kind, "from_team": int(l.get_meta("dropped_by_team", -1))})
					got = 1
			"weapon":
				if interact:
					interact = false   # one weapon per press
					var dropped := give_weapon(load(info.weapon))
					if dropped:
						LootItem.spawn(get_parent(), dropped.id, global_position + Vector3(0.4, 0, 0))
						for a in dropped_attachments:   # its attachments fall with it
							LootItem.spawn(get_parent(), a, global_position + Vector3(0.4, 0, 0.4))
					got = 1
		if got > 0:
			l.take()
			picked_up.emit(l.item_id, got)
		elif str(info.get("kind", "")) in ["med", "throwable"] or (str(info.get("kind", "")) == "ammo" and \
				weapons.any(func(w: WeaponState) -> bool: return w.data.ammo_type == info.ammo)):
			if not _full_told.has(l.get_instance_id()):
				_full_told[l.get_instance_id()] = true
				pickup_full.emit(l.item_id)


# ---------------------------------------------------------------- stance & shape

## Eye height above the feet for the current state (cameras ease towards it).
func eye_height() -> float:
	if vehicle:
		return VEHICLE_EYE
	if vitals.life == Vitals.Life.DOWNED:
		return Tuning.DOWNED_EYE
	match stance:
		Stance.CROUCH: return Tuning.CROUCH_EYE
		Stance.PRONE: return Tuning.PRONE_EYE
	return Tuning.STAND_EYE


func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


static func height_for(s: Stance) -> float:
	match s:
		Stance.CROUCH: return Tuning.CROUCH_HEIGHT
		Stance.PRONE: return Tuning.PRONE_HEIGHT
	return Tuning.STAND_HEIGHT


## Changes stance if the taller shape fits (no ceiling in the way). Returns true if it changed.
func _set_stance(want: Stance) -> bool:
	if want == stance:
		return true
	if height_for(want) > height_for(stance) and not _has_headroom(height_for(want)):
		return false
	stance = want
	_apply_height(height_for(want))
	if want != Stance.CROUCH:
		_slide_left = 0.0
	return true


func _toggle_crouch() -> void:
	_set_stance(Stance.STAND if stance == Stance.CROUCH else Stance.CROUCH)


func _toggle_prone() -> void:
	_set_stance(Stance.STAND if stance == Stance.PRONE else Stance.PRONE)


func _try_stand() -> void:
	_set_stance(Stance.STAND)


func is_sliding() -> bool:
	return _slide_left > 0.0


# ---------------------------------------------------------------- vehicles (SYS-W12)

const VEHICLE_EYE := 1.2                ## m above the feet, seated in a vehicle
var vehicle: Vehicle                    ## the vehicle I'm in (null = on foot)
var vehicle_seat := -1                  ## 0 = driving
var _foot_layers := Vector2i.ZERO       ## collision layer and mask to restore when I get out


## The nearest vehicle with a free seat whose door I can reach (null = none).
func vehicle_in_reach() -> Vehicle:
	if not is_inside_tree() or vehicle or vitals.life != Vitals.Life.ALIVE:
		return null
	var best: Vehicle = null
	var best_d := INF
	for n in get_tree().get_nodes_in_group(Vehicle.GROUP):
		var v := n as Vehicle
		if v.free_seat() < 0 or not v.in_reach(global_position):
			continue
		var d := v.global_position.distance_squared_to(global_position)
		if d < best_d:
			best = v
			best_d = d
	return best


func _try_enter_vehicle() -> bool:
	var v := vehicle_in_reach()
	if v == null:
		return false
	enter_vehicle(v, v.free_seat())
	return true


## Into `seat` of `v` (0 = the driver's seat). Weapons are lowered; nothing collides with me while inside.
func enter_vehicle(v: Vehicle, seat: int) -> void:
	if v.occupants[seat] != null:
		return
	_set_stance_forced(Stance.STAND)
	_slide_left = 0.0
	_ladder = []
	seated = false
	is_sprinting = false
	is_ads = false
	reviving = null
	vehicle = v
	vehicle_seat = seat
	v.occupants[seat] = self
	_foot_layers = Vector2i(collision_layer, collision_mask)
	collision_layer = 0
	collision_mask = 0
	var t := v.seat_transform(seat)
	global_position = t.origin
	rotation.y = v.global_rotation.y
	velocity = Vector3.ZERO
	reset_physics_interpolation()


# ---------------------------------------------------------------- swimming (SYS-D3, D-1171)

const SWIM_FEET := 1.35                 ## m below the surface: the head stays above the water
const SWIM_SPEED := 1.3                 ## m/s (sprint: SWIM_SPRINT)
const SWIM_SPRINT := 1.9
const SWIM_ACCEL := 3.0
var swimming := false                   ## worked out from where the body is each tick (the same on every machine)


## Deep water here (the map's water areas, deeper than chest height)? Nobody drowns.
func in_water(p := global_position) -> bool:
	return vehicle == null and p.y < Waves.SEA_Y - 0.9 and Waves.is_water(p.x, p.z)


## A tick in the water: float up to the surface, swim slowly (a bit faster with sprint), always standing (treading
## water); no shooting, items or stances. A downed swimmer still floats (their bleed-out timer runs as on land).
func _swim_tick(cmd: InputCommand, dt: float, downed_now: bool) -> void:
	if downed_now and authority:
		var being_revived := Engine.get_physics_frames() - _revive_frame <= 1
		if vitals.tick(dt, being_revived) == Vitals.Life.DEAD:
			_die(null)
			return
	if stance != Stance.STAND:
		_set_stance_forced(Stance.STAND)
	_slide_left = 0.0
	seated = false
	is_ads = false
	ads_amount = 0.0
	reviving = null
	rotation.y = cmd.yaw
	var wish := Vector3(cmd.move.x, 0.0, -cmd.move.y)
	if wish.length_squared() > 1.0:
		wish = wish.normalized()
	wish = Basis(Vector3.UP, cmd.yaw) * wish
	is_sprinting = not downed_now and cmd.is_held(InputCommand.Flag.SPRINT) and cmd.move.y >= Tuning.SPRINT_MIN_FORWARD
	var speed := SWIM_SPRINT if is_sprinting else SWIM_SPEED
	if downed_now:
		speed *= 0.4
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(wish * speed, SWIM_ACCEL * dt)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	velocity.y = clampf((Waves.SEA_Y - SWIM_FEET - global_position.y) * 3.0, -4.0, 2.0)
	if not downed_now and cmd.move.y > 0.5 and _try_ladder():
		return
	move_and_slide()
	_keep_personal_space()


## Out of the vehicle by the nearest free door (`forced`: water, death, a respawn — out wherever possible).
func leave_vehicle(forced := false) -> bool:
	if vehicle == null:
		return false
	var v := vehicle
	var spot := Vector3.INF
	for p: Vector3 in v.exit_points(vehicle_seat):
		if _space_free(p):
			spot = p
			break
	if spot == Vector3.INF:
		if not forced:
			return false                   # boxed in: stay inside
		spot = v.forced_exit(vehicle_seat)
	v.occupants[vehicle_seat] = null
	vehicle = null
	vehicle_seat = -1
	collision_layer = _foot_layers.x
	collision_mask = _foot_layers.y
	global_position = spot
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	return true


## True when a standing body fits at `feet` (no walls, no other people).
func _space_free(feet: Vector3) -> bool:
	if not is_inside_tree():
		return true
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = radius() + 0.03 if pace else 0.35
	cap.height = 1.7
	q.shape = cap
	q.transform = Transform3D(Basis.IDENTITY, feet + Vector3(0, 0.95, 0))
	q.collision_mask = 1 | (1 << (PLAYER_LAYER - 1))
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Online, for people drawn from snapshots (puppets): just who sits where, no physics changes (SYS-W12 part 2).
func net_seat(v: Vehicle, seat: int) -> void:
	if vehicle == v and vehicle_seat == seat:
		return
	if vehicle and vehicle_seat >= 0 and vehicle.occupants[vehicle_seat] == self:
		vehicle.occupants[vehicle_seat] = null
	vehicle = v
	vehicle_seat = seat
	if v:
		v.occupants[seat] = self
	# Inside, nothing bumps into me (the driver's phone moves the vehicle ahead of my drawn position).
	collision_layer = 0 if v else (1 << (PLAYER_LAYER - 1) if vitals.life != Vitals.Life.DEAD else 0)


func _vehicle_tick(cmd: InputCommand, dt: float, downed_now: bool) -> void:
	if (cmd.action == InputCommand.Action.VEHICLE or downed_now) and leave_vehicle(downed_now):
		return
	if vehicle_seat == 0:
		vehicle.drive(cmd, dt)
	global_position = vehicle.seat_transform(vehicle_seat).origin
	velocity = Vector3.ZERO
	# Passengers can shoot within their arc (SYS-W12 part 3): they turn to aim; out of the arc, weapon down.
	var weapon := current_weapon()
	var can_aim := weapon != null and not downed_now and not surrendered and vehicle.can_shoot_from(vehicle_seat, cmd.yaw)
	rotation.y = cmd.yaw if can_aim else vehicle.global_rotation.y
	is_ads = can_aim and cmd.is_held(InputCommand.Flag.ADS) and not weapon.is_reloading()
	sync_hitboxes()
	if can_aim and not replaying:
		_weapon_tick(cmd, cmd.buttons & ~_prev_buttons_before, dt)


const SEAT_GROUP := "seat"
const SEAT_REACH := 1.6                 ## m from a seat to sit on it


## Sits on the nearest free seat in reach (a Node3D in the "seat" group, facing its −Z). DATE-002.
func _try_sit() -> bool:
	if not is_inside_tree() or vitals.life != Vitals.Life.ALIVE:
		return false
	var best: Node3D = null
	var best_d := SEAT_REACH
	for n in get_tree().get_nodes_in_group(SEAT_GROUP):
		var seat := n as Node3D
		var d := Vector2(seat.global_position.x - global_position.x, seat.global_position.z - global_position.z).length()
		if d < best_d and not seat.has_meta("taken_by") and not _inside_someones_space(seat.global_position):
			best = seat
			best_d = d
	if best == null:
		return false
	_set_stance_forced(Stance.STAND)
	_slide_left = 0.0
	is_sprinting = false
	velocity = Vector3.ZERO
	global_position = best.global_position
	rotation.y = best.global_rotation.y
	seated = true
	return true


## Personal space (HUB-004, D-1061): in social spaces only (date spots now; the hub later) the scene lists the
## people whose boundary I must keep out of. Never set in a match, so it never applies in combat (AC4). The server
## applies the same rule to the spots it shares, so a modified phone can't crowd anyone either.
const PERSONAL_SPACE_M := 1.0
var keep_out_of: Array[Node3D] = []


func _inside_someones_space(at: Vector3) -> bool:
	for n in keep_out_of:
		if is_instance_valid(n) and n.visible and Vector2(at.x - n.global_position.x, at.z - n.global_position.z).length() < PERSONAL_SPACE_M:
			return true
	return false


func _keep_personal_space() -> void:
	for n in keep_out_of:
		if not is_instance_valid(n) or not n.visible:
			continue
		var away := Vector2(global_position.x - n.global_position.x, global_position.z - n.global_position.z)
		if away.length() >= PERSONAL_SPACE_M:
			continue
		if away.length() < 0.01:
			away = Vector2(sin(rotation.y), cos(rotation.y))   # exactly on top: step back the way I'm facing from
		away = away.normalized() * PERSONAL_SPACE_M
		global_position = Vector3(n.global_position.x + away.x, global_position.y, n.global_position.z + away.y)


func is_climbing() -> bool:
	return not _ladder.is_empty()


## Grabs a ladder we are walking into while facing it (CBT-001).
func _try_ladder() -> bool:
	if not is_inside_tree() or vitals.life != Vitals.Life.ALIVE or reviving != null:
		return false
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var feet := global_position
	for n: Variant in ways.ladders if ways else get_tree().get_nodes_in_group(Ladder.GROUP):
		var d: Array = n if ways else (n as Ladder).data()
		var bottom: Vector3 = d[0]
		var top: Vector3 = d[1]
		var out: Vector3 = d[2]
		var on := KvWays.beside(d, feet.y)      # a mast leans
		var rel := Vector3(feet.x - on.x, 0.0, feet.z - on.z)
		var ahead := rel.dot(out)
		if ahead < 0.0 or ahead > Tuning.RADIUS + Tuning.LADDER_REACH or absf(rel.dot(out.cross(Vector3.UP))) > Ladder.WIDTH:
			continue
		if feet.y < bottom.y - 0.3 or feet.y > top.y - 0.6 or fwd.dot(-out) < 0.6:
			continue
		_ladder = d
		_set_stance_forced(Stance.STAND)
		_slide_left = 0.0
		is_sprinting = false
		is_ads = false
		ads_amount = 0.0
		velocity = Vector3.ZERO
		var snap := KvWays.beside(d, maxf(feet.y, bottom.y)) + out * (radius() + Tuning.LADDER_GAP)
		global_position = Vector3(snap.x, maxf(feet.y, bottom.y), snap.z)
		return true
	return false


func _ladder_tick(cmd: InputCommand, pressed: int, dt: float, downed_now: bool) -> void:
	var bottom: Vector3 = _ladder[0]
	var top: Vector3 = _ladder[1]
	var out: Vector3 = _ladder[2]
	is_sprinting = false
	var kind: String = _ladder[3] if _ladder.size() > 3 else ""
	var up := clampf(cmd.move.y, -1.0, 1.0)
	if kind == "edge" and not downed_now:      # by the hands: up, or let go, and not for long
		if pressed & InputCommand.Flag.JUMP:
			up = 1.0
			pressed &= ~InputCommand.Flag.JUMP
		if pace:
			pace.breath = maxf(pace.breath - dt / KvWays.HANG_S, 0.0)
			downed_now = pace.breath <= 0.0
	elif kind == "pins" and pace:              # whoever stands still on a pin gets their breath back
		if up > 0.0:
			pace.breath = maxf(pace.breath - KvWays.PIN_BREATH * dt, 0.0)
			up *= lerpf(0.3, 1.0, smoothstep(0.0, 0.2, pace.breath))
		else:
			pace.breath = minf(pace.breath + 0.7 * dt / KvPace.REST_S, 1.0)
	if downed_now or (pressed & InputCommand.Flag.JUMP) != 0:
		_ladder = []                       # let go: knocked down falls, a jump pushes off the ladder
		velocity = Vector3.ZERO if downed_now else out * Tuning.LADDER_PUSH + Vector3(0, 1.5, 0)
		move_and_slide()
		return
	var before := global_position
	var p := before
	p.y += up * (KvWays.CLIMB[_ladder[3]] if _ladder.size() > 3 else Tuning.CLIMB_SPEED) * dt
	if p.y >= top.y - 0.05:
		# Step off onto the ledge with the climb-over path. A leaning one says itself where that is.
		var _ladder_end: Vector3 = _ladder[4] if _ladder.size() > 4 else Vector3.INF
		_ladder = []
		var onto: Vector3 = _ladder_end if _ladder_end.is_finite() else top - out * (radius() + 0.35)
		_mantle_path = PackedVector3Array([before, Vector3(before.x, top.y + 0.08, before.z), onto + Vector3(0, 0.02, 0)])
		_mantle_done = 0.0
		_mantle_exit = Vector3.ZERO
		if ways:                               # hands first, then a knee: not faster than the climb was
			_mantle_times = PackedFloat32Array([0.0, 0.15, 0.95])
			way_now = "up"
		velocity = Vector3.ZERO
		_mantle_tick(dt)
		return
	if p.y <= bottom.y and cmd.move.y < 0.0:
		p.y = bottom.y
		_ladder = []                       # feet on the ground: off the ladder
	if top.x != bottom.x or top.z != bottom.z:
		var lean := KvWays.beside([bottom, top], p.y) - KvWays.beside([bottom, top], before.y)
		p += Vector3(lean.x, 0, lean.z)
	global_position = p
	velocity = Vector3.ZERO
	if not replaying:
		_step_distance += absf(p.y - before.y)
		if _step_distance >= 0.6:          # a hand-and-foot clank every couple of rungs
			_step_distance = 0.0
			footstep.emit("metal", 0.5)


func is_mantling() -> bool:
	return not _mantle_path.is_empty()


func _start_slide() -> void:
	if not _set_stance(Stance.CROUCH):
		return
	_slide_left = Tuning.SLIDE_TIME
	_slide_dir = Vector3(velocity.x, 0.0, velocity.z).normalized()
	is_sprinting = false
	if pace:
		pace.breath = maxf(pace.breath - KvPace.SLIDE_BREATH, 0.0)      # it costs, so nobody goes through the night on one hip


## The random cone a shot leaves in right now, in degrees: hip or aimed, moving, stance (the crosshair shows it).
func current_spread_deg() -> float:
	var w := current_weapon()
	if w == null:
		return 0.0
	var moving := horizontal_speed() > 0.5
	return lerpf(w.data.hip_spread_deg + (w.data.move_spread_deg if moving else 0.0), w.data.ads_spread_deg, ads_amount) * stance_spread()


## Bullet spread multiplier for the current stance (prone and crouched aim is steadier).
func stance_spread() -> float:
	match stance:
		Stance.CROUCH: return Tuning.CROUCH_SPREAD
		Stance.PRONE: return Tuning.PRONE_SPREAD
	return 1.0


## True if a capsule of `height` would fit here (no ceiling in the way).
func _has_headroom(height: float = Tuning.STAND_HEIGHT) -> bool:
	return _capsule_fits(global_position, height)


## True if a body capsule of `height` with its feet at `feet` touches no world geometry.
func _capsule_fits(feet: Vector3, height: float) -> bool:
	var probe := CapsuleShape3D.new()
	probe.radius = radius() - 0.02
	probe.height = maxf(height - 0.04, probe.radius * 2.0)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform = Transform3D(Basis(), feet + Vector3(0.0, height * 0.5 + 0.02, 0.0))
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


# ---------------------------------------------------------------- vault & mantle (Step 1.8)

## The edge a jump would climb over from here (for the button), INF = none. Changes nothing.
func could_climb_over() -> Vector3:
	var before := get_move_state()
	var v := velocity
	var was := replaying
	replaying = true
	var edge := _mantle_path[1] if _try_mantle() else Vector3.INF
	replaying = was
	set_move_state(before)
	velocity = v
	return edge


## Looks for a low wall, crate or ledge right in front (MANTLE_MIN–MANTLE_MAX high). Thick enough to stand
## on → climb onto it (mantle). Thin wall with room behind → go over it (vault). Sets up the climb path and
## returns true, or returns false (then JUMP does a normal jump). Only rays and shape checks: deterministic.
func _try_mantle() -> bool:
	if vitals.life != Vitals.Life.ALIVE or reviving != null:
		return false
	var space := get_world_3d().direct_space_state
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var feet := global_position
	var reach := Tuning.RADIUS + Tuning.MANTLE_REACH
	# 1. Something solid at knee height in front of us…
	var knee := _ray(space, feet + Vector3(0, Tuning.MANTLE_MIN - 0.1, 0), fwd * reach)
	if knee.is_empty() or (knee.normal as Vector3).y > 0.5:
		return false
	# 2. …that is open above the highest ledge we can climb…
	var face_dist := Vector2(knee.position.x - feet.x, knee.position.z - feet.z).length()
	if not _ray(space, feet + Vector3(0, Tuning.MANTLE_MAX + 0.15, 0), fwd * (face_dist + 0.35)).is_empty():
		return false
	# 3. Find the top surface just past the near face.
	var face := Vector3(knee.position.x, feet.y, knee.position.z)
	var top_hit := _ray(space, face + fwd * 0.12 + Vector3(0, Tuning.MANTLE_MAX + 0.15, 0), Vector3(0, -(Tuning.MANTLE_MAX + 0.1), 0))
	if top_hit.is_empty() or (top_hit.normal as Vector3).y < 0.7:
		return false
	var top: float = top_hit.position.y
	var rise := top - feet.y
	if rise < Tuning.MANTLE_MIN - 0.15 or rise > Tuning.MANTLE_MAX:
		return false
	var path := PackedVector3Array([feet, Vector3(feet.x, top + 0.08, feet.z)])
	# Mantle: room to stand on top, a body-width in from the edge.
	var onto := face + fwd * (Tuning.RADIUS + 0.15)
	onto.y = top + 0.02
	var deep := _ray(space, onto + Vector3(0, 0.3, 0), Vector3(0, -0.45, 0))
	if not deep.is_empty() and absf(deep.position.y - top) < 0.12 and _capsule_fits(onto, Tuning.STAND_HEIGHT):
		path.append(onto)
		_mantle_exit = Vector3.ZERO
	else:
		# Vault: thin wall, clear ground on the far side.
		var over := face + fwd * 0.2
		over.y = top + 0.08
		var land_xz := face + fwd * Tuning.VAULT_DEPTH
		var ground := _ray(space, Vector3(land_xz.x, top + 0.3, land_xz.z), Vector3(0, -(rise + 1.5), 0))
		if ground.is_empty():
			return false
		var land := Vector3(land_xz.x, ground.position.y + 0.02, land_xz.z)
		if not _capsule_fits(Vector3(over.x, top + 0.1, over.z), Tuning.CROUCH_HEIGHT) or not _capsule_fits(land, Tuning.STAND_HEIGHT):
			return false
		path.append(over)
		path.append(land)
		_mantle_exit = fwd * Tuning.WALK_SPEED * 0.6
	_set_stance_forced(Stance.STAND)
	_mantle_path = path
	way_now = "over"
	_mantle_done = 0.0
	_slide_left = 0.0
	is_sprinting = false
	velocity = Vector3.ZERO
	ads_amount = 0.0
	if not replaying:
		footstep.emit("hard", 0.7)
	return true


## Starts one of the ways of Kaalvansh. With `near`: only when its edge is that close (someone who runs leaps by themselves).
func _take_way(w: Dictionary, near := INF) -> bool:
	if w.is_empty() or Vector2(w.at.x - global_position.x, w.at.z - global_position.z).length() > near:
		return false
	_set_stance_forced(Stance.STAND)
	_mantle_path = w.path
	_mantle_times = w.times
	_mantle_exit = w.exit
	_then_ladder = w.ladder
	if w.has("breath") and pace:
		pace.breath = maxf(pace.breath - float(w.breath), 0.0)
	_mantle_done = 0.0
	_slide_left = 0.0
	velocity = Vector3.ZERO
	way_now = w.what
	return true


## The ground moves with everybody on it, also with whoever climbs, hangs or flies.
func carried(by: Vector3) -> void:
	if by == Vector3.ZERO:
		return
	global_position += by
	for i in _mantle_path.size():
		_mantle_path[i] += by
	for l: Array in [_ladder, _then_ladder]:
		if not l.is_empty() and not (ways and ways.moves(l)):
			l[0] += by
			l[1] += by
			if l.size() > 4:
				l[4] += by


## Lets go of everything (before the body is put somewhere else).
func stop_climbing() -> void:
	_mantle_path = PackedVector3Array()
	_mantle_times = PackedFloat32Array()
	_then_ladder = []
	_ladder = []


## Moves the body along the climb path (kinematic, collisions off until the end).
func _mantle_tick(dt: float) -> void:
	if not _mantle_times.is_empty():
		_mantle_done += dt
		var n := _mantle_times.size()
		for i in range(1, n):
			if _mantle_done < _mantle_times[i]:
				global_position = _mantle_path[i - 1].lerp(_mantle_path[i], inverse_lerp(_mantle_times[i - 1], _mantle_times[i], _mantle_done))
				return
		global_position = _mantle_path[n - 1]
		var deep := _mantle_path[0].y - _mantle_path[n - 1].y if way_now == "drop" else 0.0
		velocity = _mantle_exit
		_ladder = _then_ladder
		_then_ladder = []
		_mantle_path = PackedVector3Array()
		_mantle_times = PackedFloat32Array()
		if deep > 0.0 and not replaying:
			came_down.emit(deep)
		return
	_mantle_done += Tuning.MANTLE_SPEED * dt
	var left := _mantle_done
	for i in range(1, _mantle_path.size()):
		var seg := _mantle_path[i] - _mantle_path[i - 1]
		var length := seg.length()
		if left <= length:
			global_position = _mantle_path[i - 1] + seg * (left / maxf(length, 0.001))
			return
		left -= length
	global_position = _mantle_path[_mantle_path.size() - 1]
	velocity = _mantle_exit
	_mantle_path = PackedVector3Array()


func _set_stance_forced(want: Stance) -> void:
	if stance != want:
		stance = want
		_apply_height(height_for(want))


func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, along: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, from + along, 1 << (WORLD_LAYER - 1), [get_rid()])
	return space.intersect_ray(q)


## Everything about movement that carries from one tick to the next, besides position and velocity.
## Online prediction saves it per tick and puts it back before re-simulating (Step 1.7/1.8).
func get_move_state() -> Array:
	return [stance, _slide_left, _slide_dir, _mantle_path, _mantle_done, _mantle_exit, _prev_buttons, is_sprinting, _ladder, seated, _mantle_times, _then_ladder]


func set_move_state(m: Array) -> void:
	_set_stance_forced(m[0])
	_slide_left = m[1]
	_slide_dir = m[2]
	_mantle_path = m[3]
	_mantle_done = m[4]
	_mantle_exit = m[5]
	_prev_buttons = m[6]
	is_sprinting = m[7]
	_ladder = m[8] if m.size() > 8 else []
	seated = m[9] if m.size() > 9 else false
	_mantle_times = m[10] if m.size() > 10 else PackedFloat32Array()
	_then_ladder = m[11] if m.size() > 11 else []


func _apply_height(height: float) -> void:
	var capsule := _shape.shape as CapsuleShape3D
	capsule.radius = radius()
	capsule.height = maxf(height, Tuning.RADIUS * 2.0)
	_shape.position = Vector3(0.0, capsule.height * 0.5, 0.0)   # origin stays at the feet
	var k := height / Tuning.STAND_HEIGHT
	if _squash:
		_squash.scale = Vector3(1.0, k, 1.0)
	for i in _hitboxes.size():
		var spec: Array = HITBOXES[i]
		var size: Vector3 = spec[1]
		var pos: Vector3 = spec[2]
		((_hitboxes[i].get_child(0) as CollisionShape3D).shape as BoxShape3D).size = Vector3(size.x, size.y * k, size.z)
		_hitboxes[i].position = Vector3(pos.x, pos.y * k, pos.z)
