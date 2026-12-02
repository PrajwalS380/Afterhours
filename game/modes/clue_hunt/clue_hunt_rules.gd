class_name ClueHuntRules
extends LastCallRules
## Clue Hunt (SYS-M4): LAST CALL plus evidence. Find → Fight → Hold → Decode.
## Everything LAST CALL does (power cuts, extraction windows, vaults, bounty, payphone) runs unchanged; this adds:
##   • 5 clue objects at seeded spots (SYS-M3), shown to phones only as rough search circles;
##   • a downed player drops every clue they carry (taking it is the point of the fight);
##   • a duo holding 2+ clues is shown on everyone's map: 60 s at first, then 10 s every 90 s;
##   • clues are secured only by extracting with them. Results get per-team clue rows and `clue_events`.
## Authoritative like LastCallRules: offline in the app, online on the game server.

signal clue_picked(body: PlayerBody, clue: Dictionary, stolen: bool)
signal clue_secured(body: PlayerBody, clue: Dictionary)
signal clues_dropped(body: PlayerBody)

var mode_name := "clue_hunt"          ## "case_file" for Case Files (SYS-M7): same rules, bot crews, shorter
var drops: Array = []                 ## [{clueId, kind, spawnTag}] from the case; empty = ClueHuntConfig.OFFLINE_DROPS
var search_areas: Array = []          ## [{clue_id, pos, radius}] what phones may show
var clue_events: Array = []           ## [{type: "clue_secured", clue_id, team, seat_name, time}] for the match report
var steals := 0                       ## clues picked up that a rival had dropped
var secured := {}                     ## clue_id → team
var _reveal := {}                     ## team → {since, next} while the team holds REVEAL_AT+ clues
var _clue_rng := RandomNumberGenerator.new()


## Keeps only well-formed drops from Nakama (anything odd is dropped; kinds must be ones the game can show).
static func clean_drops(raw: Variant) -> Array:
	var out := []
	if typeof(raw) != TYPE_ARRAY:
		return out
	var id_ok := RegEx.create_from_string("^[A-Za-z0-9_-]{1,32}$")
	for d in raw:
		if typeof(d) != TYPE_DICTIONARY:
			continue
		var id := str(d.get("clueId", ""))
		var kind := str(d.get("kind", ""))
		if id_ok.search(id) == null or not LootItem.CLUE_NAMES.has(kind):
			continue
		out.append({"clueId": id, "kind": kind, "spawnTag": str(d.get("spawnTag", ""))})
		if out.size() >= ClueHuntConfig.CLUE_COUNT:
			break
	return out


func start(seed_value: int, players: Array[PlayerBody], harbour: HarbourMap) -> void:
	super.start(seed_value, players, harbour)
	_clue_rng.seed = seed_value * 31 + 7
	if drops.is_empty():
		drops = ClueHuntConfig.OFFLINE_DROPS.duplicate(true)
	_spawn_clues()
	for b in bodies:
		var who := b
		b.downed.connect(func(_by: Node) -> void: _drop_clues(who))
		b.died.connect(func(_by: Node) -> void: _drop_clues(who))   # a team wipe skips "downed" for the last one
		b.picked_up.connect(func(item_id: String, _n: int) -> void:
			if item_id == "clue" and not who.carried_clues.is_empty():
				var c: Dictionary = who.carried_clues[-1]
				var stolen: bool = int(c.from_team) >= 0 and int(c.from_team) != who.team
				if stolen:
					steals += 1
				clue_picked.emit(who, c, stolen)
				announced.emit("%s picked up a clue" % who.display_name if not stolen else "%s took a clue from a rival" % who.display_name, "info"))
	player_extracted.connect(_secure)


func step(dt: float) -> void:
	if not running:
		return
	_reveals()
	super.step(dt)


# ---------------------------------------------------------------- Find (SYS-M3)

func _spawn_clues() -> void:
	if map == null:
		return
	var used: Array[Vector3] = []
	for d in drops.slice(0, ClueHuntConfig.CLUE_COUNT):
		var pos := _pick_spot(str(d.get("spawnTag", "")), used)
		used.append(pos)
		_place_clue(str(d.clueId), str(d.kind), pos, -1)
		var off := Vector2.from_angle(_clue_rng.randf() * TAU) * _clue_rng.randf_range(0.0, ClueHuntConfig.SEARCH_JITTER)
		search_areas.append({"clue_id": str(d.clueId), "pos": pos + Vector3(off.x, 0, off.y), "radius": ClueHuntConfig.SEARCH_RADIUS})


## A seeded ground-floor spot that fits the tag and is far enough from the clues already placed.
func _pick_spot(tag: String, used: Array[Vector3]) -> Vector3:
	var kinds: Array = ClueHuntConfig.TAG_SPOTS.get(tag, [])
	var spots: Array = map.loot_points.filter(func(p: Dictionary) -> bool: return p.pos.y < 1.0)
	var fitting := spots.filter(func(p: Dictionary) -> bool: return kinds.is_empty() or kinds.has(str(p.kind)))
	for pool in [fitting, spots]:
		var tries: Array = pool.duplicate()
		for i in range(tries.size() - 1, 0, -1):   # seeded shuffle: every server and client agrees
			var j := _clue_rng.randi_range(0, i)
			var tmp = tries[i]
			tries[i] = tries[j]
			tries[j] = tmp
		for spacing in [ClueHuntConfig.MIN_SPACING, ClueHuntConfig.MIN_SPACING * 0.5, 0.0]:
			for p in tries:
				if used.all(func(u: Vector3) -> bool: return u.distance_to(p.pos) >= spacing):
					return p.pos
	return Vector3.ZERO


