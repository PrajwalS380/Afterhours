class_name JobRules
extends Node
## The "Job" match type (DR-016, Stage A cut, D-1050): a match in stages (JobConfig.STAGES, data — AC1).
##   approach → breach (hack the panel, or plant a charge on the door) → hold the vault (the drill) → escape with bags.
## The plan's approach (quiet / loud) sets the guard count, the alarm and when police arrive (AC2). Police are bots in
## Stage A (AC8). Rival crews queued for the night arrive at the escape after a 10 s warning and can take bags by downing
## a carrier (AC7). Authoritative like LastCallRules: only bodies with `authority` pick up bags (AC6); damage is dealt by
## the bodies themselves (ShotResolver), so the same rule holds there. Loot slows its carrier through
## PlayerBody.carry_slow, applied in apply_command (AC5, T-19).
## Results: success / failed, bags secured and hijacked, dirty cash for the crew bank (AC10), and per-role stats
## (AC9): getaway time, revives, puzzle time, vault defence. A watchdog moves a stuck stage on and logs it.

signal announced(text: String, kind: String)       ## "stage", "alarm", "police", "rivals", "info", "watchdog"
signal stage_changed(stage_id: String)
signal bag_taken(body: PlayerBody, from_vault: bool)
signal bag_secured(body: PlayerBody, hijacked: bool)
signal match_ended(results: Dictionary)

var stages: Array = JobConfig.STAGES               ## a later heist or event passes its own list
var approach := "quiet"
var rivals_queued := 1                             ## rival crews queued for the same night (0 = none come)
var map: GlassTowersMap
var crew: Array[PlayerBody] = []
var hostiles: Array[PlayerBody] = []               ## guards and police
var rivals: Array[PlayerBody] = []
var roles := {}                                    ## body → "scout" | "carrier" | "cover" | "medic" | "driver" | "shooter" | "hacker"
## Makes a bot body: spawn_bot.call(kind: "guard" | "police" | "rival", pos: Vector3) → PlayerBody. Set by the match.
var spawn_bot: Callable

var time := 0.0
var running := false
var stage_index := 0
var stage_time := 0.0
var alarm := "silent"                              ## "silent" → "tripped" (police on the way) → "loud"
var police_due := INF
var police_waves_left := 0
var _next_wave := INF
var hack := {"progress": 0.0, "paused": 0.0, "by": null}
var charge := {"plant": 0.0, "fuse": -1.0}
var drill := {"progress": 0.0, "running": false, "jams": 0}
var bags_in_vault := 0
var carried := {}                                  ## body → bags
var dropped: Array = []                            ## [{pos, count}]
var secured := 0
var hijacked := 0
var stats := {}                                    ## body → {getaway_s, revives, puzzle_s, vault_defence, downs, bags}
var watchdog_log: Array = []
var results := {}
var _take_progress := {}                           ## body → s held at a bag spot
var _rival_at := INF
var _escape_started_at := -1.0


func start(players: Array[PlayerBody], glass: GlassTowersMap, plan_approach := "quiet") -> void:
	crew = players
	map = glass
	approach = plan_approach if JobConfig.APPROACHES.has(plan_approach) else "quiet"
	var a: Dictionary = JobConfig.APPROACHES[approach]
	alarm = str(a.alarm)
	bags_in_vault = JobConfig.BAGS
	for b in crew:
		stats[b] = {"getaway_s": 0.0, "revives": 0, "puzzle_s": 0.0, "vault_defence": 0, "downs": 0, "bags": 0}
		var who := b
		b.revived.connect(func(by: Node) -> void:
			if stats.has(by):
				stats[by].revives += 1)
		b.downed.connect(func(_by: Node) -> void:
			stats[who].downs += 1
			_drop_bags(who))
		b.died.connect(func(_by: Node) -> void: _drop_bags(who))
		b.damaged.connect(func(_amount: float, _from: Node) -> void:
			if hack.by == who:
				hack.paused = JobConfig.PUZZLE_INTERRUPT_S)   # AC3: a hit interrupts the hack; progress is kept
	for i in int(a.guards):
		_spawn("guard", map.guard_posts[i % map.guard_posts.size()])
	if alarm == "loud":
		_police_on_the_way()
	running = true
	_enter_stage(0)


