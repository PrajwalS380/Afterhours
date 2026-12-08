class_name SiegeRules
extends Node
## The Siege of the Fort's rules (DR-021, D-1105). The authority: a stage machine like the Job engine (DR-016, AC1 of
## DR-052) over SiegeConfig.STAGES — walls → courtyard → clock tower — with a watchdog. One defending side and up to
## 10 attacking crews, who also fight each other (AC6). Bodies respawn at their side's spawns, which move as the front
## moves, with SPAWN_PROTECT_S of protection (firing ends it) and no score for kills near the victim's spawn (AC5).
## Props (gates, wall sections, bought items) are server-side objects with health (DR-052 AC2): guns don't hurt them,
## breach charges do; repairing, rebuilding, planting and pulling down are timed holds of USE that a hit pauses.
## The defender wins if a phase runs out; in the tower, a team alone on top gathers hold time, TOWER_HOLD_S wins, and
## when the clock ends the team on top (else the longest holder, else the defender) wins.

signal announced(text: String, kind: String)       ## "stage", "info", "alarm", "win"
signal stage_changed(stage_id: String)
signal prop_changed(id: String)                     ## the map shows it standing, damaged or down
signal exploded(pos: Vector3)
signal match_ended(results: Dictionary)

var stages: Array = SiegeConfig.STAGES
var defenders: Array[PlayerBody] = []
var attack_crews: Array = []                        ## [Array[PlayerBody]] one per attacking crew
var crew_names: Array[String] = []                  ## attacking crews' names (results, banners)
var bodies: Array[PlayerBody] = []
var props := {}                                     ## id → {kind, side, team, pos, hp, max_hp}
var charges_left := {}                              ## team → breach charges in stock
var live_charges: Array = []                        ## [{pos, fuse, by, team}]
var actions := {}                                   ## body → {kind, id, s, need, paused}
var spawn_of := {}                                  ## body → where it last spawned
var dead_for := {}                                  ## body → s since death
var away := {}                                      ## body → true: its player isn't here (yet); out of play
var score := {}                                     ## team → points
var kills := {}                                     ## team → scoring kills
var camp_kills := {}                                ## team → kills that scored nothing (near a spawn, or bots)
var revives := {}                                   ## body → revives done (medic stats)
var tower_hold := {}                                ## team → s alone on the tower's top
var tower_holder := -1                              ## team alone on top now (−1 none or contested)
var foothold_s := 0.0
var courtyard_s := 0.0
var time := 0.0
var stage_index := 0
var stage_time := 0.0
var running := false
var results := {}
var watchdog_log: Array = []


## Sides, then the items each side bought (already checked against caps: SiegeConfig.check_order).
## items = {"defend": {kind: n}, "attack": [{kind: n} per crew]}
func start(defend: Array[PlayerBody], crews: Array, names: Array[String], items := {}) -> void:
	defenders = defend
	attack_crews = crews
	crew_names = names
	bodies.clear()
	for b in defenders:
		b.team = SiegeConfig.DEFENDER_TEAM
		bodies.append(b)
	for i in attack_crews.size():
		for b in attack_crews[i]:
			(b as PlayerBody).team = SiegeConfig.ATTACKER_TEAM_BASE + i
			bodies.append(b)
	for t in teams():
		score[t] = 0
		kills[t] = 0
		camp_kills[t] = 0
		tower_hold[t] = 0.0
	_place(items)
	for b in bodies:
		var who := b
		who.died.connect(func(by: Node) -> void: _on_died(who, by))
		who.fired.connect(func(_o: Vector3, _d: Vector3, _w: String) -> void: who.shield_left = 0.0)
		who.damaged.connect(func(_a: float, _f: Node) -> void: _pause_action(who))
		who.revived.connect(func(by: Node) -> void:
			if by is PlayerBody:
				revives[by] = int(revives.get(by, 0)) + 1)
		_spawn(who)
	running = true
	_enter_stage(0)


