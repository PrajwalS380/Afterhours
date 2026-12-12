class_name LastTrainConfig
extends RefCounted
## LAST TRAIN (FUT-006, D-1204): three duos fight across a moving local train for the strongbox in the front coach,
## and get off with it at a station. The fight happens in the TRAIN'S OWN FRAME: the train stands still in the
## physics and the city, bridges, tunnels and stations move past it, all worked out from the match clock
## (TrainLine). So the server decides everything (AC1) and every phone sees the same thing with no moving-floor
## netcode. All names are fictional.

## The train: four coaches along +x (the front, where the strongbox rides, is +x). Floor at platform height.
const COACHES := 4
const COACH_L := 19.4
const GAP := 0.6
const WIDTH := 3.0
const FLOOR_Y := 1.2
const INSIDE_H := 2.5                 ## floor to ceiling
const ROOF_Y := FLOOR_Y + INSIDE_H + 0.2   ## the walkable roof top
const DOOR_W := 1.3
const DOOR_H := 2.1
const DOORS_X := [-6.4, 0.0, 6.4]     ## doorway centres along each coach (both sides, open like a local train)
const GANGWAY_W := 1.4
const HATCH := 0.9                     ## the roof hatch above each coach's ladder
const FELL_Y := -2.0                   ## below this, a body has fallen from the train

## Who rides: three duos. Team 0 is the player and their partner.
const TEAMS := 3
## Everyone starts on the first station's platform at their own doorway and boards before the doors close.
const SPAWN_X := [-30.0, 3.6, 36.4]   ## rear coach, third coach, front coach
const CAGE_OPENS_S := 40.0             ## the strongbox's cage unlocks once the train is well under way
const TEAM_NAMES := ["You", "Rust Crew", "Tide Crew"]

## The strongbox: hold use beside its cage for this long to take it; dropped where its carrier went down.
const CASE_HOLD_S := 6.0
const CASE_RETURN_S := 20.0            ## lost with a fall: back in its cage after this long
const RESCUE_HOLD_S := 5.0             ## calling a fallen partner back from a station payphone
const EXTRACT_S := 1.5                 ## standing on the platform this long gets you off the train for good
const STATION_SIDE_REACH := 2.4        ## how far out from the train's side the platform starts counting

## Roof hazards: a bridge needs you to crouch or lie flat; a tunnel needs you flat for its whole length.
const WARN_S := 6.0                    ## warning before a bridge or tunnel reaches the train
const BRIDGE_CLEAR := "crouch"         ## crouch or prone gets under a bridge
const TUNNEL_CLEAR := "prone"

## The run, in order: [kind, seconds, station name, platform side (+1 = left / −1 = right, z)]. About 6 minutes.
const SCHEDULE := [
	["station", 12.0, "Dock Gate", 1], ["run", 40.0], ["bridge", 5.0], ["run", 30.0], ["tunnel", 18.0], ["run", 26.0],
	["station", 25.0, "Harbour Road", 1], ["run", 38.0], ["bridge", 5.0], ["run", 32.0],
	["station", 25.0, "Mill Lane", -1], ["run", 28.0], ["tunnel", 18.0], ["run", 22.0],
	["station", 30.0, "Sodium Bay", 1],
]
const TOP_SPEED := 16.0                ## m/s (about 58 km/h, the same as the hub's train)
const RAMP_S := 8.0                    ## braking into and pulling out of a station


static func coach_x(i: int) -> float:
	return (i - (COACHES - 1) * 0.5) * (COACH_L + GAP)


static func train_half() -> float:
	return (COACHES * (COACH_L + GAP) - GAP) * 0.5


## Where the strongbox cage stands: inside the front coach, near its front wall.
static func cage_pos() -> Vector3:
	return Vector3(coach_x(COACHES - 1) + COACH_L * 0.5 - 2.2, FLOOR_Y, 0.0)


## Where the ladder to the roof stands in coach i: against the rear end wall, beside the gangway.
static func ladder_pos(i: int) -> Vector3:
	return Vector3(coach_x(i) - COACH_L * 0.5 + 0.12, FLOOR_Y, 0.95)


## A team's two spawn spots, on the boarding platform beside their doorway.
static func spawns(team: int) -> Array[Vector3]:
	var x: float = SPAWN_X[team]
	var z := WIDTH * 0.5 + 1.6
	return [Vector3(x - 0.8, FLOOR_Y + 0.1, z), Vector3(x + 0.8, FLOOR_Y + 0.1, z + 0.6)]


static func total_s() -> float:
	var t := 0.0
	for seg in SCHEDULE:
		t += float(seg[1])
	return t