func stage() -> Dictionary:
	return stages[stage_index] if stage_index < stages.size() else {}


func stage_id() -> String:
	return str(stage().get("id", ""))


func _physics_process(dt: float) -> void:
	step(dt)


func step(dt: float) -> void:
	if not running:
		return
	time += dt
	stage_time += dt
	_police(dt)
	match str(stage().get("objective", "")):
		"reach": _approach()
		"breach": _breach(dt)
		"drill": _vault(dt)
		"escape": _escape(dt)
	_bags(dt)
	_watchdog()
	if running and (_crew_gone() or time >= JobConfig.MAX_TIME):
		_end()


# ---------------------------------------------------------------- stages

func _enter_stage(i: int) -> void:
	stage_index = i
	stage_time = 0.0
	if i >= stages.size():
		_end()
		return
	announced.emit(str(stages[i].get("title", stages[i].id)), "stage")
	stage_changed.emit(str(stages[i].id))


func _next() -> void:
	_enter_stage(stage_index + 1)


func _approach() -> void:
	var entry: Vector3 = map.zones.entry
	for b in _up(crew):
		if _flat(b.global_position, entry) <= JobConfig.ENTRY_RADIUS:
			_next()
			return
	# Quiet: a guard who sees the crew raises the alarm.
	if alarm == "silent":
		for g in _up(hostiles):
			for b in _up(crew):
				if _flat(g.global_position, b.global_position) < 14.0:
					_trip("A guard spotted you. The alarm is going off.")
					return


func _breach(dt: float) -> void:
	if map.is_open("front"):
		_next()
		return
	# Breach charge: plant at the door, then a short fuse. Loud.
	if charge.fuse >= 0.0:
		charge.fuse -= dt
		if charge.fuse < 0.0:
			_open("front")
			_go_loud("Breach charge! The door is down.")
			_next()
		return
	var planter := _using(map.zones.door)
	if planter:
		charge.plant += dt
		if charge.plant >= JobConfig.CHARGE_PLANT_S:
			charge.fuse = JobConfig.CHARGE_FUSE_S
			announced.emit("Charge planted. Get clear!", "info")
		return
	# Hacker puzzle at the panel (AC3): interrupted by damage, resumed where it was.
	if hack.paused > 0.0:
		hack.paused -= dt
		return
	var hacker := _using(map.zones.panel)
	hack.by = hacker
	if hacker:
		hack.progress += dt
		stats[hacker].puzzle_s += dt
		if hack.progress >= JobConfig.PUZZLE_S:
			_open("front")
			announced.emit("Panel cracked. The door slides open.", "info")
			_next()


func _vault(dt: float) -> void:
	var at: Vector3 = map.zones.drill
	var crew_near := _up(crew).any(func(b: PlayerBody) -> bool: return _flat(b.global_position, at) <= JobConfig.DRILL_JAM_RADIUS)
	var foe_near := _up(hostiles).any(func(b: PlayerBody) -> bool: return _flat(b.global_position, at) <= JobConfig.DRILL_JAM_RADIUS)
	if drill.running and foe_near and not crew_near:
		drill.running = false            # AC4: guards or police reach the drill
		drill.jams += 1
		announced.emit("The drill has stopped! Get back to it.", "alarm")
	if not drill.running and _using(at):
		drill.running = true
		announced.emit("Drill running: hold the vault.", "info")
		if alarm == "silent":
			_trip("The drill set off the vault alarm.")
	if drill.running:
		drill.progress += dt
		if drill.progress >= JobConfig.DRILL_S:
			drill.running = false
			_open("vault")
			announced.emit("The vault is open. Grab the bags!", "stage")
			_next()


