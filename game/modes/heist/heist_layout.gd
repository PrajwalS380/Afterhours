class_name HeistLayout
extends RefCounted
## A heist target's generated layout (DR-056's generator and checker on the city server; DR-055, D-1088): rooms and
## doors as a graph, entries, the vault and its door, the staff door, keycards, the disguise locker, guard patrols as
## room-per-step lists, cameras with on/off cycles, police arrival (in steps) and twists. The match turns one step
## into STEP_S seconds. The data comes from the server (or the practice file), so it is checked here before use.

const STEP_S := 6.0                    ## one graph step (one room) in real seconds
const PRACTICE_FILE := "res://game/data/heists/practice_layouts.json"

var template := ""
var mode := "crew"
var security := 0
var rooms: Array[String] = []
var edges: Array = []                  ## [[a, b], ...]
var entries: Array[int] = []
var sealed: Array[int] = []
var security_room := -1
var restricted: Array[int] = []
var vault_room := -1
var vault_type := ""
var vault_crack := 0.0                 ## steps
var vault_defend := 0.0                ## steps
var vault_door := ""                   ## "a-b"
var staff_door := ""                   ## "a-b" or ""
var keycard_vault := -1
var keycard_staff := -1
var disguise := -1
var guards: Array = []                 ## [{route: [rooms], steps: [rooms]}]
var cameras: Array = []                ## [{room, on, off, always}]
var police := 10                       ## steps until police arrive once the alarm goes
var twists: Array[String] = []
var seed_value := 0


static func door_key(a: int, b: int) -> String:
	return "%d-%d" % [mini(a, b), maxi(a, b)]


## A layout from a dictionary, or null when anything is missing or out of range.
static func from_dict(d: Dictionary) -> HeistLayout:
	var h := HeistLayout.new()
	var rs: Array = d.get("rooms", []) if d.get("rooms") is Array else []
	if rs.size() < 3 or rs.size() > 24:
		return null
	for r in rs:
		h.rooms.append(str(r).left(40))
	var n := h.rooms.size()
	var ok_room := func(x) -> bool: return (x is int or x is float) and int(x) >= 0 and int(x) < n
	for e in d.get("edges", []):
		if e is Array and e.size() == 2 and ok_room.call(e[0]) and ok_room.call(e[1]) and int(e[0]) != int(e[1]):
			h.edges.append([int(e[0]), int(e[1])])
	for e in d.get("entries", []):
		if ok_room.call(e):
			h.entries.append(int(e))
	for e in d.get("sealed", []):
		if ok_room.call(e):
			h.sealed.append(int(e))
	for e in d.get("restricted", []):
		if ok_room.call(e):
			h.restricted.append(int(e))
	var v: Dictionary = d.get("vault", {}) if d.get("vault") is Dictionary else {}
	if h.edges.is_empty() or h.entries.is_empty() or not ok_room.call(v.get("room")):
		return null
	h.template = str(d.get("template", "")).left(40)
	h.mode = "duo" if d.get("mode") == "duo" else "crew"
	h.security = clampi(int(d.get("security", 0)), 0, 5)
	h.security_room = int(d.get("securityRoom", -1)) if ok_room.call(d.get("securityRoom")) else -1
	h.vault_room = int(v.room)
	h.vault_type = str(v.get("type", "combination")).left(20)
	h.vault_crack = clampf(float(v.get("crack", 4)), 1.0, 30.0)
	h.vault_defend = clampf(float(v.get("defend", 5)), 1.0, 30.0)
	h.vault_door = str(d.get("vaultDoor", ""))
	h.staff_door = str(d.get("staffDoor", "")) if d.get("staffDoor") != null else ""
	var kc: Dictionary = d.get("keycards", {}) if d.get("keycards") is Dictionary else {}
	h.keycard_vault = int(kc.vault) if ok_room.call(kc.get("vault")) else -1
	h.keycard_staff = int(kc.staff) if ok_room.call(kc.get("staff")) else -1
	h.disguise = int(d.disguise) if ok_room.call(d.get("disguise")) else -1
	for g in d.get("guards", []):
		if not g is Dictionary or not g.get("steps") is Array:
			continue
		var steps: Array[int] = []
		for s in g.steps:
			if ok_room.call(s):
				steps.append(int(s))
		if not steps.is_empty() and steps.size() <= 64:
			h.guards.append({"steps": steps})
	for c in d.get("cameras", []):
		if c is Dictionary and ok_room.call(c.get("room")):
			h.cameras.append({"room": int(c.room), "on": clampi(int(c.get("on", 2)), 1, 20), "off": clampi(int(c.get("off", 1)), 0, 20),
				"always": c.get("always", false) == true})
	h.police = clampi(int(d.get("police", 10)), 2, 60)
	for t in d.get("twists", []):
		h.twists.append(str(t).left(30))
	h.seed_value = int(d.get("seed", 0))
	if not h.has_door(h.vault_door):
		return null
	return h


