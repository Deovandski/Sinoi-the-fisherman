extends SceneTree
## Zooming the world map by hand (issue #939): + and - and the zoom keys,
## the mouse wheel and a trackpad around the pointer, two fingers pinching
## (without a tap at the end), always between the whole world's width and
## MapView.MAX_ZOOM.

var _failures := 0


func _initialize() -> void:
	await process_frame
	await _test_buttons()
	await _test_wheel_keeps_spot()
	await _test_pinch()
	_test_actions()
	await _test_into_town()
	if _failures == 0:
		print("MAP ZOOM OK")
	quit(1 if _failures > 0 else 0)


func _map() -> MapView:
	var map := MapView.new()
	map.size = Vector2(180, 220)
	root.add_child(map)
	return map


func _test_buttons() -> void:
	var map := _map()
	await process_frame
	map.center_on("Sanbi")
	var buttons := map.find_children("*", "Button", true, false)
	_check(buttons.size() == 2, "a + and a - button (%d)" % buttons.size())
	var z := map.zoom
	(buttons[0] as Button).pressed.emit()
	_check(is_equal_approx(map.zoom, z * MapView.STEP), "+ zooms in (%.2f)" % map.zoom)
	(buttons[1] as Button).pressed.emit()
	(buttons[1] as Button).pressed.emit()
	_check(map.zoom < z, "- zooms out (%.2f)" % map.zoom)
	for i in 30:
		map.zoom_by(0.5)
	_check(is_equal_approx(map.zoom, map.min_zoom()), "never past the whole world's width (%.2f)" % map.zoom)
	for i in 30:
		map.zoom_by(2.0)
	_check(is_equal_approx(map.zoom, MapView.MAX_ZOOM), "never past %.1f" % MapView.MAX_ZOOM)
	map.zoom_buttons = false
	_check(not buttons[0].is_visible_in_tree(), "a screen can hide the buttons")
	map.queue_free()


func _test_wheel_keeps_spot() -> void:
	var map := _map()
	await process_frame
	map.zoom = 1.0
	map.center_on("Sanbi")
	var at := map.screen_pos("Sanbi")
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_UP
	e.pressed = true
	e.position = at
	map._gui_input(e)
	_check(map.zoom > 1.0, "the wheel zooms in (%.2f)" % map.zoom)
	_check(map.screen_pos("Sanbi").distance_to(at) < 1.5, "around the pointer: Sanbi stays put")
	var g := InputEventMagnifyGesture.new()
	g.factor = 0.8
	g.position = at
	map._gui_input(g)
	_check(map.zoom < 1.2, "a trackpad's pinch zooms out (%.2f)" % map.zoom)
	map.queue_free()


func _test_pinch() -> void:
	var map := _map()
	await process_frame
	map.zoom = 1.0
	map.center_on("Sanbi")
	var picked := ["?"]
	map.picked.connect(func(id: String) -> void: picked[0] = id)
	var z := map.zoom
	_touch(map, 0, Vector2(80, 110), true)
	var press := InputEventMouseButton.new()   # the first finger's emulated mouse
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(80, 110)
	map._gui_input(press)
	_touch(map, 1, Vector2(100, 110), true)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(140, 110)
	map._gui_input(drag)
	_check(map.zoom > z * 2.0 - 0.01 or is_equal_approx(map.zoom, MapView.MAX_ZOOM), "two fingers spreading zoom in (%.2f)" % map.zoom)
	_touch(map, 1, Vector2(140, 110), false)
	_touch(map, 0, Vector2(80, 110), false)
	press.pressed = false
	map._gui_input(press)
	_check(picked[0] == "?", "a pinch picks no place")
	map.queue_free()


func _touch(map: MapView, index: int, at: Vector2, pressed: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = index
	t.position = at
	t.pressed = pressed
	map._gui_input(t)


## Zooming in further than the map goes, over his own town, goes into it
## (Deovandski, 2026-12-31, #1174); never anywhere else.
func _test_into_town() -> void:
	var map := _map()
	await process_frame
	map.here = "Sanbi"
	var went := [0]
	map.town_zoomed.connect(func(): went[0] += 1)
	map.center_on("Sanbi")
	for i in 30:
		map.zoom_by(2.0, map.screen_pos("Sanbi"))
		if is_equal_approx(map.zoom, MapView.MAX_ZOOM):
			break
	_check(went[0] == 0, "zooming in as far as it goes stays on the map")
	map.zoom_by(pow(MapView.STEP, 0.5), map.screen_pos("Sanbi"))
	_check(went[0] == 0, "half a step more isn't enough")
	map.zoom_by(pow(MapView.STEP, 0.5), map.screen_pos("Sanbi"))
	_check(went[0] == 1, "a whole step more goes into the town")
	map.zoom_by(0.99)
	map.center_on("Forway")
	for i in 5:
		map.zoom_by(2.0, map.screen_pos("Forway"))
	_check(went[0] == 1, "not into a town he isn't in")
	map.zoom_by(0.5)
	_check(went[0] == 1, "nor zooming out")
	map.queue_free()


func _test_actions() -> void:
	var pad := preload("res://scripts/autoload/pad_input.gd")
	for action in ["zoom_in", "zoom_out"]:
		_check(pad.ACTIONS.has(action) and pad.DEFAULTS.has(action), "%s can be remapped" % action)
		_check(ControlsPanel.titles().has(action), "%s has a title in Settings › Controls" % action)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