## Carry on from a checkpoint the server saved before it went down (D-1110): {phase, stage_time, props: {id: hp},
## tower_hold: {team: s}}. Unknown props and teams are skipped; a gate or wall saved at 0 stays breached.
func restore(cp: Dictionary) -> void:
	var hp: Dictionary = cp.get("props", {}) if cp.get("props") is Dictionary else {}
	for id in hp:
		if props.has(id):
			props[id].hp = clampf(float(hp[id]), 0.0, float(props[id].max_hp))
			prop_changed.emit(id)
	var hold: Dictionary = cp.get("tower_hold", {}) if cp.get("tower_hold") is Dictionary else {}
	for t in hold:
		if tower_hold.has(int(t)):
			tower_hold[int(t)] = clampf(float(hold[t]), 0.0, SiegeConfig.TOWER_HOLD_S - 1.0)
	for i in stages.size():
		if str(stages[i].id) == str(cp.get("phase", "")):
			if i != stage_index:
				_enter_stage(i)
			stage_time = clampf(float(cp.get("stage_time", 0.0)), 0.0, float(stages[i].get("max_s", 600.0)) - 1.0)
			break


func teams() -> Array:
	var out := [SiegeConfig.DEFENDER_TEAM]
	for i in attack_crews.size():
		out.append(SiegeConfig.ATTACKER_TEAM_BASE + i)
	return out


func team_name(t: int) -> String:
	if t == SiegeConfig.DEFENDER_TEAM:
		return UiKit.t("The defenders")
	var i := t - SiegeConfig.ATTACKER_TEAM_BASE
	return crew_names[i] if i >= 0 and i < crew_names.size() else UiKit.t("Attackers")


func is_defender(b: PlayerBody) -> bool:
	return b.team == SiegeConfig.DEFENDER_TEAM


func stage() -> Dictionary:
	return stages[stage_index] if stage_index < stages.size() else {}


func stage_id() -> String:
	return str(stage().get("id", ""))


# ---------------------------------------------------------------- props

func _place(items: Dictionary) -> void:
	for id in FortLayout.GATES:
		_add(id, "gate", "defend", SiegeConfig.DEFENDER_TEAM, FortLayout.GATES[id], SiegeConfig.GATE_HP)
	for id in FortLayout.BREACHES:
		_add(id, "wall", "defend", SiegeConfig.DEFENDER_TEAM, FortLayout.BREACHES[id], FortLayout.WALL_HP)
	var d: Dictionary = items.get("defend", {})
	var plates := mini(int(d.get("gate_plate", 0)), FortLayout.GATES.size())
	var g := 0
	for id in FortLayout.GATES:
		if g < plates:
			props[id].max_hp += float(SiegeConfig.ITEMS.gate_plate.hp)
			props[id].hp = props[id].max_hp
			props[id]["plated"] = true
		g += 1
	for kind in ["barricade", "mounted_light"]:
		var slots: Array = FortLayout.SLOTS[kind]
		for i in mini(int(d.get(kind, 0)), slots.size()):
			_add("%s_%d" % [kind, i], kind, "defend", SiegeConfig.DEFENDER_TEAM, slots[i], float(SiegeConfig.ITEMS[kind].hp))
	if int(d.get("field_post", 0)) > 0:
		_add("field_post_d", "field_post", "defend", SiegeConfig.DEFENDER_TEAM, FortLayout.SLOTS.field_post_defend[0],
			float(SiegeConfig.ITEMS.field_post.hp))
	var a: Array = items.get("attack", [])
	var ladder_slot := 0
	for i in attack_crews.size():
		var t := SiegeConfig.ATTACKER_TEAM_BASE + i
		var o: Dictionary = a[i] if i < a.size() and a[i] is Dictionary else {}
		charges_left[t] = clampi(int(o.get("breach_charge", 0)), 0, int(SiegeConfig.ITEMS.breach_charge.cap))
		var ladders: Array = FortLayout.SLOTS.ladder
		for k in mini(int(o.get("ladder", 0)), int(SiegeConfig.ITEMS.ladder.cap)):
			if ladder_slot < ladders.size():
				_add("ladder_%d" % ladder_slot, "ladder", "attack", t, ladders[ladder_slot], float(SiegeConfig.ITEMS.ladder.hp))
				ladder_slot += 1
		var posts: Array = FortLayout.SLOTS.field_post_attack
		if int(o.get("field_post", 0)) > 0:
			_add("field_post_%d" % i, "field_post", "attack", t, posts[i % posts.size()] + Vector3(3 * (i / posts.size()), 0, 0),
				float(SiegeConfig.ITEMS.field_post.hp))


func _add(id: String, kind: String, side: String, team: int, pos: Vector3, hp: float) -> void:
	props[id] = {"kind": kind, "side": side, "team": team, "pos": pos, "hp": hp, "max_hp": hp}


func is_up(id: String) -> bool:
	return props.has(id) and float(props[id].hp) > 0.0


