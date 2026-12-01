class_name PlayerBody
extends CharacterBody3D
## A player's body in the world — used for the local player, bots and (later) remote players.
## apply_command() is THE gameplay rule (T-19): movement, weapons and reviving all happen here from an
## InputCommand, so offline play, bots and the authoritative server behave identically.
## Health and the downed state live in `vitals` (CBT-004/005).

const Tuning := preload("res://game/sim/movement_tuning.gd")

enum Stance { STAND, CROUCH }

const WORLD_LAYER := 1
const PLAYER_LAYER := 2
const OWN_BODY_RENDER_LAYER := 2   ## hidden from the first-person camera
const REVIVE_RANGE := 1.8          ## m between reviver and downed teammate

## Every bullet this body fires: where it went and what it hit (effects, hit markers, DPS readout).
signal shot_fired(result: Dictionary)
## This body was hit. `from` is the shooter (for damage-direction arrows).
signal damaged(amount: float, from: Node)
signal downed(by: Node)
signal died(by: Node)
signal revived(by: Node)
## Something was picked up (for the HUD), e.g. ("ammo_rifle", 30).
signal picked_up(item_id: String, amount: int)
## A med finished (for the HUD).
signal healed(kind: String)
## Left the match safely through an extraction (LAST CALL).
signal extracted_out
## A footstep (UX-001): surface "hard"/"metal", loudness 0–1 (sprint loud, crouch quiet).
signal footstep(surface: String, loudness: float)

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
var is_bot := false                  ## bots never take part in social features (MM-003, LC rules)
var vitals := Vitals.new()
var inventory := Inventory.new()
var using_med := ""                  ## med being applied right now ("" = none)
var use_left := 0.0                  ## s left on the current med
var _regen_left := 0.0               ## adrenaline: s of healing left
var _regen_rate := 0.0               ## HP per second
var stance: Stance = Stance.STAND
var is_sprinting := false
var pitch := 0.0
var shooter_id := 1                  ## seeds bullet spread; unique per player in a match
var weapons: Array[WeaponState] = []
var current_slot := 0
var ads_amount := 0.0                ## 0 = hip, 1 = fully aiming down sights
var is_ads := false
var reviving: PlayerBody = null      ## teammate this body is reviving right now (for HUD)
var extracted := false               ## left the match safely (LAST CALL extraction)
## Online roles (Step 1.7). authority = this copy decides damage, pickups, meds and revives (offline or
## the server). A predicted body (your own, on your phone) only moves/aims/shoots for feel; a puppet
## (everyone else on your phone) is placed from server snapshots and never simulated.
var authority := true
var puppet := false
var replaying := false               ## re-simulating old commands after a server correction: no effects
var interact_held := false           ## INTERACT held this tick (vault terminals, payphones)
var carried_tags: Array[PlayerBody] = []   ## eliminated teammates' tags (Payphone Rescue)
var _step_distance := 0.0
var _prev_buttons := 0
var _tick := 0
var _revive_frame := -10             ## physics frame when a teammate last worked on reviving us
var _hitboxes: Array[Hitbox] = []

@onready var _shape: CollisionShape3D = $CollisionShape3D
@onready var _visual: Node3D = $Visual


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
	_apply_height(Tuning.STAND_HEIGHT)


# ---------------------------------------------------------------- the per-tick rule

