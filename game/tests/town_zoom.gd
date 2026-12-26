extends Node
## The zoom into his town and out of it (white paper chapter 9, "Into the town
## and out"), in every hand. Run with the autoloads on:
##   godot --headless --path game res://tests/town_zoom.tscn   # look for TOWN ZOOM OK
## - going in, the map comes closer all the way, the town's picture grows out of
##   its spot on the map and lands exactly where the city view has it;
## - going out, the same backwards, and the map is as he left it;
## - a press ends it: a finger's or a click's does nothing else, a button does
##   what it does where he's going;
## - the map can't be moved while it flies, and opening in the town has no zoom;
## - Reduce flashing and motion: none of it.

const MAP := "res://scenes/play_map.tscn"
const STEP := 1.0 / 30.0

var _failures := 0
var _pad: Node
var _sm: Node
var _map: Node
var _zoom: TownZoom


func _ready() -> void:
	await get_tree().process_frame
	_pad = get_node("/root/PadInput")
	_sm = get_node("/root/SaveManager")
	_sm.save_path = "user://town_zoom_save.json"
	for wide in [true, false]:
		get_tree().root.size = Vector2i(1280, 800) if wide else Vector2i(540, 960)
		for town in ["Sanbi", "Gandew", "Forway"]:   # the middle, the map's edge, a big one
			await _there_and_back("%s, %s" % [town, "wide" if wide else "upright"], town)
	await _a_press_ends_it()
	await _buttons_go_on()
	await _by_the_road()
	await _calm()
	_pad.use("touch")
	for p in _sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("TOWN ZOOM OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _open(town := "Sanbi", hand := "touch") -> void:
	if _map != null:
		_map.queue_free()
		await get_tree().process_frame
	_sm.data = _sm.default_data()
	_sm.data.location = town
	_sm.data.play.intro_seen = true
	_sm.data.play.guide = FirstCatch.DONE
	_sm.data.pearls = 500
	ItanemaCare.intro_seen(_sm.data)
	CityView.last = {}
	_pad.use(hand)
	_map = load(MAP).instantiate()
	add_child(_map)
	for i in 6:
		await get_tree().process_frame
	_zoom = _map._zoom


## Steps the zoom by hand, so every moment of it is looked at.
func _there_and_back(what: String, town: String) -> void:
	await _open(town)
	_check(_map.city_on() and not _zoom.flying and not _zoom.visible, "%s: it opens in the town with no zoom" % what)
	_map.leave_city()
	await _settle()
	var map: MapView = _map._map
	map.zoom_by(1.4)
	map.pan_by(Vector2(-13, 9))
	await _settle()
	var rest := [map.zoom, map.offset]
	var was_at: Vector2 = map.global_position + map.screen_pos(town)

	_map.set_process(false)
	_map.enter_city()
	_check(_map.city_on(), "%s: he's in the town at once" % what)
	_map._process(0.0)
	_check(_zoom.flying and map.zoom == rest[0], "%s: it starts from the map as it was" % what)
	_check((map.global_position + map.screen_pos(town)).distance_to(was_at) <= 1.5, "%s: with the town where it was (%s, %s)" % [what, map.global_position + map.screen_pos(town), was_at])
	_check(_map._city.modulate.a == 0.0, "%s: no pins yet" % what)
	_check(_map._strip.visible and _map._strip.modulate.a == 1.0, "%s: the strip goes with the map, not before it" % what)
	var zoom := map.zoom
	var seen := 0.0
	var grew := true
	var on_its_spot := true
	while true:
		_map._process(STEP)
		if not _zoom.flying:
			break
		grew = grew and map.zoom >= zoom
		zoom = map.zoom
		grew = grew and _zoom._picture.modulate.a >= seen
		seen = _zoom._picture.modulate.a
		var on := Rect2(_zoom._picture.global_position, _zoom._picture.size * _zoom._picture.scale)
		on_its_spot = on_its_spot and on.grow(2.0).has_point(map.global_position + map.screen_pos(town))
	_check(grew and seen == 1.0 and zoom > 10.0, "%s: closer all the way, and the picture comes into view (%.1f, %.2f)" % [what, zoom, seen])
	_check(on_its_spot, "%s: the picture lies on the town" % what)
	var city: CityView = _map._city
	_check(_zoom.visible and city.modulate.a == 1.0 and _zoom._picture.scale == Vector2.ONE, "%s: the town is under the picture" % what)
	city._process(0.0)
	_check(_zoom._picture.global_position.is_equal_approx(city.picture().global_position), "%s: exactly on it (%s, %s)" % [what, _zoom._picture.global_position, city.picture().global_position])
	for i in 8:
		_map._process(STEP)
	_check(not _zoom.visible and _zoom.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s: then only the town" % what)

	var pic: Vector2 = city.picture().global_position
	_map.leave_city()
	_map._process(0.0)
	_check(_zoom.flying and _zoom._picture.scale == Vector2.ONE and _zoom._picture.global_position.distance_to(pic) <= 1.0, "%s: out, it starts from the town as it was (%s, %s)" % [what, _zoom._picture.global_position, pic])
	_check(_map._strip.modulate.a == 0.0, "%s: the strip isn't there yet" % what)
	zoom = map.zoom
	var shrank := true
	while _zoom.flying:
		_map._process(STEP)
		shrank = shrank and map.zoom <= zoom
		zoom = map.zoom
	_map._process(STEP)
	_check(shrank and not _zoom.visible, "%s: further away all the way" % what)
	_check(_map._strip.modulate.a == 1.0, "%s: the strip is back" % what)
	_check(is_equal_approx(map.zoom, rest[0]) and map.offset.distance_to(rest[1]) <= 1.5, "%s: the map is as he left it (%s, %s)" % [what, [map.zoom, map.offset], rest])
	_map.set_process(true)


## A finger or a click on the way: there at once, and nothing under it pressed.
func _a_press_ends_it() -> void:
	for hand in ["touch", "mouse"]:
		await _open("Sanbi", hand)
		_map.leave_city()
		await _settle()
		_map.enter_city()
		await get_tree().process_frame
		var pin: String = _map._city.pin().id
		var fishing := _panels()
		_map._map.pan_by(Vector2(50, 50))
		_check(_map._map.held, "%s: the map can't be moved while it flies" % hand)
		await _click(_map._city.get_global_rect().get_center())
		_check(not _zoom.flying and _map.city_on() and _map._city.pin().id == pin and _panels() == fishing, "%s: a press ends the zoom and does nothing else" % hand)
		_check(not _map._map.held, "%s: and lets go of the map" % hand)
		_map.leave_city()
		await get_tree().process_frame
		var at: Vector2 = _map._map.global_position + _map._map.size / 2.0
		await _click(at)
		_check(not _zoom.flying and not _map.city_on() and _map._selected == "Sanbi", "%s: out too" % hand)


func _buttons_go_on() -> void:
	await _open("Sanbi", "pad")
	_map.leave_city(true)
	await _settle()
	_press("ui_accept")
	await get_tree().process_frame
	_check(_map.city_on() and _zoom.flying, "A goes into the town, and the zoom starts")
	_check(get_viewport().gui_get_focus_owner() == _map._city, "the selection is in the town already")
	_press("ui_cancel")
	await get_tree().process_frame
	_check(not _map.city_on(), "B on the way in goes back out")
	await _settle()
	_check(not _zoom.flying and not _zoom.visible, "and it ends on the map")


## A road out of the town: the zoom out, onto the place it goes to.
func _by_the_road() -> void:
	await _open("Sanbi")
	var city: CityView = _map._city
	var i := city.pins.find_custom(func(p): return str(p.service) == "road")
	city.pick(i)
	city.enter()
	await get_tree().process_frame
	_check(_zoom.flying and not _zoom.into, "a road out zooms out")
	await _settle()
	var map: MapView = _map._map
	_check(_map._selected != "Sanbi" and Rect2(Vector2.ZERO, map.size).has_point(map.screen_pos(_map._selected)), "and the place it goes to is in sight (%s)" % _map._selected)


func _calm() -> void:
	AccessSettings.calm = true
	await _open("Sanbi")
	_map.leave_city()
	await get_tree().process_frame
	_check(not _zoom.flying and not _zoom.visible and _map._strip.modulate.a == 1.0, "Reduce flashing and motion: the map at once")
	_map.enter_city()
	await get_tree().process_frame
	_check(not _zoom.flying and not _zoom.visible and _map._city.modulate.a == 1.0, "and the town at once")
	AccessSettings.calm = false


func _panels() -> int:
	return get_tree().get_nodes_in_group("fishing_panel").size()


func _settle() -> void:
	await get_tree().create_timer(TownZoom.TIME + TownZoom.LAND + 0.2).timeout


func _click(at: Vector2) -> void:
	var on := get_viewport().get_final_transform() * at
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = on
		e.global_position = on
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await get_tree().process_frame


func _press(action: String) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_A if action == "ui_accept" else JOY_BUTTON_B
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: ", what)
