class_name WeaponData
extends Resource
## One weapon's numbers (CBT-006). Stored as .tres files in game/data/weapons/ so they can be
## tuned without touching code. Names are fictional (D-16).

enum FireMode { SEMI, AUTO }

@export var id := ""
@export var display_name := ""
@export var fire_mode: FireMode = FireMode.SEMI
@export var slot := "primary"               ## "primary" (2 slots) or "sidearm" (1 slot)
@export var ammo_type := "9mm"              ## 9mm, rifle, marksman, shell
@export var pellets := 1                    ## > 1 for shotguns: each pellet does `damage`
@export var pellet_spread_deg := 0.0        ## extra cone for each pellet (shotguns)
@export var rpm := 400.0                    ## shots per minute (semi: fastest possible tapping)
@export var damage := 25.0                  ## torso damage at close range, no armor
@export var falloff_start := 20.0           ## m: full damage up to here
@export var falloff_end := 60.0             ## m: minimum damage from here
@export var falloff_min := 0.6              ## × damage at falloff_end and beyond
@export var mag_size := 15
@export var reload_time := 1.6              ## s
@export var muzzle_velocity := 360.0        ## m/s, used for bullet drop (CBT-007)
@export var max_range := 300.0              ## m
@export var hip_spread_deg := 1.8           ## random cone when shooting from the hip
@export var ads_spread_deg := 0.25          ## cone when aiming down sights
@export var move_spread_deg := 1.2          ## extra cone while moving (hip only)
@export var recoil_vertical_deg := 0.9      ## view kick up per shot
@export var recoil_horizontal_deg := 0.25   ## left/right wander amplitude (same pattern every time → learnable)
@export var recoil_recovery_deg_s := 6.0    ## how fast the kick settles when not shooting
@export var ads_fov := 55.0                 ## camera field of view while aiming
@export var ads_time := 0.18                ## s to fully aim down sights
@export var ads_move_factor := 0.7          ## movement speed × this while aiming
@export var stun_s := 0.0                   ## > 0: non-lethal (a police taser, DR-058): a hit stuns this long, no damage


func shot_interval() -> float:
	return 60.0 / rpm
