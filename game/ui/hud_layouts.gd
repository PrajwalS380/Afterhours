class_name HudLayouts
extends RefCounted
## Saved on-screen button layouts (CBT-010). Three slots on the phone; one is active.
## A layout only stores what the player changed: button id → [x, y, size, opacity]
## (x, y are 0..1 of the screen like TouchControls.DEFAULT_LAYOUT). Anything missing uses the default,
## so new buttons added in later updates simply appear in their default place.

const SLOTS := 3
const MIN_SIZE := 0.5
const MAX_SIZE := 1.8
const MIN_OPACITY := 0.15


static func active_slot() -> int:
	return clampi(int(Settings.get_value("hud", "active_layout")), 0, SLOTS - 1)


static func load_slot(slot: int) -> Dictionary:
	var v: Variant = Settings.get_value("hud", "layout_%d" % slot)
	return sanitize(v if typeof(v) == TYPE_DICTIONARY else {})


static func active() -> Dictionary:
	return load_slot(active_slot())


## Saves a slot and makes it the active layout.
static func save_slot(slot: int, overrides: Dictionary) -> void:
	Settings.set_value("hud", "layout_%d" % slot, sanitize(overrides))
	Settings.set_value("hud", "active_layout", clampi(slot, 0, SLOTS - 1))


## Drops unknown buttons and broken entries, and keeps every number in range (old or hand-edited files).
static func sanitize(overrides: Dictionary) -> Dictionary:
	var clean := {}
	for id in overrides:
		var e: Variant = overrides[id]
		if not TouchControls.DEFAULT_LAYOUT.has(id) or typeof(e) != TYPE_ARRAY or (e as Array).size() != 4:
			continue
		clean[id] = [clampf(float(e[0]), 0.0, 1.0), clampf(float(e[1]), 0.0, 1.0),
			clampf(float(e[2]), MIN_SIZE, MAX_SIZE), clampf(float(e[3]), MIN_OPACITY, 1.0)]
	return clean
