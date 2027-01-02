class_name KvWalker
extends Node3D
## One player on foot, all parts joined (pieces 8, 10 and 14): the thumb (KvScreen) → a command → PlayerBody moves →
## KvBody puts the feet on the ground → KvEye looks. KvHand offers what is near.

const PlayerScene := preload("res://game/actors/player.tscn")
const FEET_LAYER := 5                    ## real steps and kerbs, for feet only. The body slides on a smooth ramp below them
const TOO_CLOSE := 0.62                  ## m: nearer than this your own head would fill the picture
const LOOK := 0.0042                     ## rad for each pixel at 720 high

signal view_chosen(own: bool)
signal commanded(c: InputCommand)       ## this was done just now (KvLink sends it)

var body: PlayerBody
var look: KvBody
var eye := KvEye.new()
var screen: KvScreen
var who := "arjun"
var facing := PI                         ## where the chest points (mesh forward); follows the way that is walked
var needs := KvNeeds.new()
var limbs := KvLimbs.new()
var ways: KvWays:                        ## pipes, gaps and ledges of this place (null = none)
	set(w):
		ways = w
		if body:
			body.ways = w
var air := {"temperature": 19.0, "wind": 0.0, "rain": 0.0}      ## the weather contract, written by the server
var options := func() -> Array: return []        ## what can be done here: KvHand options
var _was := Vector3.ZERO
var _now := Vector3.ZERO
var rest := false                        ## sitting: the thumb is read by whoever asked for it (KvCorner)
var needs_speed := 1.0                   ## × the time for warmth and wet
var _crouch := false
var _lie_down := false
var _up_in := 0.0                        ## s until a sprinting thumb is asked again to bring you on your feet
var _leap := false
var _way := {}                           ## what a jump would do here: offered by the big button
var _way_in := 0.0
var _tick := 0
var _shown := Vector3.ZERO
var stumbling := 0.0                     ## s: a foot slipped, the hands hold on. No thumb moves you
var _slip := Vector3.ZERO                ## what the eye still has to catch up with after the server moved you
var _place := {"roof": 0.0, "walls": 0.0}
var _needs_in := 0.0
var walks := false                        ## the thumb wants to go somewhere
var stick := Callable()                  ## how far the stick still counts, 1…0. At 0 no step is made at all: the line is silent (KvLink.stick)
var drive := Callable()                  ## somebody else moves you for a while: gets the command and fills it (KvOpening)
var sheltered := Callable()              ## changes what is around you: a roof that broke is no roof (KvSurviveNight)
var hold_eye := false                    ## the camera belongs to a film just now
var unseen := false                      ## a film shows somebody else
var rival := Vector3.INF                   ## the head of the one you fight: chest and eyes stay on them, the thumb steps around
var view_locked := false                 ## a room chose for everybody: own eyes, or from behind
var fallen := false                      ## lies on the ground
var _to := Vector3.INF                   ## what the head turns to by itself
var _to_s := 0.0
var _free_s := 0.0
var _linger := 0.0
var armed := false                       ## a gun in the hands: the chest turns with the eyes
var behind_glass := false                ## the picture comes through a rifle's glass: no hands in it (KvGlass)
var through_glass := false               ## the gun in the hand has a scope
var friction := 0.0                      ## 0…1 aim assist: the finger turns slower over somebody
var pulled := 0.0                        ## rad the finger went down since somebody asked: against a kick
var posing := Callable()                 ## says where the hands go, just before the body moves (KvGun): gets feet and eyes
var near_view := false                   ## somebody else says how near the picture is (KvOpening)


func _ready() -> void:
	body = PlayerScene.instantiate()
	body.pace = KvPace.new()
	body.ways = ways
	add_child(body)
	look = KvBody.new()
	look.who = who
	look.steps.ground = _ground
	add_child(look)
	look.top_level = true
	add_child(eye)
	eye.top_level = true
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # both are moved every picture, already smooth
	look.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	eye.current = true
	if screen == null:
		screen = KvScreen.new()
		var layer := CanvasLayer.new()
		add_child(layer)
		layer.add_child(screen)
	screen.hand.done.connect(func(o: Dictionary) -> void:
		if o.id == "way":
			leap())
	screen.jump_pressed.connect(leap)
	screen.view_pressed.connect(func() -> void:
		if not hold_eye and not rest and not fallen and not view_locked:
			eye.first_person = not eye.first_person
			view_chosen.emit(eye.first_person)
			screen.own_eyes = eye.first_person)
	screen.crouch_pressed.connect(func() -> void: _crouch = true)
	screen.lie_pressed.connect(func() -> void: _lie_down = true)
	needs.sign_wanted.connect(screen.tell)
	screen.changes.connect(func(dt: float) -> void:
		if get_tree().paused:
			eye.as_liked()
			_picture(dt))
	place(global_position, 0.0)


