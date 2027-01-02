extends "res://tests/test_case.gd"
## ENet's brake is off on both sides of a line: no phone is without pictures because one answer came late (LB-4).


func _line() -> Array:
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
	return [host, phone, here, there]


func test_neither_side_throws_our_packets_away() -> void:
	var l := _line()
	var host: ENetConnection = l[0]
	var phone: ENetConnection = l[1]
	var here: ENetPacketPeer = l[2]
	var there: ENetPacketPeer = l[3]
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


## A phone that builds the night answers seconds late. Afterwards the server has to learn again how quick the line is, or a lost
## message waits that long too (LB-6).
func test_a_line_is_quick_again_after_a_pause() -> void:
	var l := _line()
	var here: ENetPacketPeer = l[2]
	if here == null:
		return
	var wrong := func() -> bool: return NetService.wrong_guess(here.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME), here.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME_VARIANCE))
	var go := func(ms: int, phone_too: bool) -> void:
		var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < ms:
			l[0].service(2)
			if phone_too:
				l[1].service(2)
	here.send(0, PackedByteArray([1]), ENetPacketPeer.FLAG_RELIABLE)
	go.call(1500, false)
	go.call(150, true)
	assert_true(wrong.call(), "ENet takes it for a slow line now")
	go.call(600, true)
	assert_true(wrong.call(), "and doesn't get over it by itself")
	for i in 30:
		here.ping()
		go.call(20, true)
	assert_true(not wrong.call(), "after a few pings it knows better: %d ± %d ms" % [here.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME), here.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME_VARIANCE)])
	l[0].destroy()
	l[1].destroy()