func apply_command(cmd: InputCommand, dt: float) -> void:
	if vitals.life == Vitals.Life.DEAD or extracted or puppet:
		return
	var pressed := cmd.buttons & ~_prev_buttons   # buttons that went down this tick
	_prev_buttons = cmd.buttons
	_tick = cmd.tick
	interact_held = cmd.is_held(InputCommand.Flag.INTERACT)
	var downed_now := vitals.life == Vitals.Life.DOWNED

	rotation.y = cmd.yaw
	pitch = clampf(cmd.pitch, -Tuning.MAX_PITCH, Tuning.MAX_PITCH)

	if downed_now and authority:
		var being_revived := Engine.get_physics_frames() - _revive_frame <= 1
		if vitals.tick(dt, being_revived) == Vitals.Life.DEAD:
			_die(null)
			return
	elif pressed & InputCommand.Flag.CROUCH:
		_toggle_crouch()

	var wish := Vector3(cmd.move.x, 0.0, -cmd.move.y)
	if wish.length_squared() > 1.0:
		wish = wish.normalized()
	wish = Basis(Vector3.UP, cmd.yaw) * wish

	# Reviving: hold Interact next to a downed teammate, standing still and not shooting.
	reviving = null
	if authority and not downed_now and cmd.is_held(InputCommand.Flag.INTERACT) and not cmd.is_held(InputCommand.Flag.FIRE):
		var target := downed_teammate_in_reach()
		if target:
			reviving = target
			wish = Vector3.ZERO
			if target.receive_revive(dt, self):
				reviving = null

	if not downed_now and authority:
		_item_tick(cmd, pressed, dt)

	var weapon := current_weapon()
	var firing := weapon != null and cmd.is_held(InputCommand.Flag.FIRE) and not downed_now
	is_ads = weapon != null and not downed_now and cmd.is_held(InputCommand.Flag.ADS) and not weapon.is_reloading()
	is_sprinting = not downed_now and cmd.is_held(InputCommand.Flag.SPRINT) and stance == Stance.STAND \
		and cmd.move.y >= Tuning.SPRINT_MIN_FORWARD and not firing and not is_ads
	var speed := Tuning.WALK_SPEED
	if downed_now:
		speed = Tuning.CRAWL_SPEED
	elif is_sprinting:
		speed = Tuning.SPRINT_SPEED
	elif stance == Stance.CROUCH:
		speed = Tuning.CROUCH_SPEED
	if weapon and ads_amount > 0.0:
		speed *= lerpf(1.0, weapon.data.ads_move_factor, ads_amount)
	if using_med != "":
		speed *= 0.5   # walk slowly while patching up

	var on_floor := is_on_floor()
	var accel := Tuning.GROUND_ACCEL if on_floor else Tuning.AIR_ACCEL
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(wish * speed, accel * dt)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if on_floor and (pressed & InputCommand.Flag.JUMP) and not downed_now:
		if stance == Stance.CROUCH:
			_try_stand()   # jump while crouched = stand up first (common mobile-shooter habit)
		else:
			velocity.y = Tuning.JUMP_VELOCITY
	elif not on_floor:
		velocity.y -= Tuning.GRAVITY * dt

	var before := global_position
	move_and_slide()
	sync_hitboxes()
	if not replaying:
		_footsteps(before, downed_now)
	if not downed_now and using_med == "" and not replaying:
		_weapon_tick(cmd, pressed, dt)


## One footstep every ~0.7 m on the ground (0.55 m sprinting). Containers ring like metal.
func _footsteps(before: Vector3, downed_now: bool) -> void:
	if not is_on_floor():
		return
	_step_distance += Vector2(global_position.x - before.x, global_position.z - before.z).length()
	var stride := 0.55 if is_sprinting else 0.7
	if _step_distance < stride:
		return
	_step_distance = 0.0
	var loud := 1.0 if is_sprinting else (0.35 if stance == Stance.CROUCH or downed_now else 0.6)
	var surface := "hard"
	var floor_col := get_last_slide_collision()
	if floor_col and floor_col.get_collider() is Node and str((floor_col.get_collider() as Node).name).contains("containers") and global_position.y > 2.0:
		surface = "metal"
	footstep.emit(surface, loud)


# ---------------------------------------------------------------- health (CBT-004/005)

## Called by a bullet. Damage already includes armor. Returns true if this hit downed or killed us.
func take_hit(damage: float, _zone: String, from: Node) -> bool:
	if vitals.life == Vitals.Life.DEAD:
		return false
	var before := vitals.life
	var after := vitals.take_damage(damage, has_standing_teammate())
	damaged.emit(damage, from)
	if after == before:
		return false
	if after != Vitals.Life.ALIVE:
		using_med = ""
		_regen_left = 0.0
	if after == Vitals.Life.DOWNED:
		_apply_height(Tuning.DOWNED_HEIGHT)
		stance = Stance.STAND
		ads_amount = 0.0
		downed.emit(from)
	elif after == Vitals.Life.DEAD:
		_die(from)
	return true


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


## Online: apply the server's stance/life to a predicted or puppet body (Step 1.7).
func set_net_state(crouch: bool, life: int, now_extracted: bool) -> void:
	if now_extracted and not extracted:
		extract()
		return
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
			_apply_height(Tuning.DOWNED_HEIGHT)
		return
	var want := Stance.CROUCH if crouch else Stance.STAND
	if want != stance or old_life != Vitals.Life.ALIVE:
		stance = want
		_apply_height(Tuning.CROUCH_HEIGHT if crouch else Tuning.STAND_HEIGHT)


## Team colour on the visor so friends and enemies are easy to tell apart.
func set_visor_color(c: Color) -> void:
	var visor := get_node_or_null("Visual/Visor") as MeshInstance3D
	if visor == null:
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.8
	visor.material_override = m


