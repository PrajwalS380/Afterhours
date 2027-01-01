extends SceneTree
## Writes server/src/kv/facts.ts: every look by its grade and every number of the purse, as the game has them. So phone and
## server can't drift apart: tests/unit/test_kv_purse_line.gd fails when this file is old.
##   godot --headless --path . --script server/tools/kv_facts.gd

const TO := "res://server/src/kv/facts.ts"


func _init() -> void:
	var f := FileAccess.open(TO, FileAccess.WRITE)
	f.store_string(text())
	f.close()
	print("FACTS written")
	quit()


static func text() -> String:
	var levels: Array = JSON.parse_string(FileAccess.get_file_as_string(KvSurvive.FILE))
	var guns := KvGuns.KINDS.keys()
	guns.sort()
	var looks := KvSeaChests.pool().map(func(g: Array) -> Array:
		var s := g.duplicate()
		s.sort()
		return s)
	var out := "// Written by server/tools/kv_facts.gd from the game. Don't change it by hand: run the tool again.\n"
	for q: Array in [
		["LOOKS", "string[][]", looks],
		["GUNS", "string[]", guns],
		["LIVING", "string[]", KvLiving.KINDS.keys()],
		["POWERS", "string[]", KvLiving.POWERS],
		["SLOTS", "string[]", KvWardrobe.SLOTS],
		["CHESTS", "{ [kind: string]: { kauri: number; moti: number; odds: number[]; least: number; every: number } }", KvSeaChests.KINDS],
		["DRESS", "number", KvSeaChests.DRESS],
		["BEST", "number", KvSeaChests.BEST],
		["WAKE_NIGHTS", "number[]", KvWakings.NIGHTS],
		["WAKE_MOTI", "number", KvWakings.MOTI],
		["NIGHT", "number[]", [KvPurse.NIGHT.x, KvPurse.NIGHT.y]],
		["FULL_NIGHTS", "number", KvPurse.FULL_NIGHTS],
		["TASKS", "number", KvPurse.TASKS],
		["TASKS_NEED", "number", KvPurse.TASKS_NEED],
		["TASK_MOTI", "number", KvPurse.TASK_MOTI],
		["STONE_MOTI", "number", KvPurse.STONE_MOTI],
		["TWICE_MOTI", "number", KvPurse.TWICE_MOTI],
		["LEVEL_MOTI", "{ [level: string]: number }", KvPurse.LEVEL_MOTI],
		["GIFTS", "any[][]", KvPurse.GIFTS],
		["WEEK", "{ [task: string]: any[] }", KvPurse.WEEK],
		["STONES", "{ [count: string]: number[] }", KvPurse.STONES],
		["GUN_STONES", "number[]", KvPurse.GUN_STONES],
		["LEVEL_MINUTES", "number[]", levels.map(func(l: Dictionary) -> Variant: return l.minutes)],
		["EMBERS", "{ [what: string]: number }", {"lasted": KvEmbers.LASTED, "outlasted": KvEmbers.OUTLASTED, "in": KvEmbers.IN, "won": KvEmbers.WON, "beaten": KvEmbers.BEATEN, "beaten_most": KvEmbers.BEATEN_MOST,
			"costs_from": KvEmbers.COSTS_FROM, "costs": KvEmbers.COSTS, "early": KvEmbers.EARLY, "carry": KvEmbers.CARRY, "tide_0": KvEmbers.TIDE_0, "tide_s": KvEmbers.TIDE_S, "hour": KvEmbers.HOUR, "top": KvEmbers.TOP, "lamp": KvTrail.EACH}],
		["LEVEL_EMBERS", "number[]", range(1, levels.size() + 1).map(func(l: int) -> int: return KvEmbers.needs(l))],
		["TRAIL", "{ [lamp: string]: string }", KvTrail.GIVES],
		["LEVEL_PEOPLE", "number[]", levels.map(func(l: Dictionary) -> Variant: return l.people)],
	]:
		out += "const KV_%s: %s = %s;\n" % [q[0], q[1], JSON.stringify(q[2], "", false).replace(".0,", ",").replace(".0]", "]").replace(".0}", "}")]
	return out
