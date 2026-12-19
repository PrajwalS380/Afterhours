class_name LastTrainRules
extends Node
## LAST TRAIN's rules (FUT-006, D-1204). Runs on the authority only (this phone offline, the game server online).
## - The strongbox waits in a cage in the front coach: hold use beside it for 6 s to take it. If its carrier goes
##   down it drops where they fell; if it goes off the train with them it is back in its cage 20 s later.
## - Bridges and tunnels sweep along the roof: stand up there as one passes and you are knocked off (AC2).
##   A bridge needs a crouch; a tunnel needs you flat until it ends.
## - Anyone who falls from the train (or is shot) is out. A partner can call them back from a station's payphone
##   (hold use 5 s while the train waits): they are back on the platform and can board again.
## - At a station the doors on the platform side open onto the platform: step off and stand there 1.5 s to leave
##   the train for good (AC3). A duo that gets off with the strongbox wins; the match ends after the last station
##   or when nobody is left on the train.

signal announced(text: String, kind: String)
signal match_ended(results: Dictionary)
signal case_changed

var line := TrainLine.new()
var time := 0.0
var running := false
var duration := 0.0                   ## > 0: end at this many seconds (CI only, the server's --match-seconds)
var bodies: Array[PlayerBody] = []
var case_state := "cage"              ## cage | carried | dropped | lost | off (gone with a winning duo)
var case_carrier: PlayerBody
var case_pos := LastTrainConfig.cage_pos()
var case_hold := {}                   ## body → s held at the cage / dropped box
var rescue_hold := {}                 ## body → s held at the payphone
var extract_t := {}                   ## body → s stood on the platform
var fell := {}                        ## body → true: fell from the train (not shot)
var winner_team := -1
var case_by_team := -1
var _lost_t := 0.0
var _seg := -1
var _warned := {}
var _results := {}


func start(list: Array[PlayerBody]) -> void:
	bodies = list
	running = true
	time = 0.0
	for b in bodies:
		b.died.connect(_on_died.bind(b))
		b.shield_left = float(LastTrainConfig.SCHEDULE[0][1])   # nobody can be hurt while boarding
	announced.emit(UiKit.t("LAST TRAIN. The strongbox rides in the front coach."), "stage")


## The phone's mirror (online): the server's state event onto these fields. Never stepped on a phone; odd values are
## clamped or ignored. `time` keeps running between events (the scene advances it) and snaps back if it drifts.
func apply_state(ev: Dictionary) -> void:
	var t := clampf(float(ev.get("time", time)), 0.0, LastTrainConfig.total_s() + 30.0)
	if absf(t - time) > 0.25:
		time = t
	var cs := str(ev.get("case", case_state))
	case_state = cs if cs in ["cage", "carried", "dropped", "lost", "off"] else case_state
	var c := int(ev.get("carrier", -1))
	case_carrier = bodies[c] if c >= 0 and c < bodies.size() and case_state == "carried" else null
	var p: Variant = ev.get("case_pos")
	if p is Vector3 and (p as Vector3).length() < 500.0:
		case_pos = p
	case_hold.clear()
	var hold: Variant = ev.get("hold")
	if hold is Dictionary:
		for k in hold:
			var i := int(k)
			if (k is int or k is float) and i >= 0 and i < bodies.size():
				case_hold[bodies[i]] = clampf(float(hold[k]), 0.0, LastTrainConfig.CASE_HOLD_S)
	running = true


func state() -> Dictionary:
	return line.state_at(time)


func _physics_process(delta: float) -> void:
	if running:
		step(delta)


func step(dt: float) -> void:
	time += dt
	var st := line.state_at(time)
	_announce(st)
	for b in bodies:
		if b.shield_left > 0.0:
			b.shield_left = maxf(0.0, b.shield_left - dt)   # the boarding shield wears off as the train leaves
		if b.is_out():
			continue
		if b.global_position.y < LastTrainConfig.FELL_Y and not on_platform(st, b.global_position):
			knock_off(b, "fall")
		elif roof_hit(st, line.into(time), b):
			knock_off(b, st.kind)
	_case_tick(dt)
	if st.kind == "station":
		_station_tick(st, dt)
	_end_check(st)


# ---------------------------------------------------------------- the roof

## Is this spot on the roof (standing on top of a coach)?
static func on_roof(p: Vector3) -> bool:
	return p.y >= LastTrainConfig.ROOF_Y - 0.3 and absf(p.z) <= LastTrainConfig.WIDTH * 0.5 + 0.3 \
		and absf(p.x) <= LastTrainConfig.train_half() + 0.3


## The stretch of train under a bridge or inside a tunnel at `into` seconds into it: [from_x, to_x] or [].
static func covered(kind: String, into: float, len_s: float) -> Array:
	var half := LastTrainConfig.train_half()
	var v := LastTrainConfig.TOP_SPEED
	var through := 2.0 * half / v           ## seconds for the whole train to pass a point
	if kind == "bridge":
		var x := half - into * v
		return [x - 1.0, x + 1.0]
	if kind == "tunnel":
		var entered := half - into * v
		var left := half - maxf(0.0, into - (len_s - through)) * v
		return [maxf(entered, -half), left]
	return []


