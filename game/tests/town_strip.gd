extends Node
## Choosing a town on the world map (white paper chapter 9, "Choosing a
## town"), with a controller, the keyboard, a finger and a mouse. Run with the
## autoloads on:
##   godot --headless --path game res://tests/town_strip.tscn   # look for TOWN STRIP OK
## - the strip shows the town picked: its picture, the way there, its price,
##   the day he arrives; it covers none of the map;
## - L2 and R2 (Z and C) turn the ways and stop at the ends; Y opens the big
##   picture, which follows the town picked; B closes it, then his town, then
##   Home;
## - a tap of A never sets out: only held until the road is gold;
## - a press on Travel, a way in the picture, his town's picture.

const MAP := "res://scenes/play_map.tscn"

var _failures := 0
var _pad: Node
var _sm: Node
var _map: Node


func _ready() -> void:
	await get_tree().process_frame
	_pad = get_node("/root/PadInput")
	_sm = get_node("/root/SaveManager")
	_sm.save_path = "user://town_strip_save.json"
	for wide in [true, false]:
		get_tree().root.size = Vector2i(1280, 800) if wide else Vector2i(540, 960)
		var what := "wide" if wide else "upright"
		await _room(what, wide)
		await _controller(what)
		await _touch(what)
	await _keyboard()
	await _cant_go()
	await _comes_from_home()
	await _sets_out()
	_pad.use("touch")
	for p in _sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("TOWN STRIP OK")
	get_tree().quit(1 if _failures > 0 else 0)


## The strip, the map and the footer share the screen, and none covers another.
func _room(what: String, wide: bool) -> void:
	_pad.use("touch")
	await _open()
	for id in ["Sanbi", "Forway", "Waterfall", "Hifuna", "Gandew", "Aldemeri", "sunland"]:
		_map.select_place(id)
		await _frames(4)
		_map._map.settle()   # the way there has its own test (map_camera)
		var strip: Rect2 = _map._strip.get_global_rect()
		var map: Rect2 = _map._map.get_global_rect()
		var footer: Rect2 = _map._footer.get_global_rect()
		_check(_map._strip.visible and not _map._popup.visible, "%s: %s is in the strip" % [what, id])
		_check(not strip.grow(-1.0).intersects(map) and not strip.grow(-1.0).intersects(footer), "%s: over none of the map or the footer (%s, %s, %s)" % [what, strip, map, footer])
		_check(strip.position.y < map.position.y if wide else strip.position.y > map.position.y, "%s: %s the map" % [what, "above" if wide else "under"])
		_check(map.size.y > _map.size.y * (0.6 if wide else 0.5), "%s: the map keeps most of the screen (%.0f of %.0f)" % [what, map.size.y, _map.size.y])
		_check(not _map._corner_cards().any(func(r): return r.has_point(_map._map.screen_pos(id))), "%s: %s isn't under his cards" % [what, id])
		_check(Rect2(Vector2.ZERO, map.size).grow(-10.0).has_point(_map._map.screen_pos(id)), "%s: %s is in sight (%s of %s)" % [what, id, _map._map.screen_pos(id), map.size])


