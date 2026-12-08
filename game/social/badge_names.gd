class_name BadgeNames
extends RefCounted
## Words for badge and frame ids (PRO-008). Badges are only EARNED by playing; frames are cosmetic and drawn as a
## coloured border around the avatar, never as a badge (AC4).


## "badge_s1_gold" → "S1 Gold"
static func badge(id: String) -> String:
	var words := id.trim_prefix("badge_").split("_", false)
	return " ".join(Array(words).map(func(w: String) -> String: return w.to_upper() if w.length() <= 2 else w.capitalize()))


## "frame_neon_border" → "Neon Border"
static func frame(id: String) -> String:
	return id.trim_prefix("frame_").replace("_", " ").capitalize()


## A steady colour per frame id (the art comes later; the colour never changes for one frame).
static func frame_color(id: String) -> Color:
	if id == "":
		return Color(0, 0, 0, 0)
	var h := float(hash(id) % 360) / 360.0
	return Color.from_hsv(absf(h), 0.75, 1.0)