func _escape(_dt: float) -> void:
	if _escape_started_at < 0.0:
		_escape_started_at = time
		if rivals_queued > 0:
			_rival_at = time + JobConfig.RIVAL_WARN_S
			announced.emit("A rival crew is coming for your loot: 10 seconds.", "rivals")   # AC7
	if time >= _rival_at:
		_rival_at = INF
		if _bags_on_map() + bags_in_vault > 0:        # edge case: nothing left to take → they don't come
			for i in JobConfig.RIVALS:
				var r := _spawn("rival", map.zones.rivals + Vector3(i * 2.0 - 1.0, 0, 0))
				if r:
					rivals.append(r)
					var who := r
					r.downed.connect(func(_by: Node) -> void: _drop_bags(who))
					r.died.connect(func(_by: Node) -> void: _drop_bags(who))
			announced.emit("Rivals are here!", "rivals")
	# Bags out: crew at an escape point, rivals at their lane.
	for b in carried.keys():
		var body: PlayerBody = b
		if int(carried[b]) <= 0 or not is_instance_valid(body) or not body.is_alive():
			continue
		var is_rival := rivals.has(body)
		var exits: Array = [map.zones.rivals] if is_rival else [map.zones.escape_boat, map.zones.escape_roof]
		for e in exits:
			if _flat(body.global_position, e) <= 3.0:
				var n := int(carried[b])
				carried[b] = 0
				body.carry_slow = 0.0
				if is_rival:
					hijacked += n
				else:
					secured += n
					stats[body].getaway_s = time - _escape_started_at
				for k in n:
					bag_secured.emit(body, is_rival)
				announced.emit("%d bag%s %s" % [n, "" if n == 1 else "s", "hijacked by rivals" if is_rival else "secured"], "info")
	if bags_in_vault == 0 and _bags_on_map() == 0:
		_end()


# ---------------------------------------------------------------- bags (authority only, AC6)

func _bags(dt: float) -> void:
	if not map.is_open("vault"):
		return
	var takers: Array[PlayerBody] = []
	takers.append_array(_up(crew))
	takers.append_array(_up(rivals))
	for b in takers:
		if not b.authority or b.puppet or int(carried.get(b, 0)) >= JobConfig.MAX_CARRY:
			_take_progress.erase(b)
			continue
		var spot := Vector3.INF
		if bags_in_vault > 0 and not rivals.has(b) and _flat(b.global_position, map.zones.bags) <= JobConfig.USE_RANGE and b.interact_held:
			spot = map.zones.bags
		var drop_i := -1
		for i in dropped.size():
			if _flat(b.global_position, dropped[i].pos) <= JobConfig.USE_RANGE and (b.interact_held or rivals.has(b)):
				drop_i = i
				spot = dropped[i].pos
				break
		if spot == Vector3.INF:
			_take_progress.erase(b)
			continue
		_take_progress[b] = float(_take_progress.get(b, 0.0)) + dt
		if _take_progress[b] < JobConfig.BAG_TAKE_S:
			continue
		_take_progress[b] = 0.0
		if drop_i >= 0:
			dropped[drop_i].count -= 1
			if dropped[drop_i].count <= 0:
				dropped.remove_at(drop_i)
		else:
			bags_in_vault -= 1
		_carry(b, 1)
		bag_taken.emit(b, drop_i < 0)


func _carry(b: PlayerBody, n: int) -> void:
	carried[b] = int(carried.get(b, 0)) + n
	b.carry_slow = JobConfig.BAG_SLOW * int(carried[b])
	if stats.has(b):
		stats[b].bags = maxi(int(stats[b].bags), int(carried[b]))


func _drop_bags(b: PlayerBody) -> void:
	var n := int(carried.get(b, 0))
	if n <= 0:
		return
	carried[b] = 0
	b.carry_slow = 0.0
	dropped.append({"pos": b.global_position, "count": n})
	announced.emit("%s dropped %d bag%s" % [b.display_name, n, "" if n == 1 else "s"], "info")


func _bags_on_map() -> int:
	var n := 0
	for b in carried:
		n += int(carried[b])
	for d in dropped:
		n += int(d.count)
	return n


# ---------------------------------------------------------------- alarm and police (AC2, AC8)

func _trip(why: String) -> void:
	if alarm != "silent":
		return
	alarm = "tripped"
	announced.emit(why, "alarm")
	_police_on_the_way()


func _go_loud(why: String) -> void:
	var was := alarm
	alarm = "loud"
	announced.emit(why, "alarm")
	if was == "silent":
		_police_on_the_way()