func _controller(what: String) -> void:
	_pad.use("pad")
	await _open()
	_check(_map._tab == "world" and _focus() == null and _legend().has("ui_accept"), "%s: on the map, the map has the controller (%s)" % [what, _focus()])
	await _press(JOY_BUTTON_DPAD_LEFT)
	_check(_map._selected == "Forway" and _words() == "Sanbi", "the d-pad picks the next town (%s, %s)" % [_map._selected, _words()])
	var way: String = _map._way
	_check(_map._strip.prev.disabled and _legend().has("ways"), "on the first way, the strip lists how to turn them")
	await _pull(JOY_AXIS_TRIGGER_LEFT)
	_check(_map._way == way, "L2 on the first way stays")
	await _pull(JOY_AXIS_TRIGGER_RIGHT)
	_check(_map._way != way, "R2: the next way (%s)" % _map._way)
	for i in 6:
		await _pull(JOY_AXIS_TRIGGER_RIGHT)
	_check(_map._strip.next.disabled, "and it stops at the last (%s)" % _map._way)
	# A tap of A sends him nowhere.
	await _press(JOY_BUTTON_A)
	await _frames(3)
	_check(_map._map.gold == 0.0 and _map._strip.hold == 0.0 and _sm.data.play.get("journey", {}).is_empty(), "a tap of A: he stays")
	# The big picture, on another town and on his own.
	await _press(JOY_BUTTON_Y)
	await _frames(3)
	_check(_map._card.visible and _map._card.place == "Forway" and _focus() == null, "Y: Forway's picture, big")
	_map._map.settle()
	var card: Rect2 = _map._card.get_global_rect()
	_check(get_viewport().get_visible_rect().encloses(card), "%s: on the screen (%s)" % [what, card])
	var at: Vector2 = _map._map.global_position + _map._map.screen_pos("Forway")
	if what == "wide":   # on the smallest phone it takes the map's whole room
		_check(not card.has_point(at), "and beside Forway, not over it (%s, %s)" % [card, at])
	await _press(JOY_BUTTON_DPAD_LEFT)
	_check(_map._card.visible and _map._card.place == _map._selected and _map._selected != "Forway", "the next town's comes with it (%s)" % _map._card.place)
	await _press(JOY_BUTTON_B)
	_check(not _map._card.visible and _map._selected != "Sanbi", "B closes the picture")
	await _press(JOY_BUTTON_B)
	await _frames(3)
	_check(_map._selected == "Sanbi" and _words() == "Home", "B again: his town")
	# His own cards, and back.
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check(_map._tab == "sinoi" and _focus() == _map._battery, "R1: Sinoi's cards")
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check(_map._tab == "world" and _focus() == null, "R1 again: the map")
	await _press(JOY_BUTTON_A)
	await _frames(3)
	_check(_map.city_on(), "A on his town: into it, with no holding")


func _touch(what: String) -> void:
	_pad.use("touch")
	await _open()
	_map._on_picked("Forway")
	await _frames(3)
	_check(_map._selected == "Forway" and not _map._card.visible, "%s, touch: a tap picks a town" % what)
	var way: String = _map._way
	await _tap(_map._strip.next)
	_check(_map._way != way, "the arrow: the next way")
	await _tap(_map._strip.small)
	_check(_map._card.visible, "a press on the small picture opens the big one")
	var rows: Array = _map._card.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("way"))
	_check(rows.size() == Travel.ways_for(_sm.data, _map._trip_shown).size(), "with every way to travel (%d)" % rows.size())
	await _tap(rows[0])
	_check(_map._way == str(Travel.ways_for(_sm.data, _map._trip_shown)[0]), "a press on one picks it (%s)" % _map._way)
	_map._on_picked("")
	await _frames(2)
	_check(not _map._card.visible and _map._selected == "Forway" and _map._map.selected == "Forway", "a tap beside it closes it, and Forway stays picked")
	_map._on_picked("Forway")
	_check(_map._card_open, "a second tap on the town opens it too")
	_map._on_picked("Waterfall")
	await _frames(3)
	_check(_map._card.place == "Waterfall", "and it goes along to the next town")
	_check(_map.go_back() and not _map._card.visible, "the phone's back closes it")
	_check(_map.go_back() and _map._selected == "Sanbi" and not _map.city_on(), "then goes to his town")
	await _frames(2)
	await _tap(_map._strip.small)
	await _tap(_map._card.picture)
	_check(_map.city_on(), "his town's big picture goes into the town")
	_check(_map._zoom.flying and _map._zoom.into, "and the map zooms in on it")


## A keyboard has no triggers: Z and C.
func _keyboard() -> void:
	_pad.use("keys")
	await _open()
	_map.select_place("Forway")
	var way: String = _map._way
	await _key(KEY_C)
	_check(_map._way != way, "C: the next way (%s)" % _map._way)
	await _key(KEY_Z)
	_check(_map._way == way, "Z: the one before")


## No fare, no road, or no wish to: nothing to hold for.
func _cant_go() -> void:
	_pad.use("pad")
	await _open()
	_sm.data.pearls = 0
	_map._way = "shared"
	_map.select_place("Forway")
	await _hold(1.0)
	_check(_map._strip.go.disabled and not _legend().has("ui_accept") and _sm.data.play.get("journey", {}).is_empty(), "no pearls for the fare: holding A does nothing")
	_map.select_place("Hifuna")
	await _hold(1.0)
	_check(_map._strip.go == null and _map._strip.prev == null and _map._map.gold == 0.0, "nor for a place he won't go to")
	# Every place can be picked (#1120): a land past the edge says why he won't
	# go, and Aldemeri says what the way is like, then he goes.
	_sm.data.pearls = 500
	_map.select_place("sunland")
	await _frames(3)
	_check(_map._selected == "sunland" and _map._strip.go == null, "Sunland is picked, and he won't go")
	_map.select_place("Aldemeri")
	await _frames(3)
	_check(_map._strip.go != null and not _map._strip.go.disabled, "the way to Aldemeri is open")
	await _locked_way()


