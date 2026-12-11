@tool
extends EditorExportPlugin
## Adds the AfterhoursPhone AAR (built by tools/android/build_plugin.sh) to Android exports that use the gradle
## build (the release AAB). Debug APKs from CI use Godot's prebuilt template and get no plugin: there the game
## simply finds no "AfterhoursPhone" singleton and keeps the in-app check-in card only.

const AAR := "afterhours_phone/bin/afterhours-phone.aar"   ## relative to res://addons/, as Godot expects


func _get_name() -> String:
	return "AfterhoursPhone"


func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformAndroid


func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	if not bool(get_option("gradle_build/use_gradle_build")):
		return PackedStringArray()
	if not FileAccess.file_exists("res://addons/" + AAR):
		push_warning("AfterhoursPhone AAR missing: run tools/android/build_plugin.sh before exporting.")
		return PackedStringArray()
	return PackedStringArray([AAR])