## Damage to a prop (charges only). A gate or wall section at 0 is breached for good; others can be rebuilt.
func damage_prop(id: String, amount: float) -> void:
	if not is_up(id):
		return
	var p: Dictionary = props[id]
	p.hp = maxf(0.0, float(p.hp) - amount)
	prop_changed.emit(id)
	if p.hp <= 0.0:
		match str(p.kind):
			"gate", "wall": announced.emit(UiKit.t("A breach! The wall is open."), "alarm")
			"ladder": announced.emit(UiKit.t("A ladder is down."), "info")


func breached() -> bool:
	for id in props:
		if str(props[id].kind) in ["gate", "wall"] and not is_up(id):
			return true
	return false


# ---------------------------------------------------------------- the clock

func _physics_process(dt: float) -> void:
	step(dt)


func step(dt: float) -> void:
	if not running:
		return
	time += dt
	stage_time += dt
	for b in bodies:
		if b.shield_left > 0.0:
			b.shield_left = maxf(0.0, b.shield_left - dt)
		if not b.is_alive() and not b.is_downed() and not away.has(b):
			dead_for[b] = float(dead_for.get(b, 0.0)) + dt
			if dead_for[b] >= SiegeConfig.RESPAWN_S:
				_spawn(b)
	_actions(dt)
	_charges(dt)
	_field_posts(dt)
	match str(stage().get("objective", "")):
		"breach": _walls(dt)
		"control": _courtyard(dt)
		"tower": _tower(dt)
	if not running:
		return
	var s := stage()
	if not s.is_empty() and stage_time >= float(s.get("max_s", 600.0)):
		_time_up()


func _enter_stage(i: int) -> void:
	stage_index = i
	stage_time = 0.0
	if i >= stages.size():
		_end(SiegeConfig.DEFENDER_TEAM)
		return
	announced.emit(UiKit.t(str(stages[i].get("title", stages[i].id))), "stage")
	stage_changed.emit(str(stages[i].id))


func _walls(dt: float) -> void:
	if breached():
		_enter_stage(1)
		return
	var on := {}
	for b in _up_attackers():
		if FortLayout.on_battlements(b.global_position):
			on[b.team] = true
	if not on.is_empty():
		foothold_s += dt
		for t in on:
			score[t] += SiegeConfig.OBJECTIVE_POINTS_S * dt
		if foothold_s >= SiegeConfig.WALLS_FOOTHOLD_S:
			announced.emit(UiKit.t("A foothold on the walls!"), "alarm")
			_enter_stage(1)


func _courtyard(dt: float) -> void:
	var att := {}
	var n_att := 0
	var n_def := 0
	for b in bodies:
		if not b.is_alive() or b.is_downed() or not FortLayout.in_courtyard(b.global_position):
			continue
		if is_defender(b):
			n_def += 1
		else:
			n_att += 1
			att[b.team] = int(att.get(b.team, 0)) + 1
	if n_att > n_def:
		courtyard_s += dt
		var best := -1
		for t in att:
			if best < 0 or att[t] > att[best]:
				best = t
		score[best] += SiegeConfig.OBJECTIVE_POINTS_S * dt
		if courtyard_s >= SiegeConfig.COURTYARD_HOLD_S:
			announced.emit(UiKit.t("The courtyard has fallen. Take the tower!"), "alarm")
			_enter_stage(2)


func _tower(dt: float) -> void:
	var on := {}
	for b in bodies:
		if b.is_alive() and not b.is_downed() and FortLayout.on_tower_top(b.global_position):
			on[b.team] = true
	var holder: int = on.keys()[0] if on.size() == 1 else -1
	if holder != tower_holder:
		tower_holder = holder
		if holder >= 0:
			announced.emit(UiKit.t("%s hold the tower!") % team_name(holder), "info")
	if holder < 0:
		return
	tower_hold[holder] += dt
	score[holder] += SiegeConfig.OBJECTIVE_POINTS_S * dt
	if tower_hold[holder] >= SiegeConfig.TOWER_HOLD_S:
		_end(holder)


func _time_up() -> void:
	if stage_id() != "tower":
		announced.emit(UiKit.t("Time's up: the Fort held."), "win")
		_end(SiegeConfig.DEFENDER_TEAM)
		return
	var winner := tower_holder
	if winner < 0:
		var best := 0.0
		for t in tower_hold:
			if tower_hold[t] > best:
				best = tower_hold[t]
				winner = t
	_end(winner if winner >= 0 else SiegeConfig.DEFENDER_TEAM)


