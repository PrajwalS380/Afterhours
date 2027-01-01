class_name KvNight
extends Node3D
## The first lane with everything that exists so far: the place, one player, the ten people and their minutes.
## Opened from the lab. `minute` is the night's clock (chapter 44); here it starts at 0 and runs like a real one.

const THREE_17 := 27.0
const START := Vector3(18.9, 12.4, -3.3)      ## your room, 3-A
const COAT := {"rain": 0.35, "wind": 0.4, "warm": 0.15}      ## your old raincoat: it leaks at the seams
const AIR := {"temperature": 19.0, "wind": 1.0, "rain": 0.5}

var lane := KvLane.new()
var far := KvFar.new()
var rain := KvRain.new()
var wet := KvWet.new()
var fog := KvFog.new()
var walker := KvWalker.new()
var folk := KvFolk.new()
var case := KvCaseNight.new()
var sound := KvSound.new()
var moment := KvMoment.new()
var past := KvPast.new()
var steps := KvStepSound.new()
var offers := KvOffers.new()
var corner := KvCorner.new()
var chase := KvChase.new()
var edge := KvEdge.new()
var signs := KvGestures.new()
static var water := 0.0                  ## m above low tide, for the lab: how high the flood stands tonight
var flood: KvFlood                        ## null = no flood tonight
var tram_sound := KvTramSound.new()
var patter := KvRainSound.new()           ## rain on tin, tiles, cloth and your hood
var heard := KvHeard.new()
var doorway := KvDoorway.new()            ## somebody at your door, once a night
var escape := KvEscape.new()              ## steps on the stairs, the window, the ledge
var fire := KvFire.new()                  ## behind the house, and Farid beside it
var sleeper := KvSleeper.new()            ## who carries the note, at that fire
var board := KvBoard.new()                ## your clues on real boards
var reveal := KvReveal.new()              ## you were right: the past once more, with a face
var ring := KvCall.new()                  ## the telephone in the stair hall
var ticks := KvTicks.new()                ## sixty clocks to hear, one that stands
var home := KvHome.new()
var dev := KvDev.new()                    ## sells papers, runs everywhere
var calls := KvBoardCalls.new()           ## a mouse and a leak that know where to look
var shut := KvShut.new()                  ## Baba Kale has had enough
var guide := KvGuide.new()                ## a ghost finger for who hesitates, and light at the board
var wake := KvWake.new()                  ## the first minute, when it is asked for
var _air: Environment
var _moon: DirectionalLight3D
var minute := 0.0
var had_317 := false
var _wet := 1.0
var link: KvLink                         ## a shared night: the server has the clock and says who is here (null = alone)
var speed := 1.0                         ## 1 = a real minute for each minute


