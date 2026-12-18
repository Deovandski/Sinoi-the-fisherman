@tool
extends EditorExportPlugin
## The game's Android plugin (issue #215) in Android Gradle builds: the phone's
## share sheet for the game's link and the Journal's photos (ShareLink calls the
## `SinoiShare` singleton). The AAR is built from android/sinoi-share/ by
## `python3 tools/android_build.py`, which also installs Godot's build template.
## Without the AAR the app is built without it, and ShareLink saves pictures
## and copies links instead.

const AAR := "sinoi_share/bin/sinoi-share.aar"   # under res://addons/, as Godot wants it


func _get_name() -> String:
	return "SinoiShare"


func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformAndroid


func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	if FileAccess.file_exists("res://addons/" + AAR):
		return PackedStringArray([AAR])
	push_warning("SinoiShare: res://addons/%s is missing, so the Android app shares by saving and copying. Run python3 tools/android_build.py." % AAR)
	return PackedStringArray()