## The Half-Cruro boat (#1130) shows, says it's locked, and doesn't go.
func _locked_way() -> void:
	_map._way = "half_cruro"
	_map.select_place("Cruro")
	await _hold(1.0)
	_check(_map._strip.go != null and _map._strip.go.disabled, "the Half-Cruro boat to Cruro is there, and locked")
	_check(_sm.data.play.get("journey", {}).is_empty() and _sm.data.pearls == 500, "holding A on it does nothing")
	_sm.data.play.half_cruros = {"points": 9, "met": true}   # three hearts: a friend
	_map.select_place("Cruro")
	await _frames(3)
	_check(_map._strip.go != null and not _map._strip.go.disabled, "a friend of the guild can take it")
	_sm.data.play.half_cruros = HalfCruros.new_hearts()


## From Home the strip comes in with the zoom, and the map gives it room.
func _comes_from_home() -> void:
	MapOpening.from_home()
	await _open()
	var early: float = _map._map.offset_bottom
	_check(_map._zooming and _map._strip.modulate.a < 0.5, "from Home the strip comes in with the zoom (%.2f)" % _map._strip.modulate.a)
	_map.finish_zoom()
	await _frames(3)
	_check(is_equal_approx(_map._strip.modulate.a, 1.0) and _map._map.offset_bottom < early, "and then the map makes room for it")


func _sets_out() -> void:
	_pad.use("pad")
	await _open()
	_map._way = "shared"
	_map.select_place("Forway")
	await _hold(0.25)
	_check(_map._map.gold == 0.0 and _sm.data.play.get("journey", {}).is_empty(), "let go too soon: he stays")
	_button(JOY_BUTTON_A, true)
	await get_tree().create_timer(0.3).timeout
	_check(_map._map.gold > 0.2 and _map._strip.hold == _map._map.gold, "held, the road and the button fill with gold (%.2f)" % _map._map.gold)
	await get_tree().create_timer(0.5).timeout
	_button(JOY_BUTTON_A, false)
	await _frames(2)
	_check(not _sm.data.play.get("journey", {}).is_empty(), "and full, he sets out")


func _open() -> void:
	_sm.data = _sm.default_data()
	_sm.data.location = "Sanbi"
	_sm.data.play.intro_seen = true
	_sm.data.pearls = 500
	var was := get_tree().current_scene
	if was != null and was != self:
		was.queue_free()
		await _frames(2)
	_map = load(MAP).instantiate()
	get_tree().root.add_child(_map)
	get_tree().current_scene = _map
	await _frames(6)
	while TopPanel.find(get_tree()) != null:   # whatever the day brings
		TopPanel.find(get_tree()).free()
		await _frames(2)
	if _map.city_on():
		_map.leave_city()
		await _frames(1)
		_map._zoom.stop()   # the way out has its own test (town_zoom)
		await _frames(4)


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _words() -> String:
	return str(_map._home.text).trim_prefix("< ")


func _legend() -> Array:
	return _map.prompts().map(func(e): return e[0])


func _tap(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e, true)
		await _frames(1)
	await _frames(3)


func _button(button: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = down
	Input.parse_input_event(e)


func _press(button: int) -> void:
	for down in [true, false]:
		_button(button, down)
		await _frames(2)


func _hold(seconds: float) -> void:
	_button(JOY_BUTTON_A, true)
	await get_tree().create_timer(seconds).timeout
	_button(JOY_BUTTON_A, false)
	await _frames(2)


func _pull(axis: int) -> void:
	for v in [0.3, 0.7, 1.0, 0.4, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.axis = axis
		e.axis_value = v
		Input.parse_input_event(e)
		await _frames(1)


func _key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("ok   " + what)
	else:
		_failures += 1
		push_error("FAIL: " + what)
