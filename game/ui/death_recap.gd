class_name DeathRecap
extends RefCounted
## Death recap (CBT-015 AC3): who took you out, with what, from how far. Built from the victim's last hit
## (PlayerBody.last_hit) offline and on the game server; online the server sends it to the victim's phone.
## Recap = {killer: String, weapon: String, distance: int (m, -1 unknown), cause: "player"|"bleed_out"|"environment"}.


## `by` = what the died signal reported (the killer, or null for a bleed-out / the blackout).
static func of(victim: PlayerBody, by: Node) -> Dictionary:
	var hit: Dictionary = victim.last_hit
	var from: Variant = hit.get("from")
	if by is PlayerBody and by != victim:
		return _from_player(victim, by as PlayerBody, hit if from == by else {})
	if str(hit.get("cause", "")) == "blackout":
		return {"cause": "environment", "killer": "", "weapon": "", "distance": -1}
	if from is PlayerBody and is_instance_valid(from) and from != victim:
		var r := _from_player(victim, from as PlayerBody, hit)
		r.cause = "bleed_out"   # downed by them, then bled out or the team was wiped
		return r
	return {"cause": "bleed_out", "killer": "", "weapon": "", "distance": -1}


static func _from_player(victim: PlayerBody, killer: PlayerBody, hit: Dictionary) -> Dictionary:
	var weapon := str(hit.get("cause", ""))
	if weapon == "" and killer.current_weapon():
		weapon = killer.current_weapon().data.display_name
	var d := float(hit.get("distance", -1.0))
	if d < 0.0:
		d = victim.global_position.distance_to(killer.global_position)
	return {"cause": "player", "killer": killer.display_name, "weapon": weapon, "distance": roundi(d)}


## Only the four known fields, cleaned (online recaps come over the network).
static func clean(r: Variant) -> Dictionary:
	if typeof(r) != TYPE_DICTIONARY:
		return {}
	var cause := str(r.get("cause", ""))
	if not cause in ["player", "bleed_out", "environment"]:
		return {}
	return {"cause": cause, "killer": str(r.get("killer", "")).left(32), "weapon": str(r.get("weapon", "")).left(40),
		"distance": clampi(int(r.get("distance", -1)), -1, 5000)}


## "Eliminated by nova\nKestrel AR · 24 m"
static func text(r: Dictionary) -> String:
	var weapon := str(r.get("weapon", ""))
	var dist := int(r.get("distance", -1))
	var detail := []
	if weapon != "":
		detail.append(weapon)
	if dist >= 0:
		detail.append(UiKit.t("%d m") % dist)
	var killer := str(r.get("killer", ""))
	match str(r.get("cause", "")):
		"environment":
			return UiKit.t("Taken out by the blackout")
		"bleed_out":
			if killer == "":
				return UiKit.t("You bled out")
			return UiKit.t("Bled out — downed by %s") % killer + ("\n" + " · ".join(detail) if not detail.is_empty() else "")
		_:
			return UiKit.t("Eliminated by %s") % killer + ("\n" + " · ".join(detail) if not detail.is_empty() else "")
