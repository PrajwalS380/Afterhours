class_name FightClubConfig
extends RefCounted
## Fight club rules, as data (DR-019 part 2, D-1115). FightClubMatch reads only these numbers.
## No betting of any kind (D-93): there are no wagers or odds, and the purse comes only from the game's reward table.
## Nobody watches from the side (D-94): everyone in the venue is in the bracket, and fighters who are waiting spar in
## the warm-up ring.

const BRACKET_SIZES := [8, 16]
const BOUT_ROUNDS := 2              ## a bout: up to 2 rounds. A knockout ends it; after that the judges' points decide
const ROUND_S := 60.0
const BREAK_S := 6.0                ## between rounds: stamina comes back, health doesn't
const WALKOUT_S := 4.0              ## before a bout: both fighters to their corners
const RESULT_S := 4.0               ## after a bout: the result is announced
const WARMUP_KO_RESET_S := 3.0      ## a sparring knockout in the warm-up ring: back up after this long

## The venue (metres). The cage is an octagon; the warm-up ring is a roped square.
const CAGE_CENTER := Vector3(0, 0, -3)
const CAGE_RADIUS := 3.8
const WARMUP_CENTER := Vector3(0, 0, 8.5)
const WARMUP_HALF := Vector2(6.0, 3.4)   ## the roped warm-up area; pairs spar in 8 spots of it
const SPAR_RADIUS := 2.4                 ## each sparring pair keeps within this of its spot
const CORNER_GAP := 2.6             ## fighters start this far apart in the cage

## Points (judges): every point of damage landed counts; a knockdown (a throw) adds 5.
const KNOCKDOWN_POINTS := 5.0

## The organiser's purse comes from the game's reward table (in-game money only, never from players).
const PURSE := {8: 2000, 16: 4000}
const PURSE_SHARE := {1: 0.5, 2: 0.25, 3: 0.125}   ## by placing; 3 = each losing semi-finalist
## Fighter-life XP (DR-020 feeds on it): every bout fought, every bout won, and the title.
const XP_BOUT := 15
const XP_WIN := 40
const XP_CHAMPION := 120
## Heat (DR-017): a fight club is illegal. Everyone gets a little; a foul outside the ring gets much more.
const HEAT_PER_BOUT := 2
const HEAT_FOUL := 10
