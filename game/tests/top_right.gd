extends Node
## The stack at the top right of every screen (TopRight): the performance
## counter, the quests he tracks, then the sharks' and Forway's cards, right
## under the header, on every screen size, in English and in Arabic (mirrored).
## Run with the autoloads on:
##   godot --headless --path game res://tests/top_right.tscn   # look for TOP RIGHT OK
## With a folder it also saves a picture of each screen (needs a display):
##   xvfb-run -a -s "-screen 0 1300x1000x24" godot --path game --rendering-driver opengl3 res://tests/top_right.tscn -- /tmp/pics

const SIZES := {"small": Vector2i(360, 640), "phone": Vector2i(402, 852), "desk": Vector2i(762, 568), "deck": Vector2i(1280, 800), "short": Vector2i(640, 480)}

var _failures := 0
var _sm: Node
var _graph: Node
var _out := ""


func _ready() -> void:
	await get_tree().process_frame
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else ""
	if _out != "":
		DirAccess.make_dir_recursive_absolute(_out)
	_sm = get_node("/root/SaveManager")
	_graph = get_node("/root/FpsGraph")
	get_node("/root/AchievementToasts").process_mode = Node.PROCESS_MODE_DISABLED
	_sm.save_path = "user://top_right_save.json"
	for lang in ["en", "ar"]:
		for size in SIZES:
			get_window().size = SIZES[size]
			for counter in [true, false]:
				_graph.on = counter
				await _screens("%s-%s%s" % [lang, size, "" if counter else "-off"], lang)
	_graph.on = false
	for p in _sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("TOP RIGHT OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _fresh(lang: String) -> void:
	_sm.data = DebugSaves.build("debt_both", _sm.default_data())
	var save: Dictionary = _sm.data
	save.settings["language"] = lang
	Languages.apply()
	save.play.quests = {"list": [], "next": 1, "intro": {"stage": IntroQuests.stages().size(), "end": true}}
	Quests.add_rumour(save, "sanbi", "Waterfall", 999)
	Quests.add_contract(save, 400, int(save.play.day) + 9)
	for a in Achievements.all().slice(4, 7):
		Quests.add_achievement(save, str(a.id))


func _screens(what: String, lang: String) -> void:
	_fresh(lang)
	var wide := ScreenFit.landscape(get_viewport().get_visible_rect().size)
	await _open("res://scenes/play_map.tscn")
	var map := get_tree().current_scene
	map._device.show_device({"percent": 100})   # a phone or a laptop that says
	await _frames(2)
	_stack(what + " town", map._bar_h, [map._tracker, map._danger], map)
	_warnings(what + " town", map)
	_header(what + " town", map)
	await _shot(what + "-town")
	map.leave_city()
	map._on_picked("Waterfall")
	await _frames(8)
	map._device.show_device({"percent": 100})
	await _frames(2)
	_stack(what + " map", map._map.offset_top, [map._tracker, map._danger], map)
	_warnings(what + " map", map)
	_header(what + " map", map)
	# The travel section has a line over it and one under it.
	var strip: Rect2 = map._strip.get_global_rect()
	_check(map._strip._style.border_width_top == 1 and map._strip._style.border_width_bottom == 1, "%s: a line over the travel section and one under it" % what)
	_check(strip.position.y >= map._home.get_global_rect().end.y if wide else strip.end.y <= map._bottom.get_global_rect().position.y, "%s: between it and the %s" % [what, "header" if wide else "footer"])
	# The zoom buttons stay clear of it all.
	var zoom: Rect2 = map._map._zoom_box.get_global_rect()
	_check(not zoom.intersects(map._stack), "%s: + and - clear of the stack (%s, %s)" % [what, zoom, map._stack])
	await _shot(what + "-map")
	Trip.start(_sm.data, "Sanbi", {"kind": "shore", "spot": "sanbi_docks"})
	await _open("res://scenes/trip.tscn")
	var trip := get_tree().current_scene
	_stack(what + " trip", trip._stage_top, [trip._tracker], trip)
	# Their names, but where they'd cover the Time Keeper: a short screen, or a
	# phone under 390 tall (game pixels) with the counter over them.
	var low: bool = trip.size.y < (250.0 if wide else (390.0 if _graph.on else 340.0))
	_check(trip._tracker.name_width > 0.0 or low, "%s trip: the quests say their names" % what)
	for other in [["the Time Keeper", trip._side_box if wide else trip._watch_box], ["the chips", trip._chips_box]]:
		var c: Control = other[1]
		if c != null and c.is_visible_in_tree():
			_check(not c.get_global_rect().intersects(trip._stack), "%s: clear of %s (%s, %s)" % [what, other[0], c.get_global_rect(), trip._stack])
	_check(not trip._scene.battery_rect.intersects(trip._stack), "%s: clear of Sinoi's battery" % what)
	_check(not wide or trip._stack.position.x >= trip._stage.get_global_rect().end.x, "%s: beside the fight box" % what)
	await _shot(what + "-trip")
	await _open("res://scenes/world_map.tscn")
	var debug := get_tree().current_scene
	_stack(what + " debug map", debug._map.offset_top, [debug._quests, debug._danger], debug, true)
	_warnings(what + " debug map", debug)
	await _shot(what + "-debug")
	await _open("res://scenes/main.tscn")
	var home := get_tree().current_scene
	if _graph.on:
		var at := _counter()
		var gear: Rect2 = home._gear.get_global_rect()
		_check(at.position.y >= gear.end.y and at.position.y <= gear.end.y + 3.0 and (absf(at.end.x - gear.end.x) <= 1.0 or absf(at.position.x - gear.position.x) <= 1.0), "%s home: right below the gear (%s, %s)" % [what, at, gear])
	await _shot(what + "-home")
	await _open("res://scenes/market.tscn")
	if _graph.on:
		var y := TopRight.header_bottom(get_tree(), 0.0)
		_check(y > 10.0 and is_equal_approx(_counter().position.y, y), "%s market: right below the header (%s, %s)" % [what, _counter(), y])
	await _shot(what + "-market")


## The counter while it's on, then each of `cards`, one under another, the
## first right at `top`, all at the screen's right edge.
func _stack(what: String, top: float, cards: Array, screen: Control, always := false) -> void:
	var y := top
	var right := screen.size.x - TopRight.MARGIN
	var shown: bool = _graph.on or always
	_check(_graph._graph.visible == shown, "%s: the counter %s" % [what, "shows" if shown else "doesn't"])
	if shown:
		_check(is_equal_approx(_counter().position.y, y) and is_equal_approx(_counter().end.x, right), "%s: the counter right below the header (%s, %s)" % [what, _counter(), y])
		y = _counter().end.y + TopRight.GAP
	for c in cards:
		var r: Rect2 = c.get_global_rect()
		_check(c.is_visible_in_tree() and absf(r.position.y - y) <= 1.0 and absf(r.end.x - right) <= 1.0, "%s: %s next, at the right edge (%s, not %s)" % [what, c.get_script().get_global_name(), r, y])
		y = r.end.y + TopRight.GAP
	_check(y <= screen.size.y, "%s: all of it on the screen" % what)


## Forway's card under the sharks' (Deovandski, 2026-12-25: "stacked and appear
## below the quests"); beside it only on a screen with no height for that.
func _warnings(what: String, screen: Node) -> void:
	var a: Rect2 = screen._danger.get_global_rect()
	var b: Rect2 = screen._forway.get_global_rect()
	var under := absf(b.position.y - a.end.y - TopRight.GAP) <= 1.0 and is_equal_approx(b.end.x, a.end.x)
	var beside := is_equal_approx(b.position.y, a.position.y) and b.end.x <= a.position.x
	print("%s: warnings %s" % [what, "stacked" if under else "side by side"])
	_check(screen._forway.visible and (under or beside), "%s: Forway's card by the sharks' (%s, %s)" % [what, a, b])
	_check(under or what.contains("small") or what.contains("short") or _graph.on, "%s: Forway's card under the sharks'" % what)
	if screen.has_method("city_on") and screen.city_on():
		var card: Rect2 = screen._city.card_rect()
		card.position += screen._city.position
		_check(not card.intersects(b) and not card.intersects(a), "%s: clear of the town's card (%s)" % [what, card])


## Home, Sinoi's battery, his balls in the middle, the device's battery, Settings.
func _header(what: String, map: Node) -> void:
	var rtl: bool = map.is_layout_rtl()
	var purse: Rect2 = map._status.middle.get_global_rect()
	_check(absf(purse.get_center().x - map.size.x / 2.0) <= 1.0, "%s: his balls in the middle of the screen (%s)" % [what, purse])
	var row := [map._home, map._battery, map._status.middle, map._device]
	for i in row.size() - 1:
		var a: Rect2 = row[i].get_global_rect()
		var b: Rect2 = row[i + 1].get_global_rect()
		_check((b.end.x <= a.position.x) if rtl else (a.end.x <= b.position.x), "%s: in order, none over another (%d: %s, %s)" % [what, i, a, b])
		_check(a.position.y < b.end.y and b.position.y < a.end.y, "%s: on one line (%d)" % [what, i])


func _counter() -> Rect2:
	return Rect2(_graph._graph.position, _graph._graph.size)


func _open(path: String) -> void:
	get_tree().change_scene_to_file(path) if get_tree().current_scene != self else _swap(path)
	await _frames(14)
	for p in get_tree().get_nodes_in_group("closes_on_back"):   # a news card
		if p is OverlayPanel:
			p.close()
	await _frames(2)


## The test itself is the first scene: step out of its place, so it lives on.
func _swap(path: String) -> void:
	var s: Node = load(path).instantiate()
	get_tree().root.add_child(s)
	get_tree().current_scene = s


func _shot(name: String) -> void:
	if _out == "":
		return
	RenderingServer.render_loop_enabled = true   # off in between: only the pictures are drawn (run with --fixed-fps 60)
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(_out.path_join(name + ".png"))
	RenderingServer.render_loop_enabled = false


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)
