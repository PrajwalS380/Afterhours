class_name ContractConfig
extends RefCounted
## Night contracts (DR-051, D-1084): short missions from the contracts board, each a list of stages (data). All action
## (D-94, AC9): carry, protect, photograph, take back, tail. Played on the Glass Towers streets for now (Stage B); the
## same stage lists move to the live city later. "minutes" is the most a contract takes (the board says "up to N min");
## the hard stop is that +30 % (AC2). The server's CONTRACT_KINDS carries the same numbers (checked by a test).

const PLAYER_TEAM := 0
const HOSTILE_TEAM := 5
const USE_RANGE := 1.8
const TAKE_S := 1.5                   ## s holding use to pick up a parcel or crate
const ITEM_SLOW := 0.08               ## a parcel or crate slows its carrier a little (PlayerBody.carry_slow, T-19)
const REACH_RADIUS := 4.0

## Points on the Glass Towers streets (GlassTowersMap): parcel, drops, guard spots, routes.
const POINTS := {
	"start": Vector3(0, 0, 80),
	"parcel": Vector3(-20, 0, 80),
	"boat": Vector3(42, 0, -78),
	"roof": Vector3(-40, 0, -74),
	"terminal": Vector3(14, 0, -33),
	"overlook": Vector3(-30, 0, -50),
	"deal": Vector3(10, 1.2, -55),
	"lockup": Vector3(42, 0, -74),
}
const RIVAL_POSTS := {
	"delivery": [Vector3(50, 0, 20), Vector3(45, 0, -50)],
	"recover": [Vector3(36, 0, -70), Vector3(48, 0, -70), Vector3(42, 0, -64)],
	"recon": [Vector3(6, 0, -55), Vector3(14, 0, -55)],
}
const COURIER_ROUTE := [Vector3(-40, 0, 60), Vector3(-55, 0, 20), Vector3(-55, 0, -20), Vector3(-50, 0, -50), Vector3(-40, 0, -74)]

## kind → {minutes (stated on the board), stages: [{id, objective, ...}]}. Titles are shown with UiKit.t().
const KINDS := {
	"delivery": {"minutes": 5, "stages": [
		{"id": "pickup", "objective": "take", "at": "parcel", "title": "Pick up the package"},
		{"id": "deliver", "objective": "deliver", "at": "boat", "title": "Deliver it to the boat through rival turf"}]},
	"escort": {"minutes": 6, "stages": [
		{"id": "to_terminal", "objective": "escort", "at": "terminal", "title": "Get the hacker to the back terminal"},
		{"id": "hack", "objective": "defend", "at": "terminal", "seconds": 40.0, "waves": 3, "per_wave": 1, "title": "Protect the hacker while they work"},
		{"id": "out", "objective": "escort", "at": "roof", "title": "Get the hacker to the roof line"}]},
	"recon": {"minutes": 5, "stages": [
		{"id": "position", "objective": "reach", "at": "overlook", "title": "Find a spot with a view of the deal"},
		{"id": "photo", "objective": "photo", "at": "deal", "seconds": 3.0, "range": 45.0, "title": "Aim at the deal and hold to photograph it"},
		{"id": "clear", "objective": "leave", "at": "deal", "range": 60.0, "title": "Get clear of the deal"}]},
	"recover": {"minutes": 5, "stages": [
		{"id": "lockup", "objective": "take", "at": "lockup", "title": "Take the stolen goods back from the lockup"},
		{"id": "return", "objective": "deliver", "at": "start", "title": "Bring them back to the owner"}]},
	"stakeout": {"minutes": 5, "stages": [
		{"id": "tail", "objective": "tail", "seconds": 60.0, "near": 8.0, "far": 30.0, "too_close": 6.0,
			"title": "Tail the courier: not too close, not too far"}]},
}


static func max_seconds(kind: String) -> float:
	return float((KINDS.get(kind, KINDS.delivery) as Dictionary).minutes) * 60.0 * 1.3


## The stage's on-screen text (literal strings here so they reach the translation files, AC10).
static func title(stage: Dictionary) -> String:
	match str(stage.get("id", "")):
		"pickup": return UiKit.t("Pick up the package")
		"deliver": return UiKit.t("Deliver it to the boat through rival turf")
		"to_terminal": return UiKit.t("Get the hacker to the back terminal")
		"hack": return UiKit.t("Protect the hacker while they work")
		"out": return UiKit.t("Get the hacker to the roof line")
		"position": return UiKit.t("Find a spot with a view of the deal")
		"photo": return UiKit.t("Aim at the deal and hold to photograph it")
		"clear": return UiKit.t("Get clear of the deal")
		"lockup": return UiKit.t("Take the stolen goods back from the lockup")
		"return": return UiKit.t("Bring them back to the owner")
		"tail": return UiKit.t("Tail the courier: not too close, not too far")
	return str(stage.get("title", ""))


## Board names per kind (AC10).
static func kind_name(kind: String) -> String:
	match kind:
		"delivery": return UiKit.t("Delivery through rival turf")
		"escort": return UiKit.t("Escort a hacker")
		"recon": return UiKit.t("Photograph a deal")
		"recover": return UiKit.t("Recover stolen goods")
		"stakeout": return UiKit.t("Tail a courier")
	return kind.capitalize()
