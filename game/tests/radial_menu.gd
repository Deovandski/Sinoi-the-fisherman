extends Node
## The market's wheel (white paper chapter 16, "The wheel"), in every hand. Run
## with the autoloads on:
##   godot --headless --path game res://tests/radial_menu.tscn   # look for RADIAL MENU OK
## - it opens around the market's pin and stays on the screen, on every size;
## - a controller: the stick points, A takes; A kept held, pointed and let go
##   takes too; the d-pad goes all the way round; B closes; Y explains;
## - a mouse: pointing lights a slice, a click takes it, a click outside closes;
## - touch: a tap takes, a slide lights and lifting takes, lifting in the middle
##   doesn't, a hold explains, a tap outside closes;
## - back from a shop, the wheel is open on that shop;
## - every shop's name fits its slice in every language, in every market town.

const MAP := "res://scenes/play_map.tscn"

var _failures := 0
var _pad: Node
var _sm: Node
var _map: Node


func _ready() -> void:
	await get_tree().process_frame
	_pad = get_node("/root/PadInput")
	_sm = get_node("/root/SaveManager")
	_sm.save_path = "user://radial_menu_save.json"
	AccessSettings.calm = true   # it's there at once
	for s in [Vector2i(1280, 800), Vector2i(540, 960), Vector2i(960, 720)]:
		get_tree().root.size = s
		await _place(str(s))
		await _controller(str(s))
		await _touch(str(s))
	get_tree().root.size = Vector2i(1280, 800)
	await _mouse()
	await _comes_back()
	await _names()
	_pad.use("touch")
	for p in _sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("RADIAL MENU OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _open_map(kind: String, place := "Sanbi") -> void:
	_pad.use(kind)
	_sm.data = _sm.default_data()
	_sm.data.location = place
	_sm.data.play.intro_seen = true
	_sm.data.play.guide = FirstCatch.DONE
	_sm.data.pearls = 500
	ItanemaCare.intro_seen(_sm.data)   # its tip would come first, away from Sanbi
	CityView.last = {}
	await _load_map()
	_map._city.pick(_map._city.pins.find_custom(func(p): return str(p.service) == "market"), true)
	await _frames(3)


func _load_map() -> void:
	var old := get_tree().current_scene
	if old != null and old != self:
		old.queue_free()
		await get_tree().process_frame
	_map = load(MAP).instantiate()
	get_tree().root.add_child(_map)
	get_tree().current_scene = _map
	await _frames(6)


## The wheel, with its shops' doors replaced by a note of which was chosen.
func _open(taken: Array) -> RadialMenu:
	if not TopPanel.find(get_tree()) is MarketMenu:
		_map._open_market_menu()
	await _frames(5)
	var menu := TopPanel.find(get_tree()) as MarketMenu
	for id in menu._acts:
		menu._acts[id] = func(): taken.append(id)
	return menu.wheel


func _close() -> void:
	var top := TopPanel.find(get_tree())
	if top != null:
		top.queue_free()
	await _frames(3)


func _place(what: String) -> void:
	await _open_map("pad")
	var spot: Vector2 = _map._city.pin_spot("market")
	var w := await _open([])
	_check(w.options.size() == 10, "%s: Sanbi's ten shops are on it (%d)" % [what, w.options.size()])
	var r := w.rim + RadialMenu.MARGIN
	_check(Rect2(Vector2.ZERO, w.size).grow(0.5).encloses(Rect2(w.centre - Vector2(r, r), Vector2(r, r) * 2.0)), "%s: all of it on the screen (%s in %s)" % [what, w.centre, w.size])
	_check((w.global_position + w.centre).distance_to(spot) <= w.rim + RadialMenu.MARGIN, "%s: around the market's pin (%s, %s)" % [what, w.global_position + w.centre, spot])
	_check(w.options[w.at].id == "market", "%s: it starts on the Fishmonger" % what)
	for i in w.options.size():
		var far := (RadialMenu.HUB + w.rim) / 2.0
		if w.hit(w.centre + w.way(i) * far) != i or far * TAU / w.options.size() < TapSize.LEAST:
			_check(false, "%s: slice %d is there and big enough for a finger" % [what, i])
	await _close()


func _controller(what: String) -> void:
	await _open_map("pad")
	var taken := []
	var w := await _open(taken)
	_check(_focus() == w, "%s: the wheel has the selection (%s)" % [what, _focus()])
	for i in [3, 7, 0]:
		await _tilt(w.way(i) * 0.95)
		_check(w.at == i, "%s: the stick points at %s" % [what, w.options[i].id])
	await _tilt(w.way(6) * 0.95)
	await _tilt(w.way(6) * 0.3)
	await _tilt(-w.way(6) * 0.2)
	await _tilt(Vector2.ZERO)
	_check(w.at == 6 and taken.is_empty(), "%s: let go, it stays there" % what)
	await _press(JOY_BUTTON_A)
	_check(taken == [w.options[6].id], "%s: A takes it (%s)" % [what, taken])
	# The d-pad, all the way round.
	var seen := {}
	for b in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP]:
		for k in 6:
			await _press(b)
			seen[w.at] = true
	_check(seen.size() == w.options.size() and w.at == 0, "%s: the d-pad reaches every shop (%d)" % [what, seen.size()])
	await _press(JOY_BUTTON_Y)
	await _frames(4)
	_check(TopPanel.find(get_tree()) is ExplainDialog, "%s: Y explains it" % what)
	await _press(JOY_BUTTON_B)
	await _frames(4)
	_check(TopPanel.find(get_tree()) is MarketMenu and _focus() == w, "%s: and B is back on the wheel (%s)" % [what, _focus()])
	await _press(JOY_BUTTON_B)
	await _frames(4)
	_check(TopPanel.find(get_tree()) == null and _focus() == _map._city, "%s: B closes it, back on the pin" % what)
	# ARK's way: A held from the pin, point, let go.
	taken.clear()
	_button_event(JOY_BUTTON_A, true)
	await _frames(1)
	w = await _open(taken)
	await _tilt(w.way(4) * 0.95)
	_check(w.at == 4 and taken.is_empty(), "%s: A still held, the stick points" % what)
	_button_event(JOY_BUTTON_A, false)
	await _frames(3)
	_check(taken == [w.options[4].id], "%s: letting go takes it (%s)" % [what, taken])
	await _tilt(Vector2.ZERO)
	await _close()
	# A stick still held from the walk to the pin points at nothing.
	taken.clear()
	await _tilt(Vector2.RIGHT)
	_map._city.pick(_map._city.pins.find_custom(func(p): return str(p.service) == "market"), true)
	_button_event(JOY_BUTTON_A, true)
	await _frames(1)
	w = await _open(taken)
	_button_event(JOY_BUTTON_A, false)
	await _frames(3)
	_check(taken.is_empty() and w.at == 0, "%s: a stick held since before it opened does nothing (%s)" % [what, taken])
	await _tilt(Vector2.ZERO)
	await _tilt(w.way(2))
	_check(w.at == 2, "%s: until it rests" % what)
	await _tilt(Vector2.ZERO)
	await _close()
	# A tap of A only opens it.
	taken.clear()
	_button_event(JOY_BUTTON_A, true)
	await _frames(1)
	w = await _open(taken)
	_button_event(JOY_BUTTON_A, false)
	await _frames(3)
	_check(taken.is_empty() and TopPanel.find(get_tree()) is MarketMenu, "%s: a tap of A only opens it" % what)
	await _close()


