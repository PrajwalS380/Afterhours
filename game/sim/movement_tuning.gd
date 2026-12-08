extends RefCounted
## Movement numbers in one place (CBT-001). Realistic, slightly game-tuned.
## Changing these changes how EVERY player moves, offline and online — tests guard the basics.

const WALK_SPEED := 4.0        ## m/s, normal run with the stick fully pushed
const SPRINT_SPEED := 6.2      ## m/s, forward only, standing only
const CROUCH_SPEED := 2.0      ## m/s
const CRAWL_SPEED := 0.9       ## m/s while downed (CBT-005)
const GROUND_ACCEL := 30.0     ## m/s², how fast speed changes on the ground
const AIR_ACCEL := 4.0         ## m/s², small air control
const JUMP_VELOCITY := 3.6     ## m/s up → about a 0.65 m jump
const GRAVITY := 9.81          ## m/s²

const RADIUS := 0.32           ## m, body capsule
const STAND_HEIGHT := 1.8      ## m
const CROUCH_HEIGHT := 1.2     ## m
const STAND_EYE := 1.62        ## m above the feet
const CROUCH_EYE := 1.05       ## m above the feet
const DOWNED_HEIGHT := 0.7     ## m, crawling on the ground
const DOWNED_EYE := 0.45       ## m
const MAX_PITCH := 1.4         ## rad (~80°) up/down look limit

const SPRINT_MIN_FORWARD := 0.5  ## stick must point mostly forward to sprint

# Prone (Step 1.8): lie flat, crawl slowly, steadier aim.
const PRONE_HEIGHT := 0.66     ## m (body capsule can't be shorter than 2 × RADIUS)
const PRONE_EYE := 0.38        ## m above the feet
const PRONE_SPEED := 0.9       ## m/s crawl
const PRONE_SPREAD := 0.6      ## × bullet spread while prone
const CROUCH_SPREAD := 0.85    ## × bullet spread while crouched

# Slide (Step 1.8): press CROUCH while sprinting.
const SLIDE_SPEED := 7.4       ## m/s at the start of a slide
const SLIDE_TIME := 0.75       ## s, speed fades to crouch speed over this time
const SLIDE_MIN_SPEED := 5.0   ## m/s you must already be moving to start one

# Vault / mantle (Step 1.8): press JUMP facing a low wall, crate or ledge.
const MANTLE_MIN := 0.45       ## m, lower than this you just step or jump
const MANTLE_MAX := 1.35       ## m, highest ledge you can climb
const MANTLE_REACH := 0.75     ## m, how far ahead of your body the ledge may be
const MANTLE_SPEED := 3.2      ## m/s along the climb path (a 1 m crate ≈ 0.5 s)
const VAULT_DEPTH := 1.3       ## m past the near face where you land after vaulting a thin wall

# Ladders (CBT-001): walk into one facing it to grab on; forward climbs, back goes down, JUMP lets go.
const CLIMB_SPEED := 2.2       ## m/s up or down (a 5 m container stack ≈ 2.4 s)
const LADDER_REACH := 0.45     ## m between your body and the ladder when you can grab it
const LADDER_GAP := 0.12       ## m between the body capsule and the ladder while climbing
const LADDER_PUSH := 2.5       ## m/s away from the ladder when you jump off
