class_name SoloContracts
extends RefCounted
## Solo Contracts (SP-004): goals on the Harbour map for when friends are offline. Three each week, one of each
## kind, laid out from the week number so every phone gets the same week:
##   • time_trial    — run through 5 checkpoints in order; stars by time.
##   • sharpshooter  — take down 8 targets (some moving) at 20–70 m; stars by time.
##   • stealth_vault — reach a vault terminal past sentries and hold INTERACT; stars by how often you were seen.
## Offline and local only: best stars are kept on the phone and give no XP, coins or items (SP-005, SP-006).

const KINDS := ["time_trial", "sharpshooter", "stealth_vault"]
const CHECKPOINTS := 5
const TARGETS := 8
const SENTRIES := 4
const VAULT_HOLD_S := 4.0
const SEEN_LIMIT := 3                ## seen this many times = failed
const SHARPSHOOTER_LIMIT_S := 60.0
const STEALTH_LIMIT_S := 180.0
const SAVE_PATH := "user://contracts.cfg"


## Weeks start on Monday (1 Jan 1970 was a Thursday).
static func week_index(unix_s: float) -> int:
	return int(floor((unix_s / 86400.0 + 3.0) / 7.0))


static func current_week() -> int:
	return week_index(Time.get_unix_time_from_system())


## This week's three contracts. `places` = {insertions: [Vector3], ground: [Vector3], vaults: [{id, name, front,
## terminals}]} from the map (see places_of).
static func weekly(week: int, places: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["contracts", week])
	return [_time_trial(rng, places, week), _sharpshooter(rng, places, week), _stealth(rng, places, week)]


## The lobby list (no map needed): one row per kind with this phone's best stars.
static func menu(week: int, path := SAVE_PATH) -> Array:
	var rows: Array = []
	for kind in KINDS:
		var id := "w%d_%s" % [week, kind]
		rows.append({"id": id, "kind": kind, "title": kind_title(kind), "goal": kind_goal(kind), "best": best(id, path)})
	return rows


static func kind_title(kind: String) -> String:
	match kind:
		"time_trial": return UiKit.t("Night run")
		"sharpshooter": return UiKit.t("Sharpshooter")
		"stealth_vault": return UiKit.t("Quiet job")
	return kind


static func kind_goal(kind: String) -> String:
	match kind:
		"time_trial": return UiKit.t("Run through the %d checkpoints in order.") % CHECKPOINTS
		"sharpshooter": return UiKit.t("Take down all %d targets before the time runs out.") % TARGETS
		"stealth_vault": return UiKit.t("Reach the vault terminal and hold INTERACT. Stay out of the sentries' sight.")
	return ""


static func stars_text(n: int) -> String:
	return "★".repeat(clampi(n, 0, 3)) + "☆".repeat(3 - clampi(n, 0, 3))


static func places_of(map: HarbourMap) -> Dictionary:
	return {"insertions": HarbourMap.INSERTIONS.duplicate(),
		"ground": map.loot_points.map(func(p: Dictionary) -> Vector3: return p.pos).filter(func(v: Vector3) -> bool: return v.y < 1.0),
		"vaults": map.vaults.map(func(v: Dictionary) -> Dictionary: return {"id": v.id, "name": v.name, "front": v.front,
			"terminals": v.terminals})}


static func _time_trial(rng: RandomNumberGenerator, places: Dictionary, week: int) -> Dictionary:
	var ground: Array = places.ground
	var start: Vector3 = places.insertions[rng.randi() % places.insertions.size()]
	var route: Array = []
	var at := start
	var length := 0.0
	for i in CHECKPOINTS:
		var options := ground.filter(func(p: Vector3) -> bool:
			var d := Vector2(p.x - at.x, p.z - at.z).length()
			return d >= 25.0 and d <= 70.0 and not route.has(p))
		if options.is_empty():
			options = ground.filter(func(p: Vector3) -> bool: return not route.has(p))
		var next: Vector3 = options[rng.randi() % options.size()]
		length += at.distance_to(next)
		route.append(next)
		at = next
	var par := length / 6.0          # sprinting about 6 m/s with turns
	return {"id": "w%d_time_trial" % week, "kind": "time_trial", "title": kind_title("time_trial"), "start": start,
		"checkpoints": route, "par_s": par, "limit_s": par * 2.5, "goal": kind_goal("time_trial")}