func _touch(what: String) -> void:
	await _open_map("touch")
	var taken := []
	var w := await _open(taken)
	_check(w.at == -1, "%s, touch: nothing is lit yet" % what)
	var far := (RadialMenu.HUB + w.rim) / 2.0
	var base := w.global_position + w.centre
	_finger(base + w.way(2) * far, true)
	await _frames(1)
	_finger(base + w.way(2) * far, false)
	await _frames(1)
	_check(taken == [w.options[2].id], "%s: a tap takes it (%s)" % [what, taken])
	taken.clear()
	_finger(base + w.way(2) * far, true)
	_drag(base + w.way(3) * far, Vector2(10, 10))
	await _frames(1)
	_check(w.at == 3, "%s: a slide lights the next one" % what)
	_drag(base + w.way(4) * far, Vector2(10, 10))
	_finger(base + w.way(4) * far, false)
	await _frames(1)
	_check(taken == [w.options[4].id], "%s: and lifting takes it (%s)" % [what, taken])
	taken.clear()
	_finger(base + w.way(2) * far, true)
	_drag(base, Vector2(10, 10))
	_finger(base, false)
	await _frames(1)
	_check(taken.is_empty() and TopPanel.find(get_tree()) is MarketMenu, "%s: lifted in the middle, nothing" % what)
	_finger(base + w.way(5) * far, true)
	await get_tree().create_timer(RadialMenu.HOLD + 0.15).timeout
	_check(TopPanel.find(get_tree()) is ExplainDialog, "%s: a hold explains" % what)
	_finger(base + w.way(5) * far, false)
	await _frames(2)
	_check(taken.is_empty(), "%s: and doesn't take it" % what)
	TopPanel.find(get_tree()).queue_free()
	await _frames(3)
	var out := w.global_position + Vector2(3, w.size.y - 3)
	_finger(out, true)
	_finger(out, false)
	await _frames(4)
	_check(TopPanel.find(get_tree()) == null, "%s: a tap outside closes it (%s)" % [what, TopPanel.find(get_tree())])


