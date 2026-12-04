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


static func practice(seed_value: int) -> HeistLayout:
	var all := practice_layouts()
	return all[posmod(seed_value, all.size())] if not all.is_empty() else null
