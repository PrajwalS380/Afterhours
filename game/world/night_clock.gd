class_name NightClock
extends RefCounted
## The city's night clock on the phone (DR-049, D-1080). The time comes only from the server (AC1): each night_state
## reply carries the server's `now`; we keep the difference to this phone's own steady timer (not its wall clock,
## which may be wrong) and count from there. Half the round trip is added, so two phones agree to well under 1 s.
## A city night is 8 city hours (20:00 → 04:00) over the real night length the server sends (about 2 hours, D-201).

signal phase_changed(id: String)
signal midnight_reached(night: int)
signal dawn(night: int)

const CITY_MINUTES := 480

## The clock the menu last synced. It keeps counting from the server time after the menu closes, so World scenes
## (PhaseLook) can follow the night without asking the server themselves.
static var current: NightClock
const PHASE_NAMES := {"dusk": "Dusk", "night": "Working night", "midnight": "Midnight", "late": "Peak hours",
	"last_run": "The Last Run", "dawn": "Dawn"}

var state: Dictionary = {}
var phase_id := ""
var _offset_ms := 0.0          # server time − local steady time
var _synced := false
var _rang_for := -1            # the night whose midnight already rang (AC4: once)
var _dawn_for := -1


func synced() -> bool:
	return _synced


## A night_state reply arrived. `sent_ms`/`got_ms` = Time.get_ticks_msec() around the call.
func apply_state(d: Dictionary, sent_ms: int, got_ms: int) -> void:
	if not d.has("now") or not d.has("starts_at") or not d.has("ends_at"):
		return
	var old_night := int(state.get("night", -1))
	state = d.duplicate(true)
	_offset_ms = float(d.now) - (sent_ms + got_ms) / 2.0
	_synced = true
	var p := str((d.get("phase", {}) as Dictionary).get("id", "")) if d.get("phase") is Dictionary else ""
	if old_night != int(d.get("night", -1)):
		_rang_for = int(d.night) if server_now(got_ms) >= float((d.get("midnight", {}) as Dictionary).get("at", INF)) else -1
	if p != phase_id:
		phase_id = p
		phase_changed.emit(p)


func server_now(local_ms: int) -> float:
	return local_ms + _offset_ms


## Minutes since 20:00 city time (0 … 480).
func city_minutes(local_ms: int) -> float:
	if not _synced:
		return 0.0
	var span := maxf(1.0, float(state.ends_at) - float(state.starts_at))
	return clampf((server_now(local_ms) - float(state.starts_at)) / span * CITY_MINUTES, 0.0, CITY_MINUTES)


## Minutes since 20:00 city time at a server time (ms), e.g. when the weather changes.
func city_minutes_at(server_ms: float) -> float:
	if not _synced:
		return 0.0
	var span := maxf(1.0, float(state.ends_at) - float(state.starts_at))
	return clampf((server_ms - float(state.starts_at)) / span * CITY_MINUTES, 0.0, CITY_MINUTES)


## 12-hour city time, like "11:42 PM".
static func city_text(minutes_since_8pm: float) -> String:
	var m := (20 * 60 + int(minutes_since_8pm)) % 1440
	var h := m / 60
	var h12 := h % 12
	return "%d:%02d %s" % [12 if h12 == 0 else h12, m % 60, "AM" if h < 12 else "PM"]


static func phase_name(id: String) -> String:
	match id:   # literal tr() calls so the names reach the translation files (UX-007)
		"dusk": return UiKit.t("Dusk")
		"night": return UiKit.t("Working night")
		"midnight": return UiKit.t("Midnight")
		"late": return UiKit.t("Peak hours")
		"last_run": return UiKit.t("The Last Run")
		"dawn": return UiKit.t("Dawn")
	return id.capitalize()


## AC6: the multipliers exactly as the server's phase table has them (only the ones that change anything).
static func multipliers_text(phase: Dictionary) -> String:
	var parts: Array[String] = []
	if phase.has("reward") and float(phase.reward) != 1.0:
		parts.append(UiKit.t("×%s rewards") % _num(float(phase.reward)))
	if phase.has("heat") and float(phase.heat) != 1.0:
		parts.append(UiKit.t("×%s Heat") % _num(float(phase.heat)))
	if phase.has("police") and float(phase.police) != 1.0:
		parts.append(UiKit.t("×%s police") % _num(float(phase.police)))
	return " · ".join(parts)


static func _num(x: float) -> String:
	var s := "%.2f" % x
	while s.ends_with("0"):
		s = s.left(-1)
	return s.trim_suffix(".")


## "Midnight event in 18 min" / "Peak hours in 4 min" / "Dawn in 1 min". Real minutes (that's what players plan with).
func countdown_text(local_ms: int) -> String:
	if not _synced or not state.get("next") is Dictionary:
		return ""
	var nxt: Dictionary = state.next
	var mins := maxi(1, ceili((float(nxt.get("at", 0)) - server_now(local_ms)) / 60000.0))
	var what := UiKit.t("Midnight event") if str(nxt.get("id", "")) == "midnight" else phase_name(str(nxt.get("id", "")))
	return UiKit.t("%s in %d min") % [what, mins]


## "11:42 PM · Working night".
func headline(local_ms: int) -> String:
	if not _synced:
		return ""
	return "%s · %s" % [city_text(city_minutes(local_ms)), phase_name(phase_id)]


## Call often (the widget does every frame). Moves to the next phase when its time comes (the caller then asks the
## server again for the new multipliers), rings midnight once per night, and says when dawn comes.
## Returns true when the server should be asked again.
func tick(local_ms: int) -> bool:
	if not _synced:
		return false
	var now := server_now(local_ms)
	var night := int(state.get("night", 0))
	var refetch := false
	var mid := state.get("midnight", {}) as Dictionary if state.get("midnight") is Dictionary else {}
	if _rang_for != night and mid.has("at") and now >= float(mid.at):
		_rang_for = night
		midnight_reached.emit(night)
	var nxt := state.get("next", {}) as Dictionary if state.get("next") is Dictionary else {}
	if nxt.has("at") and now >= float(nxt.at) and phase_id != str(nxt.get("id", "")):
		phase_id = str(nxt.id)
		phase_changed.emit(phase_id)
		refetch = true
	if now >= float(state.ends_at) and _dawn_for != night:
		_dawn_for = night
		dawn.emit(night)
		refetch = true
	return refetch
