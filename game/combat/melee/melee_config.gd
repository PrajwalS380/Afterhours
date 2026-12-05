class_name MeleeConfig
extends RefCounted
## Hand-to-hand combat, as data (DR-019 AC2, D-1114): every strike's damage, timing, reach and stamina cost, the
## block, the dodge and the grapple. MeleeState reads only these numbers, so tuning never touches the rules.
##
## Controls with empty hands (no weapon): FIRE = light strike · RELOAD = heavy strike · hold ADS = block ·
## CROUCH = dodge (the way you're moving, back if still) · INTERACT = grapple and throw.
## What beats what: a light strike interrupts a heavy one's wind-up; a block soaks strikes but costs stamina (a heavy
## costs more), and a strike that hits a guard bounces off and leaves its thrower open to a counter, and an empty bar breaks the guard; a grapple goes through a block but loses to a dodge or a
## strike that lands first. Mashing runs the bar dry, and a fighter with no stamina can't strike or dodge.

const STAMINA_MAX := 100.0
const STAMINA_REGEN := 22.0          ## per second, after a short pause
const STAMINA_REGEN_BLOCKING := 6.0  ## per second while holding a block
const REGEN_DELAY := 0.5             ## s after spending stamina before it comes back

## phases in seconds: windup (can be interrupted) → active (the hit is checked once, at its start) → recover
const STRIKES := {
	"light": {"damage": 7.0, "windup": 0.14, "active": 0.08, "recover": 0.24, "stamina": 9.0, "reach": 1.7, "arc_deg": 70.0,
		"stagger": 0.28, "move": 0.55},
	"heavy": {"damage": 18.0, "windup": 0.40, "active": 0.10, "recover": 0.45, "stamina": 22.0, "reach": 1.9, "arc_deg": 80.0,
		"stagger": 0.6, "move": 0.3},
}
const BLOCK := {"damage_factor": 0.15, "stamina_per_hit": 5.0, "heavy_factor": 2.5, "front_deg": 110.0, "move": 0.45,
	"guard_break": 0.8, "recoil": 0.3}   ## recoil: a strike that hits a guard bounces off, leaving the striker open
const DODGE := {"stamina": 16.0, "time": 0.32, "speed": 6.5, "dodge_window": 0.22, "recover": 0.18}
const GRAPPLE := {"stamina": 26.0, "windup": 0.22, "reach": 1.25, "arc_deg": 60.0, "damage": 12.0, "knockdown": 1.4,
	"recover": 0.5, "throw_push": 3.5}
## When a fight would take the last health, the fighter is knocked out (on the floor until the round is reset), never killed.
const KO_FLOOR_HEALTH := 1.0
