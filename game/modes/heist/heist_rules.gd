class_name HeistRules
extends Node
## The heist's rules (DR-055 AC3–AC7, D-1089), played on a HeistBuilding made from the city's layout. Guards walk
## their patrol room by room (one room per HeistLayout.STEP_S) and cameras switch on and off on their cycle; a crew
## member seen in a guard's room or by a live camera for SPOT_S sets off the alarm (a staff uniform hides you
## outside restricted rooms; the security office loops the cameras). Keycards lying in their rooms open their doors
## quietly; forcing a door or the vault sets off the alarm too, and a shot always does. Once the alarm is up the
## guards fight and police come after `police_after` seconds. Loot bags are heavy (PlayerBody.carry_slow) and count
## once they reach the getaway car. Twists are only announced when someone runs into them (AC4). What the crew leaves
## behind is evidence for the police (AC8, D-1093): casings where someone fired, prints on forced doors, camera clips
## of anyone a live camera saw, and the gear of anyone who went down.
## Hacking (DR-057 part 3, D-1102): a locked staff or vault door without its card can also be HACKED at its panel:
## quiet (no alarm, no prints), but the hacker stands still while the puzzles run. A hit pauses the deck, going down
## loses the current layer; the panel keeps finished layers, so a crewmate can take over. A failed code crack sets
## off the alarm. Moves come from the hacker's phone and are checked here (the authority), never on the phone.

signal announced(text: String, kind: String)
signal match_ended(results: Dictionary)
signal door_opened(id: String)
signal alarm_raised(why: String)
signal police_arrived

var layout: HeistLayout
var building: HeistBuilding
var crew: Array[PlayerBody] = []
var guards: Array[PlayerBody] = []    ## in layout order (the extra-patrol guard is last)
var police_after := HeistConfig.POLICE_PEAK_S
var spawn_police := Callable()        ## (count: int) → void
var time := 0.0
var running := false
var alarm := false
var alarm_why := ""
var police_at := INF
var police_came := false
var keys := {"staff": false, "vault": false}
var cams_off := false
var disguised := {}                   ## body → true
var disguise_used := false            ## the loot was taken in uniform without an alarm (the smart path)
var spotted := 0.0                    ## the crew's "being seen" meter, 0 … SPOT_S
var bags_left := 0
var carrying := {}                    ## body → true
var secured := 0
var twists_seen: Array[String] = []
var progress := {}                    ## body → {id, s, need} for whatever they are holding use on
## A scouting run (D-1092): only being seen counts (no keycards, doors, bags, police or end); the scene ends the run.
var scouting := false
## The staff locker only works when the crew's plan board opened the smart plan (found the locker or bribed a worker).
var smart_ok := true
const EVIDENCE_MAX := 40
var evidence: Array = []              ## [{type: casing | print | camera | dropped_item, by: body, at: s, room}]
var _evidence_seen := {}              ## "type|body|room" → true (one item of a kind per person per room)
var _told := {}                       ## one-time hints already given
var hacks := {}                       ## door id → HackSession (kept by the panel, not the hacker)
var hacker_at := {}                   ## door id → the body working that panel now
var hack_gear := {}                   ## body → {deck, decoder} (from the hacker's kit)
## DR-057 AC6 (D-1103): on a city heist the hacker's life rank gates harder panels; practice has no gate.
var hack_gate := false
var hack_rank := {}                   ## body → hacker rank 1–5 (from the city's heist_server reply)
var hacks_done: Array = []            ## [{by: body, panel, security, seconds}] (hacker XP from the city, D-1102)


func start(h: HeistLayout, b: HeistBuilding, team: Array[PlayerBody], guard_bodies: Array[PlayerBody]) -> void:
	layout = h
	building = b
	crew = team
	guards = guard_bodies
	bags_left = int(HeistConfig.BAGS.get(h.mode, 4))
	for m in crew:
		var who := m
		m.fired.connect(func(_o: Vector3, _d: Vector3, _w: String) -> void:
			raise_alarm(UiKit.t("Shots fired!"))
			add_evidence("casing", who))
		m.died.connect(func(_by: Node) -> void: add_evidence("dropped_item", who))
		m.damaged.connect(func(_a: float, _f: Node) -> void: _hack_hit(who, false))
		m.downed.connect(func(_by: Node) -> void: _hack_hit(who, true))
	running = true
	announced.emit(UiKit.t("The job is on. Stay out of sight."), "stage")


