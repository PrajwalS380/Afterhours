class_name AccusationCard
extends RefCounted
## The crew's open accusation as a card (DR-066, D-1122/D-1123), shown at the planning table and on the counter-intel
## screen. Voters see GUILTY / NOT GUILTY; the accused can answer once; anyone can close it when the vote is done.
## `host` has vote(v), statement(text) and close_vote().


## The headline (also used by tests).
static func headline(a: Dictionary) -> String:
	var who := str(a.get("accused", {}).get("username", "")) if a.get("accused") is Dictionary else ""
	if bool(a.get("i_am_accused", false)):
		return UiKit.t("Your crew is voting on whether you leaked.")
	return UiKit.t("Accused of leaking: %s") % who


static func build(host: Object, a: Dictionary) -> Control:
	var card := UiKit.card()
	card.name = "Accusation"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(_wrap(UiKit.label(headline(a), 20, UiKit.WARN)))
	col.add_child(UiKit.label(UiKit.t("Evidence: %d · voted %d of %d · two-thirds needed") % [(a.get("evidence", []) as Array).size(),
		int(a.get("voted", 0)), int(a.get("eligible", 0))], 16, UiKit.MUTED))
	if str(a.get("statement", "")) != "":
		col.add_child(_wrap(UiKit.label(UiKit.t("Their statement: \"%s\"") % str(a.statement), 17, UiKit.TEXT)))
	if bool(a.get("i_am_accused", false)) and str(a.get("statement", "")) == "":
		var say := LineEdit.new()
		say.name = "Statement"
		say.max_length = 280
		say.placeholder_text = UiKit.t("Your side, before the vote ends")
		say.custom_minimum_size = Vector2(0, 56)
		col.add_child(say)
		var send := UiKit.button(UiKit.t("Say it"), 18, func() -> void: await host.statement(say.text))
		send.name = "SendStatement"
		col.add_child(send)
	if bool(a.get("can_vote", false)):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		for v in [["guilty", "Guilty"], ["not_guilty", "Not guilty"]]:
			var b := UiKit.button(("● " if str(a.get("my_vote", "")) == v[0] else "") + UiKit.t(v[1]), 19, func() -> void: await host.vote(str(v[0])))
			b.name = "Vote_" + str(v[0])
			row.add_child(b)
		col.add_child(row)
	var close := UiKit.button(UiKit.t("Close the vote"), 17, func() -> void: await host.close_vote())
	close.name = "CloseVote"
	col.add_child(close)
	return card


static func _wrap(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