func place(at: Vector3, yaw: float) -> void:
	body.stop_climbing()
	body.global_position = at
	body.velocity = Vector3.ZERO
	eye.yaw = yaw
	facing = yaw + PI
	_was = at
	_now = at
	_shown = at
	_slip = Vector3.ZERO
	look.place(at, facing)


## The server knew better: the body stands elsewhere now, the picture follows softly. A long way is a jump.
func moved_by(gap: Vector3) -> void:
	_was += gap
	_now += gap
	_slip = _slip - gap if gap.length() < 3.0 else Vector3.ZERO


## One foot slips and holds, breath goes. You stay where you are, and so does the picture: only the body shows it (D-1997).
func stumble(seconds: float) -> void:
	stumbling = seconds
	body.pace.breath = maxf(body.pace.breath - 0.35, 0.2)


func _physics_process(dt: float) -> void:
	var c := InputCommand.new()
	_tick += 1
	c.tick = _tick
	stumbling = maxf(stumbling - dt, 0.0)
	c.move = Vector2.ZERO if rest or stumbling > 0.0 else screen.move
	c.yaw = eye.yaw
	c.pitch = eye.pitch
	if screen.sprinting and not rest:
		c.buttons |= InputCommand.Flag.SPRINT
	if _crouch:
		c.buttons |= InputCommand.Flag.CROUCH
		_crouch = false
	if _lie_down:
		c.action = InputCommand.Action.PRONE
		_lie_down = false
	_up_in = maxf(_up_in - dt, 0.0)
	if screen.sprinting and not rest and body.stance != PlayerBody.Stance.STAND and not body.is_sliding() and c.action == 0 and _up_in <= 0.0:
		_up_in = 0.5                         # whoever runs gets up
		if body.stance == PlayerBody.Stance.PRONE:
			c.action = InputCommand.Action.PRONE
		else:
			c.buttons |= InputCommand.Flag.CROUCH
	screen.lies = body.stance == PlayerBody.Stance.PRONE
	screen.sits = body.stance == PlayerBody.Stance.CROUCH
	screen.own_eyes = eye.first_person
	if _leap:
		if not rest and not fallen and stumbling <= 0.0:
			c.buttons |= InputCommand.Flag.JUMP
		_leap = false
	if drive.is_valid():
		drive.call(c)
	var counts: float = stick.call() if stick.is_valid() else 1.0
	c.move *= counts
	c.quantize()
	walks = c.move.length() > 0.1
	_was = _now
	if counts > 0.0:
		body.apply_command(c, dt)
	else:
		_tick -= 1                           # this step never was
	_now = body.global_position
	if counts > 0.0 and body.stepped_up > 0.0:      # the foot is up at once, the body and the picture rise after it
		_was.y += body.stepped_up
		_slip.y -= body.stepped_up
	if counts > 0.0:
		commanded.emit(c)
	_needs_in -= dt
	if _needs_in <= 0.0:                     # twice a second is enough for warmth
		_needs_in = 0.5
		_place = _where()
		if sheltered.is_valid():
			_place = sheltered.call(_place)
		needs.step(0.5 * needs_speed, air, _place, clampf(body.horizontal_speed() / KvPace.SPRINT, 0.0, 1.0))
		look.set_wet(needs.wet / 100.0)
		screen.hand.slow = needs.job_time()
		look.air_temperature = float(air.temperature) + 6.0 * float(_place.walls)
	screen.hand.update(options.call() + _ways(dt), body.global_position + Vector3.UP, -Basis(Vector3.UP, eye.yaw).z, dt)


