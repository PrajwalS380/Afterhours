class_name HeistConfig
extends RefCounted
## Heist match tuning (DR-055, D-1089). The layout (HeistLayout) says where things are and when guards and cameras
## move; these numbers say how the match plays it out in real seconds.

const CREW_TEAM := 0
const HOSTILE_TEAM := 5               ## guards and police (bots)
const CREW_SIZE := 3                  ## crew heists (DR-056 "crew"); a duo heist has 2
const USE_RANGE := 2.2                ## m: doors, the safe, the disguise locker
const SPOT_S := 1.5                   ## s a guard or camera must see you before the alarm goes (a quick pass can slip by)
const SPOT_FADE := 0.5                ## the "being seen" meter drains at half speed once out of sight
const SWIPE_S := 1.0                  ## s to open a locked door with its keycard (quiet)
const BREACH_S := 12.0                ## s to force a locked door without its card (2 layout steps; sets off the alarm)
const LOCKER_S := 1.5                 ## s to put on the staff uniform (smart path)
const BAG_TAKE_S := 2.0
const BAG_SLOW := 0.3                 ## a heavy loot bag: −30% speed (PlayerBody.carry_slow, applied in apply_command)
const BAGS := {"crew": 4, "duo": 2}
const BAG_VALUE := 0                  ## practice pays nothing; online pay comes from the city server (heist_result)
const POLICE_PEAK_S := 180.0          ## police response after the alarm: 3 min at peak (AC6)
const POLICE_CALM_S := 300.0          ## 5 min otherwise
const POLICE_BUDGET_S := 60.0         ## ± by the Commissioner's budget (DR-058)
const POLICE_WAVE := {"crew": 4, "duo": 2}
const MAX_TIME := 25.0 * 60.0         ## the job's hard stop (15–25 min in the story)
const LOOT_GLOW := Color(1.0, 0.78, 0.3)


## Police response in seconds: peak or not, and the Commissioner's budget (−1 cut, 0 normal, +1 extra).
static func police_s(peak: bool, budget: int) -> float:
	return (POLICE_PEAK_S if peak else POLICE_CALM_S) - POLICE_BUDGET_S * clampi(budget, -1, 1)


## Seconds to crack the vault door without its keycard (the layout's crack steps).
static func crack_s(h: HeistLayout) -> float:
	return h.vault_crack * HeistLayout.STEP_S
