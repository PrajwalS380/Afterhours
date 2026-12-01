extends "res://tests/test_case.gd"
## Localization-ready UI (UX-007): Hindi file loaded, auto-translation of UI text, English fallback.


func test_hindi_is_registered_and_falls_back_to_english() -> void:
	var before := TranslationServer.get_locale()
	TranslationServer.set_locale("hi")
	assert_eq(tr("Store"), "स्टोर", "a translated string")
	assert_eq(tr("Moderator tools (team only)"), "Moderator tools (team only)", "untranslated → English")
	var b := UiKit.button("Party", 20)
	assert_eq(b.text, "पार्टी", "UI-kit buttons are built in the chosen language")
	b.free()
	var l := UiKit.label("Moderator tools (team only)", 18)
	assert_eq(l.text, "Moderator tools (team only)")
	l.free()
	TranslationServer.set_locale(before)
