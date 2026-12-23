class_name ClientMatch
extends Node3D
## The phone's side of an online LAST CALL match (Step 1.7, CBT-002/003, T-26).
##   • Your body is PREDICTED: your commands apply instantly, and are sent to the server. When the server's
##     answer for an older tick disagrees, the body snaps to the server and the unanswered commands are
##     replayed on top — invisible on good networks, no rubber-banding on bad ones.
##   • Everyone else is a PUPPET drawn ~100 ms in the past, smoothly between two snapshots.
##   • Damage, pickups, meds, extraction and results come only from the server.

signal joined
signal announced(text: String, kind: String)
signal team_message(from: String, text: String, kind: String, pos: Vector3)
signal voice_packet(data: PackedByteArray)   ## FUT-009: a teammate's voice ([VOICE, seat] + packet)
var squad_voice := false               ## FUT-009: squad voice switched on for this match (from the join event)
var team_chat := false                 ## PHN-003: free team chat switched on for this match (from the join event)
signal results(results: Dictionary)
signal lobby(players: int, needed: int, starts_in: float)
signal hit_confirmed(shot: Dictionary)
signal rescued_seat(seat: int)
signal rejected(text: String)
signal recap(recap: Dictionary)          ## CBT-015: how I went out (sent only to me)

const PlayerScene := preload("res://game/actors/player.tscn")
const INTERP_TICKS := 3.0              ## draw others 100 ms behind the newest snapshot
const CORRECT_THRESHOLD := 0.08        ## m of disagreement before we correct
const HIDE_AFTER := 18                 ## ticks without news of a far body (interest management) before it is hidden
const SEND_REDUNDANCY := 3             ## each packet repeats the last 3 commands (survives packet loss)
const DT := 1.0 / 30.0

var match_seed := 0                  ## from the join message (for match_id())
var input_source: Callable             ## returns this tick's InputCommand (LocalInput.build_command / a bot)
var with_environment := true
var seat := -1
var map: HarbourMap
var throwables := Throwables.new()   ## grenades from the server's "throw" events (CBT-009)
var mode := "last_call"                ## from the join event: "last_call" or "clue_hunt"
var team_clues := {}                   ## Clue Hunt: seat → clues carried, for my duo only (server "clues" event)
var rules: LastCallRules               ## a mirror: fields set from the server, never stepped here
var bodies: Array[PlayerBody] = []
var me: PlayerBody
var joined_ok := false
var latest_tick := 0
var snapshots_received := 0
var corrections := 0
var correction_total := 0.0

var _loot := {}                        ## net id → LootItem
var _self_news := {}                   ## newest snapshot about me, applied in the next physics tick (D-1737)
var _snaps: Array = []                 ## recent snapshots, oldest first
var _vehicle_cmd_tick := -1          ## my last get-in/out press: the server's seats win only once it has seen it
var _history: Array = []               ## [{tick, cmd, pos}] commands not yet confirmed
var _sent: Array[InputCommand] = []
var _client_tick := 0
const CALM_MS := 100
const CALM_FRAMES := 5
const CALM_LONGEST := 60                 ## ticks: a slow phone starts anyway
var _calm := false
var _calm_ticks := 0
var _calm_frames := 0
var _calm_frame := -1
var _calm_ms := -1
var _placed := false                   ## first snapshot places your body (not counted as a correction)
var _render_tick := 0.0


func _ready() -> void:
	NetService.packet_received.connect(_on_packet)
	NetService.event_received.connect(_on_event)


# ---------------------------------------------------------------- reliable events

