class_name ClueHuntConfig
extends RefCounted
## Clue Hunt tuning (SYS-M4 AC2, like LastCallConfig for LAST CALL / D-38). Everything else — map, power cuts,
## extraction windows, start kit — is LAST CALL's and lives in LastCallConfig.

const CLUE_COUNT := 5                 ## 4 rule clues + 1 red herring (D-150)
const MIN_SPACING := 45.0             ## m between two clue spots, so one duo can't sweep them all at once
const SEARCH_RADIUS := 22.0           ## m: phones show a circle this big, not the exact spot
const SEARCH_JITTER := 14.0           ## m: the circle's centre is moved up to this far from the clue (seeded)
const REVEAL_AT := 2                  ## a duo holding this many clues or more is shown on everyone's map
const REVEAL_FIRST := 60.0            ## s shown when they first reach REVEAL_AT (the vault-alarm rule, D-39)
const REVEAL_EVERY := 90.0            ## s between later reveals while they keep holding
const REVEAL_SHOW := 10.0             ## s each later reveal lasts
const CASE_FILE_DURATION := 720.0    ## s: Case Files (SYS-M7) end at 12 minutes (the last boat and the helicopter)
const BOT_HUNT_UNTIL := 420.0         ## s: bots walk to search circles until then, then think about getting out
const BOT_SEARCH_NEAR := 10.0         ## m from a circle's centre: a bot stops walking and looks around (loot search)

## Where each spawn tag from the case (server/src/mystery/templates/) may go on the Harbour map:
## loot-point kinds that fit the place. A tag not listed here may use any spot.
const TAG_SPOTS := {
	"office_desk": ["register", "safe"],
	"locker": ["register", "safe", "floor"],
	"camera_box": ["floor"],
	"container_interior": ["floor"],
	"street_bench": ["floor"],
	"tea_stall": ["floor", "register"],
}

## Offline matches (no server, no case): stand-in clues so the match plays the same way.
const OFFLINE_DROPS := [
	{"clueId": "c1", "kind": "document", "spawnTag": "office_desk"},
	{"clueId": "c2", "kind": "phone", "spawnTag": "street_bench"},
	{"clueId": "c3", "kind": "key", "spawnTag": "locker"},
	{"clueId": "c4", "kind": "footage", "spawnTag": "camera_box"},
	{"clueId": "c5", "kind": "witness", "spawnTag": "tea_stall"},
]