func _ready() -> void:
	name = "Night"
	KvShaders.warm()
	add_child(_sky())
	lane.dressed = true
	lane.bare = true
	add_child(lane)
	add_child(far)
	rain.level = [KvRain.Level.LOW, KvRain.Level.MIDDLE, KvRain.Level.HIGH][clampi(Graphics.tier, 0, 2)]
	rain.setup(lane.plan)
	add_child(rain)
	wet.setup(lane.plan, rain.lamps)
	wet.film = 0.85                          # it has been raining since the evening
	wet.running = 0.7
	wet.filled = 0.45
	add_child(wet)
	wet.over(lane)
	steps.wet = wet
	fog.setup(rain.lamps, _air, far)
	add_child(fog)
	lane.dress.rain(0.75)
	tram_sound.line = lane.line
	add_child(tram_sound)
	lane.line.people = _on_the_rails
	if water > 0.0:
		flood = KvFlood.new()
		flood.setup(lane.plan, wet, far, lane)
		add_child(flood)
		flood.weather({"flood": water})
	folk.people = KvLanePeople.all()
	folk.ground = ground
	folk.level = func(p: Vector3) -> float: return lane.plan.level(p.x, p.z)
	add_child(folk)
	lane.passers.folk = folk
	lane.passers.others = _strangers_too
	lane.passers.ground = ground
	lane.passers.sky(_air, _moon)
	lane.passers.on = true
	far.struck.connect(lane.passers.thunder)
	walker.position = START
	add_child(walker)
	walker.ways = KvWays.of(lane.plan)
	walker.place(START, -PI / 2)
	case.lane = lane
	case.folk = folk
	case.walker = walker
	add_child(case)
	heard.eye = walker.eye
	case.layer.add_child(heard)
	add_child(sound)
	steps.walker = walker
	steps.folk = folk
	lane.passers.stepped.connect(steps._step)
	steps.lane = lane
	steps.sound = sound
	steps.heard = heard
	add_child(steps)
	patter.lane = lane
	patter.sound = sound
	patter.walker = walker
	add_child(patter)
	offers.night = self
	add_child(offers)
	corner.lane = lane
	corner.walker = walker
	corner.say = case.say
	corner.used.connect(func(at: Vector3, sits: bool) -> void:
		if link:
			link.corner(at, sits))
	add_child(corner)
	chase.night = self
	add_child(chase)
	edge.night = self
	add_child(edge)
	signs.night = self
	add_child(signs)
	case.robbed.connect(func() -> void: chase.soon = 5.0)
	walker.options = func() -> Array:
		if home.is_on():
			return home.options()
		var o := case.options()
		return o + corner.options() + fire.options() + sleeper.options() + board.options() + ring.options() + ticks.options() + dev.options() + signs.options() if case.page == null and not case.away else o
	walker.needs.coat = COAT
	walker.air = AIR
	walker.needs.blacked_out.connect(_faint)
	moment.folk = folk
	moment.walker = walker
	moment.sound = sound
	moment.ground = ground
	moment.street = lane.plan.street
	moment.ended.connect(func() -> void:
		had_317 = true
		if case.book.state == "open" or not home.can():        # else she says it at home, beside the clock
			case.say.line("Meera", tr("It moved one minute. … Sleep."), true, ["clocks", "moon"])
		if case.book.state != "open":
			_sleep())
	case.finished.connect(func() -> void:
		if had_317:
			_sleep()
		elif not moment.on:
			minute = THREE_17
			chase.stop("stopped")
			moment.start())
	add_child(moment)
	past.room = lane.room
	if lane.room:
		lane.room.feet = func() -> Array: return [walker.body.global_position]
	past.walker = walker
	past.folk = folk
	past.sound = sound
	past.ground = ground
	past.air = _air
	past.moon = _moon
	past.layer = case.layer
	add_child(past)
	case.watch_held.connect(past.start)
	past.ended.connect(case.came_back)
	past.ended.connect(func(saw: bool) -> void:
		if saw:
			doorway.start())
	for k in ["room", "walker", "folk", "sound", "ground", "air", "moon", "layer"]:
		reveal.set(k, past.get(k))
	reveal.night = self
	add_child(reveal)
	case.film = reveal.play
	doorway.night = self
	add_child(doorway)
	escape.night = self
	add_child(escape)
	fire.night = self
	add_child(fire)
	sleeper.night = self
	add_child(sleeper)
	board.night = self
	add_child(board)
	ring.night = self
	add_child(ring)
	ticks.night = self
	add_child(ticks)
	shut.night = self
	add_child(shut)
	case.closing = shut.play
	home.night = self
	add_child(home)
	dev.night = self
	add_child(dev)
	calls.night = self
	add_child(calls)
	wake.night = self
	case.layer.add_child(wake)
	case.layer.move_child(wake, 0)           # words are read above the dark
	guide.night = self
	case.layer.add_child(guide)
	if NetService.status == NetService.Status.CONNECTED and not NetService.is_server:
		share()
	elif KvWake.wanted:
		wake.begin()
	EventBus.back_requested.connect(func() -> void: case.close_page() if case.page else get_tree().change_scene_to_file.call_deferred("res://game/kv/home/kv_fireside.tscn"))


## From now on this night is shared with everybody on the server.
func share() -> void:
	link = KvLink.new()
	link.walker = walker
	moment.shared = true
	moment.since = link.since_317
	lane.line.body.collision_layer = 0       # the server knows no tram yet: nobody is pushed by one here
	link.ground = ground
	link.joined.connect(func() -> void:
		minute = link.minute
		had_317 = minute >= THREE_17 and not _in_317()        # whoever comes in the middle of it stands still too
		walker.look.become(KvOther.who_is(link.seat))
		walker.look.put_on(KvOther.coat_of(link.seat))
		case.share(link))
	link.new_night.connect(func() -> void:
		had_317 = false
		minute = link.minute
		chase.new_night()
		edge.new_night()
		doorway.new_night()
		escape.new_night()
		fire.new_night()
		sleeper.new_night()
		board.new_night()
		ring.new_night()
		ticks.new_night())
	link.cut.connect(func() -> void: case.say.line("", tr("The line is gone. You are alone."), true, ["no_line"]))
	link.fainted.connect(func() -> void:
		chase.stop("stopped")
		dark(1.0, func() -> void: pass))
	link.came.connect(func(o: KvOther) -> void: steps.listen("player%d" % o.seat, o.look, o.limbs))
	add_child(link)