func _on_event(_peer: int, ev: Dictionary) -> void:
	match str(ev.get("type", "")):
		"join":
			squad_voice = ev.get("squad_voice") == true   # FUT-009: every mode's join carries the switch
			_on_join(ev)
		"lobby": lobby.emit(int(ev.players), int(ev.needed), float(ev.starts_in))
		"full": rejected.emit(str(ev.get("text", "")))
		"announce": announced.emit(str(ev.text), str(ev.kind))
		"loot": _spawn_loot(int(ev.id), str(ev.item), ev.pos, int(ev.amount), ev.get("clue", []))
		"loot_gone":
			var l: LootItem = _loot.get(int(ev.id))
			if l and is_instance_valid(l):
				l.queue_free()
			_loot.erase(int(ev.id))
		"state":
			if rules:
				rules.alerts = ev.get("alerts", [])
				for id in ev.get("vaults_open", []):
					_open_vault(str(id))
				for team in ev.get("payphone_used", []):
					rules.payphone_used[team] = true
		"clues":
			team_clues.clear()
			var counts = ev.get("counts", {})
			if counts is Dictionary:
				for k in counts:
					team_clues[int(k)] = clampi(int(counts[k]), 0, PlayerBody.MAX_CLUES)
		"results": results.emit(ev.results)
		"rescued": rescued_seat.emit(int(ev.seat))
		"throw":
			if joined_ok and ItemTable.THROWABLES.has(str(ev.get("kind", ""))) and ev.get("pos") is Vector3 and ev.get("vel") is Vector3:
				throwables.throw(str(ev.kind), ev.pos, ev.vel)
		"recap":
			var r := DeathRecap.clean(ev.get("recap"))
			if not r.is_empty():
				recap.emit(r)
		"chat", "ping":
			team_message.emit(str(ev.get("from", "")), str(ev.get("text", "")).left(ServerMatch.TEAM_TEXT_MAX), str(ev.type),
				ev.get("pos", Vector3.INF))
		"chat_refused":   # PHN-003: my free text wasn't sent (only I hear this)
			team_message.emit("", "", "refused", Vector3.INF)
		"chat_reported":   # D-111: my report of my partner's chat was received
			team_message.emit("", "", "reported", Vector3.INF)


## The id the game server uses for this match in its report to Nakama (same formula as ServerMatch).
func match_id() -> String:
	return "lc-%d-%s" % [match_seed, NetService.match_token().substr(0, 8)]


func _on_join(ev: Dictionary) -> void:
	if joined_ok:
		return   # a reconnect: keep the world we already have
	seat = int(ev.seat)
	match_seed = int(ev.get("seed", 0))
	team_chat = ev.get("team_chat") == true
	squad_voice = ev.get("squad_voice") == true
	WeatherRules.apply(str(ev.get("weather", "")))   # the match's weather: same grip as the server, same look (SYS-C4)
	Weather.apply_shared({"type": WeatherRules.current})
	# The server's live tuning for this match (LC-014, D-1057), so timers and loot on screen match the server.
	var tuning: Variant = ev.get("tuning", {})
	var tuning_errors := LastCallTuning.apply(tuning if tuning is Dictionary else {})
	if not tuning_errors.is_empty():
		push_warning("server tuning not applied: %s" % "; ".join(tuning_errors))
	print("CLIENT tuning %s" % LastCallTuning.tuning_id())
	map = HarbourMap.new()
	add_child(map)
	map.build(2026)
	for v in map.vehicles:
		v.net_puppet = true          # the server's; the phone only predicts the one it drives
	throwables.visual_only = true   # the server deals the damage; we only show the same arc and blast
	add_child(throwables)
	if with_environment:
		map.palette.night_environment()
	var names: Array = ev.names
	var avatars: Array = ev.get("avatars", [])
	for i in names.size():
		var b: PlayerBody = PlayerScene.instantiate()
		if i < avatars.size() and typeof(avatars[i]) == TYPE_STRING:
			b.avatar_code = AvatarRecipe.from_code(avatars[i]).to_code() if avatars[i] != "" else ""
		b.shows_face = i == seat          # AVA-013: I see my own face; the others are masked strangers
		b.display_name = "You" if i == seat else str(names[i])
		b.team = i / LastCallConfig.TEAM_SIZE
		b.shooter_id = i + 1
		b.authority = false
		b.puppet = i != seat
		add_child(b)
		b.global_position = HarbourMap.INSERTIONS[0]
		b.set_visor_color(ColourMode.team(b.team))
		bodies.append(b)
	me = bodies[seat]
	me.give_weapon(load(LastCallConfig.START_WEAPON))
	mode = "clue_hunt" if str(ev.get("mode", "")) == "clue_hunt" else "last_call"
	if mode == "clue_hunt":
		var ch := ClueHuntRules.new()   # a mirror: never started or stepped here
		for a in ev.get("search_areas", []):
			if a is Array and a.size() == 3 and a[1] is Vector3:
				ch.search_areas.append({"clue_id": str(a[0]), "pos": a[1], "radius": clampf(float(a[2]), 1.0, 60.0)})
		ch.loot_parent = self
		rules = ch
	else:
		rules = LastCallRules.new()
	rules.set_physics_process(false)
	add_child(rules)
	rules.map = map
	rules.bodies = bodies
	rules.cut_order.assign(ev.cut_order)
	for e in LastCallConfig.EXTRACTIONS:
		rules.seats[e.id] = int(e.seats)
		rules.open_now[e.id] = false
	rules.time = float(ev.time)
	for item in ev.loot:
		_spawn_loot(int(item[0]), str(item[1]), item[2], int(item[3]), item.slice(4))
	for id in ev.get("vaults_open", []):
		_open_vault(str(id))
	_render_tick = float(ev.tick)
	joined_ok = true
	joined.emit()


