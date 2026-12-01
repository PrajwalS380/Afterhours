class_name WeaponState
extends RefCounted
## The live state of one carried weapon: ammo, fire timing, reload and recoil (CBT-006).
## Pure logic — no nodes — so the same rules run offline and on the server (T-19).

var data: WeaponData              ## the numbers in use: `base` with attachments applied (CBT-008)
var base: WeaponData              ## the weapon as found
var attachments := {}             ## slot ("optic", "muzzle", "grip", "mag") → attachment id
var inventory: Inventory          ## where reloads take rounds from; null = unlimited
var ammo := 0
var reload_left := 0.0           ## s; > 0 while reloading
var shots_fired := 0             ## total, used for the recoil pattern and deterministic spread
var recoil := Vector2.ZERO       ## current view kick in degrees: x = up, y = right
var _cooldown := 0.0             ## s until the next shot is allowed (can go negative to carry over)
var _streak := 0                 ## shots in the current burst (recoil pattern position)
var _fire_was_held := false


func _init(weapon: WeaponData) -> void:
	base = weapon
	data = weapon
	ammo = weapon.mag_size


## True if this attachment fits this weapon and is better than nothing in its slot (an empty slot).
func can_attach(id: String) -> bool:
	var spec: Dictionary = ItemTable.ATTACHMENTS.get(id, {})
	return not spec.is_empty() and base.slot in spec.fits and not attachments.has(spec.slot)


## Puts an attachment on (or replaces the one in that slot when `replace`). Returns the one taken off, or "".
func attach(id: String, replace := false) -> String:
	var spec: Dictionary = ItemTable.ATTACHMENTS.get(id, {})
	if spec.is_empty() or not base.slot in spec.fits or (attachments.has(spec.slot) and not replace):
		return ""
	var old := str(attachments.get(spec.slot, ""))
	attachments[spec.slot] = id
	refresh_stats()
	return old


## Recomputes `data` from `base` and the attachments. Rounds above a bigger mag's size are kept in the mag.
func refresh_stats() -> void:
	if attachments.is_empty():
		data = base
		return
	var d: WeaponData = base.duplicate()
	for slot in attachments:
		var spec: Dictionary = ItemTable.ATTACHMENTS[attachments[slot]]
		for k in spec.get("mul", {}):
			d.set(k, d.get(k) * spec.mul[k] if k != "mag_size" else roundi(d.get(k) * spec.mul[k]))
		for k in spec.get("add", {}):
			d.set(k, d.get(k) + spec.add[k])
		for k in spec.get("set", {}):
			d.set(k, spec.set[k])
	data = d


func is_reloading() -> bool:
	return reload_left > 0.0


func reserve() -> int:
	return 999 if inventory == null else inventory.ammo_count(data.ammo_type)


func start_reload() -> void:
	if not is_reloading() and ammo < data.mag_size and reserve() > 0:
		reload_left = data.reload_time


func cancel_reload() -> void:
	reload_left = 0.0


## Advances one tick. Returns how many shots go off this tick (0, 1, or more for fast weapons).
func tick(fire_held: bool, dt: float) -> int:
	var fire_pressed := fire_held and not _fire_was_held
	_fire_was_held = fire_held

	if is_reloading():
		reload_left -= dt
		if reload_left <= 0.0:
			reload_left = 0.0
			var needed := data.mag_size - ammo
			ammo += needed if inventory == null else inventory.take_ammo(data.ammo_type, needed)
		_recover(dt)
		return 0

	_cooldown -= dt
	var wants := fire_pressed if data.fire_mode == WeaponData.FireMode.SEMI else fire_held
	var shots := 0
	if wants:
		if ammo == 0:
			start_reload()   # auto-reload on empty trigger pull
			return 0
		# A shot can go off whenever the cooldown has run out; fast weapons may fire twice in one tick.
		while _cooldown <= 0.0 and ammo > 0 and (shots == 0 or data.fire_mode == WeaponData.FireMode.AUTO):
			shots += 1
			ammo -= 1
			_cooldown += data.shot_interval()
		if _cooldown < -data.shot_interval():
			_cooldown = 0.0
	else:
		_cooldown = maxf(_cooldown, 0.0)
		_streak = 0
		_recover(dt)
	return shots


## Adds the recoil of one shot. Same pattern every burst, so players can learn to control it.
func add_shot_recoil() -> void:
	shots_fired += 1
	_streak += 1
	var side := sin(_streak * 1.7) * data.recoil_horizontal_deg + sin(_streak * 0.45) * data.recoil_horizontal_deg * 0.6
	recoil += Vector2(data.recoil_vertical_deg, side)


func _recover(dt: float) -> void:
	recoil = recoil.move_toward(Vector2.ZERO, data.recoil_recovery_deg_s * dt)
