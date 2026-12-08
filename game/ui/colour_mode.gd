class_name ColourMode
extends RefCounted
## Colour-blind modes (UX-004, D-1072). One palette per mode for everything that carries meaning: allies, enemies,
## danger, objectives, safe/open, warnings, clues, head hits and team colours. Screens ask ColourMode.get_color("enemy")
## instead of writing their own colour, and UiKit's OK/WARN/BAD follow the mode too.
## Colour is never the only signal (AC3): enemy pings say "ENEMY", closed exits are hollow rings, gunshots are wider
## arcs, head hits draw an extra ring.
##
## Palettes: Normal is the game's neon look. Protanopia/deuteranopia (red–green) swap red/green for orange/blue/yellow
## (Okabe–Ito based); tritanopia (blue–yellow) keeps red against teal and avoids yellow/blue pairs.

const MODES := ["normal", "protanopia", "deuteranopia", "tritanopia"]
const ROLES := ["ally", "enemy", "danger", "objective", "safe", "warn", "clue", "head"]

const PALETTES := {
	"normal": {"ally": Color("3de0ff"), "enemy": Color("ff3d4f"), "danger": Color("ff3d7f"), "objective": Color("ffcc33"),
		"safe": Color("7dff9a"), "warn": Color("ffb03d"), "clue": Color("fff1c9"), "head": Color("ff3d7f"),
		"teams": [Color("3de0ff"), Color("ff3d4f"), Color("ff9f1c"), Color("b16cff"), Color("7dff9a"), Color("ffe14d")]},
	"protanopia": {"ally": Color("56b4e9"), "enemy": Color("ffa31a"), "danger": Color("ffa31a"), "objective": Color("f0e442"),
		"safe": Color("3d8bff"), "warn": Color("ffd23d"), "clue": Color("ffffff"), "head": Color("f0e442"),
		"teams": [Color("56b4e9"), Color("ffa31a"), Color("f0e442"), Color("cc79a7"), Color("ffffff"), Color("3d6bff")]},
	"deuteranopia": {"ally": Color("56b4e9"), "enemy": Color("ff8c1a"), "danger": Color("ff8c1a"), "objective": Color("f0e442"),
		"safe": Color("3d8bff"), "warn": Color("ffd23d"), "clue": Color("ffffff"), "head": Color("f0e442"),
		"teams": [Color("56b4e9"), Color("ff8c1a"), Color("f0e442"), Color("cc79a7"), Color("ffffff"), Color("3d6bff")]},
	"tritanopia": {"ally": Color("3de0c8"), "enemy": Color("ff3d4f"), "danger": Color("ff3d7f"), "objective": Color("ffffff"),
		"safe": Color("3de0c8"), "warn": Color("ff8080"), "clue": Color("ffd6e0"), "head": Color("ff3d7f"),
		"teams": [Color("3de0c8"), Color("ff3d4f"), Color("ffffff"), Color("b05cff"), Color("8a8a8a"), Color("ff9ec4")]},
}


## The on-screen name of a mode, translated.
static func display_name(m: String) -> String:
	match m:
		"protanopia":
			return UiKit.t("Protanopia (red-weak)")
		"deuteranopia":
			return UiKit.t("Deuteranopia (green-weak)")
		"tritanopia":
			return UiKit.t("Tritanopia (blue-weak)")
	return UiKit.t("Normal")


static func mode() -> String:
	var m := str(Settings.get_value("accessibility", "colour_mode"))
	return m if PALETTES.has(m) else "normal"


static func palette(m: String = "") -> Dictionary:
	return PALETTES.get(m if m != "" else mode(), PALETTES.normal)


## The colour for a role ("ally", "enemy", …) in the current mode (or in `m`).
static func get_color(role: String, m: String = "") -> Color:
	return palette(m).get(role, Color.WHITE)


static func team(i: int, m: String = "") -> Color:
	var t: Array = palette(m).teams
	return t[posmod(i, t.size())]


## Applies the mode to UiKit's shared status colours (called at start and whenever the setting changes).
static func apply() -> void:
	var p := palette()
	UiKit.OK = p.safe
	UiKit.WARN = p.warn
	UiKit.BAD = p.enemy if mode() != "normal" else Color("ff5d5d")


static func set_mode(m: String) -> void:
	Settings.set_value("accessibility", "colour_mode", m if PALETTES.has(m) else "normal")
	apply()
	LiveOps.track("colour_mode", {"mode": mode()})