func _spawn_loot(id: int, item: String, pos: Vector3, amount: int, clue: Array = []) -> void:
	if _loot.has(id) and is_instance_valid(_loot[id]):
		return
	var l := LootItem.new()
	l.item_id = item
	l.amount = amount
	if item == "clue" and clue.size() == 2:
		l.clue_kind = str(clue[0]) if LootItem.CLUE_NAMES.has(str(clue[0])) else ""
		l.set_meta("dropped_by_team", int(clue[1]))
	add_child(l)
	l.global_position = pos
	l.net_id = id
	_loot[id] = l


func _open_vault(id: String) -> void:
	if rules.vault_open.has(id):
		return
	rules.vault_open[id] = true
	for v in map.vaults:
		if v.id == id:
			(v.door as Node3D).visible = false
			(v.door as StaticBody3D).collision_layer = 0


# ---------------------------------------------------------------- your commands (prediction)

func _physics_process(_dt: float) -> void:
	if not joined_ok:
		return
	if not _self_news.is_empty():            # only here: outside a physics tick move_and_slide takes the picture's time step
		var news := _self_news
		_self_news = {}
		_apply_self(news)
	_advance_render_clock()
	if not _calm and not _calm_now(Engine.get_process_frames(), Time.get_ticks_msec()):
		_update_puppets()
		return
	_client_tick += 1
	if input_source.is_valid() and not me.is_out():
		var cmd: InputCommand = input_source.call()
		cmd.tick = _client_tick
		cmd.view_tick = int(_render_tick)
		if cmd.action == InputCommand.Action.VEHICLE:
			_vehicle_cmd_tick = cmd.tick
		me.apply_command(cmd, DT)
		_history.append({"tick": cmd.tick, "cmd": cmd, "pos": me.global_position, "move": me.get_move_state()})
		_sent.append(cmd)
		while _sent.size() > SEND_REDUNDANCY:
			_sent.pop_front()
		NetService.send_packet(1, NetProtocol.encode_commands(_sent))
	_update_puppets()


## Right after joining, the phone still loads and may freeze for a moment. A first step sent before that freeze is
## repeated by the server until the next one comes, and pulls you about a metre away (build 418). So the first command
## waits for five quick pictures in a row, two seconds at most. The server lets your body stand still until then.
func _calm_now(frame: int, ms: int) -> bool:
	_calm_ticks += 1
	if frame != _calm_frame:
		_calm_frames = _calm_frames + 1 if _calm_ms >= 0 and ms - _calm_ms < CALM_MS else 0
		_calm_frame = frame
		_calm_ms = ms
	_calm = _calm_frames >= CALM_FRAMES or _calm_ticks >= CALM_LONGEST
	return _calm


func _advance_render_clock() -> void:
	var target := float(latest_tick) - INTERP_TICKS
	if absf(target - _render_tick) > 8.0:
		_render_tick = target
	else:
		_render_tick += 1.0 + clampf((target - _render_tick) * 0.1, -0.3, 0.3)


# ---------------------------------------------------------------- snapshots

