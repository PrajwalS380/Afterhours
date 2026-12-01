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