## The layout step guards and cameras are on now.
func step() -> int:
	return int(time / HeistLayout.STEP_S)


func path() -> String:
	return "loud" if alarm else ("smart" if disguise_used else "quiet")


func police_left() -> float:
	return maxf(0.0, police_at - time) if police_at != INF else INF


func _physics_process(dt: float) -> void:
	if running:
		tick(dt)


## One rules tick (public so tests can step it).
func tick(dt: float) -> void:
	time += dt
	if scouting:
		var seen := ""
		for b in crew:
			var r := building.room_at(b.global_position)
			if b.is_alive() and r >= 0 and seen == "":
				seen = _seen(b, r)
		_spotting(seen, dt)
		return
	var seen_by := ""
	for b in crew:
		if not b.is_alive():
			progress.erase(b)
			continue
		var room := building.room_at(b.global_position)
		if room >= 0:
			_enter(b, room)
			if not cams_off and _camera_live(room):
				add_evidence("camera", b)   # a uniform fools the guards, not the tape
			if seen_by == "" and not alarm:
				seen_by = _seen(b, room)
		_use(b, room, dt)
		if carrying.has(b) and room < 0 and _flat(b.global_position, building.getaway_pos()) <= 5.0:
			carrying.erase(b)
			b.carry_slow = 0.0
			secured += 1
			announced.emit(UiKit.t("Bag in the car: %d") % secured, "stage")
	_spotting(seen_by, dt)
	_tick_hacks(dt)
	if alarm and not police_came and time >= police_at:
		police_came = true
		announced.emit(UiKit.t("Police are here."), "police")
		police_arrived.emit()
		if spawn_police.is_valid():
			spawn_police.call(int(HeistConfig.POLICE_WAVE.get(layout.mode, 4)))
	_check_end()


# ---------------------------------------------------------------- rooms: keycards, the security office, twists

func _enter(b: PlayerBody, room: int) -> void:
	if room == layout.keycard_staff and layout.staff_door != "" and not keys.staff:
		keys.staff = true
		announced.emit(UiKit.t("Staff keycard taken."), "stage")
	if room == layout.keycard_vault and not keys.vault:
		keys.vault = true
		announced.emit(UiKit.t("Vault keycard taken."), "stage")
	if room == layout.security_room and not cams_off and not alarm and not layout.cameras.is_empty():
		cams_off = true
		announced.emit(UiKit.t("Camera feed looped from the security office."), "stage")
	for c in layout.cameras.size():
		var cam: Dictionary = layout.cameras[c]
		if cam.room != room:
			continue
		if cam.always:
			_discover("camera_upgrade", UiKit.t("This camera has its own battery. It never switches off."))
		elif not layout.camera_on(c, step()):
			_discover("power_flicker", UiKit.t("The power is flickering: cameras drop out for longer."))
	if layout.twists.has("extra_patrol") and not guards.is_empty():
		var g: PlayerBody = guards[guards.size() - 1]
		if g.is_alive() and building.room_at(g.global_position) == room:
			_discover("extra_patrol", UiKit.t("An extra guard tonight. Nobody saw that one in the plans."))


## Twists fire from the layout's seeded list, but the crew only hears about one when they run into it (AC4).
func _discover(id: String, text: String) -> void:
	if layout.twists.has(id) and not twists_seen.has(id):
		twists_seen.append(id)
		announced.emit(text, "twist")


# ---------------------------------------------------------------- being seen (AC5)

