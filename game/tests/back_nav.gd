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
		["debug", "main", "screen"],
		["sounds", "debug", "screen"],
		["fish_test", "debug", "screen"],
		["water_test", "debug", "screen"],   # Read the water, over and over (issue #1068)
		["scenery_test", "debug", "screen"],   # Background & Day/Night Cycle (issue #824)
		["play_map", "main", "screen"],
		["shark", "play_map", "screen"],
		["style_shop", "play_map", "screen"],
		["embassy", "play_map", "screen"],
		["market", "play_map", "screen"],
		["inn", "play_map", "screen"],
		["itanema", "itanema", "screen"],   # back skips to the warning first (issue #152)
		["journal", "debug", "screen"],
		["sinoi", "play_map", "screen"],
		["calendar", "play_map", "screen"],
		["roundie", "play_map", "screen"],
		["barter", "play_map", "screen"],
		["guild", "play_map", "screen"],
		["boat_chart", "play_map", "screen"],   # the boat chart (issue #432)
		["intro", "play_map", "screen"],
		["good_ending", "play_map", "screen"],   # back keeps playing (issue #321)
		["main", "main", "leave"],
		["game_over", "game_over", "none"],
	]
	for c in cases:
		if c[0] == "play_map":
			MapOpening.from_home()   # as from Home: zooming in, no pop-up yet (issue #297)
		await _open("res://scenes/%s.tscn" % c[0])
		var did: String = back.go_back()
		for i in 6:
			await get_tree().process_frame
		var now := get_tree().current_scene.scene_file_path.get_file().get_basename()
		_check(did == c[2] and now == c[1], "%s: back -> %s (%s), wanted %s (%s)" % [c[0], now, did, c[1], c[2]])
	# From any other screen the map opens in the town he's in (white paper
	# chapter 9, "The city view"): back goes to the world map; there it closes
	# the big picture, then goes back to his town, then home.
	await _open("res://scenes/play_map.tscn")
	_check(get_tree().current_scene.city_on() and not get_tree().current_scene._popup.visible, "the map opens in his town")
	back.go_back()
	await get_tree().process_frame
	var play := get_tree().current_scene
	_check(not play.city_on() and play._strip.visible, "back leaves the town for the map, with its strip")
	play._on_picked("Forway")
	play._open_card(true)
	back.go_back()
	await get_tree().process_frame
	_check(not play._card_open and play._selected == "Forway", "back closes the big picture first")
	back.go_back()
	await get_tree().process_frame
	_check(get_tree().current_scene == play and play._selected == "Sanbi", "then goes back to his town, still on the map")
	# Back right after panning the map is the edge-swipe gesture caught by
	# the pan (issue #196): the map stays. Later, back goes home as usual.
	MapOpening.from_home()
	await _open("res://scenes/play_map.tscn")
	var map: MapView = get_tree().current_scene.find_children("*", "MapView", true, false)[0]
	map.last_drag_ms = Time.get_ticks_msec()
	back.go_back()
	for i in 6:
		await get_tree().process_frame
	_check(get_tree().current_scene.scene_file_path.ends_with("play_map.tscn"), "a back just after panning the map stays on the map")
	map.last_drag_ms -= 5000
	back.go_back()
	for i in 6:
		await get_tree().process_frame
	_check(get_tree().current_scene.scene_file_path.ends_with("main.tscn"), "a back a while after panning goes home")
	# A panel closes first, and the screen stays.
	await _open("res://scenes/main.tscn")
	var panel := SettingsPanel.show_for(get_tree().current_scene)
	await get_tree().process_frame
	var did: String = back.go_back()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(did == "panel" and not is_instance_valid(panel) and get_tree().current_scene.scene_file_path.ends_with("main.tscn"), "the Settings panel closes first")
	# In a Settings group, back goes to the list first, then closes (#608).
	panel = SettingsPanel.show_for(get_tree().current_scene)
	await get_tree().process_frame
	panel.show_group("sounds")
	_check(back.go_back() == "panel" and is_instance_valid(panel) and panel.group == "", "in a Settings group, back goes to the list")
	_check(back.go_back() == "panel", "then closes Settings")
	await get_tree().process_frame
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
