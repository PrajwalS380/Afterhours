class_name NakamaSocket
extends Node
## Nakama's realtime socket (JSON format), only the parts voice calls need (PHN-004, D-1199): join and leave a
## server match, send and receive match data. Runs over the same address as the RPCs (wss:// behind Caddy).

signal joined(match_id: String)
signal data(op: int, bytes: PackedByteArray, sender_id: String)
signal failed(message: String)
signal closed

var ws := WebSocketPeer.new()
var match_id := ""
var _cid := 0
var _was_open := false
var _pending: Array = []                ## messages queued until the socket opens


## ws(s)://host/ws?… from the RPC base URL.
static func socket_url(base_url: String, token: String) -> String:
	var u := base_url.trim_suffix("/")
	u = ("wss://" + u.substr(8)) if u.begins_with("https://") else ("ws://" + u.substr(7) if u.begins_with("http://") else u)
	return u + "/ws?lang=en&status=false&format=json&token=" + token.uri_encode()


func open(base_url: String, token: String) -> int:
	ws.inbound_buffer_size = 1 << 18
	ws.outbound_buffer_size = 1 << 18
	return ws.connect_to_url(socket_url(base_url, token))


func join(id: String) -> void:
	match_id = id
	_send({"match_join": {"match_id": id}})


func leave() -> void:
	if match_id != "":
		_send({"match_leave": {"match_id": match_id}})
	match_id = ""


func send_data(op: int, bytes: PackedByteArray) -> void:
	if match_id == "":
		return
	_send({"match_data_send": {"match_id": match_id, "op_code": str(op), "data": Marshalls.raw_to_base64(bytes)}}, false)


func close() -> void:
	leave()
	ws.close()


func _send(msg: Dictionary, with_cid := true) -> void:
	if with_cid:
		_cid += 1
		msg["cid"] = str(_cid)
	var text := JSON.stringify(msg)
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(text)
	else:
		_pending.append(text)


func _process(_delta: float) -> void:
	ws.poll()
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not _was_open:
			_was_open = true
			for t in _pending:
				ws.send_text(t)
			_pending.clear()
		while ws.get_available_packet_count() > 0:
			handle(ws.get_packet().get_string_from_utf8())
	elif st == WebSocketPeer.STATE_CLOSED and _was_open:
		_was_open = false
		closed.emit()


## One message from the server (also called by tests).
func handle(text: String) -> void:
	var msg: Variant = JSON.parse_string(text)
	if not msg is Dictionary:
		return
	if msg.has("match"):
		joined.emit(str(msg.match.get("match_id", "")))
	elif msg.has("match_data"):
		var d: Dictionary = msg.match_data
		var who: Dictionary = d.get("presence", {}) if d.get("presence") is Dictionary else {}
		data.emit(int(str(d.get("op_code", "0"))), Marshalls.base64_to_raw(str(d.get("data", ""))), str(who.get("user_id", "")))
	elif msg.has("error"):
		failed.emit(str((msg.error as Dictionary).get("message", "error")) if msg.error is Dictionary else "error")
