extends Node
## Going to the background saves and mutes, coming back unmutes (issue #119).
## Run with the autoloads on:
##   godot --headless --path game res://tests/lifecycle.tscn
## and look for LIFECYCLE OK.

var _failures := 0


func _ready() -> void:
	await get_tree().process_frame
	var save := get_node("/root/SaveManager")
	save.save_path = "user://lifecycle_save.json"
	save.data = save.default_data()
	save.data.pearls = 4321
	if FileAccess.file_exists(save.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save.save_path))
	var life := get_node("/root/Lifecycle")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	await get_tree().process_frame
	var text := FileAccess.get_file_as_string(save.save_path)
	_check(text.contains("4321"), "paused: the game is saved")
	_check(AudioServer.is_bus_mute(0), "paused: the sound is muted")
	_check(int(life.background_count) == 1, "paused once")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)
	await get_tree().process_frame
	_check(not AudioServer.is_bus_mute(0), "resumed: the sound is back")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save.save_path))
	if _failures == 0:
		print("LIFECYCLE OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", label)