func _on_packet(_peer: int, data: PackedByteArray) -> void:
	if joined_ok and not data.is_empty() and data[0] == NetProtocol.VOICE:
		voice_packet.emit(data)
		return
	if not joined_ok or data.is_empty() or data[0] != NetProtocol.SNAP:
		return
	var snap := NetProtocol.decode_snapshot(data)
	if snap.is_empty() or snap.tick <= latest_tick:
		return
	latest_tick = snap.tick
	snapshots_received += 1
	_snaps.append(snap)
	while _snaps.size() > 20:
		_snaps.pop_front()
	_apply_match_state(snap)
	if snap.has("self"):
		_self_news = snap
	_apply_shots(snap)


func _apply_match_state(snap: Dictionary) -> void:
	rules.time = snap.time
	var ids: Array = HarbourMap.RISK.keys()
	for i in ids.size():
		if snap.cuts & (1 << i) and not rules.cut_sectors.has(ids[i]):
			rules.apply_cut(ids[i])
	for i in LastCallConfig.EXTRACTIONS.size():
		var e: Dictionary = LastCallConfig.EXTRACTIONS[i]
		rules.open_now[e.id] = snap.open & (1 << i) != 0
		rules.seats[e.id] = snap.seats[i]
	if map.metro_train:
		map.metro_train.visible = rules.open_now["metro"] or rules.open_now["last_call"]


## Server-confirmed state of your own body: reconcile position, copy health/inventory.
func _apply_self(snap: Dictionary) -> void:
	var s: Dictionary = snap.self
	var server: Dictionary = snap.bodies[seat]
	me.set_net_state(server.stance, server.life, server.extracted, false)
	NetProtocol.apply_restraint(me, server, bodies)   # before any replay: unacked hands-up presses apply on top
	NetProtocol.apply_melee(me, server, true)
	NetProtocol.apply_busy(me, server, true)
	# Position: compare with what we predicted for the same command.
	var ack: int = snap.ack
	var my_vehicle := _sync_my_seat(snap, ack)
	if not _placed:
		_placed = true
		me.global_position = server.pos
		me.rotation.y = server.yaw
		me.reset_physics_interpolation()
		_history.clear()
		return _apply_self_state(s)
	var predicted = null
	var predicted_move: Array = []
	while not _history.is_empty() and _history[0].tick <= ack:
		var h: Dictionary = _history.pop_front()
		if h.tick == ack:
			predicted = h.pos
			predicted_move = h.move
	if me.vehicle and me.vehicle_seat > 0:
		pass                               # a passenger sits where the (interpolated) vehicle puts them
	elif ack < _vehicle_cmd_tick:
		# Getting in or out: the server hasn't seen my press yet; which seat I really got (or whether) comes with
		# its answer one round trip later.
		pass
	elif predicted != null and me.is_alive():
		var err: float = (predicted as Vector3).distance_to(server.pos)
		var stance_wrong: bool = predicted_move[0] != server.stance
		if err > CORRECT_THRESHOLD or stance_wrong:
			corrections += 1
			correction_total += err
			# Rewind to the confirmed tick: our slide/climb timers as they were then, the server's stance,
			# position and velocity — then re-run every command the server hasn't confirmed yet.
			me.set_move_state(predicted_move)
			me.set_net_state(server.stance, server.life, server.extracted)
			me.global_position = server.pos
			me.velocity = s.vel
			if not my_vehicle.is_empty():      # driving: the car goes back to the server's state too
				(map.vehicles[my_vehicle.index] as Vehicle).set_state(my_vehicle.state)
			me.replaying = true
			for h in _history:   # replay what the server hasn't seen yet
				me.apply_command(h.cmd, DT)
				h.pos = me.global_position
			me.replaying = false
	elif not me.is_alive():
		me.global_position = server.pos
	_apply_self_state(s)