## "guard" or "camera" if b can be seen in this room right now, else "".
func _seen(b: PlayerBody, room: int) -> String:
	if disguised.has(b) and not layout.restricted.has(room):
		return ""
	# A guard watches the room his patrol has him in, once he is actually there (walking out, his back is turned).
	for g in guards.size():
		var gb := guards[g]
		if gb.is_alive() and building.room_at(gb.global_position) == room and (alarm or g >= layout.guards.size() or layout.guard_at(g, step()) == room):
			return "guard"
	if not cams_off:
		for c in layout.cameras.size():
			if layout.cameras[c].room == room and layout.camera_on(c, step()):
				return "camera"
	return ""


func _camera_live(room: int) -> bool:
	for c in layout.cameras.size():
		if layout.cameras[c].room == room and layout.camera_on(c, step()):
			return true
	return false


## One evidence item (AC8): one of each kind per person per room, at most EVIDENCE_MAX. Not while scouting.
func add_evidence(kind: String, b: PlayerBody) -> void:
	if scouting or not running or evidence.size() >= EVIDENCE_MAX:
		return
	var room := building.room_at(b.global_position)
	var key := "%s|%d|%d" % [kind, b.get_instance_id(), room]
	if _evidence_seen.has(key):
		return
	_evidence_seen[key] = true
	evidence.append({"type": kind, "by": b, "at": snappedf(time, 0.1), "room": room})


func _spotting(by: String, dt: float) -> void:
	if alarm:
		return
	spotted = minf(HeistConfig.SPOT_S, spotted + dt) if by != "" else maxf(0.0, spotted - dt * HeistConfig.SPOT_FADE)
	if spotted >= HeistConfig.SPOT_S:
		raise_alarm(UiKit.t("A guard saw you!") if by == "guard" else UiKit.t("A camera caught you!"))


## Quiet → loud (AC5): guards fight, police are on the way. Once only.
func raise_alarm(why: String) -> void:
	if alarm or not running:
		return
	alarm = true
	alarm_why = why
	spotted = HeistConfig.SPOT_S
	police_at = time + police_after
	announced.emit(why + " " + UiKit.t("ALARM. Police in %d s.") % int(police_after), "alarm")
	alarm_raised.emit(why)


# ---------------------------------------------------------------- holding use: doors, the locker, the safe

## What b can work on from where it stands: {id, need, loud, text} or {}.
func use_target(b: PlayerBody, room: int) -> Dictionary:
	var at := b.global_position
	for id in building.doors:
		if building.doors[id] == null or _flat(at, building.lock_pos(id)) > HeistConfig.USE_RANGE:
			continue
		if id == "vault":
			_discover("reinforced_vault", UiKit.t("A second lock on the vault door. It will take longer to crack."))
			if keys.vault:
				return {"id": id, "need": HeistConfig.SWIPE_S, "loud": false, "text": UiKit.t("Swipe the vault card")}
			return {"id": id, "need": HeistConfig.crack_s(layout), "loud": true, "text": UiKit.t("Crack the vault door (loud)")}
		if id == "staff":
			if layout.twists.has("inside_person") and not alarm:
				return {"id": id, "need": 0.0, "loud": false, "insider": true}
			if keys.staff:
				return {"id": id, "need": HeistConfig.SWIPE_S, "loud": false, "text": UiKit.t("Swipe the staff card")}
			return {"id": id, "need": HeistConfig.BREACH_S, "loud": true, "text": UiKit.t("Force the staff door (loud)")}
		_discover("sealed_exit", UiKit.t("This exit is sealed tonight. Find another way out."))
		return {}
	if room == layout.disguise and smart_ok and not disguised.has(b) and not alarm and _flat(at, building.locker_pos()) <= HeistConfig.USE_RANGE + 1.0:
		return {"id": "locker", "need": HeistConfig.LOCKER_S, "loud": false, "text": UiKit.t("Put on a staff uniform")}
	if room == layout.vault_room and bags_left > 0 and not carrying.has(b) and _flat(at, building.safe_pos()) <= HeistConfig.USE_RANGE + 1.0:
		return {"id": "bag", "need": HeistConfig.BAG_TAKE_S, "loud": false, "text": UiKit.t("Fill a loot bag")}
	return {}