func has_door(key: String) -> bool:
	for e in edges:
		if door_key(e[0], e[1]) == key:
			return true
	return false


func neighbours(r: int) -> Array[int]:
	var out: Array[int] = []
	for e in edges:
		if e[0] == r:
			out.append(e[1])
		elif e[1] == r:
			out.append(e[0])
	return out


## Where guard g is at step t (its patrol repeats).
func guard_at(g: int, t: int) -> int:
	var steps: Array = guards[g].steps
	return steps[posmod(t, steps.size())]


func camera_on(c: int, t: int) -> bool:
	var cam: Dictionary = cameras[c]
	if cam.always:
		return true
	return posmod(t, cam.on + cam.off) < cam.on


## The practice targets shipped with the game (from the server's generator, tools/heist/export_layouts.js).
static func practice_layouts() -> Array:
	var raw = JSON.parse_string(FileAccess.get_file_as_string(PRACTICE_FILE))
	var out := []
	if raw is Dictionary:
		for d in raw.get("layouts", []):
			if d is Dictionary:
				var h := from_dict(d)
				if h:
					out.append(h)
	return out


## A practice layout of the asked target (the seed picks among its practice seeds); "" = any target.
static func practice_for(target: String, seed_value: int) -> HeistLayout:
	var all := practice_layouts()
	var mine := all.filter(func(h: HeistLayout) -> bool: return target == "" or h.template == target)
	if mine.is_empty():
		mine = all
	return mine[posmod(seed_value, mine.size())] if not mine.is_empty() else null


## What every phone in the job may know (D-1091): the rooms, doors, street doors and where things are, but never
## the guards' rounds, the cameras' cycles or tonight's twists (those stay on the game server; AC4). Readable
## back with from_dict, so the phone builds the very same building.
func public_dict() -> Dictionary:
	return {"template": template, "mode": mode, "security": security, "rooms": rooms.duplicate(), "edges": edges.duplicate(true),
		"entries": entries.duplicate(), "sealed": sealed.duplicate(), "restricted": restricted.duplicate(),
		"securityRoom": security_room, "vault": {"room": vault_room, "type": vault_type, "crack": vault_crack, "defend": vault_defend},
		"vaultDoor": vault_door, "staffDoor": staff_door, "keycards": {"vault": keycard_vault, "staff": keycard_staff},
		"disguise": disguise, "guards": [], "cameras": cameras.map(func(c: Dictionary) -> Dictionary:
			return {"room": c.room, "on": 1, "off": 0, "always": false}), "twists": [], "seed": seed_value}


static func practice(seed_value: int) -> HeistLayout:
	var all := practice_layouts()
	return all[posmod(seed_value, all.size())] if not all.is_empty() else null


# ---------------------------------------------------------------- plans (the same search as the city's checker)

func period() -> int:
	var l := 1
	for g in guards:
		l = l / _gcd(l, g.steps.size()) * g.steps.size()
	for c in cameras:
		if not c.always:
			l = l / _gcd(l, c.on + c.off) * (c.on + c.off)
	return l


static func _gcd(a: int, b: int) -> int:
	return a if b == 0 else _gcd(b, a % b)


