extends "res://tests/test_case.gd"
## ENet's brake is off on both sides of a line: no phone is without pictures because one answer came late (LB-4).


func test_neither_side_throws_our_packets_away() -> void:
	var host := ENetConnection.new()
	assert_eq(host.create_host_bound("127.0.0.1", 0, 1), OK)
	var phone := ENetConnection.new()
	assert_eq(phone.create_host(1), OK)
	var there := phone.connect_to_host("127.0.0.1", host.get_local_port())
	var here: ENetPacketPeer = null
	for i in 200:
		var e: Array = host.service(5)
		if e[0] == ENetConnection.EVENT_CONNECT:
			here = e[1]
		phone.service(5)
		if here and there.get_state() == ENetPacketPeer.STATE_CONNECTED:
			break
	assert_true(here != null, "connected")
	if here == null:
		return
	NetService.steady_throttle(here)          # the server says it, and the phone takes it over
	for i in 20:
		host.service(5)
		phone.service(5)
	for side: ENetPacketPeer in [here, there]:
		assert_eq(int(side.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE_DECELERATION)), 0)
		assert_eq(int(side.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE)), ENetPacketPeer.PACKET_THROTTLE_SCALE)
	host.destroy()
	phone.destroy()