func _mouse() -> void:
	await _open_map("mouse")
	var taken := []
	var w := await _open(taken)
	var far := (RadialMenu.HUB + w.rim) / 2.0
	var base := w.global_position + w.centre
	_move(base + w.way(8) * far)
	await _frames(2)
	_check(w.at == 8 and taken.is_empty(), "mouse: pointing lights a slice (%d)" % w.at)
	_check(w.toward(Vector2.RIGHT.rotated(0.4)) == w.hit(base - w.global_position + Vector2.RIGHT.rotated(0.4) * far), "by its direction")
	_move(base)
	await _frames(2)
	_check(w.at == -1, "in the middle nothing is lit")
	_move(base + w.way(9) * far)
	_click(base + w.way(9) * far, MOUSE_BUTTON_LEFT)
	await _frames(2)
	_check(taken == [w.options[9].id], "a click takes it (%s)" % [taken])
	_click(base + w.way(1) * far, MOUSE_BUTTON_RIGHT)
	await _frames(4)
	_check(TopPanel.find(get_tree()) is ExplainDialog, "the right button explains")
	TopPanel.find(get_tree()).queue_free()
	await _frames(3)
	_click(w.global_position + Vector2(3, 3), MOUSE_BUTTON_LEFT)
	await _frames(4)
	_check(TopPanel.find(get_tree()) == null, "a click outside closes it")


## Into a shop and back: the wheel is open again, on that shop.
func _comes_back() -> void:
	await _open_map("pad")
	MarketMenu.reopen = true
	MarketMenu.left_by = "camping"
	await _load_map()
	var menu := TopPanel.find(get_tree()) as MarketMenu
	_check(menu != null and menu.wheel.options[menu.wheel.at].id == "camping", "back from Camping, the wheel is on Camping")
	if menu != null:
		var spot: Vector2 = _map._city.pin_spot("market")
		_check((menu.wheel.global_position + menu.wheel.centre).distance_to(spot) <= menu.wheel.rim, "and around the pin again")
	await _close()
	var w := await _open([])
	_check(w.options[w.at].id == "market", "opened afresh, on the Fishmonger")
	await _close()


## Each name on its slice, on the narrowest phone, a wide screen and with Larger text.
func _names() -> void:
	_pad.use("touch")
	_sm.data = _sm.default_data()
	var towns := {}   # one town for each set of shops
	for p in Travel.places():
		if Market.has_market(str(p.id)):
			var menu := MarketMenu.open(self, str(p.id))
			towns[",".join(menu.wheel.options.map(func(o): return o.id))] = str(p.id)
			menu.free()
	var least := 99
	var most := 0
	for shops in towns:
		least = mini(least, shops.split(",").size())
		most = maxi(most, shops.split(",").size())
	print("  %d different markets, %d to %d shops" % [towns.size(), least, most])
	await _names_fit(towns.values().map(func(t): return func(): return MarketMenu.open(self, t)), "every shop")


## Each name of each wheel `opens` makes, on its slice: on the narrowest phone,
## a wide screen and with Larger text, in every language.
func _names_fit(opens: Array, what: String) -> void:
	var bad := []
	for large in [false, true]:
		AccessSettings.large_text = large
		for s in [Vector2i(540, 960), Vector2i(1280, 720)]:
			get_tree().root.size = s
			await _frames(2)
			for code in Languages.LIST:
				_sm.data.settings["language"] = code
				Languages.apply()
				for open: Callable in opens:
					var menu: WheelMenu = open.call()
					await _frames(2)
					for i in menu.wheel._slots.size():
						var words := menu.wheel._slots[i].get_node("Name") as Label
						if not menu.wheel.place(i, words.get_theme_font_size("font_size")).fits or words.get_line_count() > 3:
							var line := "%s %s%s: %s (%d lines, %s)" % [s, code, " large" if large else "", words.text, words.get_line_count(), menu.wheel.place(i, words.get_theme_font_size("font_size"))]
							if not line in bad:
								bad.append(line)
					menu.queue_free()
					await get_tree().process_frame
	for line in bad:
		print("    ", line)
	_check(bad.is_empty(), "%s's name fits its slice, in every language (%d don't)" % [what, bad.size()])
	AccessSettings.large_text = false
	_sm.data.settings["language"] = "en"
	Languages.apply()


# --- Hands ---------------------------------------------------------------------------------

func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _button_event(b: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b as JoyButton
	e.pressed = down
	Input.parse_input_event(e)


func _press(b: int) -> void:
	_button_event(b, true)
	await _frames(2)
	_button_event(b, false)
	await _frames(2)


func _tilt(v: Vector2) -> void:
	for a in [[JOY_AXIS_LEFT_X, v.x], [JOY_AXIS_LEFT_Y, v.y]]:
		var e := InputEventJoypadMotion.new()
		e.axis = a[0]
		e.axis_value = a[1]
		Input.parse_input_event(e)
	await _frames(3)


func _window(at: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * at


func _finger(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = _window(at)
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _drag(at: Vector2, by: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = _window(at)
	e.relative = by
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _move(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = _window(at)
	e.global_position = e.position
	e.relative = Vector2(20, 0)
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _click(at: Vector2, b: int) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = _window(at)
		e.global_position = e.position
		e.button_index = b as MouseButton
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures += 1
