class_name DataMeter
extends RefCounted
## Mobile data used (UX-008, D-1073). Counts what the game itself sends and receives: game-server traffic (ENet,
## plus ~28 bytes of IP/UDP header per packet) and backend calls (body sizes plus a rough header estimate).
## "This match" starts when the phone connects to a game server; the results screen shows it.
## Low-data mode (Settings → Low-data mode): nothing downloads by itself; anything big asks first (allow_download).

const UDP_IP_OVERHEAD := 28
const HTTP_OVERHEAD := 450        ## request + response headers, roughly (TLS records add a little more)

static var match_bytes := 0
static var session_bytes := 0
static var in_match := false


static func low_data() -> bool:
	return Settings.get_value("network", "low_data") == true


static func set_low_data(on: bool) -> void:
	Settings.set_value("network", "low_data", on)
	LiveOps.track("low_data", {"on": on})


static func begin_match() -> void:
	match_bytes = 0
	in_match = true


static func end_match() -> int:
	in_match = false
	return match_bytes


static func add(bytes: int) -> void:
	if bytes <= 0:
		return
	session_bytes += bytes
	if in_match:
		match_bytes += bytes


## Reads (and resets) the ENet counters of a client connection.
static func poll(host: ENetConnection) -> void:
	if host == null:
		return
	var data := host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA) + host.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA)
	var packets := host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_PACKETS) + host.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_PACKETS)
	add(int(data + packets * UDP_IP_OVERHEAD))


static func add_http(request_body: int, response_body: int) -> void:
	add(request_body + response_body + HTTP_OVERHEAD)


## "1.4 MB" / "820 KB".
static func pretty(bytes: int) -> String:
	if bytes >= 1024 * 1024:
		return "%.1f MB" % (bytes / 1048576.0)
	return "%d KB" % maxi(1, int(round(bytes / 1024.0)))


static func match_line(bytes: int) -> String:
	return UiKit.t("Mobile data used this match: %s") % pretty(bytes)


## Downloads (content packs, OPS-012) ask this first. "auto" = go ahead; "ask" = show the size and wait for a yes.
## Low-data mode: everything asks. Otherwise small things (under 5 MB) go ahead and big ones ask.
static func allow_download(bytes: int) -> String:
	if low_data() or bytes >= 5 * 1024 * 1024:
		return "ask"
	return "auto"


static func download_question(bytes: int) -> String:
	return UiKit.t("This needs a %s download. Download now?") % pretty(bytes)
