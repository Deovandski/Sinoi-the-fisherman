extends Node
## Back goes back inside the game (issue #108): run with the autoloads on,
##   godot --headless --path game res://tests/back_nav.tscn
## and look for BACK OK. Each case opens a screen, presses back (BackNav) and
## checks where it ends up. The save is a fresh one, never written.

var _failures := 0


func _ready() -> void:
	await get_tree().process_frame   # the root is still adding this scene
	var save := get_node("/root/SaveManager")
	save.save_path = "user://back_nav_save.json"
	save.data = save.default_data()
	save.data.play.intro_seen = true
	var back := get_node("/root/BackNav")
	var cases := [
		["support", "main", "screen"],
		["ai_info", "main", "screen"],
		["ai_disclosure", "ai_info", "screen"],
		["debug", "main", "screen"],
		["sounds", "debug", "screen"],
		["fish_test", "debug", "screen"],
		["play_map", "main", "screen"],
		["shark", "play_map", "screen"],
		["embassy", "play_map", "screen"],
		["market", "play_map", "screen"],
		["inn", "play_map", "screen"],
		["itanema", "itanema", "screen"],   # back skips to the warning first (issue #152)
		["journal", "debug", "screen"],
		["sinoi", "play_map", "screen"],
		["calendar", "play_map", "screen"],
		["roundie", "play_map", "screen"],
		["intro", "play_map", "screen"],
		["main", "main", "leave"],
		["game_over", "game_over", "none"],
	]
	for c in cases:
		await _open("res://scenes/%s.tscn" % c[0])
		var did: String = back.go_back()
		for i in 6:
			await get_tree().process_frame
		var now := get_tree().current_scene.scene_file_path.get_file().get_basename()
		_check(did == c[2] and now == c[1], "%s: back -> %s (%s), wanted %s (%s)" % [c[0], now, did, c[1], c[2]])
	# A panel closes first, and the screen stays.
	await _open("res://scenes/main.tscn")
	var panel := SettingsPanel.show_for(get_tree().current_scene)
	await get_tree().process_frame
	var did: String = back.go_back()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(did == "panel" and not is_instance_valid(panel) and get_tree().current_scene.scene_file_path.ends_with("main.tscn"), "the Settings panel closes first")
	MoneyInfo.show_for(get_tree().current_scene, 120)
	await get_tree().process_frame
	_check(back.go_back() == "panel", "the money panel closes first")
	if _failures == 0:
		print("BACK OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _open(path: String) -> void:
	var cur := get_tree().current_scene
	if cur != null and cur != self and is_instance_valid(cur):
		cur.queue_free()
	var n: Node = load(path).instantiate()
	get_tree().root.add_child(n)
	get_tree().current_scene = n
	for i in 8:
		await get_tree().process_frame


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", label)