## Does a bridge or tunnel knock this body off the roof now? (Crouch under a bridge, lie flat in a tunnel.)
func roof_hit(st: Dictionary, into: float, b: PlayerBody) -> bool:
	if not st.kind in ["bridge", "tunnel"] or not on_roof(b.global_position) or b.is_downed() and st.kind == "bridge":
		return false
	var span := covered(st.kind, into, float(LastTrainConfig.SCHEDULE[st.index][1]))
	if span.is_empty() or b.global_position.x < span[0] or b.global_position.x > span[1]:
		return false
	if st.kind == "bridge":
		return b.stance == PlayerBody.Stance.STAND
	return b.stance != PlayerBody.Stance.PRONE


## Off the train: out of the fight (a partner can call them back from a station payphone).
func knock_off(b: PlayerBody, why: String) -> void:
	if b.is_out():
		return
	fell[b] = true
	if case_carrier == b:
		_drop_case(b.global_position, true)
	b.velocity = Vector3.ZERO
	b._die(null)
	match why:
		"bridge": announced.emit(UiKit.t("%s was knocked off the roof by a bridge.") % b.display_name, "fail")
		"tunnel": announced.emit(UiKit.t("%s was knocked off the roof in the tunnel.") % b.display_name, "fail")
		_: announced.emit(UiKit.t("%s fell from the train.") % b.display_name, "fail")


# ---------------------------------------------------------------- the strongbox

func _on_died(_by: Node, b: PlayerBody) -> void:
	if case_carrier == b:
		_drop_case(b.global_position, fell.has(b))


func _drop_case(at: Vector3, lost: bool) -> void:
	case_carrier = null
	if lost or not inside_train(at):
		case_state = "lost"
		_lost_t = 0.0
		announced.emit(UiKit.t("The strongbox went off the train. It will be back in its cage soon."), "stage")
	else:
		case_state = "dropped"
		case_pos = Vector3(at.x, LastTrainConfig.FLOOR_Y if at.y < LastTrainConfig.ROOF_Y - 0.5 else LastTrainConfig.ROOF_Y, at.z)
		announced.emit(UiKit.t("The strongbox was dropped."), "stage")
	case_changed.emit()


static func inside_train(p: Vector3) -> bool:
	return absf(p.x) <= LastTrainConfig.train_half() and absf(p.z) <= LastTrainConfig.WIDTH * 0.5 + 0.3 \
		and p.y > LastTrainConfig.FLOOR_Y - 0.5


func _case_tick(dt: float) -> void:
	if case_state == "carried":
		if case_carrier == null or case_carrier.is_out():
			_drop_case(case_carrier.global_position if case_carrier else case_pos, false)
		else:
			case_pos = case_carrier.global_position
		return
	if case_state == "lost":
		_lost_t += dt
		if _lost_t >= LastTrainConfig.CASE_RETURN_S:
			case_state = "cage"
			case_pos = LastTrainConfig.cage_pos()
			announced.emit(UiKit.t("The strongbox is back in its cage."), "stage")
			case_changed.emit()
		return
	if case_state != "cage" and case_state != "dropped":
		return
	if case_state == "cage" and time < LastTrainConfig.CAGE_OPENS_S:
		return
	var hold_s := LastTrainConfig.CASE_HOLD_S if case_state == "cage" else 1.0   # a dropped box is quick to grab
	for b in bodies:
		if b.is_alive() and b.interact_held and b.global_position.distance_to(case_pos) < 1.8:
			case_hold[b] = float(case_hold.get(b, 0.0)) + dt
			if float(case_hold[b]) >= hold_s:
				case_hold.clear()
				case_state = "carried"
				case_carrier = b
				announced.emit(UiKit.t("%s has the strongbox!") % b.display_name, "stage")
				case_changed.emit()
				return
		else:
			case_hold.erase(b)


## How far the cage opening is (0–1) for the HUD, for this body.
func case_progress(b: PlayerBody) -> float:
	var need := LastTrainConfig.CASE_HOLD_S if case_state == "cage" else 1.0
	return clampf(float(case_hold.get(b, 0.0)) / need, 0.0, 1.0)


# ---------------------------------------------------------------- stations

## The platform at a station: the train's side given by `side` (+1 → +z), from the doors outwards.
static func platform_box(side: int) -> AABB:
	var half := LastTrainConfig.train_half()
	var z0 := LastTrainConfig.WIDTH * 0.5 if side > 0 else -LastTrainConfig.WIDTH * 0.5 - 6.0
	return AABB(Vector3(-half - 10.0, LastTrainConfig.FLOOR_Y - 0.6, z0), Vector3(2.0 * half + 20.0, 4.0, 6.0))


static func on_platform(st: Dictionary, p: Vector3) -> bool:
	if st.get("kind", "") != "station":
		return false
	var box := platform_box(int(st.side))
	return box.has_point(p) and absf(p.z) >= LastTrainConfig.WIDTH * 0.5 + 0.35


