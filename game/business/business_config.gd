extends RefCounted
## Businesses you run through action (DR-070 part 2, D-1125). Each kind's two loops (the server's list, D-1124) are
## played as one of five short mini-games inside its interior. Distances in metres, times in seconds.

## The loops per kind, as the server names them (business_life), with the mini-game each one is.
const LOOPS := {
	"garage": {"repair": "fix", "tune": "fix"},
	"tea_stall": {"supply": "collect", "delivery": "deliver"},
	"cafe": {"supply": "collect", "delivery": "deliver"},
	"shop": {"tailor": "match", "restock": "collect"},
	"courier": {"delivery": "deliver", "escort": "deliver"},
	"workshop": {"repair": "fix", "supply": "collect"},
	"warehouse": {"stocktake": "collect", "guard": "round"},
}
const LOOP_NAMES := {"repair": "Repair job", "tune": "Tune-up", "supply": "Supply run", "delivery": "Delivery run",
	"tailor": "Tailoring", "restock": "Restock run", "escort": "Escort run", "stocktake": "Stocktake", "guard": "Guard round"}
const KIND_NAMES := {"garage": "Garage", "tea_stall": "Tea stall", "cafe": "Cafe", "shop": "Clothing shop", "courier": "Couriers",
	"workshop": "Workshop", "warehouse": "Warehouse"}
const UPGRADE_NAMES := {"shutters": "Steel shutters", "cameras": "Cameras", "hidden_room": "Hidden room", "escape_exit": "Escape exit", "safe": "Safe",
	"trap": "A trap with a warning"}
const SAFEHOUSE_NAMES := {"loft": "Loft", "boat": "Houseboat", "basement": "Basement"}

## Practice businesses (offline: everything works, nothing is paid).
const PRACTICE := {"garage": "Crane Lane Garage (practice)", "cafe": "Clocktower Cafe (practice)", "shop": "Indigo Cloth House (practice)",
	"warehouse": "Monsoon Cold Storage (practice)"}

# ---------------------------------------------------------------- the interior (every kind shares the shell)
const W := 14.0                        ## the shop floor spans x −7 … 7
const D := 10.0                        ## …and z −5 … 5 (the street door on z = +5)
const CEIL := 3.6
const STREET_Z := 16.0                 ## the street outside runs to z 16
const COUNTER := Vector3(3.5, 0, 1.0)  ## where the day starts: pick a loop here
const ENTRY := Vector3(0.0, 0, 2.2)    ## just inside the door
const BACK_DOOR := Vector3(-7.0, 0, 2.6)     ## the escape exit (west wall, into the alley)
const DROP := Vector3(-6.0, 0, 15.0)   ## deliveries go to the corner across the street
const SPOT_R := 1.4

# ---------------------------------------------------------------- the mini-games
const FIX_FAULTS := {
	"garage": [["engine", "Engine misfires", "spark_plugs"], ["brakes", "Brakes squeal", "brake_pads"], ["tyre", "Flat tyre", "tyre_iron"],
		["battery", "Won't start", "jump_leads"], ["exhaust", "Exhaust rattles", "clamp"]],
	"workshop": [["press", "Press jams", "grease"], ["lathe", "Lathe wobbles", "spanner"], ["saw", "Saw blade dull", "new_blade"],
		["drill", "Drill sparks", "fuse"]],
}
const TOOLS := {"spark_plugs": "Spark plugs", "brake_pads": "Brake pads", "tyre_iron": "Tyre iron", "jump_leads": "Jump leads",
	"clamp": "Clamp", "grease": "Grease", "spanner": "Spanner", "new_blade": "New blade", "fuse": "Fuse"}