## A quiet (or smart: the loot is taken in the staff uniform) route as one room per step, starting at step 0, or []
## when there is none. The same breadth-first search as heistSneak() in server/src/world/heists.ts.
func sneak_path(smart: bool) -> Array[int]:
	var n := rooms.size()
	var L := period()
	var inside := smart and twists.has("inside_person")
	var guard_at_t := []
	var cam_at_t := []
	for t in L:
		var gs := []
		for g in guards.size():
			gs.append(guard_at(g, t))
		guard_at_t.append(gs)
		var cams := []
		cams.resize(n)
		cams.fill(false)
		for c in cameras.size():
			if camera_on(c, t):
				cams[cameras[c].room] = true
		cam_at_t.append(cams)
	var seen_by := func(room: int, prev: int, t: int, cam: int, dis: int) -> bool:
		if dis and not restricted.has(room):
			return false
		var now: Array = guard_at_t[t % L]
		var before: Array = guard_at_t[posmod(t - 1, L)]
		for i in now.size():
			if now[i] == room or (prev != room and now[i] == prev and before[i] == room):
				return true
		return cam == 0 and cam_at_t[t % L][room]
	var seen := {}
	var q := []          # [room, t, keys, cam, loot, dis, used, parent]
	var push := func(r: int, t: int, k: int, c: int, l: int, d: int, u: int, p: int) -> void:
		var e := (((((r * L + t % L) * 4 + k) * 2 + c) * 2 + l) * 2 + d) * 2 + u
		if seen.has(e):
			return
		seen[e] = true
		q.append([r, t, k, c, l, d, u, p])
	for e in entries:
		if not sealed.has(e) and not seen_by.call(e, e, 0, 0, 0):
			push.call(e, 0, 0, 0, 0, 0, 0, -1)
	var qi := 0
	while qi < q.size() and qi < 300000:
		var s: Array = q[qi]
		var r: int = s[0]
		if s[4] and entries.has(r) and not sealed.has(r) and s[7] >= 0 and (not smart or s[6]):
			var path: Array[int] = []
			var x := qi
			while x >= 0:
				path.push_front(q[x][0])
				x = q[x][7]
			return path
		var moves: Array[int] = [r]
		moves.append_array(neighbours(r))
		for to in moves:
			var keys: int = s[2]
			if to != r:
				var door := door_key(r, to)
				if door == vault_door and not (keys & 2):
					continue
				if door == staff_door and not (keys & 1) and not inside:
					continue
				if sealed.has(to):
					continue
			var t: int = s[1] + 1
			if keycard_staff == to:
				keys |= 1
			if keycard_vault == to:
				keys |= 2
			var cam: int = 1 if (s[3] or to == security_room) else 0
			var dis: int = 1 if (s[5] or (smart and disguise == to)) else 0
			var loot: int = 1 if (s[4] or to == vault_room) else 0
			var used: int = 1 if (s[6] or (to == vault_room and dis)) else 0
			if seen_by.call(to, r, t, cam, dis):
				continue
			push.call(to, t, keys, cam, loot, dis, used, qi)
		qi += 1
	return []


## The loud route: the quickest way in from an open entry to the vault, forcing locked doors (as heistLoud()).
func loud_path() -> Array[int]:
	var n := rooms.size()
	var dist := []
	var prev := []
	var done := []
	for i in n:
		dist.append(1e9)
		prev.append(-1)
		done.append(false)
	for e in entries:
		if not sealed.has(e):
			dist[e] = 0.0
	for _k in n:
		var u := -1
		for i in n:
			if not done[i] and (u < 0 or dist[i] < dist[u]):
				u = i
		if u < 0 or dist[u] >= 1e9:
			break
		done[u] = true
		for v in neighbours(u):
			var door := door_key(u, v)
			var cost := 1.0 + (2.0 if door == staff_door else 0.0) + (vault_crack if door == vault_door else 0.0)
			if dist[u] + cost < dist[v]:
				dist[v] = dist[u] + cost
				prev[v] = u
	var path: Array[int] = []
	var x := vault_room
	while x >= 0:
		path.push_front(x)
		x = prev[x]
	return path if not path.is_empty() and dist[vault_room] < 1e9 else ([] as Array[int])
