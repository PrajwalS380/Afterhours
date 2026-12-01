class_name Vitals
extends RefCounted
## Health, armor and the downed state of one player (CBT-004, CBT-005). Pure rules, no nodes.
##   ALIVE  → at 0 HP → DOWNED (crawl, can't shoot) — or straight to DEAD if no teammate can save you
##   DOWNED → teammate holds Revive for 5 s → ALIVE with 30 HP
##   DOWNED → bleeds out after 30 s, or more damage ("finishing") → DEAD

enum Life { ALIVE, DOWNED, DEAD }

const MAX_HEALTH := 100.0
const DOWN_HEALTH := 100.0     ## how much more damage a downed player can take before being finished
const BLEED_OUT_TIME := 30.0
const REVIVE_TIME := 5.0
const REVIVED_HEALTH := 30.0

var health := MAX_HEALTH
var armor_level := 0           ## 0–3 (vest + helmet come with loot, Step 1.4)
var life: Life = Life.ALIVE
var down_health := DOWN_HEALTH
var bleed_left := BLEED_OUT_TIME
var revive_progress := 0.0     ## 0 … REVIVE_TIME while a teammate is reviving


func is_alive() -> bool:
	return life == Life.ALIVE


## Applies damage (already reduced by armor). `can_be_downed` = false when no teammate is up.
## Returns the new life state.
func take_damage(amount: float, can_be_downed: bool) -> Life:
	match life:
		Life.ALIVE:
			health -= amount
			if health <= 0.0:
				health = 0.0
				if can_be_downed:
					life = Life.DOWNED
					down_health = DOWN_HEALTH
					bleed_left = BLEED_OUT_TIME
					revive_progress = 0.0
				else:
					life = Life.DEAD
		Life.DOWNED:
			down_health -= amount
			if down_health <= 0.0:
				life = Life.DEAD
	return life


## Advances bleeding. `being_revived` pauses the bleed-out clock while a teammate works on you.
func tick(dt: float, being_revived: bool) -> Life:
	if life == Life.DOWNED and not being_revived:
		revive_progress = 0.0
		bleed_left -= dt
		if bleed_left <= 0.0:
			life = Life.DEAD
	return life


## A teammate spent `dt` reviving. Returns true when the revive completes.
func add_revive(dt: float) -> bool:
	if life != Life.DOWNED:
		return false
	revive_progress += dt
	if revive_progress >= REVIVE_TIME:
		life = Life.ALIVE
		health = REVIVED_HEALTH
		revive_progress = 0.0
		return true
	return false


func reset() -> void:
	health = MAX_HEALTH
	life = Life.ALIVE
	down_health = DOWN_HEALTH
	bleed_left = BLEED_OUT_TIME
	revive_progress = 0.0