func _process(dt: float) -> void:
	var each := LOOK * lerpf(1.0, eye.lens / 74.0, eye.aim) * 720.0 / maxf(get_viewport().get_visible_rect().size.y, 1.0)
	eye.as_liked()
	var fires := screen.fire_held()
	var turn := screen.take_look() * each * KvPrefs.turn(eye.aim, through_glass, eye.own(), fires) * lerpf(1.0, 0.45, friction)
	turn *= 1.0 + float(KvPrefs.v("accel")) * clampf(turn.length() / maxf(dt, 0.001) / 6.0 - 0.3, 0.0, 1.5)      # a quick swipe goes farther
	turn.y *= float(KvPrefs.v("sens_up")) * (-1.0 if KvPrefs.v("flip_y") else 1.0)
	var tilt := KvPrefs.tilt(Input.get_gyroscope(), dt, eye.aim, through_glass, eye.own(), fires) if screen.enabled else Vector2.ZERO
	turn -= tilt
	pulled += turn.y
	_look_round(screen.take_round() * each * 1.35 * float(KvPrefs.v("sens")) * float(KvPrefs.v("cam_free")), dt)
	_glance(dt, turn)
	eye.yaw = wrapf(eye.yaw - turn.x, -PI, PI)
	eye.pitch = clampf(eye.pitch - turn.y, -1.25, 1.1)
	var at := _was.lerp(_now, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)) + _slip
	_slip *= exp(-9.0 * dt)
	var v := Vector3(body.velocity.x, 0, body.velocity.z)
	var speed := v.length()
	var held := limbs.facing(body)
	if held != INF:
		facing = rotate_toward(facing, held, dt * 9.0)
		v = Vector3.ZERO
		speed = 0.0
	elif rest:
		pass
	elif fallen:
		pass
	elif rival.is_finite():
		facing = rotate_toward(facing, atan2(rival.x - at.x, rival.z - at.z), dt * 13.0)
		_keep_in_view(dt, turn)
	elif body.is_sliding():
		facing = rotate_toward(facing, atan2(body._slide_dir.x, body._slide_dir.z), dt * 12.0)
	elif look.flat > 0.3:                    # nobody spins on the belly
		facing = rotate_toward(facing, eye.yaw + PI, dt * 2.6)
	else:                                    # the body looks where you look: pulled back, you walk backwards (chapter 72)
		facing = rotate_toward(facing, eye.yaw + PI, dt * 18.0)      # as fast as any thumb; soft when it comes back from a fight or a climb
	low_as(look, body, dt)
	look.crouch = move_toward(look.crouch, 1.0 - 0.84 * look.rise if body.stance == PlayerBody.Stance.CROUCH else 0.0, dt * 3.5)
	look.fight = move_toward(look.fight, 1.0 if rival.is_finite() and not fallen and look.flat < 0.2 and look.slid < 0.2 else 0.0, dt * 5.0)
	look.look_at_point = rival if rival.is_finite() or eye.aside_look.length() < 0.05 else look.bone_at("head") - (Basis(Vector3.UP, eye.yaw + eye.aside_look.x) * Basis(Vector3.RIGHT, eye.pitch + eye.aside_look.y)).z * 8.0
	look.lie = move_toward(look.lie, 1.0 if fallen else 0.0, dt / 0.9)
	_linger = 1.7 if rival.is_finite() else maxf(_linger - dt, 0.0)
	if not near_view:
		eye.fight = 1.0 if _linger > 0.0 else 0.0      # the picture stays a moment longer than the fight
	look.cold = move_toward(look.cold, needs.looks_cold(), dt * 0.5)
	look.sit = move_toward(look.sit, 1.0 if rest else 0.0, dt * 1.6)
	look.out_of_breath = 1.0 - body.pace.breath
	limbs.air = KvWire.doing(body) == KvWire.Doing.AIR
	limbs.update(body, look, at, dt)
	if posing.is_valid():
		posing.call(at, dt)
	look.move(dt, at, facing, v)
	_shown = at
	_picture(dt)


## Where the picture is taken from. Also while the game waits, so that you see what you change (chapter 65).
func _picture(dt: float) -> void:
	var at := _shown
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	# Looking down, the neck bends and the eyes come forward over the chest.
	var down := clampf(-eye.pitch, 0.0, 1.25)
	if not hold_eye:
		eye.rush = 1.0 if speed > KvPace.RUNS and not body.is_climbing() else 0.0
		eye.sunk = -look.sunk_on_stairs()
		eye.follow(at, look.bone_at("head") + Basis(Vector3.UP, facing) * Vector3(0, 0.09 - 0.02 * down, 0.12 + 0.13 * down), maxf(maxf(look.crouch * (1.0 - look.flat), 1.4 * look.sit), maxf(2.05 * look.flat, 1.45 * look.slid)), 1.0 - body.pace.breath, dt, [body.get_rid()])
	var near_ := eye.global_position.distance_to(look.bone_at("head")) <= TOO_CLOSE
	var goes_in := eye.aim > 0.02 and near_      # on the way to the sights only the head goes, never the hands with the gun
	look.see_from_eyes((eye.own() or goes_in) and eye.current)
	look.visible = not unseen and not behind_glass and (eye.own() or goes_in or not near_)


