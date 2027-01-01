extends "res://game/autoload/net_service.gd"
## One of many lines in one process (LB-4). Everything is the game's own NetService: the encryption, the hello, the packets.
## Each stands under a root of its own, so the server takes each for a phone.

var in_b := 0                             ## bytes on the wire, with the 28 of every packet's head
var out_b := 0
var in_p := 0                             ## packets
var out_p := 0


func _process(dt: float) -> void:
	count()
	super(dt)


func count() -> void:
	var p := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if p == null or p.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED or p.host == null:
		return
	var h := p.host
	var i := int(h.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_PACKETS))
	var o := int(h.pop_statistic(ENetConnection.HOST_TOTAL_SENT_PACKETS))
	in_p += i
	out_p += o
	in_b += int(h.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA)) + i * DataMeter.UDP_IP_OVERHEAD
	out_b += int(h.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)) + o * DataMeter.UDP_IP_OVERHEAD


## Gone without a word, as in a tunnel: the server isn't told.
func vanish() -> void:
	count()
	_ping_timer.stop()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
