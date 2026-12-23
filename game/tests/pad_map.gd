extends Node
## A controller on the world map, from Deovandski's playtest of 2026-12-22. Run
## with the autoloads on:
##   godot --headless --path game res://tests/pad_map.tscn   # look for PAD MAP OK
## On a wide screen and an upright one:
## - the map starts on his town's panel, from Home and from anywhere else, and
##   on the button he left it by (issue #1065);
## - B from another place, or from choosing one, goes back to his town and
##   brings the map back too, and the top left button and the strip say so
##   (issues #1058, #1067);
## - the way there and the arrival day take no focus (issue #1066);
## - a panel over the map has the buttons: the place picked never changes
##   behind it (issue #1057).

const MAP := "res://scenes/play_map.tscn"

var _failures := 0
var _pad: Node
var _sm: Node
var _map: Node


func _ready() -> void:
	await get_tree().process_frame
	_pad = get_node("/root/PadInput")
	_sm = get_node("/root/SaveManager")
	_sm.save_path = "user://pad_map_save.json"
	for wide in [true, false]:
		get_tree().root.size = Vector2i(1280, 800) if wide else Vector2i(540, 960)
		_sm.data = _sm.default_data()
		_sm.data.location = "Sanbi"
		_sm.data.play.intro_seen = true
		_sm.data.pearls = 500
		await _starts_in_town(wide)
		await _back_to_town(wide)
		await _panels(wide)
	await _arrival_day()
	await _touch_as_before()
	_pad.use("touch")
	for p in _sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("PAD MAP OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _starts_in_town(wide: bool) -> void:
	_pad.use("pad")
	MapOpening.from_home()
	await _open()
	_check(_focus() == null, "nothing to press while the map zooms in")
	_map.finish_zoom()
	await _frames(5)
	_check(_map._tab == "place" and _in_panel(), "%s: from Home, the selection is in his town's panel (%s)" % ["wide" if wide else "upright", _focus()])
	await _press(JOY_BUTTON_DPAD_DOWN)
	await _press(JOY_BUTTON_DPAD_RIGHT)
	var left: String = _pad._what(_focus())
	await _open()
	_check(_in_panel() and _pad._what(_focus()) == left, "coming back, it's on the button he left by (%s)" % _focus())
	_check(_words() == "Home", "the top left button says Home")
	await _press(JOY_BUTTON_LEFT_SHOULDER)
	_check(_map._tab == "world" and _focus() == null, "L1: choosing where to travel")


func _back_to_town(_wide: bool) -> void:
	var zoom: float = _map._map.zoom
	_check(_words() == "Sanbi", "choosing: the top left button says his town (%s)" % _words())
	for i in 3:
		await _press(JOY_BUTTON_DPAD_LEFT)
	var other: String = _map._selected
	_check(other != "Sanbi", "the d-pad picks another place (%s)" % other)
	await _press(JOY_BUTTON_RIGHT_STICK)   # zooms in
	_check(not is_equal_approx(_map._map.zoom, zoom), "and the map zooms by hand")
	_check(_map.prompts().back() == ["ui_cancel", "Sanbi"], "the strip says Sanbi too (%s)" % [_map.prompts().back()])
	await _press(JOY_BUTTON_B)
	await get_tree().create_timer(0.5).timeout
	_check(_map._selected == "Sanbi" and _map._tab == "place" and _in_panel(), "B: his town's panel again")
	var at: Vector2 = _map._map.screen_pos("Sanbi")
	_check(is_equal_approx(_map._map.zoom, zoom) and Rect2(Vector2.ZERO, _map._map.size).has_point(at), "and the map is back over it, at its zoom (%s)" % at)
	_check(_words() == "Home" and _map.prompts().back() == ["ui_cancel", "Home"], "and Back is Home again")
	# Open another place's panel: nothing on the way there takes the focus.
	await _press(JOY_BUTTON_LEFT_SHOULDER)
	await _press(JOY_BUTTON_DPAD_LEFT)
	await _press(JOY_BUTTON_A)
	_check(_map._tab == "place" and _focus() == _map._reel, "A opens the place, on how he travels there")
	var route: Array = _map._box.get_children().filter(func(c): return c.has_meta("no_pad_focus"))
	_check(route.size() == 1, "the way there is on the panel")
	for i in 6:
		await _press(JOY_BUTTON_DPAD_UP)
		_check(_focus() == null or not (_focus() == route[0] or _map._road_box.is_ancestor_of(_focus())), "the way there and the arrival day never take the focus")
	await _press(JOY_BUTTON_B)
	_check(_map._selected == "Sanbi" and _in_panel(), "B from its panel: his town's")


## Everything the map can open: the d-pad, the stick, A and the shoulders stay
## in it.
func _panels(wide: bool) -> void:
	var opens := {
		"Sinoi": func(): _map._open_sinoi("energy"),
		"the market's menu": func(): _map._open_market_menu(),
		"Home": func(): _map._open_home(),
		"crafting": func(): _map._open_craft(),
		"the backpack": func(): _map._open_pack(),
		"today's fish": func(): OverlayPanel.open(MapFishPanel.new("Sanbi"), _map),
		"Itanema": func(): ItanemaPanel.open(_map, "Sanbi"),
	}
	for tab in ["world", "sinoi"]:
		for what in opens:
			await _open()
			_map.set_tab(tab)
			opens[what].call()
			await _frames(5)
			var top := TopPanel.find(get_tree())
			_check(top != null and top != _map, "%s opens" % what)
			for b in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN]:
				await _press(b)
			await _stick(JOY_AXIS_LEFT_X, -1.0)
			await _press(JOY_BUTTON_RIGHT_SHOULDER)
			var on := _focus()
			_check(_map._selected == "Sanbi" and _map._tab == tab, "%s: the map behind %s hears nothing (%s, %s)" % ["wide" if wide else "upright", what, _map._selected, _map._tab])
			_check(on == null or top.is_ancestor_of(on) or on == top, "%s: the selection stays in it (%s)" % [what, on])
	# His battery's panel: the way to the market, by the stick and A.
	_sm.data.play.steen = {"sticks": 0, "without": 5}
	await _open()
	_map._open_sinoi("steen")
	await _frames(5)
	var found := false
	for i in 8:
		if _focus() is Button and (_focus() as Button).text == "Market":
			found = true
			break
		await _stick(JOY_AXIS_LEFT_Y, 1.0)
	_check(found, "in Sinoi's panel the stick reaches Market (%s)" % _focus())
	await _press(JOY_BUTTON_A)
	await _frames(5)
	_check(TopPanel.find(get_tree()) is MarketMenu, "and A opens it (%s)" % TopPanel.find(get_tree()))
	_sm.data.play.steen = {"sticks": 5, "without": 0}