## The watch or the last picture shows another night just now.
func in_past() -> bool:
	return past.on or reveal.on


func _in_317() -> bool:
	var s := link.since_317()
	return s >= 0.0 and s < KvMoment.LONG


func _physics_process(dt: float) -> void:
	if link and link.on:
		minute = link.minute
		link.visible = not in_past()
		folk.max_near = maxi(KvFolk.MAX_NEAR - link.here().size(), 3)
		if not had_317 and _in_317() and not moment.on:
			chase.stop("stopped")
			moment.start()
	elif not moment.on and not in_past() and not shut.on and not wake.is_on():        # that minute isn't on anybody's clock
		var was := minute
		minute = minf(minute + dt / 60.0 * speed * (KvCorner.FAST if corner.sitting != "" else 1.0), 40.0)
		if not had_317 and was < THREE_17 and minute >= THREE_17:
			chase.stop("stopped")
			moment.start()
	folk.minute = minute
	lane.line.minute = minute
	lane.line.still = moment.on or in_past()


func _process(dt: float) -> void:
	walker.eye.indoors = home.is_on() or doorway.in_room()
	offers.on = corner.sitting == "" and not fire.sitting and chase.state == "" and not edge.on and not wake.is_on() and not doorway.on and not escape.is_on() and not home.is_on() and not shut.on
	var place := walker.surroundings()
	sound.roof = place.roof
	sound.walls = place.walls
	if absf(sound.rain - _wet) > 0.02:
		_wet = move_toward(_wet, sound.rain, dt * (0.2 if sound.rain > _wet else 0.02))      # stone dries slowly
		lane.dress.rain(0.75 * _wet)
	far.visible = not in_past()
	rain.visible = not in_past()
	fog.visible = not in_past()
	var w := {"rain": 0.7 * sound.rain, "wind": 2.0, "wind_dir": 75.0, "fog": KvFog.NIGHT_M, "quiet_minute": moment.on}
	wet.weather(w)
	fog.weather(w)
	if flood:
		flood.visible = not in_past() and flood.was > KvFlood.DRY
		flood.weather({"wind": w.wind})
	rain.weather(w)
	KvBody.wind = Vector3(sin(deg_to_rad(75.0)), 0, -cos(deg_to_rad(75.0))) * (0.8 + 0.8 * sound.rain)      # between houses little of the wind is left
	KvBody.rain = 0.9 * sound.rain
	KvBody.still = moment.on
	_stand_in_light()
	_passers(dt)
	folk.update(dt, shut._cam.global_position if shut.on else walker.eye.global_position, walker.body.global_position, walker.needs.wet / 100.0)


## You and the people nearest to you stand dark in the wet ground's light.
func _stand_in_light() -> void:
	var eye := walker.eye.global_position
	var feet := folk.bodies.values().filter(func(b: Node3D) -> bool: return b.is_inside_tree() and b.visible).map(func(b: Node3D) -> Vector3: return b.global_position) + lane.passers.feet()
	feet.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(eye) < b.distance_squared_to(eye))
	wet.people([walker.body.global_position] + feet.slice(0, 5))


## Strangers in the lane (K-26). They aren't in the past, and not before the stall while it closes.
func _passers(dt: float) -> void:
	var p := lane.passers
	p.visible = not in_past()
	if in_past():
		return
	p.wet = sound.rain
	p.clear = shut._sill.x if shut.on else INF
	p.update(dt, minute, shut._cam.global_position if shut.on else walker.eye.global_position, walker.body.global_position, moment.on)


## Whom the strangers walk round, besides you and the neighbours.
func _strangers_too() -> Array:
	var out := []
	for r in chase.runners:
		out.append(r.body.global_position)
	if dev.figure and dev.state != "":
		out.append(dev.figure.global_position)
	if link:
		for o: Node3D in link.here():
			out.append(o.global_position)
	return out


## The case is over and 3:17 has been: home, a lamp, and the bed when you want it (KvHome).
func _sleep() -> void:
	if home.can():
		home.begin()
	else:
		new_night()