func _use(b: PlayerBody, room: int, dt: float) -> void:
	var t := use_target(b, room)
	if t.get("insider", false):
		_open(t.id)
		_discover("inside_person", UiKit.t("Your inside person unlocks the staff door."))
		return
	if t.is_empty() or not b.interact_held:
		progress.erase(b)
		return
	var p: Dictionary = progress.get(b, {})
	if p.get("id", "") != t.id:
		p = {"id": t.id, "s": 0.0, "need": t.need}
		progress[b] = p
		if t.loud:
			raise_alarm(UiKit.t("They're forcing a door!"))
			add_evidence("print", b)
	p.s += dt
	if p.s < t.need:
		return
	progress.erase(b)
	match str(t.id):
		"locker":
			disguised[b] = true
			announced.emit(UiKit.t("Staff uniform on. Guards and cameras ignore you outside restricted rooms."), "stage")
		"bag":
			bags_left -= 1
			carrying[b] = true
			b.carry_slow = HeistConfig.BAG_SLOW
			if disguised.has(b) and not alarm:
				disguise_used = true
			announced.emit(UiKit.t("Bag filled. It's heavy: get it to the car."), "stage")
		_:
			_open(t.id)


func _open(id: String) -> void:
	if building.is_open(id):
		return
	building.open_door(id)
	door_opened.emit(id)
	announced.emit(UiKit.t("The vault is open.") if id == "vault" else UiKit.t("Door open."), "stage")


# ---------------------------------------------------------------- hacking the door panels (DR-057, D-1102)

## The hack level of this target (the layout's security 0–5 → puzzle level 0–3).
func hack_security() -> int:
	return clampi(int(round(layout.security * 0.6)), 0, 3) if layout else 0


## The hacker rank a panel level needs (D-1103): levels 0–1 anyone, 2 a Regular (rank 2), 3 a Pro (rank 3).
static func rank_needed(level: int) -> int:
	return maxi(1, level)


## The gear a hacker rank unlocks (the hacker life's ranks: rank 2 the deck, rank 3 a decoder). Nothing is sold.
static func gear_for_rank(rank: int) -> Dictionary:
	return {"deck": rank >= 2, "decoder": rank >= 3}


## The panel b could hack from where it stands: {id, panel, need_rank?} or {} (a locked door without its card).
## `need_rank` is set when b's rank is too low on a gated heist (the HUD says so; start_hack refuses).
func hack_target(b: PlayerBody) -> Dictionary:
	if not running or scouting or not b.is_alive() or b.is_downed():
		return {}
	for id in ["staff", "vault"]:
		if not building.doors.has(id) or building.doors[id] == null or building.is_open(id):
			continue
		if _flat(b.global_position, building.lock_pos(id)) > HeistConfig.USE_RANGE:
			continue
		if (id == "vault" and keys.vault) or (id == "staff" and keys.staff):
			return {}   # the card is quicker
		var t := {"id": id, "panel": "vault" if id == "vault" else "keycard"}
		if hack_gate and int(hack_rank.get(b, 1)) < rank_needed(hack_security()):
			t["need_rank"] = rank_needed(hack_security())
		return t
	return {}


## b plugs into the panel in front of it. Returns the door id, or "" (no panel, or someone else is on it).
func start_hack(b: PlayerBody) -> String:
	var t := hack_target(b)
	if t.is_empty() or t.has("need_rank"):
		return ""
	var id: String = t.id
	var other: PlayerBody = hacker_at.get(id)
	if other != null and other != b and is_instance_valid(other) and other.is_alive() and not other.is_downed():
		return ""
	if not hacks.has(id):
		var s := HackSession.new()
		s.setup(t.panel, hack_security(), hash([layout.seed_value, id]), hack_gear.get(b, gear_for_rank(int(hack_rank.get(b, 1)))))
		hacks[id] = s
	hacker_at[id] = b
	return id