## Health, weapons and inventory: the server's word.
func _apply_self_state(s: Dictionary) -> void:
	me.vitals.health = s.health
	me.vitals.down_health = s.down_health
	me.vitals.bleed_left = s.bleed
	me.vitals.revive_progress = s.revive
	var ids := []
	for w in me.weapons:
		ids.append(w.data.id)
	var server_ids := (s.weapons as Array).map(func(w: Dictionary) -> String: return w.id)
	if ids != server_ids:
		me.weapons.clear()
		for id in server_ids:
			me.give_weapon(load(NetProtocol.WEAPON_PATHS[id]))
	for i in mini(me.weapons.size(), s.weapons.size()):
		var want: Array = s.get("attachments", [[], [], []])[i]
		var have: Array = me.weapons[i].attachments.values()
		have.sort()
		want = want.duplicate()
		want.sort()
		if want != have:
			me.weapons[i].attachments = {}
			for a in want:
				me.weapons[i].attach(a)
		me.weapons[i].ammo = s.weapons[i].ammo
	me.current_slot = clampi(s.slot, 0, maxi(me.weapons.size() - 1, 0))
	var w := me.current_weapon()
	if w:
		w.reload_left = s.reload_left
	me.inventory.infinite_ammo = s.infinite
	me.inventory.ammo = s.ammo
	me.inventory.vest_level = s.vest
	me.inventory.helmet_level = s.helmet
	me.inventory.cash = s.cash
	me.inventory.meds = s.meds
	me.inventory.throwables = s.get("throwables", {})
	me.blind_left = float(s.get("blind", 0.0))
	me.using_med = s.using_med
	me.use_left = s.use_left
	me.carried_tags.clear()
	for i in s.tags:
		me.carried_tags.append(bodies[seat ^ 1])
	if rules == null:
		return   # the job (JobClientMatch) has no extraction seats
	if s.extract_progress > 0.0:
		rules.extract_progress[me] = s.extract_progress
	else:
		rules.extract_progress.erase(me)


func _apply_shots(snap: Dictionary) -> void:
	for shot in snap.shots:
		if shot.seat == seat:
			if shot.damage > 0:
				hit_confirmed.emit({"position": shot.pos, "zone": shot.zone, "damage": float(shot.damage),
					"killed": shot.killed, "distance": me.global_position.distance_to(shot.pos), "hit": true})
			continue   # your own shots were already heard and seen when you fired
		var b: PlayerBody = bodies[shot.seat]
		var w := b.current_weapon()
		b.shot_fired.emit({"position": shot.pos, "zone": shot.zone, "damage": float(shot.damage), "killed": shot.killed,
			"weapon": w.data.id if w else "kestrel_ar", "hit": true, "distance": b.global_position.distance_to(shot.pos)})


## SYS-W12 part 2: puts me in the seat the server has me in (once it has seen my last get-in/out press). Returns
## {index, state} of the vehicle I drive in this snapshot, or {}.
func _sync_my_seat(snap: Dictionary, ack: int) -> Dictionary:
	var where := {}
	var list: Array = snap.get("vehicles", [])
	var vehicles := _map_vehicles()
	for i in mini(list.size(), vehicles.size()):
		var k: int = (list[i].seats as Array).find(seat)
		if k >= 0:
			where = {"index": i, "seat": k, "state": list[i].state}
	if ack >= _vehicle_cmd_tick:
		var v: Vehicle = vehicles[where.index] if not where.is_empty() else null
		if v != me.vehicle or (v and me.vehicle_seat != where.seat):
			if me.vehicle:
				me.leave_vehicle(true)
			if v and v.occupants[where.seat] == null:
				me.enter_vehicle(v, where.seat)
	return where if not where.is_empty() and where.seat == 0 else {}


## The map's vehicles (only the Harbour has them; other modes' phones have no HarbourMap).
func _map_vehicles() -> Array:
	return map.vehicles if map else []


## Vehicles nobody here drives: drawn between snapshots like people; who sits where comes from the server.
func _update_vehicles(a: Dictionary, b: Dictionary, t: float) -> void:
	var va: Array = a.get("vehicles", [])
	var vb: Array = b.get("vehicles", [])
	var vehicles := _map_vehicles()
	for i in mini(mini(va.size(), vb.size()), vehicles.size()):
		var v: Vehicle = vehicles[i]
		var sb: Dictionary = vb[i]
		for k in (sb.seats as Array).size():
			var who: int = sb.seats[k]
			if who >= 0 and who != seat and who < bodies.size():
				bodies[who].net_seat(v, k)
		for k in v.occupants.size():
			var o: PlayerBody = v.occupants[k]
			if o and o != me and int(sb.seats[k]) != bodies.find(o):
				o.net_seat(null, -1)
		v.lost = sb.lost
		if v == me.vehicle and me.vehicle_seat == 0:
			continue                           # mine: predicted from my own commands
		var sa_st: Array = va[i].state
		var sb_st: Array = sb.state
		v.global_position = (sa_st[0] as Vector3).lerp(sb_st[0], t)
		v.rotation.y = lerp_angle(sa_st[1], sb_st[1], t)
		v.speed = lerpf(sa_st[2], sb_st[2], t)
		v.steer = sb_st[4]
		v.braking = absf(sb_st[2]) < absf(sa_st[2]) - 0.05
		v.health = sb_st[6]
		if me.vehicle == v:
			me.global_position = v.seat_transform(me.vehicle_seat).origin


