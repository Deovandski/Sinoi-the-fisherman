extends Node
## A controller on what comes up over a finished game (issue #1056). The game
## stays in the box behind the card, and the buttons went to it instead of the
## card. Run with the autoloads on:
##   godot --headless --path game res://tests/pad_after_fight.tscn
## and look for AFTER FIGHT OK.
## Every step is a controller's own event, with a stick that never quite rests
## and a mouse that gets nudged, as on a real desk:
## - a landed fish: A keeps it, A packs it, A is done, and the next bite is due;
## - a landed fish: right, then A throws it back;
## - a net's haul: A packs each fish;
## - a snapped line and the out-of-energy card answer A;
## - the prayer: A on its card goes back to the map.

var _failures := 0
var _pad: Node
var _sm: Node


func _ready() -> void:
	await get_tree().process_frame
	_pad = get_node("/root/PadInput")
	_sm = get_node("/root/SaveManager")
	_sm.save_path = "user://pad_after_fight_save.json"
	for wide in [true, false]:
		get_tree().root.size = Vector2i(1280, 800) if wide else Vector2i(540, 960)
		await _keep()
		await _throw_back()
	await _haul()
	await _snapped()
	await _no_energy()
	await _prayer()
	_pad.use("touch")
	for p in _sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("AFTER FIGHT OK")
	get_tree().quit(1 if _failures > 0 else 0)


## The trip screen with a fight on the line, on a controller.
func _fight() -> Node:
	_sm.data = _sm.default_data()
	var save: Dictionary = _sm.data
	save.location = "Sanbi"
	save.play.intro_seen = true
	Trip.start(save, "Sanbi", Travel.fishing("Sanbi")[0])
	save.play.energy = 5
	FirstCatch.done(save)   # its own card has its own test
	var trip: Node = _open("res://scenes/trip.tscn")
	await _frames(10)
	if trip._water_read.is_open():
		trip._water_read.skip()
	await _press(JOY_BUTTON_DPAD_DOWN)   # the controller is in use
	trip._wait_left = -1.0
	trip._float_watch.stop()
	trip._scene.waiting = false
	trip._fight = FishFight.new(FishCatalog.entry("sanbi").duplicate(true), trip._stage.pad_side())
	trip._stage.play(trip._fight.make_mode(trip._stage.pad_side()))
	await _frames(3)
	_check(_pad.fight_running(), "the fight has the buttons while it's played")
	return trip


func _keep() -> void:
	var trip := await _fight()
	trip._on_caught()
	await _wait(0.6)
	_check(trip._dialog.visible and not _pad.fight_running(), "landed: the game behind the card is over")
	_check(_words() == "Keep", "the card starts on Keep (%s)" % _words())
	await _press(JOY_BUTTON_A)
	await _wait(0.3)
	_check(trip._pack.is_open() and trip._pack._view.has_focus(), "Keep: the backpack opens with the controller in it")
	var before: int = trip._bag.placed().size()
	await _press(JOY_BUTTON_A)
	_check(trip._bag.hand().is_empty() and trip._bag.placed().size() == before + 1, "A packs the fish")
	await _wait(0.1)
	_check(_words() == "Done", "then Done is next (%s)" % _words())
	await _press(JOY_BUTTON_A)
	await _wait(0.1)
	_check(not trip._pack.is_open() and not trip._stage.held, "Done: back to fishing")
	_close(trip)
	await _frames(3)


func _throw_back() -> void:
	var trip := await _fight()
	trip._on_caught()
	await _wait(0.6)
	await _press(JOY_BUTTON_DPAD_RIGHT)
	_check(_words() == "Throw back", "right of Keep is Throw back (%s)" % _words())
	var before: int = trip._bag.pieces.size()
	await _press(JOY_BUTTON_A)
	await _wait(0.1)
	_check(not trip._dialog.visible and trip._bag.pieces.size() == before, "A throws it back")
	_close(trip)
	await _frames(3)


func _haul() -> void:
	var trip := await _fight()
	trip._stage.held = true
	for i in 3:
		trip._bag.add_to_hand("sabala", 0, {})
	trip._pack.open(trip._bag)
	await _wait(0.2)
	for i in 3:
		await _press(JOY_BUTTON_A)
	_check(trip._bag.hand().is_empty() and trip._pack._view._drag.is_empty(), "a haul: A packs each fish (%d left)" % trip._bag.hand().size())
	await _wait(0.1)
	_check(_words() == "Done", "then Done (%s)" % _words())
	_close(trip)
	await _frames(3)


func _snapped() -> void:
	var trip := await _fight()
	trip._snap(FishCatalog.entry("magatum"))
	await _wait(0.6)
	_check(trip._dialog.visible and _words() == "Fish on", "a snapped line: its card has the focus (%s)" % _words())
	await _press(JOY_BUTTON_A)
	_check(not trip._dialog.visible, "and A answers it")
	_close(trip)
	await _frames(3)


func _no_energy() -> void:
	var trip := await _fight()
	_sm.data.play.energy = 0
	trip._trip_over()
	await _wait(0.6)
	var on := get_viewport().gui_get_focus_owner()
	_check(on != null and trip._dialog.is_ancestor_of(on), "out of energy with a game in the box: the card has the focus (%s)" % on)
	_close(trip)
	await _frames(3)


func _prayer() -> void:
	_sm.data = _sm.default_data()
	_sm.data.location = "Sanbi"
	_sm.data.play.intro_seen = true
	var prayer := _open("res://scenes/prayer.tscn")
	await _frames(5)
	await _press(JOY_BUTTON_DPAD_DOWN)
	prayer._run._end(true)
	await _wait(0.6)
	_check(_words() == "Back to the map", "the prayer's card has the focus (%s)" % _words())
	await _press(JOY_BUTTON_A)
	await _frames(5)
	var now := get_tree().current_scene
	_check(now != null and now.scene_file_path == "res://scenes/play_map.tscn", "A goes back to the map")
	if now != null:
		now.queue_free()
	await _frames(3)


func _open(path: String) -> Node:
	var n: Node = load(path).instantiate()
	get_tree().root.add_child(n)
	get_tree().current_scene = n
	return n


func _close(n: Node) -> void:
	n.queue_free()


## The words on what has the focus.
func _words() -> String:
	var on := get_viewport().gui_get_focus_owner()
	return str(on.get("text")) if on != null and "text" in on else str(on)


func _press(button: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		_noise()
		await _frames(2)


## A resting stick that isn't quite at rest, and a nudge of the mouse.
func _noise() -> void:
	var m := InputEventJoypadMotion.new()
	m.axis = JOY_AXIS_LEFT_X
	m.axis_value = randf_range(-0.12, 0.12)
	Input.parse_input_event(m)
	var mouse := InputEventMouseMotion.new()
	mouse.relative = Vector2(1, 0)
	mouse.position = Vector2(3, 3)
	Input.parse_input_event(mouse)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("ok   " + what)
	else:
		_failures += 1
		push_error("FAIL: " + what)
