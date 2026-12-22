class_name PartyLineup
extends Node3D
## Party members standing next to you in the lobby (HUB-001, D-1075). Only people in your party are shown (the
## lobby never shows anyone else), up to 3, each with their own look, their name and a ready tick. Added under the
## backdrop's avatar pivot, so they stand beside you whichever backdrop is in use (rooftop or hideout).

const SPOTS := [Vector3(0.95, 0.0, -0.35), Vector3(-0.95, 0.0, -0.35), Vector3(1.85, 0.0, -0.8)]

var spots: Array = SPOTS     ## where members stand, in the avatar pivot's space (each backdrop can set its own)
const MAX_SHOWN := 3

var heroes := false             ## the Royal Terrace: realistic heroes instead of the light match figures (D-1556)
var shown: Array = []          ## [{user_id, username, ready}] in spot order


## members: the party's members as party_get returns them; me: my user id or username (left out).
func show_members(members: Array, me: String) -> void:
	var others := members.filter(func(m: Dictionary) -> bool:
		return str(m.get("user_id", "")) != me and str(m.get("username", "")) != me)
	others = others.slice(0, MAX_SHOWN)
	var key := others.map(func(m: Dictionary) -> String: return "%s|%s|%s" % [m.get("user_id", ""), m.get("avatar_id", ""), m.get("ready", false)])
	var old_key := shown.map(func(m: Dictionary) -> String: return "%s|%s|%s" % [m.get("user_id", ""), m.get("avatar_id", ""), m.get("ready", false)])
	if key == old_key:
		return
	for c in get_children():
		remove_child(c)
		c.queue_free()
	shown = []
	for i in others.size():
		var m: Dictionary = others[i]
		var spot := Node3D.new()
		spot.name = "Member%d" % i
		spot.position = spots[i]
		spot.rotation.y = (-0.25 if spots[i].x > 0 else 0.25) * (1.0 if heroes else -1.0)   # turned a little towards you (heroes face +Z, match figures −Z)
		add_child(spot)
		var code := str(m.get("avatar_id", ""))
		if heroes:
			var h := HeroFigure.new()
			h.who = "female" if i % 2 == 0 else "male"   # the server doesn't store which hero they picked yet
			h.wear(code)
			spot.add_child(h)
		else:
			var p := StandInHuman.new()
			if code.begins_with("v"):
				AvatarRecipe.from_code(code).apply_to(p)
			spot.add_child(p)
		var tag := Label3D.new()
		tag.name = "Tag"
		var is_ready: bool = m.get("ready", false) == true
		tag.text = str(m.get("username", "")) + ("  ✓" if is_ready else "")
		tag.modulate = ColourMode.get_color("safe") if is_ready else Color(0.92, 0.94, 1.0)
		tag.outline_size = 10
		tag.outline_modulate = Color(0.02, 0.02, 0.05, 0.9)
		tag.font_size = 34
		tag.pixel_size = 0.004
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position = Vector3(0, 2.05, 0)
		spot.add_child(tag)
		shown.append({"user_id": str(m.get("user_id", "")), "username": str(m.get("username", "")), "ready": is_ready,
			"avatar_id": code})


func clear() -> void:
	show_members([], "")