func _police_on_the_way() -> void:
	if police_due != INF:
		return
	var a: Dictionary = JobConfig.APPROACHES[approach]
	police_due = time + float(a.police_after)
	police_waves_left = int(a.police_waves)
	announced.emit("Police are on the way: %d s." % int(a.police_after), "police")


func _police(_dt: float) -> void:
	if police_waves_left <= 0 or time < police_due:
		return
	if _next_wave == INF:
		_next_wave = police_due
	if time < _next_wave:
		return
	_next_wave = time + JobConfig.POLICE_WAVE_EVERY
	police_waves_left -= 1
	var alive := _up(hostiles).size()
	for i in JobConfig.POLICE_PER_WAVE:
		if alive >= JobConfig.POLICE_MAX:
			break
		_spawn("police", map.police_spawns[(police_waves_left * 2 + i) % map.police_spawns.size()])
		alive += 1
	announced.emit("Police have arrived.", "police")


func _spawn(kind: String, pos: Vector3) -> PlayerBody:
	if not spawn_bot.is_valid():
		return null
	var b: PlayerBody = spawn_bot.call(kind, pos)
	if b and kind != "rival":
		hostiles.append(b)
		b.died.connect(func(by: Node) -> void:
			# Vault defence (AC9): guards and police stopped near the drill while it mattered.
			if stats.has(by) and stage_id() == "vault" and _flat(b.global_position, map.zones.drill) < 16.0:
				stats[by].vault_defence += 1)
	return b


# ---------------------------------------------------------------- watchdog (edge case)

func _watchdog() -> void:
	var s := stage()
	if s.is_empty() or stage_time <= float(s.get("max_s", 600.0)) + JobConfig.WATCHDOG_GRACE:
		return
	var line := "watchdog: stage %s ran %.0f s, moving on" % [s.id, stage_time]
	watchdog_log.append(line)
	push_warning("JOB " + line)
	announced.emit("Time's up for this stage.", "watchdog")
	match str(s.objective):
		"breach": _open("front")
		"drill": _open("vault")
		"escape":
			_end()
			return
	_next()


# ---------------------------------------------------------------- end and results (AC9, AC10)

func _end() -> void:
	if not running:
		return
	running = false
	var rows := []
	for b in crew:
		var st: Dictionary = stats[b]
		rows.append({"name": b.display_name, "bot": b.is_bot, "role": str(roles.get(b, "")), "getaway_s": snappedf(st.getaway_s, 0.1),
			"revives": st.revives, "puzzle_s": snappedf(st.puzzle_s, 0.1), "vault_defence": st.vault_defence, "downs": st.downs,
			"bags": st.bags, "out": b.is_alive()})
	var cash := secured * JobConfig.BAG_VALUE
	var humans := rows.filter(func(r: Dictionary) -> bool: return not r.bot).size()
	for r in rows:
		r["share"] = 0 if r.bot or humans == 0 else cash / humans      # AC11: bot slots earn no share
	results = {"mode": "job", "target": "glass_towers", "approach": approach, "success": secured > 0, "bags_secured": secured,
		"bags_hijacked": hijacked, "dirty_cash": cash, "time_s": snappedf(time, 0.1), "stage_reached": stage_id(),
		"alarm": alarm, "drill_jams": drill.jams, "rivals_came": not rivals.is_empty(), "players": rows,
		"watchdog": watchdog_log.duplicate()}
	match_ended.emit(results)


# ---------------------------------------------------------------- helpers

func _open(id: String) -> void:
	if map and not map.is_open(id):
		map.open_door(id)


## A crew member standing at `at` and holding INTERACT (or null).
func _using(at: Vector3) -> PlayerBody:
	for b in _up(crew):
		if b.interact_held and _flat(b.global_position, at) <= JobConfig.USE_RANGE:
			return b
	return null


func _crew_gone() -> bool:
	return crew.all(func(b: PlayerBody) -> bool: return b.is_out() or b.is_downed())


static func _up(list: Array[PlayerBody]) -> Array[PlayerBody]:
	var out: Array[PlayerBody] = []
	for b in list:
		if is_instance_valid(b) and b.is_alive():
			out.append(b)
	return out


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
