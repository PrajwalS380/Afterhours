class_name JobClientMatch
extends ClientMatch
## The phone's side of an online Glass Towers job (DR-016, D-1052). Same prediction and puppets as ClientMatch;
## the world is the bank block, and the job's state (stage, hack / charge / drill, alarm, bags) arrives as a
## "job" event 4 times a second into a JobRules mirror that is never stepped here. Guards, police and rivals are
## bodies the server keeps parked until they come into play, so the body list never changes.

signal job_changed

var glass: GlassTowersMap
var job: JobRules                        ## a mirror for the HUD (JobScene.status_line); the server owns the real one
var kinds: Array = []                    ## seat → "crew" | "guard" | "police" | "rival"
var crew_bodies: Array[PlayerBody] = []


func _on_event(peer: int, ev: Dictionary) -> void:
	if str(ev.get("type", "")) == "job":
		if joined_ok:
			apply_job_state(ev)
		return
	super(peer, ev)


func _on_join(ev: Dictionary) -> void:
	if joined_ok:
		return   # a reconnect: keep the world we already have
	seat = int(ev.seat)
	match_seed = int(ev.get("seed", 0))
	mode = "job"
	glass = GlassTowersMap.new()
	add_child(glass)
	glass.build(false, with_environment)   # no navigation on phones: nobody here is a bot
	throwables.visual_only = true
	add_child(throwables)
	if with_environment:
		glass.palette.night_environment()
	var names: Array = ev.get("names", [])
	var avatars: Array = ev.get("avatars", [])
	var teams: Array = ev.get("teams", [])
	kinds = ev.get("kinds", [])
	for i in names.size():
		var b: PlayerBody = PlayerScene.instantiate()
		if i < avatars.size() and typeof(avatars[i]) == TYPE_STRING and avatars[i] != "":
			b.avatar_code = AvatarRecipe.from_code(avatars[i]).to_code()
		b.display_name = "You" if i == seat else str(names[i])
		b.team = int(teams[i]) if i < teams.size() else JobConfig.HOSTILE_TEAM
		b.shooter_id = i + 1
		b.authority = false
		b.puppet = i != seat
		add_child(b)
		b.global_position = glass.zones.start + Vector3(i * 2.0 - 3.0, 0, 0)
		var kind := str(kinds[i]) if i < kinds.size() else "guard"
		b.set_visor_color(JobMatch.COLORS.get(kind, JobMatch.COLORS.guard))
		if kind == "crew":
			crew_bodies.append(b)
		bodies.append(b)
	me = bodies[seat]
	me.give_weapon(load("res://game/data/weapons/kestrel_ar.tres"))
	job = JobRules.new()
	add_child(job)
	job.set_physics_process(false)   # after add_child: ready would switch it back on
	job.map = glass
	job.crew = crew_bodies
	job.approach = str(ev.get("approach", "quiet")) if JobConfig.APPROACHES.has(str(ev.get("approach", ""))) else "quiet"
	job.running = true
	apply_job_state(ev)
	_render_tick = float(ev.get("tick", 0))
	joined_ok = true
	joined.emit()


## The server's job state onto the mirror. Seats outside the body list and odd values are ignored.
func apply_job_state(ev: Dictionary) -> void:
	job.stage_index = clampi(int(ev.get("stage", 0)), 0, job.stages.size())
	job.time = float(ev.get("time", job.time))
	job.hack.progress = float(ev.get("hack", 0.0))
	job.hack.paused = float(ev.get("paused", 0.0))
	job.charge.fuse = float(ev.get("fuse", -1.0))
	job.charge.plant = float(ev.get("plant", 0.0))
	job.drill.progress = float(ev.get("drill", 0.0))
	job.drill.running = ev.get("drilling", false) == true
	job.drill.jams = int(ev.get("jams", 0))
	job.alarm = str(ev.get("alarm", "silent"))
	job.police_due = float(ev.get("police_due", INF))
	job.bags_in_vault = int(ev.get("vault", 0))
	job.secured = int(ev.get("secured", 0))
	job.hijacked = int(ev.get("hijacked", 0))
	job.carried.clear()
	var carried: Variant = ev.get("carried", {})
	if carried is Dictionary:
		for k in carried:
			var i := int(k)
			if i >= 0 and i < bodies.size():
				job.carried[bodies[i]] = clampi(int(carried[k]), 0, JobConfig.MAX_CARRY)
	job.dropped.clear()
	for d in ev.get("dropped", []):
		if d is Array and d.size() == 2 and d[0] is Vector3:
			job.dropped.append({"pos": d[0], "count": int(d[1])})
	for id in ev.get("doors", []):
		if glass.doors.has(str(id)) and not glass.is_open(str(id)):
			glass.open_door(str(id))
	if me:
		# Same slow as the server (AC5), so prediction doesn't fight the server's position.
		me.carry_slow = JobConfig.BAG_SLOW * int(job.carried.get(me, 0))
	job_changed.emit()


func _apply_match_state(_snap: Dictionary) -> void:
	pass   # no LAST CALL clock, cuts or seats in a job: everything comes in the "job" event


func match_id() -> String:
	return "job-%d-%s" % [match_seed, NetService.match_token().substr(0, 8)]