## Others: drawn between the two snapshots around our (slightly delayed) render time.
func _update_puppets() -> void:
	if _snaps.size() < 2:
		return
	var a: Dictionary = _snaps[0]
	var b: Dictionary = _snaps[-1]
	for i in range(_snaps.size() - 1):
		if _snaps[i].tick <= _render_tick and _snaps[i + 1].tick >= _render_tick:
			a = _snaps[i]
			b = _snaps[i + 1]
			break
	var span := maxf(float(b.tick - a.tick), 1.0)
	var t := clampf((_render_tick - a.tick) / span, 0.0, 1.0)
	_update_vehicles(a, b, t)
	for i in bodies.size():
		if i == seat or i >= a.bodies.size():
			continue
		var p := bodies[i]
		var sa: Dictionary = a.bodies[i]
		var sb: Dictionary = b.bodies[i]
		if sb.get("hidden", false) or sa.get("hidden", false):
			# Interest management (D-1110): a far body comes a few times a second, or not at all when out of range.
			# Hold its last pose; after HIDE_AFTER ticks without news it is out of sight altogether.
			var newest := _newest_shown(i)
			p.visible = not newest.is_empty() and latest_tick - int(newest.tick) < HIDE_AFTER
			if not newest.is_empty() and not sb.get("hidden", false):
				sa = sb
			elif not newest.is_empty():
				var nb: Dictionary = newest.body
				p.global_position = p.global_position.lerp(nb.pos, 0.25)   # glide to the latest news, no snapping
				p.rotation.y = lerp_angle(p.rotation.y, nb.yaw, 0.25)
				p.set_net_state(nb.stance, nb.life, nb.extracted)
				p.sync_hitboxes()
				continue
			else:
				continue
		p.visible = true
		p.set_net_state(sb.stance, sb.life, sb.extracted)
		p.global_position = (sa.pos as Vector3).lerp(sb.pos, t)
		if p.vehicle and p.vehicle == me.vehicle and me.vehicle_seat == 0:
			p.global_position = p.vehicle.seat_transform(p.vehicle_seat).origin   # riding in the car I drive (predicted)
		p.rotation.y = lerp_angle(sa.yaw, sb.yaw, t)
		p.pitch = lerpf(sa.pitch, sb.pitch, t)
		p.is_ads = sb.ads
		p.is_sprinting = sb.sprint
		NetProtocol.apply_restraint(p, sb, bodies)
		NetProtocol.apply_melee(p, sb)
		p.sync_hitboxes()
		p.inventory.vest_level = int(sb.get("vest", 0))       # worn armour, for how they look (D-1216)
		p.inventory.helmet_level = int(sb.get("helmet", 0))
		if sb.weapon != "" and (p.weapons.is_empty() or p.current_weapon().data.id != sb.weapon):
			p.weapons.clear()
			p.current_slot = 0
			p.give_weapon(load(NetProtocol.WEAPON_PATHS[sb.weapon]))
		NetProtocol.apply_busy(p, sb)


## The newest buffered snapshot that carried body i: {tick, body}, or {}.
func _newest_shown(i: int) -> Dictionary:
	for k in range(_snaps.size() - 1, -1, -1):
		var bs: Array = _snaps[k].bodies
		if i < bs.size() and not bs[i].get("hidden", false):
			return {"tick": _snaps[k].tick, "body": bs[i]}
	return {}


## Average size of server corrections so far (m) — for tests and the performance overlay.
func average_correction() -> float:
	return correction_total / maxf(corrections, 1)


func _exit_tree() -> void:
	LastCallTuning.reset()   # the server's live tuning was for that match only (D-1057)
	WeatherRules.reset()
