extends RefCounted
## Kalapur Central prison (DR-061 part 1, D-1117): the layout, the jobs, lessons, trades, guards and contacts.
## Distances in metres, times in seconds of play. Server rules (sentence length, the 30 % work-off cap) are DR-062's.

# ---------------------------------------------------------------- the building (x right, z towards the yard)
const BLOCK_X := 12.0                  ## the main block spans x −12 … 12
const BLOCK_Z0 := -8.0                 ## …and z −8 … 8 (cells + mess hall at the back, workshop + library at the front)
const BLOCK_Z1 := 8.0
const CEIL := 3.4
const YARD_Z1 := 26.0                  ## the yard runs from the block's front wall to z 26
const YARD_X := 12.0
const CELL_W := 2.1                    ## five cells along the back wall, x −12 … −1.5
const CELL_D := 2.6
const CELLS := 5
const MY_CELL := 1                     ## the cell you start in (0 = the far end)

## The places you can use (D-94: every place has an action). Each is a spot you walk up to and press USE.
const STATIONS := {
	"bunk": Vector3(-8.85, 0, -6.6),        # your cell: lie down, see your sentence, ask for a safe cell
	"workshop": Vector3(-6.0, 0, 4.5),     # a bench: assemble radios and fans to cut time
	"library": Vector3(6.0, 0, 4.1),       # the desk: short lessons that teach skills
	"mess": Vector3(6.5, 0, -5.9),         # the counter: Bhola trades in prison tokens
	"yard": Vector3(0.0, 0, 17.0),         # the painted circle: fists only, for respect
	"gate": Vector3(9.0, 0, 24.6),         # the gate: walk out when your time is served
}
const STATION_R := 1.7
const YARD_RING_R := 3.2

# ---------------------------------------------------------------- the workshop (AC3: 1–3 min of active play a job)
const JOBS := {
	"radio": {"name": "Radio sets", "parts": ["board", "dial", "speaker", "case"], "units": 6},
	"fan": {"name": "Table fans", "parts": ["motor", "blade", "guard", "stand"], "units": 6},
	"lock": {"name": "Padlocks for the city", "parts": ["shackle", "spring", "pins", "body"], "units": 7},
}
const PART_NAMES := {"board": "Circuit board", "dial": "Dial", "speaker": "Speaker", "case": "Case", "motor": "Motor",
	"blade": "Blade", "guard": "Guard", "stand": "Stand", "shackle": "Shackle", "spring": "Spring", "pins": "Pins", "body": "Body"}
const JOB_MIN_S := 60.0                ## a job is never done faster than this (the last unit waits for the inspector)
const JOB_MAX_S := 180.0               ## a job left longer than this is lost (you walked off)
const JOB_MINUTES_OFF := 3             ## sentence minutes a finished job takes off (server caps the total at 30 %)
const JOB_TOKENS := 3
const MISTAKE_LIMIT := 6               ## more wrong parts than this and the foreman sends the job back
const LOCK_SHIM_CHANCE := 0.35         ## the padlock job: you may pocket a shim (contraband, DR-063's escape tool)

# ---------------------------------------------------------------- the library (AC5: skills, capped per week online)
const LESSON_MIN_S := 40.0
const LESSONS := {
	"lock_basics": {"name": "Locks and how they fail", "skill": "lock_basics"},
	"law_basics": {"name": "Your rights in court", "skill": "law_basics"},
	"first_aid": {"name": "First aid for the street", "skill": "first_aid"},
}

# ---------------------------------------------------------------- the mess hall (AC6: prison tokens only)
const GOODS := {
	"tea": {"name": "Hot tea", "price": 1, "contraband": false},          # breath back faster in the yard
	"phone_card": {"name": "A phone card", "price": 4, "contraband": true},   # one call out: a contact's tip
	"shim": {"name": "A padlock shim", "price": 6, "contraband": true},   # DR-063's escape tool
}
const SEARCH_EVERY_S := Vector2(40.0, 75.0)   ## a guard nearby searches someone now and then
const SEARCH_RADIUS := 4.5
const SEARCH_FIND_CHANCE := 0.6        ## carrying contraband: the search finds it this often
const SOLITARY_S := 25.0               ## a short stay in solitary (the screen, not real minutes)
const SOLITARY_MINUTES := 2            ## and minutes added to the sentence (practice: local only)

# ---------------------------------------------------------------- the yard (AC4: fists only, knockouts only)
const RESPECT_WIN := 10
const RESPECT_LOSS := -3
const RESPECT_JOB := 1
const RESPECT_MAX := 100
const YARD_KO_RESET_S := 3.0
## AC7: respect opens contacts who have work for you after release.
const CONTACTS := [
	{"id": "bhola", "name": "Bhola", "role": "the mess-hall fixer", "respect": 15, "job": "Night deliveries at the fish market"},
	{"id": "tara", "name": "Tara Kale", "role": "a getaway driver", "respect": 35, "job": "Driving for a crew that needs wheels"},
	{"id": "ledger", "name": "Ledger", "role": "a bookkeeper with friends", "respect": 60, "job": "Moving money through a laundry"},
]

## Practice visit (no sentence): a short stay so every place can be tried.
const PRACTICE_MINUTES := 12
