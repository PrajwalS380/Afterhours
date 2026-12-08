class_name TutorTuning
extends Resource
## The adaptive tutor's data table (DR-007 AC7): every limit it may use, tunable in tutor_tuning.tres without code.

@export_group("Enemies")
@export var difficulty_struggling := 0.05      ## BotBrain difficulty (reaction, aim wobble, turn rate)
@export var difficulty_normal := 0.15
@export var difficulty_skilled := 0.35
@export var reaction_bonus := 0.6              ## s added to every bot reaction: "they shoot back, but slowly"
@export var enemies_struggling := 2
@export var enemies_normal := 2
@export var enemies_skilled := 3
@export_group("Player")
@export var vest_struggling := 2               ## more health in practice: a better vest takes more of each hit
@export var vest_normal := 1
@export var vest_skilled := 1
@export var recover_health := 30.0             ## going down: back up at 30 % (AC6)
@export var back_off_s := 5.0                  ## the bots hold fire and back off this long after a recovery
@export_group("Hints")
@export var hint_wait_s := 5.0                 ## a hint shows only if the control wasn't used this long after it was needed
@export var hints_struggling := 6              ## most hints in one run
@export var hints_normal := 4
@export var hints_skilled := 2
@export_group("Judging the player")
@export var skilled_vault_s := 4.0             ## reaching the broken wall and over it this fast
@export var skilled_accuracy := 0.6            ## hits / shots in the first fight (AC8)
@export var skilled_min_shots := 5
@export var struggling_damage := 60.0          ## damage taken in the fight
@export var struggling_idle_s := 12.0          ## time standing still without a reason
@export var flank_after_s := 30.0              ## a player who never shoots: the bots flank …
@export var meera_after_s := 60.0              ## … then Meera arrives early and the scene goes on
@export_group("Aim assist (this offline fight only, D-200)")
@export var assist_cone_deg := 5.0
@export var assist_rate_deg_s := 6.0
