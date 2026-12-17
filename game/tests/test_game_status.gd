extends SceneTree
## Game lights (issue #409): every fish game and land game is Ready (green,
## locked), Testing (yellow) or Needs work (red), and the Debug pickers show
## the light on every name.
##   godot --headless --path game -s res://tests/test_game_status.gd

var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_states()
	_test_lights()
	await _test_pickers()
	if _failures == 0:
		print("All game status tests passed.")
	quit(1 if _failures > 0 else 0)


func _test_states() -> void:
	for id in ["slide_guide", "shake_rub"]:
		_check(GameStatus.is_ready(id), "%s is Ready (Deo, 2026-12-07)" % id)
	_check(GameStatus.state("wake_trail") == "testing", "Wake Trail is back to Testing (Deo, #588)")
	_check(GameStatus.state("tap_tempo") == "testing", "a game that isn't listed is Testing")
	_check(GameStatus.state("no_such_game") == "testing", "an unknown id is Testing")
	var known := {}
	for e in FightCatalog.all_entries():   # the land games' own engines too (#733)
		known[str(e.id)] = true
	for e in LandGames.entries():
		known[str(e.id)] = true
	for id in GameStatus.data().get("games", {}):
		_check(known.has(id), "%s in game_status.json is a game" % id)


func _test_lights() -> void:
	var colours := {}
	var names := {}
	for s in ["ready", "testing", "rework"]:
		colours[GameStatus.color(s).to_html()] = true
		names[GameStatus.name_of(s)] = true
		var tex := GameStatus.icon(s)
		_check(tex != null and tex.get_size() == Vector2(7, 7) and GameStatus.icon(s) == tex, "a 7 px %s light, made once" % s)
	_check(colours.size() == 3 and names.size() == 3, "three colours and three names")
	_check(GameStatus.color("ready").g > GameStatus.color("ready").r and GameStatus.color("rework").r > GameStatus.color("rework").g, "green is Ready, red is Needs work")


func _test_pickers() -> void:
	for path in ["res://scenes/touch_test.tscn", "res://scenes/land_test.tscn"]:
		var screen: Node = load(path).instantiate()
		root.add_child(screen)
		await process_frame
		await process_frame
		var picker: OptionButton = screen.get("_picker")
		var lit := 0
		for i in picker.item_count:
			if picker.get_item_icon(i) != null:
				lit += 1
		_check(picker.item_count > 0 and lit == picker.item_count, "%s: a light on every game (%d of %d)" % [path.get_file(), lit, picker.item_count])
		screen.queue_free()
		await process_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", what)