func _place_clue(clue_id: String, kind: String, pos: Vector3, dropped_by_team: int) -> LootItem:
	if loot_parent == null:
		return null
	var l := LootItem.new()
	l.item_id = "clue"
	l.amount = 1
	l.clue_id = clue_id
	l.clue_kind = kind
	l.set_meta("dropped_by_team", dropped_by_team)
	loot_parent.add_child(l)
	l.global_position = pos
	return l


# ---------------------------------------------------------------- Fight: a down drops every clue

func _drop_clues(b: PlayerBody) -> void:
	if b.carried_clues.is_empty():
		return
	var i := 0
	for c in b.carried_clues:
		var a := TAU * i / maxf(b.carried_clues.size(), 1.0)
		_place_clue(str(c.id), str(c.kind), b.global_position + Vector3(cos(a), 0, sin(a)) * 0.8, b.team)
		i += 1
	b.carried_clues.clear()
	clues_dropped.emit(b)
	announced.emit("%s dropped the evidence" % b.display_name, "warning")


# ---------------------------------------------------------------- Hold: holders are shown (D-39 alarm rule)

func clues_held(team: int) -> int:
	var n := 0
	for b in bodies:
		if b.team == team and not b.is_out():
			n += b.carried_clues.size()
	return n


func _reveals() -> void:
	var teams := {}
	for b in bodies:
		teams[b.team] = true
	for team in teams:
		if clues_held(team) < ClueHuntConfig.REVEAL_AT:
			_reveal.erase(team)
			continue
		var show := 0.0
		if not _reveal.has(team):
			_reveal[team] = {"next": time + ClueHuntConfig.REVEAL_FIRST + ClueHuntConfig.REVEAL_EVERY}
			show = ClueHuntConfig.REVEAL_FIRST
			announced.emit("Someone is holding the evidence — they're on your map", "warning")
		elif time >= float(_reveal[team].next):
			_reveal[team].next = time + ClueHuntConfig.REVEAL_SHOW + ClueHuntConfig.REVEAL_EVERY
			show = ClueHuntConfig.REVEAL_SHOW
		if show > 0.0:
			for b in bodies:
				if b.team == team and not b.is_out() and not b.carried_clues.is_empty():
					alerts.append({"pos": b.global_position, "until": time + show, "kind": "clue", "text": "?", "holder": b.shooter_id})
	# Shown holders are followed while the alert lasts (the alarm marks a person, not a place).
	# Alerts carry the holder's shooter id (plain data: the server sends alerts to phones as they are).
	for a in alerts:
		var h := _holder(a)
		if h:
			a.pos = h.global_position


func _holder(a: Dictionary) -> PlayerBody:
	if a.kind != "clue":
		return null
	for b in bodies:
		if b.shooter_id == int(a.get("holder", -1)):
			return b
	return null


## The HUD line for a duo's clues (SYS-M4 Hold): "Clues: you 2 · partner 1 · you're on everyone's map".
static func hud_text(mine: int, mate: int, revealed_now: bool) -> String:
	if mine + mate == 0:
		return ""
	var s := UiKit.t("Clues: you %d · partner %d") % [mine, mate]
	if revealed_now:
		s += UiKit.t(" · you're on everyone's map")
	elif mine + mate >= ClueHuntConfig.REVEAL_AT:
		s += UiKit.t(" · get out to secure them")
	return s


## Whether `team` is on everyone's map right now (HUD, bots and tests).
func revealed(team: int) -> bool:
	return alerts.any(func(a: Dictionary) -> bool:
		var h := _holder(a)
		return h != null and h.team == team)


# ---------------------------------------------------------------- Secure: only by extracting

func _secure(b: PlayerBody, _extraction_id: String) -> void:
	for c in b.carried_clues:
		secured[str(c.id)] = b.team
		clue_events.append({"type": "clue_secured", "clue_id": str(c.id), "team": b.team, "name": b.display_name, "time": time})
		clue_secured.emit(b, c)
	if not b.carried_clues.is_empty():
		announced.emit("%s got out with %d clue(s)" % [b.display_name, b.carried_clues.size()], "extracted")
	b.carried_clues.clear()


## Search circles whose clue still lies where it spawned (nobody has touched it yet).
func open_search_areas() -> Array:
	var untouched := {}
	for l in clues_on_ground():
		if int((l as LootItem).get_meta("dropped_by_team", -1)) < 0:
			untouched[(l as LootItem).clue_id] = true
	return search_areas.filter(func(a: Dictionary) -> bool: return untouched.has(a.clue_id))


## Clue items still on the ground (phones only ever see search_areas).
func clues_on_ground() -> Array:
	if loot_parent == null:
		return []
	return loot_parent.get_children().filter(func(n: Node) -> bool:
		return n is LootItem and (n as LootItem).item_id == "clue" and n.is_in_group("loot"))


# ---------------------------------------------------------------- results (SYS-M4 step 7)

func _extra_results(r: Dictionary) -> void:
	var by_team := {}
	for e in clue_events:
		by_team[e.team] = int(by_team.get(e.team, 0)) + 1
	for row in r.teams:
		row["clues"] = int(by_team.get(row.team, 0))
	r["mode"] = mode_name
	r["clue_events"] = clue_events.duplicate(true)
	r["clues_secured"] = clue_events.size()
	r["clue_steals"] = steals