func _arrival_day() -> void:
	var trip := Travel.find("Sanbi", "Sweetlake")
	var nights: int = _map._road_nights(trip, "shared")
	_check(nights == int(trip.circles), "a circle is a day")
	_check(_map._road_nights(trip, "walk") > nights, "walking takes longer")
	await _open()
	_map.select_place("Sweetlake")
	await _frames(3)
	var line := (_map._road_box.get_child(0) as Label).text
	var today := int(_sm.data.play.day)
	_check(line == "Arrives %s (%d days)" % [VrakiDate.short(today + nights), nights], "the day he arrives, and how many days that is (%s)" % line)


## No tabs without a controller: the X and the phone's back close the pop-up.
func _touch_as_before() -> void:
	_pad.use("touch")
	await _open()
	_check(_map._popup.visible and _focus() == null, "touch: his town's pop-up, no selection")
	_map._on_picked("Forway")
	await _frames(3)
	_check(_map._home.text == "< Sanbi", "looking at another place: < Sanbi (%s)" % _map._home.text)
	_map._home.pressed.emit()
	await _frames(3)
	_check(_map._selected == "Sanbi" and _map._popup.visible and _map._home.text == "< Home", "pressed: his town again, then < Home")
	_map.go_back()
	_check(not _map._popup.visible, "back closes the pop-up")
	_check(_focus() == null, "and never selects anything")


func _open() -> void:
	var was := get_tree().current_scene
	if was != null and was != self:
		was.queue_free()
		await _frames(2)
	_map = load(MAP).instantiate()
	get_tree().root.add_child(_map)
	get_tree().current_scene = _map
	await _frames(6)
	# Whatever the day brings (an offer, a notice) isn't what this is about.
	while TopPanel.find(get_tree()) != null:
		TopPanel.find(get_tree()).free()
		await _frames(2)


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _in_panel() -> bool:
	return _focus() != null and _map._popup.is_ancestor_of(_focus())


## What the top left button says, without its arrow.
func _words() -> String:
	return str(_map._home.text)


func _press(button: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


## A push of the stick and back, as a real one reports it.
func _stick(axis: int, to: float) -> void:
	for v in [0.3, 0.7, 1.0, 0.6, 0.2, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.axis = axis
		e.axis_value = v * to
		Input.parse_input_event(e)
		await _frames(1)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("ok   " + what)
	else:
		_failures += 1
		push_error("FAIL: " + what)