## The payphone on the platform (rescues), level with the middle of the train.
static func payphone_pos(side: int) -> Vector3:
	return Vector3(0.0, LastTrainConfig.FLOOR_Y, side * (LastTrainConfig.WIDTH * 0.5 + 3.6))


func _station_tick(st: Dictionary, dt: float) -> void:
	if int(st.index) == 0:
		return   # boarding: nobody gets off before the train has even left
	for b in bodies:
		if not b.is_alive():
			continue
		var down := _fallen_mate(b)
		var calling := down != null and b.interact_held \
			and b.global_position.distance_to(payphone_pos(int(st.side))) < 1.6
		if on_platform(st, b.global_position) and not calling:   # on the phone to a partner: not getting off yet
			extract_t[b] = float(extract_t.get(b, 0.0)) + dt
			if float(extract_t[b]) >= LastTrainConfig.EXTRACT_S:
				_get_off(b, str(st.station))
				continue
		else:
			extract_t.erase(b)
		# A partner fell? Call them back from the payphone.
		if calling:
			rescue_hold[b] = float(rescue_hold.get(b, 0.0)) + dt
			if float(rescue_hold[b]) >= LastTrainConfig.RESCUE_HOLD_S:
				rescue_hold.erase(b)
				fell.erase(down)
				down.respawn(payphone_pos(int(st.side)) + Vector3(1.2, 0.1, 0))
				announced.emit(UiKit.t("%s called %s back. Get on before the doors close!") % [b.display_name, down.display_name], "stage")
		else:
			rescue_hold.erase(b)


## A partner who is out (fell, or was shot) and hasn't got off: a payphone can call them back.
func _fallen_mate(b: PlayerBody) -> PlayerBody:
	for o in bodies:
		if o != b and o.team == b.team and o.is_dead() and not o.extracted:
			return o
	return null


func _get_off(b: PlayerBody, station: String) -> void:
	extract_t.erase(b)
	if case_carrier == b:
		case_state = "off"
		case_carrier = null
		winner_team = b.team
		case_by_team = b.team
		announced.emit(UiKit.t("%s got off at %s with the strongbox!") % [b.display_name, station], "stage")
		case_changed.emit()
	else:
		announced.emit(UiKit.t("%s got off at %s.") % [b.display_name, station], "stage")
	b.extract()


# ---------------------------------------------------------------- announcements and the end

func _announce(st: Dictionary) -> void:
	if st.index != _seg:
		_seg = st.index
		match str(st.kind):
			"station":
				if int(st.index) == 0:
					announced.emit(UiKit.t("%s. Get on the train before the doors close!") % st.station, "stage")
				else:
					announced.emit(UiKit.t("%s. Doors open on the platform side.") % st.station, "stage")
			"tunnel": announced.emit(UiKit.t("Tunnel! Lie flat on the roof."), "fail")
			"bridge": announced.emit(UiKit.t("Bridge! Duck on the roof."), "fail")
			"run":
				if _seg > 0 and str(LastTrainConfig.SCHEDULE[_seg - 1][0]) == "station":
					announced.emit(UiKit.t("Doors closing. The train is moving."), "stage")
	if time >= LastTrainConfig.CAGE_OPENS_S and not _warned.has("cage"):
		_warned["cage"] = true
		announced.emit(UiKit.t("The strongbox's cage is open. Front coach!"), "stage")
	var nx: Dictionary = st.get("next", {})
	if not nx.is_empty() and float(nx.in_s) <= LastTrainConfig.WARN_S and not _warned.has(st.index):
		_warned[st.index] = true
		match str(nx.kind):
			"bridge": announced.emit(UiKit.t("Bridge ahead. Get down on the roof!"), "fail")
			"tunnel": announced.emit(UiKit.t("Tunnel ahead. Lie flat or get inside!"), "fail")
			"station": announced.emit(UiKit.t("Next stop: %s.") % nx.station, "stage")


func teams_on_train() -> Array:
	var out := []
	for b in bodies:
		if b.is_alive() and not out.has(b.team):
			out.append(b.team)
	return out


## The match ends at the last stop, when a duo gets off with the strongbox, or when nobody is left on the train.
## Being the last duo aboard doesn't end it: they still have to take the strongbox off at a station.
func _end_check(st: Dictionary) -> void:
	if not running:
		return
	var reason := ""
	if st.kind == "end" or (duration > 0.0 and time >= duration):
		reason = "last_stop"
	elif winner_team >= 0:
		reason = "strongbox"
	elif teams_on_train().is_empty():
		reason = "nobody"
	if reason != "":
		_end(reason)


func _end(reason: String) -> void:
	running = false
	var survived := {}
	for b in bodies:
		if b.extracted or b.is_alive():
			survived[b.team] = int(survived.get(b.team, 0)) + 1
	_results = {"reason": reason, "winner_team": winner_team, "strongbox_team": case_by_team, "survived": survived,
		"time": time, "falls": fell.size()}
	match_ended.emit(_results)