static func _sharpshooter(rng: RandomNumberGenerator, places: Dictionary, week: int) -> Dictionary:
	var ground: Array = places.ground
	var start: Vector3 = ground[rng.randi() % ground.size()]
	var facing := rng.randf() * TAU
	var targets: Array = []
	for i in TARGETS:
		var dist := rng.randf_range(20.0, 70.0)
		var ang := facing + rng.randf_range(-1.0, 1.0)
		targets.append({"pos": start + Vector3(sin(ang), 0, -cos(ang)) * dist, "move": 3.0 if i % 3 == 2 else 0.0})
	return {"id": "w%d_sharpshooter" % week, "kind": "sharpshooter", "title": kind_title("sharpshooter"), "start": start,
		"facing": facing, "targets": targets, "limit_s": SHARPSHOOTER_LIMIT_S, "goal": kind_goal("sharpshooter")}


static func _stealth(rng: RandomNumberGenerator, places: Dictionary, week: int) -> Dictionary:
	var vault: Dictionary = places.vaults[rng.randi() % places.vaults.size()]
	var front: Vector3 = vault.front
	var far := (places.ground as Array).filter(func(p: Vector3) -> bool:
		var d := p.distance_to(front)
		return d >= 50.0 and d <= 90.0)
	var start: Vector3 = far[rng.randi() % far.size()] if not far.is_empty() else front + Vector3(0, 0, 60)
	var sentries: Array = []
	for i in SENTRIES:
		var ang := TAU * i / SENTRIES + rng.randf_range(-0.4, 0.4)
		sentries.append({"pos": front + Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(10.0, 26.0),
			"facing": rng.randf() * TAU, "sweep": rng.randf_range(0.5, 1.1)})
	return {"id": "w%d_stealth_vault" % week, "kind": "stealth_vault", "title": UiKit.t("Quiet job: %s") % str(vault.name),
		"start": start, "vault": vault, "terminal": (vault.terminals as Array)[0], "sentries": sentries,
		"limit_s": STEALTH_LIMIT_S, "goal": kind_goal("stealth_vault")}


## Stars 0–3 for a finished run: {done: bool, time_s: float, seen: int}.
static func stars(c: Dictionary, result: Dictionary) -> int:
	if not result.get("done", false):
		return 0
	var t := float(result.get("time_s", 0.0))
	match str(c.get("kind", "")):
		"time_trial":
			var par := float(c.par_s)
			return 3 if t <= par * 1.2 else (2 if t <= par * 1.6 else (1 if t <= float(c.limit_s) else 0))
		"sharpshooter":
			return 3 if t <= 25.0 else (2 if t <= 40.0 else (1 if t <= SHARPSHOOTER_LIMIT_S else 0))
		"stealth_vault":
			if t > STEALTH_LIMIT_S:
				return 0
			return clampi(3 - int(result.get("seen", 0)), 0, 3)
	return 0


## Is `pos` seen by a sentry at `sentry` looking along `facing` (radians, 0 = -Z)? 20 m, 55° each side.
static func in_view(sentry: Vector3, facing: float, pos: Vector3) -> bool:
	var to := Vector3(pos.x - sentry.x, 0, pos.z - sentry.z)
	if to.length() > 20.0 or to.length() < 0.01:
		return to.length() < 0.01
	var look := Vector3(sin(facing), 0, -cos(facing))
	return look.angle_to(to.normalized()) <= deg_to_rad(55.0)


# ---------------------------------------------------------------- best stars (local only)

static func best(id: String, path := SAVE_PATH) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return 0
	return int(cfg.get_value("best", id, 0))


## Keeps the better result. Returns true if it was a new best.
static func record(id: String, got: int, path := SAVE_PATH) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(path)
	if got <= int(cfg.get_value("best", id, 0)):
		return false
	cfg.set_value("best", id, got)
	cfg.save(path)
	return true
