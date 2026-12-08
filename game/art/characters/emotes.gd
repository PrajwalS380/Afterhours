class_name Emotes
extends RefCounted
## Emotes (AVA-009): wave, toast, high five, laugh, salute, sit, played by StandInHuman as code-driven poses.
## Toast and high five are PAIRED: they need the other person to accept (Afterparty, CON-002), so the lobby only
## offers the solo ones. Laughing is never allowed near a downed player (no mocking emotes, AVA-009 AC3).

const ALL := ["wave", "toast", "high_five", "laugh", "salute", "sit"]
const PAIRED := ["toast", "high_five"]
const MOCKING := ["laugh"]
## Seconds each plays (0 = held until something else happens: sitting).
const LENGTH := {"wave": 2.4, "toast": 2.0, "high_five": 1.6, "laugh": 2.2, "salute": 2.0, "sit": 0.0}


static func solo() -> Array:
	return ALL.filter(func(e: String) -> bool: return not PAIRED.has(e))


## May `emote` be played right now? Never a mocking one with a downed player near, never an unknown one.
static func allowed(emote: String, downed_player_near: bool) -> bool:
	return ALL.has(emote) and not (downed_player_near and MOCKING.has(emote))


static func label(emote: String) -> String:
	match emote:
		"wave": return UiKit.t("Wave")
		"toast": return UiKit.t("Toast")
		"high_five": return UiKit.t("High five")
		"laugh": return UiKit.t("Laugh")
		"salute": return UiKit.t("Salute")
		"sit": return UiKit.t("Sit")
	return emote


## Joint targets for an emote at `t` seconds in (only the joints it moves). StandInHuman blends them in.
static func pose(emote: String, t: float) -> Dictionary:
	match emote:
		"wave":
			return {"shoulder_r": 2.7, "elbow_r": 0.35 + 0.35 * sin(t * 9.0), "head_yaw": 0.0}
		"toast":
			var lift := 0.35 if fmod(t, 2.0) > 0.8 and fmod(t, 2.0) < 1.3 else 0.0
			return {"shoulder_r": 1.5 + lift, "elbow_r": 1.2 - lift * 0.8}
		"high_five":
			return {"shoulder_r": 2.75, "elbow_r": 0.1, "torso_x": -0.05}
		"laugh":
			return {"torso_x": 0.12 + 0.08 * sin(t * 14.0), "head_x": -0.35 + 0.08 * sin(t * 14.0),
				"shoulder_l": 0.25, "shoulder_r": 0.25, "elbow_l": 1.3, "elbow_r": 1.3}
		"salute":
			return {"shoulder_r": 1.55, "elbow_r": 2.35, "head_x": 0.0, "torso_x": 0.0}
		"sit":
			return {"hips_y": 0.5, "hip_l": 1.5, "hip_r": 1.5, "knee_l": -1.45, "knee_r": -1.45, "torso_x": 0.05,
				"elbow_l": 0.5, "elbow_r": 0.5, "shoulder_l": 0.3, "shoulder_r": 0.3}
	return {}