## b unplugs (the panel keeps its finished layers).
func stop_hack(b: PlayerBody) -> void:
	for id in hacker_at.keys():
		if hacker_at[id] == b:
			hacker_at.erase(id)


## The door b is hacking, or "".
func hacking(b: PlayerBody) -> String:
	for id in hacker_at:
		if hacker_at[id] == b:
			return id
	return ""


## A move from b's phone; only the panel's current hacker, standing at it, can move.
func hack_move(b: PlayerBody, m: Dictionary) -> bool:
	var id := hacking(b)
	if id == "" or not hacks.has(id):
		return false
	var ok := (hacks[id] as HackSession).move(m)
	_hack_check(id)
	return ok


## The decoder's hint for b's panel ({} when none).
func hack_hint(b: PlayerBody) -> Dictionary:
	var id := hacking(b)
	return (hacks[id] as HackSession).use_hint() if id != "" and hacks.has(id) else {}


## What b's phone draws: the panel's public view, or {} when b is not hacking.
func hack_view(b: PlayerBody) -> Dictionary:
	var id := hacking(b)
	if id == "" or not hacks.has(id):
		return {}
	var v := (hacks[id] as HackSession).public_view()
	v["door"] = id
	return v


func _tick_hacks(dt: float) -> void:
	for id in hacker_at.keys():
		var b: PlayerBody = hacker_at[id]
		if not is_instance_valid(b) or not b.is_alive() or b.is_downed() or building.is_open(id) \
				or _flat(b.global_position, building.lock_pos(id)) > HeistConfig.USE_RANGE + 0.5:
			hacker_at.erase(id)   # walked off or went down: the panel waits for the next hacker
			continue
		(hacks[id] as HackSession).tick(dt)
		_hack_check(id)


func _hack_hit(b: PlayerBody, down: bool) -> void:
	var id := hacking(b)
	if id == "" or not hacks.has(id):
		return
	var s: HackSession = hacks[id]
	if down:
		s.on_knocked_down()
		hacker_at.erase(id)
	else:
		s.on_damaged()


func _hack_check(id: String) -> void:
	var s: HackSession = hacks.get(id)
	if s == null:
		return
	var b: PlayerBody = hacker_at.get(id)
	if s.alarm:
		hacks.erase(id)
		hacker_at.erase(id)
		raise_alarm(UiKit.t("The panel tripped the alarm!"))
		return
	if s.is_done():
		hacks.erase(id)
		hacker_at.erase(id)
		if b != null:
			hacks_done.append({"by": b, "panel": s.panel, "security": s.security, "seconds": snappedf(s.elapsed, 0.1)})
		_open(id)
		announced.emit(UiKit.t("Panel hacked. Quietly."), "stage")


# ---------------------------------------------------------------- the end (AC9: pay is the city's job)

func _check_end() -> void:
	var standing := crew.filter(func(b: PlayerBody) -> bool: return b.is_alive())
	if standing.is_empty():
		_end("down")
	elif time >= HeistConfig.MAX_TIME:
		_end("time")
	elif secured > 0 and carrying.is_empty() and standing.all(func(b: PlayerBody) -> bool:
			return building.room_at(b.global_position) < 0 and _flat(b.global_position, building.getaway_pos()) <= 8.0):
		_end("escaped")
	elif secured > 0 and bags_left == 0 and carrying.is_empty():
		_end("escaped")


func _end(reason: String) -> void:
	if not running:
		return
	running = false
	progress.clear()
	hacker_at.clear()
	for b in crew:
		b.carry_slow = 0.0
	match_ended.emit({"ok": reason == "escaped" and secured > 0, "reason": reason, "path": path(), "bags": secured,
		"bags_total": int(HeistConfig.BAGS.get(layout.mode, 4)), "seconds": snappedf(time, 0.1), "alarm": alarm,
		"alarm_why": alarm_why, "twists": twists_seen.duplicate(), "police_came": police_came, "target": layout.template,
		"evidence": evidence.size(), "hacks": hacks_done.size()})


func abandon() -> void:
	_end("left")


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
