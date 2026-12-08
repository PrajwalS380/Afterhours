extends RefCounted
## Prison breakouts (DR-063 part 1, D-1119): routes, outside approaches, guard sight, lockdown and twists.
## Times in seconds from lights-out, distances in metres.

const MATCH_S := 720.0                 ## a breakout lasts at most 12 minutes; then the morning count finds you
const CAUGHT_MINUTES := 10             ## a failed escape: +10 minutes (never past the 60-minute cap, DR-062)
const MANHUNT_S := 1800                ## a successful one: 30 minutes of manhunt (4★ Heat, a bounty; part 2)

## AC1: four ways out from inside. Steps are done in order at their spots (hold USE for `hold` s).
const ROUTES := {
	"tunnel": {"name": "The drain tunnel", "steps": [
		{"id": "shim", "spot": "parts_crate", "hold": 3.0, "text": "Pocket a shim from the parts crate"},
		{"id": "grate", "spot": "grate", "hold": 6.0, "text": "Pry up the drain grate in the corridor", "needs": "shim"},
		{"id": "crawl", "spot": "tunnel_end", "hold": 0.0, "text": "Wade down the drain to the river outflow"}]},
	"laundry": {"name": "The laundry truck", "steps": [
		{"id": "hide", "spot": "laundry", "hold": 2.0, "text": "Climb into a laundry cart before the truck leaves"},
		{"id": "ride", "spot": "", "hold": 0.0, "text": "Stay hidden until the truck goes out of the gate"}]},
	"infirmary": {"name": "The infirmary", "steps": [
		{"id": "sick", "spot": "bunk", "hold": 3.0, "text": "Fake a fever at your bunk and wait for the guard"},
		{"id": "shim", "spot": "infirmary_cabinet", "hold": 3.0, "text": "Take the bar cutter from the cabinet"},
		{"id": "bars", "spot": "infirmary_window", "hold": 8.0, "text": "Cut the window bars and climb out", "needs": "shim"}]},
	"roof": {"name": "The roof", "steps": [
		{"id": "key", "spot": "desk", "hold": 3.0, "text": "Lift the hatch key from the foreman's desk"},
		{"id": "sheet", "spot": "bunk", "hold": 4.0, "text": "Twist your bedsheet into a rope"},
		{"id": "hatch", "spot": "hatch", "hold": 2.0, "text": "Unlock the roof hatch and climb", "needs": "key"},
		{"id": "rope", "spot": "roof_edge", "hold": 5.0, "text": "Tie the rope at the roof edge and go down outside", "needs": "sheet"}]},
}
## AC1: four ways the crew helps from outside (the crew are bots offline; part 3 puts real crew in the match).
const APPROACHES := {
	"ambulance": {"name": "A fake ambulance", "text": "At 5:00 an ambulance waits at the gate for 2 minutes. From the infirmary the 'medics' wheel you straight out."},
	"blackout": {"name": "Cut the power", "text": "At 2:00 the district goes dark for 2 minutes: guards see half as far and the floodlights die."},
	"breach": {"name": "Ram the yard fence", "text": "At 3:00 a truck tears a hole in the west fence of the yard. Loud: the prison locks down at once."},
	"bribe": {"name": "Pay a guard", "text": "One guard looks the other way. Whether they report it depends on their type, shown before you pay."},
}
const AMBULANCE_AT := 300.0
const AMBULANCE_WAIT := 120.0
const BLACKOUT_AT := 120.0
const BLACKOUT_S := 120.0
const BREACH_AT := 180.0
const TRUCK_FIRST := 150.0             ## the laundry truck leaves at 2:30, then every 3 minutes
const TRUCK_EVERY := 180.0
const SICK_ESCORT_S := 10.0            ## after faking a fever, a guard takes you to the infirmary
const AMBULANCE_WHEEL_S := 15.0
## AC7: guard types for a bribe, shown before paying (never a random roll, D-93/D-200).
const BRIBE_TYPES := {
	"new_hire": {"name": "A new hire", "price": 2500, "rule": "Never reports. Doesn't help once the prison locks down."},
	"old_hand": {"name": "An old hand", "price": 1500, "rule": "Looks away while the prison is calm; reports you the moment it locks down."},
}

# ---------------------------------------------------------------- guards (P7: real sight, real timing)
const SIGHT_RANGE := 11.0
const SIGHT_RANGE_DOG := 15.0          ## the dog handler (a twist) sees and scents further
const SIGHT_HALF_ANGLE := 55.0
const SPOT_S := 1.4                    ## seen this long (in a guard's cone, out of your cell) → the alarm
const SPOT_FADE := 0.6
const CHASE_SPEED := 0.95              ## of a full run
const CATCH_R := 1.25
const LOSE_S := 7.0                    ## out of sight this long and a chasing guard searches where they last saw you
const SEARCH_S := 10.0
const LOCKDOWN_SPOT := 0.6             ## after lockdown, guards spot this much faster (× SPOT_S)
const REINFORCEMENTS := 2              ## guards who come in at lockdown

## Twists (seeded: a breakout gets one or two).
const TWISTS := ["shift_change", "lockdown_drill", "dog_unit"]
const SHIFT_AT := Vector2(150.0, 330.0)
const DRILL_AT := Vector2(200.0, 420.0)
const DRILL_S := 60.0

## Where each step is done (hold USE within SPOT_R), and where a finished route puts you (outside = free).
const SPOTS := {
	"parts_crate": Vector3(-10.4, 0, 1.35),
	"grate": Vector3(0, 0, -6.6),
	"tunnel_end": Vector3(0, -6.0, 31.0),
	"laundry": Vector3(10.0, 0, -1.6),
	"bunk": Vector3(-8.85, 0, -6.6),
	"infirmary_cabinet": Vector3(14.9, 0, 3.9),
	"infirmary_window": Vector3(15.2, 0, 5.6),
	"desk": Vector3(-3.0, 0, 6.4),
	"hatch": Vector3(-11.2, 0, 7.1),
	"roof_edge": Vector3(-12.1, 3.9, -2.0),
}
const SPOT_R := 1.3
const TUNNEL_IN := Vector3(0, -5.95, -6.0)
const TUNNEL_OUT := Vector3(0, 0.05, 31.5)
const INFIRMARY_IN := Vector3(13.6, 0.05, 5.4)
const INFIRMARY_OUT := Vector3(17.4, 0.05, 5.6)
const ROOF_DOWN := Vector3(-13.9, 0.05, -2.0)
const GATE_OUT := Vector3(9.0, 0.05, 30.5)
const BREACH_Z := Vector2(16.0, 20.0)  ## the west yard fence between these z is torn open by the breach