# ---------------------------------------------------------------- spawns (AC5)

## The spawn for b's side in this phase: the point with the fewest enemies near it (spawns rotate with the front).
func spawn_point(b: PlayerBody) -> Vector3:
	var phase := mini(stage_index, 2)
	var list: Array = FortLayout.DEFEND_SPAWNS[phase] if is_defender(b) else FortLayout.ATTACK_SPAWNS[phase]
	if not is_defender(b):
		var i := b.team - SiegeConfig.ATTACKER_TEAM_BASE
		list = [list[i % list.size()]] + list   # each crew has its own first choice
	var best: Vector3 = list[0]
	var best_n := 1 << 30
	for p in list:
		var n := 0
		for e in bodies:
			if e.team != b.team and e.is_alive() and Vector2(e.global_position.x - p.x, e.global_position.z - p.z).length() < 25.0:
				n += 1
		if n < best_n:
			best_n = n
			best = p
	return best


## Out of play until its player comes (or comes back): hidden, untouchable, never respawned (D-1110).
func park(b: PlayerBody) -> void:
	away[b] = true
	actions.erase(b)
	dead_for.erase(b)
	if b.is_downed():
		b.vitals.life = Vitals.Life.ALIVE
	b.extract()
	b.global_position = Vector3(0, -50 - bodies.find(b) * 2.0, 0)


## Its player is here: into play at the side's spawn.
func arrive(b: PlayerBody) -> void:
	if not away.has(b):
		return
	away.erase(b)
	_spawn(b)


func _spawn(b: PlayerBody) -> void:
	var p := spawn_point(b)
	var k := bodies.find(b)
	var at := p + Vector3((k % 4) * 1.4 - 2.1, 0.2, (k / 4 % 4) * 1.4 - 2.1)
	b.respawn(at)
	b.shield_left = SiegeConfig.SPAWN_PROTECT_S
	spawn_of[b] = p
	dead_for.erase(b)
	actions.erase(b)


func _on_died(victim: PlayerBody, by: Node) -> void:
	dead_for[victim] = 0.0
	actions.erase(victim)
	var killer := by as PlayerBody
	if killer == null or killer.team == victim.team or not running:
		return
	var sp: Vector3 = spawn_of.get(victim, Vector3(INF, 0, INF))
	var near_spawn := Vector2(victim.global_position.x - sp.x, victim.global_position.z - sp.z).length() <= SiegeConfig.NO_SCORE_R
	if near_spawn or victim.is_bot:
		camp_kills[killer.team] += 1   # spawn camping, or a bot: no war points (DR-052 AC8)
		return
	kills[killer.team] += 1
	score[killer.team] += SiegeConfig.KILL_POINTS


# ---------------------------------------------------------------- timed actions: repair, rebuild, plant, pull down

## What holding USE does for b here: {kind, id, need} or {}.
func use_target(b: PlayerBody) -> Dictionary:
	if not b.is_alive() or b.is_downed():
		return {}
	var best := {}
	var best_d := SiegeConfig.USE_RANGE
	for id in props:
		var p: Dictionary = props[id]
		var d := Vector2(b.global_position.x - p.pos.x, b.global_position.z - p.pos.z).length()
		if d > best_d:
			continue
		var t := {}
		var mine: bool = int(p.team) == b.team or (str(p.side) == "defend" and is_defender(b))
		if mine:
			if float(p.hp) <= 0.0 and not str(p.kind) in ["gate", "wall"]:
				t = {"kind": "rebuild", "id": id, "need": SiegeConfig.BUILD_S}
			elif float(p.hp) > 0.0 and float(p.hp) < float(p.max_hp):
				t = {"kind": "repair", "id": id, "need": (float(p.max_hp) - float(p.hp)) / SiegeConfig.REPAIR_HP_S}
		elif float(p.hp) > 0.0:
			if str(p.kind) == "ladder" and is_defender(b):
				t = {"kind": "pull", "id": id, "need": 3.0}
			elif str(p.side) == "defend" and not is_defender(b) and int(charges_left.get(b.team, 0)) > 0:
				t = {"kind": "plant", "id": id, "need": SiegeConfig.CHARGE_PLANT_S}
		if not t.is_empty():
			best = t
			best_d = d
	return best


