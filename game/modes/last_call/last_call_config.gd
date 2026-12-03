class_name LastCallConfig
extends RefCounted
## Every LAST CALL tuning value in one place (LC-014). Times are seconds from the start of the match.
## `static var` values can be changed by a game server for its next match without a new build (LC-014 AC3,
## D-1057): see LastCallTuning. Everything else (`const`) is fixed in the build.
## The match runs 3:44 → 4:00 AM, when the grid fails for good.

const DURATION := 960.0                 ## 16 minutes
## Night Shift rounds (FUT-001, D-1078): 3:55 → 3:59 AM, 4 minutes at the end of the night.
const NIGHT_SHIFT_START := 660.0
const NIGHT_SHIFT_END := 900.0
const START_CLOCK_MINUTES := 3 * 60 + 44 ## 3:44 AM

const TEAM_SIZE := 2
const TEAMS := 6                         ## 12 players = 6 duos (LC-003)

## Starting kit for everyone (LC-003): sidearm + level-1 armor (+ a little ammo and one bandage).
const START_WEAPON := "res://game/data/weapons/vesper9.tres"
const START_VEST := 1
const START_AMMO := {"9mm": 30}
const START_MEDS := {"bandage": 1}

# ---------------------------------------------------------------- power cuts (LC-006)
static var POWER_CUT_TIMES := [180.0, 360.0, 540.0, 720.0]
static var POWER_CUT_WARNING := 60.0
static var BLACKOUT_DRAIN := 1.5              ## HP per second while standing in a dark sector
## Sectors that never go dark (they host extractions): metro, rooftops, docks.
const NEVER_CUT := ["metro", "rooftops", "docks"]

# ---------------------------------------------------------------- extraction (LC-008)
## id, where (map extraction key), opens, closes, seats
static var EXTRACTIONS := [
	{"id": "boat_1", "at": "boat", "name": "Boat", "open": 480.0, "close": 570.0, "seats": 2},
	{"id": "heli", "at": "heli", "name": "Helicopter", "open": 630.0, "close": 720.0, "seats": 2},
	{"id": "boat_2", "at": "boat", "name": "Boat", "open": 750.0, "close": 810.0, "seats": 2},
	{"id": "metro", "at": "metro", "name": "Metro", "open": 780.0, "close": 870.0, "seats": 4},
	{"id": "last_call", "at": "metro", "name": "LAST CALL metro", "open": 900.0, "close": 960.0, "seats": 4},
]
static var EXTRACT_HOLD := 5.0                ## seconds standing in the zone to get a seat
const EXTRACT_RADIUS := 5.0

# ---------------------------------------------------------------- loot (LC-004)
## Weighted tables per risk tier. Riskier sectors (centre, by extractions) hold better loot.
static var LOOT_TABLES := {
	"low": {"ammo_9mm": 6, "ammo_rifle": 5, "bandage": 6, "vest_1": 3, "helmet_1": 3, "mamba": 2,
		"kestrel_ar": 1, "breaker": 2, "ammo_shell": 3, "cash_small": 4, "smoke": 2, "optic_reddot": 2, "mag_ext": 1},
	"medium": {"ammo_rifle": 6, "ammo_9mm": 4, "bandage": 4, "medkit": 2, "vest_2": 3, "helmet_2": 3,
		"kestrel_ar": 3, "mamba": 2, "breaker": 2, "longshot": 1, "ammo_marksman": 2, "ammo_shell": 2,
		"cash_small": 5, "adrenaline": 1, "frag": 2, "smoke": 2, "flash": 1, "optic_reddot": 2, "optic_2x": 2, "muzzle_comp": 2, "grip_vertical": 2, "mag_ext": 2},
	"high": {"ammo_rifle": 5, "ammo_marksman": 3, "medkit": 3, "adrenaline": 2, "vest_3": 2, "helmet_3": 2,
		"vest_2": 2, "kestrel_ar": 3, "longshot": 2, "cash_small": 5, "cash_bundle": 2, "frag": 3, "smoke": 1, "flash": 2, "optic_2x": 2, "optic_4x": 2, "muzzle_comp": 1, "grip_vertical": 1, "mag_ext": 2},
}
## Fixed Cash spots: registers (market, nightclub) and safes (top floors).
const REGISTER_CASH := "cash_small"
const SAFE_CASH := "cash_bundle"
static var SAFE_CASH_AMOUNT := 2500

# ---------------------------------------------------------------- Two-Key Vaults (LC-005)
static var VAULT_HOLD := 6.0                  ## both partners hold their terminal this long
const VAULT_TERMINAL_RANGE := 1.6
static var VAULT_ALARM_TIME := 30.0           ## the vault shows on everyone's map this long
static var VAULT_CASH := [1500, 1500]         ## two Cash bundles
const VAULT_LOOT := ["vest_3", "helmet_3", "medkit", "adrenaline"]
## LC-005 AC4: bots try a vault in this part of the match, when one is this close and both partners are up.
const BOT_VAULT_FROM := 60.0
const BOT_VAULT_UNTIL := 420.0
const BOT_VAULT_RANGE := 120.0

# ---------------------------------------------------------------- bounty (LC-007)
static var BOUNTY_FROM := 360.0
static var BOUNTY_EVERY := 90.0
const BOUNTY_SHOW := 6.0

# ---------------------------------------------------------------- Payphone Rescue (LC-009)
static var PAYPHONE_HOLD := 10.0
const PAYPHONE_RANGE := 2.0
const RESCUE_AMMO := {"9mm": 15}

# ---------------------------------------------------------------- cash couriers (LC-004)
static var COURIER_TIMES := [120.0, 420.0]
static var COURIER_CASH := 1500
static var COURIER_SPEED := 3.0

# ---------------------------------------------------------------- bots (LC-012)
## It is night: bots notice enemies at shorter range and react a little slower than in Bot Practice.
static var BOT_VIEW_RANGE := 50.0
static var BOT_FOV_DEG := 110.0
static var BOT_REACTION_BONUS := 0.2

# ---------------------------------------------------------------- results (LC-010)
## XP shown on the results screen (progression arrives in Stage 4).
const XP := {"extracted": 300, "per_cash": 0.1, "elimination": 100, "revive": 50, "per_damage": 0.1}


static func clock_text(t: float) -> String:
	var minutes := START_CLOCK_MINUTES + int(t / 60.0)
	return "%d:%02d AM" % [minutes / 60, minutes % 60]

## Team quick chat (LC-013). Online, the server relays ONLY these exact phrases: no free text between
## strangers until chat moderation exists (safety-and-compliance.md).
const QUICK_CHAT := ["Need meds", "On my way", "Enemy here!", "Go extract!"]