## The finger on the eye turns the picture and the head, never the feet or the gun. Let go, and it swings back.
func _look_round(turn: Vector2, dt: float) -> void:
	if not screen.looks_round() and not KvPrefs.v("free_back") and not eye.sights and not hold_eye and screen.move == Vector2.ZERO and not screen.fire_held():
		return                               # it stays where you looked until you go on
	if not screen.looks_round() or eye.sights or hold_eye:
		eye.aside_look *= exp(-11.0 * dt)
		if eye.aside_look.length() < 0.004:
			eye.aside_look = Vector2.ZERO
		return
	var far := 1.35 if eye.own() else PI     # a neck turns so far; from behind you see all round
	eye.aside_look.x = clampf(eye.aside_look.x - turn.x, -far, far)
	eye.aside_look.y = clampf(eye.pitch + eye.aside_look.y - turn.y, -1.25, 1.1) - eye.pitch


## The low ways of a body: how its picture follows what the body does.
static func low_as(l: KvBody, b: PlayerBody, dt: float, sliding := false) -> void:
	l.flat = move_toward(l.flat, 1.0 if b.stance == PlayerBody.Stance.PRONE and l.kneel < 0.1 else 0.0, dt / 0.55)
	var s := sliding or b.is_sliding()
	l.slid = move_toward(l.slid, 1.0 if s else 0.0, dt / (0.13 if s else 0.28))


## In a fight the picture comes along when the other gets to its edge. A finger that looks elsewhere wins.
func _keep_in_view(dt: float, finger: Vector2) -> void:
	if finger.length() > 0.002:
		_free_s = 0.8
	_free_s -= dt
	if _free_s > 0.0:
		return
	var d := rival - body.global_position
	var off := wrapf(atan2(-d.x, -d.z) + 0.34 * eye.shoulder - eye.yaw, -PI, PI)      # from the side a little: your back doesn't hide them
	if absf(off) > 0.10:
		eye.yaw = wrapf(eye.yaw + signf(off) * minf((absf(off) - 0.10) * 5.0, 3.2) * dt, -PI, PI)


## The head turns to something softly. A finger that looks elsewhere wins at once.
func glance(at: Vector3, seconds := 0.7) -> void:
	_to = at
	_to_s = seconds


func _glance(dt: float, finger: Vector2) -> void:
	if _to_s <= 0.0:
		return
	_to_s = 0.0 if finger.length() > 0.004 else _to_s - dt
	var d := _to - eye.global_position
	if d.length() < 0.2:
		return
	var k := 1.0 - exp(-7.0 * dt)
	eye.yaw = lerp_angle(eye.yaw, atan2(-d.x, -d.z), k)
	eye.pitch = lerpf(eye.pitch, clampf(asin(d.normalized().y), -1.1, 1.0), k)


## The button did it: the next command jumps or climbs.
func leap() -> void:
	_leap = true


## A way over or down, looked for five times a second. Somebody in front of you, or a thing to take, goes before it: the jump button climbs too.
func _ways(dt: float) -> Array:
	if ways == null or rest or limbs.busy(body) or not body.is_on_floor():
		_way = {}
		return []
	_way_in -= dt
	if _way_in <= 0.0:
		_way_in = 0.2
		var fwd := Basis(Vector3.UP, eye.yaw) * Vector3.FORWARD
		_way = ways.find(body, fwd)
		if _way.is_empty():
			var over := body.could_climb_over()
			if over != Vector3.INF:
				_way = {"what": "over", "at": over}
	return [] if _way.is_empty() else [{"id": "way", "at": body.global_position + Vector3.UP + (Basis(Vector3.UP, eye.yaw) * Vector3.FORWARD) * 1.0, "reach": 1.7, "first": -1, "verb": "jump" if _way.what in ["jump", "drop"] else "climb"}]


## The real ground under a point: steps and kerbs first, then everything else.
func _ground(p: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.65, p + Vector3.DOWN * 0.75, 1 << (FEET_LAYER - 1), [body.get_rid()])
	var space := get_world_3d().direct_space_state
	var r := space.intersect_ray(q)
	if r.is_empty():
		q.collision_mask = 1
		r = space.intersect_ray(q)
	return {} if r.is_empty() or (r.normal as Vector3).y < 0.5 else {"y": r.position.y, "n": r.normal}


## {roof, walls, …} where you stand, twice a second.
func surroundings() -> Dictionary:
	return _place


## What is around for warmth: a roof above, walls on the sides, the nearest fire (group kv_fire), a person beside you.
func _where() -> Dictionary:
	var fires := get_tree().get_nodes_in_group("kv_fire").filter(func(f: Node3D) -> bool: return f.is_visible_in_tree())
	var people := get_tree().get_nodes_in_group("players").filter(func(p: Node) -> bool: return p != body and p is PlayerBody and p.is_alive())
	var where := func(n: Node3D) -> Vector3: return n.global_position
	return KvAround.of(body, fires.map(where), people.map(where))
