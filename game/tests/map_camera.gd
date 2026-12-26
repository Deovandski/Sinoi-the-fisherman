extends Node
## The world map while places are picked, frame by frame (white paper chapter
## 9, "The camera"). Run with the autoloads on:
##   godot --headless --path game res://tests/map_camera.tscn   # look for MAP CAMERA OK
## On a wide screen and an upright one:
## - the strip, the big picture and the map are the right size in every frame
##   after a push of the stick: for one frame the strip used to cover the map;
## - the map glides along with the place picked, which ends in the middle or as
##   near to it as the map's edges let it;
## - the map fills its view in every frame, zoomed out by hand too, and every
##   place can be picked clear of the cards over its corners;
## - a finger's press moves nothing that's in sight.

const MAP := "res://scenes/play_map.tscn"
const WAYS := [Vector2.LEFT, Vector2.LEFT, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.UP, Vector2.UP]

var _failures := 0
var _pad: Node
var _sm: Node
var _map: Node
var _view: MapView


func _ready() -> void:
	await get_tree().process_frame
	_pad = get_node("/root/PadInput")
	_sm = get_node("/root/SaveManager")
	_sm.save_path = "user://map_camera_save.json"
	for wide in [true, false]:
		get_tree().root.size = Vector2i(1280, 800) if wide else Vector2i(540, 960)
		var what := "wide" if wide else "upright"
		await _pushes(what, false)
		await _pushes(what, true)
		await _every_place(what)
		await _by_hand(what)
		await _touch(what)
	_pad.use("touch")
	for p in _sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("MAP CAMERA OK")
	get_tree().quit(1 if _failures > 0 else 0)


## The stick from place to place, as he plays it, with the big picture closed or open.
func _pushes(what: String, picture: bool) -> void:
	_pad.use("pad")
	await _open()
	if picture:
		_map._open_card(true)
		await _wait(0.4)
	for way in WAYS:
		var from: String = _map._selected
		_tilt(way)
		# What each frame drew, seen as the next one starts.
		var frames: Array[Dictionary] = []
		var till := Time.get_ticks_msec() + 450
		while Time.get_ticks_msec() < till:
			await get_tree().process_frame
			if _map._selected != from:
				frames.append({"strip": _map._strip.get_rect(), "card": _map._card.get_rect(), "map": _view.get_rect(), "offset": _view.offset, "at": _view.screen_pos(_map._selected), "full": _full()})
		_tilt(Vector2.ZERO)
		await _frames(2)
		var on := "%s%s, %s to %s" % [what, ", picture open" if picture else "", from, _map._selected]
		if frames.is_empty():
			continue   # nothing lies that way
		var last: Dictionary = frames.back()
		_check(frames.all(func(f): return f.strip.size == last.strip.size), "%s: the strip has its height in every frame (%s)" % [on, _heights(frames, "strip")])
		_check(frames.all(func(f): return f.map.size.y >= last.map.size.y - 13.0), "%s: and so has the map" % on)   # the legend may take a line more
		if picture:
			_check(frames.all(func(f): return absf(f.card.size.y - last.card.size.y) <= 13.0), "%s: and the picture (%s)" % [on, _heights(frames, "card")])
		_check(frames.all(func(f): return f.full), "%s: the map fills its view all the way" % on)
		# A glide: every frame is on the way, none past it or back.
		var way_there: Vector2 = last.offset - frames[0].offset
		var straight := frames.all(func(f): return (f.offset - frames[0].offset).length() <= way_there.length() + 2.0 and (f.offset - last.offset).length() <= way_there.length() + 2.0)
		_check(straight and (way_there.length() < 8.0 or frames.any(func(f): return f.offset.distance_to(last.offset) > 1.0 and f.offset.distance_to(frames[0].offset) > 1.0)), "%s: the map glides there (%s)" % [on, way_there])
		if not picture:
			await _wait(0.1)
			_check(_in_the_middle(_map._selected), "%s: it ends in the middle (%s of %s)" % [on, last.at, _view.size])


