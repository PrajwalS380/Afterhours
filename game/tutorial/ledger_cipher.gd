class_name LedgerCipher
extends RefCounted
## The first night's decode puzzle (DR-009 AC6), as pure logic so tests and Clue Hunt's decode (M4) can share it.
## The torn ledger page has a cipher line of 3 symbols; the shipping manifest painted on the container lists 6 symbols
## with what each one stands for. Matching the 3 symbols in order reveals a name, a time and the container.
## The name and time are the player's seeded truth: the server's answer (tutorial_state.ledger) when it sends one,
## otherwise picked from the seed with the same candidate lists as the server template (mehra_ledger.ts).

const SYMBOLS := ["◆", "▲", "●", "■", "✚", "◗", "✦", "⬟"]
const WHO := ["Rafiq", "Salma", "Joseph", "Kiran", "Dev"]
const WHEN := ["9 PM", "10 PM", "11 PM", "midnight", "1 AM", "2 AM"]
const HINT_AT := 15.0                  ## s: the right manifest line starts to glow
const MEERA_AT := 40.0                 ## s: Meera reads it out for you

var who := ""
var when := ""
var container := ""
var line: Array = []                   ## the 3 cipher symbols, in order
var manifest: Array = []               ## 6 entries {symbol, text}, in the order painted on the container
var filled := 0                        ## how many of the 3 slots are solved
var wrong := 0


## `server` may hold {who, when} from tutorial_state.ledger (preferred); otherwise the seed decides.
func _init(seed_value := 0, container_no := "3-17", server: Dictionary = {}) -> void:
	var c := self
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0x1ED6E5
	c.who = str(server.get("who", WHO[seed_value % WHO.size()]))
	c.when = str(server.get("when", WHEN[(seed_value / WHO.size()) % WHEN.size()]))
	c.container = container_no
	var pool := SYMBOLS.duplicate()
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: String = pool[i]
		pool[i] = pool[j]
		pool[j] = t
	c.line = pool.slice(0, 3)
	var answers := [c.who, c.when, c.container]
	var decoys := [WHO[(seed_value + 2) % WHO.size()], WHEN[(seed_value + 3) % WHEN.size()], "3-%d" % (10 + (seed_value + 41) % 90)]
	for i in 3:
		if decoys[i] == answers[i]:
			decoys[i] = "—"
	var entries := []
	for i in 3:
		entries.append({"symbol": c.line[i], "text": answers[i]})
		entries.append({"symbol": pool[3 + i], "text": decoys[i]})
	for i in range(entries.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Dictionary = entries[i]
		entries[i] = entries[j]
		entries[j] = t
	c.manifest = entries


## Which manifest line answers slot `slot` (0..2).
func answer_index(slot: int) -> int:
	if slot < 0 or slot >= line.size():
		return -1
	for i in manifest.size():
		if manifest[i].symbol == line[slot]:
			return i
	return -1


## The player tapped manifest line `i` for the next empty slot. True if it was right.
func pick(i: int) -> bool:
	if solved() or i < 0 or i >= manifest.size():
		return false
	if i == answer_index(filled):
		filled += 1
		return true
	wrong += 1
	return false


func solved() -> bool:
	return filled >= 3


## What the page says once solved (or so far).
func reveal() -> String:
	var parts := []
	if filled > 0:
		parts.append(who)
	if filled > 1:
		parts.append(when)
	if filled > 2:
		parts.append(container)
	return " · ".join(parts)


func solve_all() -> void:
	filled = 3
