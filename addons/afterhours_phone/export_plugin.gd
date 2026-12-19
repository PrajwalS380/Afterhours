@tool
extends EditorExportPlugin
## Adds the AfterhoursPhone AAR (built by tools/android/build_plugin.sh) to Android exports that use the gradle
## build: the release AAB and, since D-1277, the dev APK. It holds AfterhoursPhone (reminders), AfterhoursFace
## (avatar video), AfterhoursGoogleSignIn and AfterhoursPush. An export without the gradle build gets no plugin: the game then
## finds no singletons and hides those features.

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


## Libraries AfterhoursGoogleSignIn (Credential Manager + Google ID) and AfterhoursPush (Firebase Messaging) need. Gradle fetches them from
## Google's Maven during the export. Keep these versions the same as LIBS in tools/android/build_plugin.sh.
const DEPENDENCIES := [
	"androidx.credentials:credentials:1.3.0",
	"androidx.credentials:credentials-play-services-auth:1.3.0",
	"com.google.android.libraries.identity.googleid:googleid:1.1.1",
	"com.google.firebase:firebase-messaging:24.1.0",   # AfterhoursPush (D-1279)
]


func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	if not bool(get_option("gradle_build/use_gradle_build")):
		return PackedStringArray()
	return PackedStringArray(DEPENDENCIES)
