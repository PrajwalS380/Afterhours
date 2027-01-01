class_name KvBrain
extends Node
## The island server's line to the brain (Nakama), which makes the cases and alone knows their answers. Settings come from
## the server's environment, as for matches: NAKAMA_URL, NAKAMA_HTTP_KEY, SERVER_ID, GAME_SERVER_PUBLIC_HOST, GAME_REGION.
## The key is never printed. Once a second it tells the brain that this island is here and how many are on it.

const WAIT_S := 5.0
const EVERY_S := 1.0

var url := ""
var key := ""
var id := ""
var host := ""
var region := ""
var port := 0
var state := "night"                      ## what kind of place this is: "night" (walking together) or "survive"
var island: Node                          ## set: it checks in; here() says how many are on it
var _next := 0.0
var _busy := false


static func from_environment() -> KvBrain:
	var b := KvBrain.new()
	b.url = OS.get_environment("NAKAMA_URL").trim_suffix("/")
	b.key = OS.get_environment("NAKAMA_HTTP_KEY")
	b.id = OS.get_environment("SERVER_ID")
	b.host = OS.get_environment("GAME_SERVER_PUBLIC_HOST")
	b.region = OS.get_environment("GAME_REGION")
	return b


func active() -> bool:
	return url != "" and key != ""


func _process(dt: float) -> void:
	_next -= dt
	if _next > 0.0 or _busy or island == null or id == "" or not active():
		return
	_next = EVERY_S
	_busy = true
	var r := await ask("server_heartbeat", {"id": id, "host": host, "port": port, "state": state, "players": island.here(), "cert": NetService.server_cert_pem, "region": region})
	_busy = false
	if state == "survive" and not r.has("lost") and not r.has("error"):
		island.closing = r.get("closing") == true
	var token := str(r.get("token", ""))
	if token != "" and token != NetService.match_token():
		NetService.set_match_token(token)
		print("ISLAND is open")


## The reply; {"lost": true} when nobody answered, {"error": words} when the brain said no.
func ask(what: String, payload: Dictionary) -> Dictionary:
	for again in 2:                            # every call may come twice: the brain gives the same answer
		var http := HTTPRequest.new()
		http.timeout = WAIT_S
		add_child(http)
		var r := []
		if http.request("%s/v2/rpc/%s?http_key=%s&unwrap" % [url, what, key.uri_encode()], ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(payload)) == OK:
			r = await http.request_completed
		http.queue_free()
		if r.is_empty() or r[0] != HTTPRequest.RESULT_SUCCESS or r[1] >= 500 and r[1] != 501:
			if what == "kv_case_accuse":         # the exception: a second one could cost a second try
				break
			continue
		var d: Variant = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
		if r[1] == 200 and d is Dictionary:
			return d
		return {"error": str(d.get("message", "")).left(120) if d is Dictionary else ""}
	return {"lost": true}
