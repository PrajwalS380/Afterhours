class_name AdaptiveTutor
extends RefCounted
## Watches how the player is doing in the lane and the garage (DR-007 step 3) and picks the numbers for what comes
## next, always inside the limits of the data table (TutorTuning, AC7). Pure logic: the scene feeds it events.

var tuning: TutorTuning
var shots := 0
var hits := 0
var damage := 0.0
var downs := 0
var idle_s := 0.0
var vault_s := -1.0                    ## time from entering the vault stretch to getting over (-1 = not yet)
var seen := 0                          ## times the searchlight caught the player


func _init(t: TutorTuning = null) -> void:
	tuning = t if t else load("res://game/tutorial/tutor_tuning.tres")


func accuracy() -> float:
	return float(hits) / float(shots) if shots > 0 else 0.0


func struggling() -> bool:
	return downs > 0 or damage >= tuning.struggling_damage or idle_s >= tuning.struggling_idle_s or seen >= 2


func skilled() -> bool:
	if struggling():
		return false
	var fast := vault_s >= 0.0 and vault_s <= tuning.skilled_vault_s
	var sharp := shots >= tuning.skilled_min_shots and accuracy() >= tuning.skilled_accuracy
	return fast or sharp


func level() -> String:
	return "struggling" if struggling() else ("skilled" if skilled() else "normal")


## The numbers for the garage fight and the hints, from the current level.
func params() -> Dictionary:
	var t := tuning
	match level():
		"struggling":
			return {"difficulty": t.difficulty_struggling, "enemies": t.enemies_struggling, "vest": t.vest_struggling,
				"hints": t.hints_struggling, "short_path": false}
		"skilled":
			return {"difficulty": t.difficulty_skilled, "enemies": t.enemies_skilled, "vest": t.vest_skilled,
				"hints": t.hints_skilled, "short_path": true}
	return {"difficulty": t.difficulty_normal, "enemies": t.enemies_normal, "vest": t.vest_normal,
		"hints": t.hints_normal, "short_path": false}


func on_shot(hit: bool) -> void:
	shots += 1
	if hit:
		hits += 1


func summary() -> Dictionary:
	return {"level": level(), "accuracy": snappedf(accuracy(), 0.01), "damage": roundi(damage), "downs": downs,
		"vault_s": snappedf(vault_s, 0.1), "seen": seen}