func _actions(dt: float) -> void:
	for b in bodies:
		var t := use_target(b) if b.interact_held else {}
		if t.is_empty():
			actions.erase(b)
			continue
		var a: Dictionary = actions.get(b, {})
		if a.get("id", "") != t.id or a.get("kind", "") != t.kind:
			a = {"kind": t.kind, "id": t.id, "s": 0.0, "need": t.need, "paused": 0.0}
			actions[b] = a
		if a.paused > 0.0:
			a.paused = maxf(0.0, a.paused - dt)
			continue
		a.s += dt
		if a.kind == "repair":
			var p: Dictionary = props[a.id]
			p.hp = minf(float(p.max_hp), float(p.hp) + SiegeConfig.REPAIR_HP_S * dt)
			if p.hp >= p.max_hp:
				actions.erase(b)
				prop_changed.emit(a.id)
			continue
		if a.s < a.need:
			continue
		actions.erase(b)
		match str(a.kind):
			"rebuild":
				props[a.id].hp = float(props[a.id].max_hp) * 0.5
				prop_changed.emit(a.id)
			"pull":
				damage_prop(a.id, INF)
			"plant":
				charges_left[b.team] = int(charges_left[b.team]) - 1
				live_charges.append({"pos": props[a.id].pos, "fuse": SiegeConfig.CHARGE_FUSE_S, "by": b, "team": b.team})
				announced.emit(UiKit.t("Charge set!"), "alarm")


func _pause_action(b: PlayerBody) -> void:
	if actions.has(b):
		actions[b].paused = SiegeConfig.HIT_PAUSE_S


func _charges(dt: float) -> void:
	for c in live_charges.duplicate():
		c.fuse -= dt
		if c.fuse > 0.0:
			continue
		live_charges.erase(c)
		var at: Vector3 = c.pos
		exploded.emit(at)
		for id in props:
			var p: Dictionary = props[id]
			var d := Vector2(at.x - p.pos.x, at.z - p.pos.z).length()
			if d <= SiegeConfig.CHARGE_RADIUS:
				damage_prop(id, SiegeConfig.CHARGE_DAMAGE * (1.0 - 0.5 * d / SiegeConfig.CHARGE_RADIUS))
		for b in bodies:
			var d := b.global_position.distance_to(at + Vector3(0, 1, 0))
			if b.is_alive() and d <= SiegeConfig.CHARGE_RADIUS:
				b.take_hit(120.0 * (1.0 - d / SiegeConfig.CHARGE_RADIUS), "torso", c.by if is_instance_valid(c.by) else null)


## Field posts make revives quicker for their own side (DR-052 AC5).
func _field_posts(dt: float) -> void:
	for b in bodies:
		if not b.is_downed() or b.vitals.revive_progress <= 0.0:
			continue
		for id in props:
			var p: Dictionary = props[id]
			if str(p.kind) != "field_post" or not is_up(id):
				continue
			var own: bool = int(p.team) == b.team
			if own and Vector2(b.global_position.x - p.pos.x, b.global_position.z - p.pos.z).length() <= SiegeConfig.FIELD_POST_R:
				b.vitals.revive_progress += dt * (SiegeConfig.FIELD_POST_REVIVE - 1.0)
				break


func _up_attackers() -> Array[PlayerBody]:
	var out: Array[PlayerBody] = []
	for b in bodies:
		if not is_defender(b) and b.is_alive() and not b.is_downed():
			out.append(b)
	return out


# ---------------------------------------------------------------- the end

func _end(winner: int) -> void:
	if not running:
		return
	running = false
	actions.clear()
	var rows := []
	for b in bodies:
		rows.append({"name": b.display_name, "bot": b.is_bot, "team": b.team, "revives": int(revives.get(b, 0))})
	var sc := {}
	for t in score:
		sc[t] = int(round(score[t]))
	results = {"mode": "siege", "winner_team": winner, "winner": team_name(winner),
		"defended": winner == SiegeConfig.DEFENDER_TEAM, "phase": stage_id() if stage_index < stages.size() else "tower",
		"seconds": snappedf(time, 0.1), "score": sc, "kills": kills.duplicate(), "camp_kills": camp_kills.duplicate(),
		"tower_hold": tower_hold.duplicate(), "breached": breached(), "players": rows, "watchdog": watchdog_log.duplicate()}
	announced.emit(UiKit.t("%s take the Fort!") % team_name(winner) if winner != SiegeConfig.DEFENDER_TEAM
		else UiKit.t("The Fort holds!"), "win")
	match_ended.emit(results)