## Every place there is, with all that can lie over the map's corners.
func _every_place(what: String) -> void:
	_pad.use("pad")
	await _open()
	_sm.data.play.steen = {"sticks": 0, "without": 5}
	_map._refresh_status()
	await _frames(3)
	_check(_map._corner_cards().size() == 2, "%s: his cards and the quests are over the map (%s)" % [what, _map._corner_cards()])
	for p in Travel.places() + Travel.edge_lands():
		var id := str(p.id)
		_map.select_place(id)
		await _frames(3)
		_view.settle()
		await _frames(2)
		var at := _view.screen_pos(id)
		_check(Rect2(Vector2.ZERO, _view.size).has_point(at) and not _map._corner_cards().any(func(r): return r.has_point(at)), "%s: %s shows, under no card (%s, %.2f, %s)" % [what, id, at, _view.zoom, _map._corner_cards()])
		_check(_full(), "%s: %s: nothing but map" % [what, id])
	_map.select_place("Forway")
	await _wait(0.4)
	_check(is_equal_approx(_view.zoom, _view.base_zoom), "%s: back at his own zoom (%.2f)" % [what, _view.zoom])


## Zoomed and dragged as far as it goes, and home again.
func _by_hand(what: String) -> void:
	_pad.use("pad")
	await _open()
	var zoom := _view.zoom
	_map.select_place("Forway")
	await _wait(0.4)
	for i in 12:
		_view.zoom_by(1.0 / MapView.STEP)
	for d in [Vector2(900, 900), Vector2(-900, -900)]:
		_view.pan_by(d)
		_check(_full(), "%s: zoomed out and dragged %s, still only map (%.2f)" % [what, d, _view.zoom])
	var out := _view.zoom
	_map.select_place("Freeish")
	await _wait(0.4)
	_check(is_equal_approx(_view.zoom, maxf(out, _view.min_zoom())), "%s: the next place keeps the zoom he chose (%.2f, %.2f)" % [what, out, _view.zoom])
	_map.to_town()
	await _wait(0.4)
	_check(is_equal_approx(_view.zoom, zoom) and _in_the_middle("Sanbi"), "%s: B brings his town back at the zoom it had (%.2f, %s)" % [what, _view.zoom, _view.screen_pos("Sanbi")])


## A finger or a mouse: what's in sight stays where he pressed it.
func _touch(what: String) -> void:
	_pad.use("touch")
	await _open()
	_view.center_on("Forway")
	var was := _view.offset
	_map._on_picked("Forway")
	await _wait(0.4)
	_check(_view.offset == was, "%s: a press on a place in sight moves nothing (%s, %s)" % [what, was, _view.offset])
	_map._on_picked("Hifuna")
	await _wait(0.4)
	_check(Rect2(Vector2.ZERO, _view.size).has_point(_view.screen_pos("Hifuna")) and _full(), "%s: one out of sight comes into it" % what)


func _full() -> bool:
	return Rect2(_view.offset, _view.map_size() * _view.zoom).grow(0.6).encloses(Rect2(Vector2.ZERO, _view.size))


## In the middle each way, or the map is at its edge that way.
func _in_the_middle(id: String) -> bool:
	var off := (_view.screen_pos(id) - _view.size / 2.0).abs()
	var low := _view.size - _view.map_size() * _view.zoom
	for axis in 2:
		if off[axis] > 2.0 and absf(_view.offset[axis]) > 1.0 and absf(_view.offset[axis] - low[axis]) > 1.0:
			return false
	return true


func _heights(frames: Array[Dictionary], what: String) -> Array:
	var out := []
	for f in frames:
		if not out.has(f[what].size.y):
			out.append(f[what].size.y)
	return out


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
		_map._zoom.stop()
		await _frames(4)
	_view = _map._map


func _tilt(at: Vector2) -> void:
	for axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var e := InputEventJoypadMotion.new()
		e.axis = axis
		e.axis_value = at.x if axis == JOY_AXIS_LEFT_X else at.y
		Input.parse_input_event(e)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("ok   " + what)
	else:
		_failures += 1
		push_error("FAIL: " + what)
