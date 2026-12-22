class_name RoyalBackdrop
extends SubViewportContainer
## The Royal Terrace behind a screen (D-1556): the title's entry sweep and the lobby, with your hero and your party
## standing on the medallion. Same calls as LobbyBackdrop (show_avatar, show_party, play_emote, person).

const ENTRY_S := 5.6

static var _kept: Array = []         ## the scenes' heavy resources, so title → lobby doesn't load them twice

var entry := false                   ## true: fly in from the sky (the title)
var terrace: RoyalTerrace
var person: HeroFigure
var party: PartyLineup
var _viewport: SubViewport
var _t := 0.0
var _code := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_DISABLED if Graphics.tier == Graphics.Tier.LOW else Viewport.MSAA_2X
	add_child(_viewport)
	terrace = RoyalTerrace.new()
	_viewport.add_child(terrace)
	for who: String in ["male", "female"]:
		if _kept.size() < 2:
			_kept.append(load(HeroFigure.DIR + who + ".glb"))
	show_avatar(str(Settings.get_value("profile", "avatar")))
	_t = 0.0 if entry and not Settings.reduced_motion() else ENTRY_S
	_frame()


func _process(delta: float) -> void:
	_t += minf(delta, 0.1)
	_frame()


## Where the camera is: the entry sweeps down past the arch's lantern and the fire to the hero; after that it breathes.
func _frame() -> void:
	var f := clampf(_t / ENTRY_S, 0.0, 1.0)
	f = 1.0 - pow(1.0 - f, 3.0)
	var end_at := Vector3(0.42, 1.12, 3.75) if entry else Vector3(0.16, 1.12, 4.45)
	var end_look := Vector3(-0.72, 1.2, 0.0) if entry else Vector3(0.1, 0.84, 0.0)
	var a := Vector3(-3.4, 4.1, 7.4).bezier_interpolate(Vector3(-3.0, 2.6, 6.0), Vector3(-0.6, 0.55, 5.4), end_at, f)
	var look := Vector3(1.6, 5.6, -8.0).lerp(end_look, smoothstep(0.0, 0.85, f))
	if not Settings.reduced_motion():
		a += Vector3(sin(_t * 0.21) * 0.07, sin(_t * 0.17) * 0.03, 0.0) * f
	terrace.place_camera(a, look, lerpf(48.0, 34.0, f))


func show_avatar(code: String) -> void:
	_code = code
	if person and is_instance_valid(person):
		person.queue_free()
	person = HeroFigure.new()
	person.who = str(Settings.get_value("profile", "hero"))
	person.wear(code)
	terrace.add_child(person)


## Hero button: the other hero steps in.
func switch_hero() -> void:
	Settings.set_value("profile", "hero", "female" if str(Settings.get_value("profile", "hero")) == "male" else "male")
	show_avatar(_code)


func show_party(members: Array, me: String) -> void:
	if party == null:
		party = PartyLineup.new()
		party.name = "Party"
		party.heroes = true
		party.spots = [Vector3(-0.98, 0.0, -0.55), Vector3(1.0, 0.0, -0.6), Vector3(-1.85, 0.0, -1.0)]
		terrace.add_child(party)
	party.show_members(members, me)


func play_emote(id: String) -> bool:
	return person != null and is_instance_valid(person) and Emotes.solo().has(id) and person.play_emote(id)
