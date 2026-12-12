extends "res://tests/test_case.gd"
## PHN-010 (D-1189): the phone's name comes from one place, so the owner's choice (D-18) is a one-line change.


func test_one_name_everywhere() -> void:
	var name := PhoneKit.app_name()
	assert_eq(name, "Phone", "D-18 is Open: the neutral name until the owner confirms one")
	assert_eq(HideoutRoom.labels().phone, name)
	var p := PhoneKit.frame(PhoneKit.app_name())
	var labels: Array = (p.root as Node).find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(labels.has(name))
	(p.root as Node).free()