## Black for a moment, then your room again, a new night, a new question.
func new_night() -> void:
	var dark := ColorRect.new()
	dark.color = Color(0, 0, 0, 0)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	case.layer.add_child(dark)
	walker.screen.enabled = false
	var t := create_tween()
	t.tween_interval(0.4 if home.is_on() else 3.0)
	t.tween_property(dark, "color:a", 1.0, 1.2)
	t.tween_callback(func() -> void:
		if link == null:
			minute = 0.0
			had_317 = false
			chase.new_night()
			edge.new_night()
			doorway.new_night()
			escape.new_night()
			fire.new_night()
			sleeper.new_night()
			board.new_night()
			ring.new_night()
			ticks.new_night()
			home.new_night()
			dev.new_night()
			calls.new_night()
			shut.new_night()
		offers.director.start_night(randi())
		lane.passers.new_night(randi())
		var bed := corner.next_night()
		if bed.is_empty():
			_put(START, -PI / 2)
		else:
			_put(bed.at + Vector3(0, 0.03, 0), atan2(-bed.out.x, -bed.out.z))
		case.start(true)
		corner.woke())
	t.tween_property(dark, "color:a", 0.0, 1.2)
	t.tween_callback(func() -> void:
		walker.screen.enabled = true
		dark.queue_free())


## Too cold for too long: dark, then the nearest dry place. Nothing is lost.
func _faint() -> void:
	if link and link.on:
		return                               # the server knows when, and where you wake
	chase.stop("stopped")
	dark(1.0, func() -> void:
		walker.needs.wake_up()
		_put(corner.nearest(walker.body.global_position, START) + Vector3(0, 0.03, 0), -PI / 2))


func _put(at: Vector3, yaw: float) -> void:
	walker.place(at, yaw)
	if link:
		link.wake(at, yaw)


## Black for a moment, and `then` happens while nobody sees it.
func dark(seconds: float, then: Callable) -> void:
	var r := ColorRect.new()
	r.color = Color(0, 0, 0, 0)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	case.layer.add_child(r)
	walker.screen.enabled = false
	var t := create_tween()
	t.tween_property(r, "color:a", 1.0, seconds)
	t.tween_callback(then)
	t.tween_property(r, "color:a", 0.0, seconds * 1.5)
	t.tween_callback(func() -> void:
		walker.screen.enabled = true
		r.queue_free())


## A wet night: a little cold light from the clouds, warm lamps, haze that hides the far end. K-15 and K-16 replace it.
func _sky() -> Node3D:
	var all := Node3D.new()
	var we := WorldEnvironment.new()
	_air = night_air()
	we.environment = _air
	all.add_child(we)
	_moon = night_moon()
	all.add_child(_moon)
	return all


static func night_air() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.030, 0.045, 0.062)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.56, 0.72)
	e.ambient_light_energy = 0.36                  # lamps make the light; this only keeps the dark readable on a phone
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.25
	e.fog_enabled = true
	e.fog_light_color = Color(0.075, 0.10, 0.125)
	e.fog_density = 0.018
	return e


## How far the moon throws shadows. Two parts draw much of what is near twice, and the farthest 15 m a third of the picture:
## that's for strong phones.
static func _moon_reach(moon: DirectionalLight3D) -> void:
	var strong: bool = Graphics.tier >= 2
	moon.directional_shadow_max_distance = 45.0 if strong else 30.0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if strong else DirectionalLight3D.SHADOW_ORTHOGONAL


static func night_moon() -> DirectionalLight3D:
	var moon := DirectionalLight3D.new()
	moon.rotation = Vector3(-1.05, 0.65, 0)
	moon.light_color = Color(0.58, 0.72, 1.0)
	moon.light_energy = 0.32
	moon.shadow_enabled = true
	_moon_reach(moon)
	Graphics.tier_changed.connect(func(_t: int) -> void:
		if is_instance_valid(moon):
			_moon_reach(moon))
	KvShade.wanted = true
	return moon


## Who could stand before the tram.
func _on_the_rails() -> Array:
	var out := [walker.body.global_position]
	for b: Node3D in folk.bodies.values():
		if b.is_inside_tree() and b.visible and b.global_position.x > 118.0:
			out.append(b.global_position)
	return out


## The floor below a point, for people who follow a timetable.
func ground(p: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.9, p + Vector3.DOWN * 3.0, 1 << (KvWalker.FEET_LAYER - 1))
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return {} if r.is_empty() else {"y": r.position.y, "n": r.normal}