## Where each fault is fixed (the car's front / side / back, or a machine).
const CAR := Vector3(-2.0, 0, 0.6)     ## the car on the ramp (garage), its nose to the back wall
const FIX_SPOTS := {"engine": Vector3(-2.0, 0, -2.3), "brakes": Vector3(-3.7, 0, 0.6), "tyre": Vector3(-0.3, 0, 0.6),
	"battery": Vector3(-2.0, 0, -2.3), "exhaust": Vector3(-2.0, 0, 3.5),
	"press": Vector3(-4.5, 0, -3.2), "lathe": Vector3(-1.5, 0, -3.2), "saw": Vector3(1.5, 0, -3.2), "drill": Vector3(4.5, 0, -3.2)}
const FIX_COUNT := 3
const FIX_WRONG_S := 8.0               ## a wrong tool costs time

## Collect: hold USE at each spot (any order) before the time runs out.
const COLLECT_SPOTS := [Vector3(-5.5, 0, -3.8), Vector3(5.5, 0, -3.8), Vector3(5.0, 0, 9.5), Vector3(-4.0, 0, 12.5), Vector3(0.5, 0, -4.0)]
const COLLECT_COUNT := 4
const COLLECT_HOLD := 1.5
const COLLECT_TIME := 150.0

## Deliver: take the order at the counter, carry it across the street to DROP in time.
const DELIVER_TIME := 75.0

## Match: three customers each ask for a look; pick the right piece on each rack.
const MATCH_PARTS := {"cut": ["Kurta", "Jacket", "Shirt"], "colour": ["Indigo", "Rust", "Charcoal"], "trim": ["Plain", "Embroidered", "Piped"]}
const MATCH_CUSTOMERS := 3

## Round: visit the checkpoints in order and hold USE at each.
const ROUND := [Vector3(-5.5, 0, -3.8), Vector3(5.5, 0, -3.8), Vector3(5.5, 0, 3.5), Vector3(-5.5, 0, 3.5)]
const ROUND_HOLD := 1.0

# ---------------------------------------------------------------- raids (DR-070 part 3, D-1126)
const RAID_HOLD_S := 120.0             ## the defenders hold this long and the attackers pull back
const RAID_BREACH_S := 8.0             ## standing at the front to break the door
const RAID_BREACH_SHUTTERS_S := 25.0   ## …or the steel shutters
const RAID_CAMERA_WARN_S := 10.0       ## cameras: attackers seen gathering across the street
const RAID_SECURE_S := 6.0             ## attackers holding their goal this long win
const RAID_EVIDENCE_HOLD_S := 5.0      ## hold USE at the box to move it into the hidden room
const RAID_ATTACKERS := 4
const RAID_EVIDENCE := Vector3(5.6, 0, -3.3)   ## the box of ledgers in the back
const RAID_EXIT := Vector3(-6.3, 0, 2.6)       ## inside the escape exit
## Where the owner and two staff take cover: behind the counter, by the back room, mid-floor.
const RAID_DEF_SPOTS := [Vector3(2.4, 0, -1.4), Vector3(4.6, 0, -2.6), Vector3(0.0, 0, -2.6)]
const RAID_TRAP_STUN_S := 4.0          ## the safehouse trap (DR-076)
const RAID_SAFEHOUSE_ATTACKERS := 3   ## a crew of three against the two partners

# ---------------------------------------------------------------- the last stand (DR-076 part 3, D-1134)
const LAST_STAND_WAVES := [2, 2, 3, 3]          ## attackers per wave; from wave 3 one comes through the alley
const LAST_STAND_BREATHER_S := 8.0              ## between waves: patch up, reload
const LAST_STAND_CAP_S := 420.0                 ## the whole stand, at most
const LAST_STAND_SPOTS := [Vector3(-1.0, 0, -0.6), Vector3(1.0, 0, 0.4)]   ## back to back, mid-floor
const LAST_STAND_ALLEY := Vector3(-5.6, 0, 2.6) ## just in through the back exit (they came up the alley)
const LAST_STAND_RAIDER_SKILL := 0.3          ## bot raiders, a little below raid attackers