## Puts the body back in play with full health (practice modes, tests).
func respawn(at: Vector3) -> void:
	vitals.reset()
	extracted = false
	carried_tags.clear()
	global_position = at
	velocity = Vector3.ZERO
	stance = Stance.STAND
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
func give_weapon(data: WeaponData) -> WeaponData:
	var ws := WeaponState.new(data)
	ws.inventory = inventory
	var dropped: WeaponData = null
	if data.slot == "sidearm":
		for i in weapons.size():
			if weapons[i].data.slot == "sidearm":
				dropped = weapons[i].data
				weapons[i] = ws
				return dropped
		weapons.append(ws)
	else:
		var primaries := weapons.filter(func(w: WeaponState) -> bool: return w.data.slot == "primary")
		if primaries.size() < 2:
			weapons.insert(primaries.size(), ws)   # primaries first, sidearm last
		else:
			var idx := current_slot if weapons[current_slot].data.slot == "primary" else 0
			dropped = weapons[idx].data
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
	var moving := horizontal_speed() > 0.5
	for i in shots:
		var spread := lerpf(w.data.hip_spread_deg + (w.data.move_spread_deg if moving else 0.0), w.data.ads_spread_deg, ads_amount)
		var seed := ShotResolver.shot_seed(shooter_id, _tick, w.shots_fired)
		var aim := ShotResolver.spread_direction(aim_direction(), spread, seed)
		for pellet in w.data.pellets:   # shotguns fire several pellets per shot
			var dir := aim if w.data.pellets == 1 else ShotResolver.spread_direction(aim, w.data.pellet_spread_deg, seed + pellet + 1)
			_fire_bullet(space, dir, w, exclude)
		w.add_shot_recoil()


func _fire_bullet(space: PhysicsDirectSpaceState3D, dir: Vector3, w: WeaponState, exclude: Array[RID]) -> void:
	var result := ShotResolver.trace(space, eye_position(), dir, w.data, exclude)
	result["origin"] = eye_position()
	result["weapon"] = w.data.id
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
			var dmg := DamageRules.damage_for(w.data, hb.zone, result.distance, vest, helmet)
			result["damage"] = dmg
			if target and target.has_method("take_hit"):
				result["killed"] = target.take_hit(dmg, hb.zone, self)
	shot_fired.emit(result)


# ---------------------------------------------------------------- items (CBT-013/014)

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

	_auto_pickup(pressed)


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


func _loot_in_reach() -> Array[LootItem]:
	var result: Array[LootItem] = []
	if not is_inside_tree():
		return result
	for n in get_tree().get_nodes_in_group("loot"):
		var l := n as LootItem
		if l and l.global_position.distance_to(global_position) <= LootItem.PICKUP_RANGE:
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
			"weapon":
				if interact:
					interact = false   # one weapon per press
					var dropped := give_weapon(load(info.weapon))
					if dropped:
						LootItem.spawn(get_parent(), dropped.id, global_position + Vector3(0.4, 0, 0))
					got = 1
		if got > 0:
			l.take()
			picked_up.emit(l.item_id, got)


# ---------------------------------------------------------------- stance & shape

## Eye height above the feet for the current state (cameras ease towards it).
func eye_height() -> float:
	if vitals.life == Vitals.Life.DOWNED:
		return Tuning.DOWNED_EYE
	return Tuning.CROUCH_EYE if stance == Stance.CROUCH else Tuning.STAND_EYE


func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func _toggle_crouch() -> void:
	if stance == Stance.STAND:
		stance = Stance.CROUCH
		_apply_height(Tuning.CROUCH_HEIGHT)
	else:
		_try_stand()


func _try_stand() -> void:
	if _has_headroom():
		stance = Stance.STAND
		_apply_height(Tuning.STAND_HEIGHT)


## True if a standing capsule would fit here (no ceiling in the way).
func _has_headroom() -> bool:
	var probe := CapsuleShape3D.new()
	probe.radius = Tuning.RADIUS - 0.02
	probe.height = Tuning.STAND_HEIGHT - 0.04
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform = Transform3D(Basis(), global_position + Vector3(0.0, Tuning.STAND_HEIGHT * 0.5 + 0.02, 0.0))
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _apply_height(height: float) -> void:
	var capsule := _shape.shape as CapsuleShape3D
	capsule.radius = Tuning.RADIUS
	capsule.height = maxf(height, Tuning.RADIUS * 2.0)
	_shape.position = Vector3(0.0, capsule.height * 0.5, 0.0)   # origin stays at the feet
	var k := height / Tuning.STAND_HEIGHT
	if _visual:
		_visual.scale = Vector3(1.0, k, 1.0)
	for i in _hitboxes.size():
		var spec: Array = HITBOXES[i]
		var size: Vector3 = spec[1]
		var pos: Vector3 = spec[2]
		((_hitboxes[i].get_child(0) as CollisionShape3D).shape as BoxShape3D).size = Vector3(size.x, size.y * k, size.z)
		_hitboxes[i].position = Vector3(pos.x, pos.y * k, pos.z)
