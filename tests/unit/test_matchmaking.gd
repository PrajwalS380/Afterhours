extends "res://tests/test_case.gd"
## Matchmaking seats (T-38): partners from the same find_match sit together as one team.


func test_pairs_take_neighbouring_seats() -> void:
	# lobby arrival: solo, A, solo, A  → A pair first (seats 0,1), then the solos in order
	assert_eq(ServerMatch.seat_order(["", "aa", "", "aa"]), [1, 3, 0, 2])


func test_two_pairs_and_a_lonely_key() -> void:
	assert_eq(ServerMatch.seat_order(["b", "a", "c", "a", "b"]), [1, 3, 0, 4, 2], "c's partner never came: solo")


func test_all_solo_keeps_arrival_order() -> void:
	assert_eq(ServerMatch.seat_order(["", "", ""]), [0, 1, 2])
