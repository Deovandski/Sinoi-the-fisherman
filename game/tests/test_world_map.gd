extends SceneTree
## Headless tests for the world map and travel (issue #47): the places and
## routes data, the fewest-circles search, the price, travelling, and the map
## view. Run from the repo root:
##   godot --headless --path game -s res://tests/test_world_map.gd
## Exits with code 1 on failure.

var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_data()
	_test_map_fish()
	_test_routes()
	_test_travel()
	_test_fishing()
	await _test_switch()
	await _test_explain()
	_test_paths()
	_test_points_lower()
	await _test_view()
	CityViews.off = true   # his town as its panel of buttons (city_view.tscn has the picture)
	await _test_docked()
	CityViews.off = false
	await _test_dock_slides_in()
	await _test_edge_lands()
	# Hifuna is off limits (issue #131): no trips there or through it, and
	# every other place can still be reached from Sanbi.
	_check(Travel.off_limits("Hifuna") and Travel.find("Sanbi", "Hifuna").is_empty(), "no way to Hifuna")
	# Too cold or too hot for him (issue #200): no trips there or through.
	for pair in [["Hifuna", "danger"], ["Bahyum", "danger"], ["Aldemeri", "danger"], ["Fuhrair", "cold"], ["Old Fuhrair", "cold"], ["Gandew", "hot"]]:
		_check(Travel.off_limits_why(pair[0]) == pair[1] and Travel.find("Sanbi", pair[0]).is_empty(), "%s is off limits (%s)" % pair)
		_check(SinoiReaction.for_place(pair[0]).tag == {"danger": "scared", "cold": "cold", "hot": "hot"}[pair[1]], "%s shows him %s" % pair)
	_check(Travel.off_limits_why("Sanbi") == "" and not Travel.off_limits("Flatland"), "the other places are open")
	# The kingdoms' colours, from the Forway logo (issue #202).
	_check(Travel.kingdom_color("Sanbi") == Color("5574bb") and Travel.kingdom_color("Gandew") == Color("cc894f") and Travel.kingdom_color("Freeish") == Color("017c01") and Travel.kingdom_color("Tolerideme") == Color("9f4a4d"), "the four kingdoms have the Forway logo's colours")
	_check(Travel.kingdom_color("Forway").a == 0.0, "other places have no kingdom colour")
	# Aldemeri (issue #204): on the map between Sanbi and Cruro, nothing there.
	_check(not Travel.place("Aldemeri").is_empty() and Travel.fishing("Aldemeri").is_empty() and not Market.has_market("Aldemeri"), "Aldemeri is on the map with no fishing and no market")
	_check(Sheet.open(SinoiReaction.SHEET).has_tag("cold") and Sheet.open(SinoiReaction.SHEET).has_tag("hot") and Sheet.open(SinoiReaction.SHEET).has_tag("scared"), "the reaction sheet has cold, hot and scared")
	var blocked := {"location": "Sanbi", "pearls": 99999}
	_check(str(Travel.go(blocked, "Hifuna").reason) == "off_limits" and str(blocked.location) == "Sanbi", "travelling to Hifuna is refused")
	for p in Travel.places():
		var id := str(p.id)
		if id == "Sanbi" or Travel.off_limits(id):
			continue
		var t := Travel.find("Sanbi", id)
		_check(not t.is_empty(), "%s can still be reached" % id)
		for leg in t.get("legs", []):
			_check(not Travel.off_limits(str(leg.to)), "the way to %s doesn't pass through Hifuna" % id)
	_test_top_bar()
	# How the Play map opens (issue #297): once, then in place again.
	_check(str(MapOpening.take().mode) == MapOpening.IN_PLACE, "the map opens in place by default")
	MapOpening.from_home()
	_check(str(MapOpening.take().mode) == MapOpening.WORLD, "from Home: the whole world, zooming in")
	_check(str(MapOpening.take().mode) == MapOpening.IN_PLACE, "only once")
	MapOpening.arrive(2.0, Vector2(100, 200))
	var how := MapOpening.take()
	_check(str(how.mode) == MapOpening.ARRIVE and float(how.zoom) == 2.0 and Vector2(how.at) == Vector2(100, 200), "after a trip: zoomed in where the road left the place")
	if _failures == 0:
		print("All world map tests passed.")
	quit(1 if _failures > 0 else 0)


func _test_data() -> void:
	var routes := Travel.routes()
	_check(routes.size() >= 30, "the Vraki route table is in (%d roads and sea lanes)" % routes.size())
	var in_routes := {}
	for r in routes:
		in_routes[str(r.from)] = true
		in_routes[str(r.to)] = true
		_check(int(r.circles) > 0, "%s - %s takes some circles" % [r.from, r.to])
	for id in in_routes:
		_check(not Travel.place(id).is_empty(), "%s (on a route) has a place on the map" % id)
	for p in Travel.places():
		# Aldemeri (issue #204) has no road on the Vraki table: a place he never goes to may have none.
		_check(in_routes.has(str(p.id)) or Travel.off_limits(str(p.id)), "%s is on some route" % p.id)
		_check(float(p.x) > 0.0 and float(p.x) < 1.0 and float(p.y) > 0.0 and float(p.y) < 1.0, "%s sits inside the map" % p.id)
		for f in Travel.fishing(str(p.id)):
			_check(SpotCatalog.spot(str(f.spot)).get("id", "") == str(f.spot), "%s's fishing spot %s exists" % [p.id, f.spot])
			_check(Travel.KINDS.has(str(f.kind)), "%s fishes from a known kind of water (%s)" % [p.id, f.kind])
	_check(Travel.start() == "Sanbi", "a new game starts at Sanbi")
	_check(Travel.pearls_per_circle() > 0, "travel costs a flat price per circle")
	var sanbi := Travel.place("Sanbi")
	var forway := Travel.place("Forway")
	_check(float(forway.x) < float(sanbi.x), "Forway is west of Sanbi, as on the map")
	var sm: Node = SaveManagerScript.new()
	_check(str(sm.default_data().get("location", "")) == "Sanbi", "a new save starts at Sanbi")
	sm.free()


const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")


func _test_routes() -> void:
	# The Vraki README's own examples.
	_check(int(Travel.find("Forway", "Sanbi").get("circles", 0)) == 6, "Forway to Sanbi is 6 circles")
	_check(int(Travel.find("Sanbi", "Endlessfog").get("circles", 0)) == 13, "Sanbi to Endlessfog is 13 (by sea)")
	var cruro := Travel.find("Forway", "Cruro")
	_check(int(cruro.get("circles", 0)) == 16 and cruro.legs.size() == 2 and str(cruro.legs[0].to) == "Sanbi", "Forway to Cruro is 16, through Sanbi (6 + 10)")
	_check(int(Travel.find("Sanbi", "Forway").get("circles", 0)) == 6, "roads go both ways")
	var far := Travel.find("Sanbi", "Sweetlake")
	var total := 0
	for leg in far.legs:
		total += int(leg.circles)
	_check(not far.is_empty() and total == int(far.circles), "a long trip's legs add up to its circles")
	for p in Travel.places():
		if str(p.id) != "Sanbi":
			_check(Travel.off_limits(str(p.id)) or not Travel.find("Sanbi", str(p.id)).is_empty(), "%s can be reached from Sanbi" % p.id)
	_check(Travel.find("Sanbi", "Sanbi").is_empty() and Travel.find("Sanbi", "Atlantis").is_empty(), "no trip to where you are, or to nowhere")


func _test_travel() -> void:
	var save := {"pearls": 100, "location": "Sanbi"}
	var trip := Travel.find("Sanbi", "Forway")
	_check(Travel.is_main_road("Sanbi", "Forway") and Travel.price(trip) == 6 * 3, "Sanbi to Forway is a main road: 3 pearls a circle (issue #260)")
	var far := Travel.find("Sanbi", "Endlessfog")
	_check(not Travel.is_main_road("Sanbi", "Endlessfog") and Travel.price(far) == int(far.circles) * Travel.pearls_per_circle(), "other roads cost 5 pearls a circle")

	var ok := Travel.go(save, "Forway")
	_check(ok.ok and save.location == "Forway" and int(save.pearls) == 100 - Travel.price(trip), "travelling moves Sinoi and pays the price")
	var broke := {"pearls": 3, "location": "Sanbi"}
	var no := Travel.go(broke, "Endlessfog")
	_check(not no.ok and no.reason == "pearls" and broke.location == "Sanbi" and int(broke.pearls) == 3, "not enough pearls: no trip, nothing paid")
	_check(Travel.go(save, "Forway").reason == "here", "you can't travel to where you are")


func _test_fishing() -> void:
	_check(Travel.fishing("Sanbi").size() == 2 and Travel.fishing("Sanbi")[1].kind == "ocean", "Sanbi has shore and ocean fishing")
	_check(Travel.fishing("Flatland")[0].kind == "lake", "Flatland fishes its lake")
	for dry in ["Gandew", "Hifuna"]:
		_check(Travel.fishing(dry).is_empty(), "%s has nothing to fish" % dry)
	# Issue #708: Sundeath fishes the Midridge Ponds, and Endlessboil is a
	# fishing spot whose Boiling Lake takes gear and burns energy twice as fast.
	for open in ["Sundeath", "Endlessboil"]:
		_check(not Travel.off_limits(open), "%s is open to him (#708)" % open)
	_check(Travel.fishing("Sundeath")[0].water == "F10", "Sundeath fishes the Midridge Ponds")
	var boil: Dictionary = Travel.fishing("Endlessboil")[0]
	_check(boil.needs.ball == "sapphire" and float(boil.energy_rate) == 2.0, "the Boiling Lake needs a Sapphire rod and burns energy twice as fast")
	_check(not Market.has_market("Endlessboil") and not Loans.has_embassy("Endlessboil") and not Loans.has_shark("Endlessboil") and not Styles.has_shop("Endlessboil"), "Endlessboil: no market, embassy, shark or tailor")
	_check(Inn.tiers_at("Endlessboil").size() >= 1, "Endlessboil: a place to sleep")
	_check(Travel.kind_name("ocean") == "Ocean", "kinds have names")
	# Villages (issue #710): a market only; Cocona Island's Cocona Inn; their
	# roads along the lore map's circles.
	for v in ["Cocona Island", "Sandwich", "Midridge", "Minala"]:
		_check(Travel.is_village(v) and Market.has_market(v), "%s is a village with a market" % v)
		_check(not Loans.has_embassy(v) and not Loans.has_shark(v) and not Styles.has_shop(v), "%s: no embassy, loan shark or tailor" % v)
		_check(not Travel.fishing(v).is_empty(), "%s has fishing" % v)
		_check(not Travel.off_limits(v) and int(Travel.find("Sanbi", v).get("circles", 0)) > 0, "%s can be reached from Sanbi" % v)
	_check(Inn.tiers_at("Cocona Island").map(func(t): return str(t.id)) == ["amethyst"] and Inn.lore_name("Cocona Island", "amethyst") == "Cocona Inn", "Cocona Island: the Cocona Inn, amethyst")
	_check(Inn.tiers_at("Midridge").is_empty() and Inn.tiers_at("Sandwich").is_empty() and Inn.options({"location": "Midridge", "play": {}}).has(Inn.ROUGH), "Midridge and Sandwich: no inn, he sleeps outside")


## The fishing pop-up's sliding switch (issue #241).
func _test_switch() -> void:
	var sw := SegmentSwitch.new([{"text": "Day", "icon": HudIcons.icon("day")}, {"text": "Night", "icon": HudIcons.icon("night")}], 0)
	sw.size = Vector2(128, SegmentSwitch.HEIGHT)
	root.add_child(sw)
	await process_frame
	var got := []
	sw.changed.connect(func(i): got.append(i))
	_check(sw.selected == 0 and HudIcons.icon("day") != null and HudIcons.icon("ocean") != null, "it starts on the first choice, with its icons")
	_tap(sw, Vector2(10, 7))
	_check(sw.selected == 1 and got == [1], "a tap anywhere flips two choices")
	_tap(sw, Vector2(10, 7))
	_check(sw.selected == 0 and got == [1, 0], "and back")
	# Dragging the thumb across picks where it's let go.
	_mouse(sw, Vector2(20, 7), true)
	var drag := InputEventMouseMotion.new()
	drag.position = Vector2(110, 7)
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	sw._gui_input(drag)
	_mouse(sw, Vector2(110, 7), false)
	_check(sw.selected == 1, "dragging the thumb across picks the other side")
	# Right to left: the first choice is on the right.
	sw.layout_direction = Control.LAYOUT_DIRECTION_RTL
	_check(sw._x_of(0.0) > sw._x_of(1.0) and roundi(sw._at_of(120.0)) == 0, "it mirrors in a right-to-left language")
	sw.queue_free()
	# Three choices: a tap picks the one under the finger.
	var three := SegmentSwitch.new([{"text": "A"}, {"text": "B"}, {"text": "C"}], 0)
	three.size = Vector2(150, SegmentSwitch.HEIGHT)
	root.add_child(three)
	await process_frame
	_tap(three, Vector2(140, 7))
	_check(three.selected == 2, "with three choices a tap picks the one tapped")
	three.queue_free()


## Hold to explain (issue #247): a hold opens the dialog and never presses
## the button; a quick tap still presses it.
func _test_explain() -> void:
	var b := Button.new()
	b.position = Vector2(10, 10)
	b.size = Vector2(60, 20)
	root.add_child(b)
	await process_frame
	var presses := [0]
	b.pressed.connect(func(): presses[0] += 1)
	var e := Explain.attach(b, "Inn", "Sleep here to end the day.")
	var at := b.get_global_rect().get_center()
	_push(at, true)
	_push(at, false)
	_check(presses[0] == 1 and _dialogs().is_empty(), "a quick tap still presses it")
	_push(at, true)
	e._process(Explain.HOLD + 0.05)
	_check(_dialogs().size() == 1, "holding it opens the explainer")
	_push(at, false)
	_check(presses[0] == 1, "and letting go doesn't press it")
	for d in _dialogs():
		_check(d.info.title == "Inn" and d.is_in_group("closes_on_back"), "the dialog says what it is, and back closes it")
		d.close()
	await process_frame
	_push(at, true)
	var m := InputEventMouseMotion.new()
	m.position = at + Vector2(20, 0)
	m.global_position = m.position
	root.push_input(m)
	e._process(Explain.HOLD + 0.05)
	_check(_dialogs().is_empty(), "a finger that moves away is scrolling, not holding")
	_push(at + Vector2(20, 0), false)
	# The danger card explains itself too, and in plain words.
	var save: Dictionary = load("res://scripts/autoload/save_manager.gd").default_data()
	_check(str(Explainers.danger(save).text).length() > 40 and Explainers.place("shark").title != "", "the loan shark card and the place buttons have explainers")
	b.queue_free()


func _push(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	e.global_position = at
	root.push_input(e)


func _dialogs() -> Array:
	var out := []
	for n in root.get_children():
		if n is ExplainDialog and not n.is_queued_for_deletion():
			out.append(n)
	return out

## The routes' paths (issue #251): traced over the map's circles by
## tools/world_map.py, from town to town, and turned round for the way back.
func _test_paths() -> void:
	var missing := []
	for r in Travel.routes():
		var path: Array = r.get("path", [])
		if path.size() < 3:
			missing.append("%s-%s" % [r.from, r.to])
	_check(missing.is_empty(), "every road and lane has a traced path (missing: %s)" % [missing])
	var there := Travel.path("Forway", "Sanbi")
	var back := Travel.path("Sanbi", "Forway")
	_check(there.size() >= 6 and there[0].is_equal_approx(Travel.point("Forway")) and there[there.size() - 1].is_equal_approx(Travel.point("Sanbi")), "Forway to Sanbi starts at Forway and ends at Sanbi, where the map draws them")
	var flipped := back.duplicate()
	flipped.reverse()
	_check(flipped == there, "and the way back is the same path turned round")
	var inside := true
	for r in Travel.routes():
		for p in r.get("path", []):
			inside = inside and float(p[0]) >= 0.0 and float(p[0]) <= 1.0 and float(p[1]) >= 0.0 and float(p[1]) <= 1.0
	_check(inside, "every path stays on the map")
	_check(Travel.path("Sanbi", "Nowhere").is_empty(), "no path where there's no road")


## Places are drawn at the foot of their town's drawing (issue #460): where
## Deo marked it ('foot' in places.json, pixels of the 720 x 360 map), or 5 px
## below the lore map's point, which places.json keeps.
func _test_points_lower() -> void:
	var f := Travel.place("Forway")
	_check(Travel.point("Forway").is_equal_approx(Vector2(float(f.x) + 1.5 / 720.0, float(f.y) + 15.0 / 360.0)), "Forway is drawn where Deo marked it, at the foot of its tower")
	var w := Travel.place("Cruro")
	_check(not w.has("foot") and Travel.point("Cruro").is_equal_approx(Vector2(float(w.x), float(w.y) + 5.0 / 360.0)), "a place he didn't mark is drawn 5 px of the 360 px map below its point")
	var map := MapView.new()
	_check(map.map_pos("Forway").is_equal_approx((Travel.point("Forway") * map.map_size()).round()), "the map draws it there")
	map.free()


func _mouse(c: Control, at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	c._gui_input(e)


func _tap(c: Control, at: Vector2) -> void:
	_mouse(c, at, true)
	_mouse(c, at, false)


func _test_view() -> void:
	var map := MapView.new()
	map.size = Vector2(180, 220)
	root.add_child(map)
	await process_frame
	_check(map.texture != null and map.map_size() == Vector2(720, 360), "the map art loads (720 x 360)")
	map.here = "Sanbi"
	map.center_on("Sanbi")
	var sanbi_at := map.offset + map.map_pos("Sanbi")
	_check(sanbi_at.distance_to(map.size / 2.0) < 2.0, "the map opens centred on where Sinoi is")
	_check(map.place_at(sanbi_at + Vector2(3, 3)) == "Sanbi" and map.place_at(sanbi_at + Vector2(60, 60)) != "Sanbi", "a tap near a place picks it")
	# Drag to look around; it stops at the map's edge.
	var picked := ["?"]
	map.picked.connect(func(id: String) -> void: picked[0] = id)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = Vector2(90, 110)
	map._gui_input(e)
	var m := InputEventMouseMotion.new()
	m.position = Vector2(90 + 5000, 110)
	map._gui_input(m)
	e.pressed = false
	e.position = m.position
	map._gui_input(e)
	_check(map.offset.x == 0.0 and picked[0] == "?", "dragging moves the map, up to its edge, and picks nothing")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	var forway_at := map.offset + map.map_pos("Forway")
	tap.position = forway_at
	map._gui_input(tap)
	tap.pressed = false
	map._gui_input(tap)
	_check(picked[0] == "Forway" and map.selected == "Forway", "tapping a place picks it")
	# Zoomed out, the whole map's width fits and places stay where they are on it.
	map.zoom = map.fit_zoom()
	map.center_on("Sanbi")
	_check(is_equal_approx(map.map_size().x * map.zoom, map.size.x), "fit zoom shows the whole width")
	_check(map.screen_pos("Sanbi").x > 0.0 and map.screen_pos("Sanbi").x < map.size.x, "zoomed out, Sanbi is on screen")
	_check(map.place_at(map.screen_pos("Deltacross")) == "Deltacross", "taps find places when zoomed out too")
	map.zoom = 1.0
	map.center_on("Sanbi")
	_check(map.screen_pos("Sanbi").distance_to(map.size / 2.0) < 2.0, "back at 1x, centred on Sinoi")
	map.queue_free()


## Wide screens (issue #532): the place panel docks on the right, the map
## stops at it, and the controller's tabs and d-pad hops work.
## Issue #606: on a wide screen, coming from home, the panel slides in with
## the zoom: no empty column beside the zoomed-out map.
func _test_dock_slides_in() -> void:
	var save := root.get_node("/root/SaveManager")
	var real_path: String = save.save_path
	save.save_path = "user://test_docked_save.json"
	save.data = save.default_data()
	save.data.play.intro_seen = true
	save.data.location = "Sanbi"
	MapOpening.from_home()
	var screen: Control = load("res://scenes/play_map.tscn").instantiate()
	root.add_child(screen)
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(640, 360)
	for i in 3:
		await process_frame
	_check(screen._zooming and screen._popup.visible, "zooming in, the panel is there already")
	_check(screen._map.offset_right > -(screen.POPUP_W + 4.0) + 1.0, "early in the zoom the map has most of the width (%.0f)" % screen._map.offset_right)
	_check(screen._popup.position.x > screen.size.x - screen.POPUP_W - 2.0 + 1.0, "and the panel is still sliding in from the right")
	screen.finish_zoom()
	for i in 2:
		await process_frame
	_check(is_equal_approx(screen._map.offset_right, -(screen.POPUP_W + 4.0)) and is_equal_approx(screen._popup.position.x, roundf(screen.size.x - screen.POPUP_W - 2.0)), "after the zoom the panel is docked")
	screen.queue_free()
	await process_frame
	save.save_path = real_path


func _test_docked() -> void:
	var save := root.get_node("/root/SaveManager")
	var real_path: String = save.save_path
	save.save_path = "user://test_docked_save.json"   # never touch a real save
	save.data = save.default_data()
	save.data.play.intro_seen = true
	save.data.location = "Sanbi"
	for wide in [false, true]:
		var screen: Control = load("res://scenes/play_map.tscn").instantiate()
		root.add_child(screen)
		screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
		screen.size = Vector2(640, 360) if wide else Vector2(201, 426)   # game units: 1280 x 720 and a Pixel 8 Pro at 2x
		for i in 6:
			await process_frame
		screen.finish_zoom()
		for i in 6:
			await process_frame
		_check(screen.docked() == wide, "%s: docked is %s" % [screen.size, wide])
		if wide:
			_check(screen._popup.visible and screen._selected == "Sanbi", "docked, the panel opens on Sinoi's place")
			_check(is_equal_approx(screen._map.offset_right, -(screen.POPUP_W + 4.0)), "the map stops at the panel")
			_check(screen._popup.position.x + screen._popup.size.x <= screen.size.x and screen._popup.position.x >= screen.size.x - screen.POPUP_W - 4.0, "the panel sits on the right")
			_check(screen._popup.size.y > screen.size.y * 0.7, "the panel runs the screen's height")
			_check(screen.next_place("Sanbi", Vector2.RIGHT) == "Aldemeri" and screen.next_place("Sanbi", Vector2.LEFT) == "Forway", "the d-pad hops to the nearest place that way")
			var right := InputEventJoypadButton.new()
			right.button_index = JOY_BUTTON_DPAD_RIGHT
			right.pressed = true
			root.get_node("PadInput").use("pad")
			_check(screen._tab == "place", "it starts on his town's panel (issue #1065)")
			screen.set_tab("world")
			screen._input(right)
			_check(screen._selected == "Aldemeri", "on the world tab, the d-pad picks the next place")
			screen.close_popup()
			_check(screen._popup.visible and screen._selected == "Sanbi", "closing goes back to Sinoi's place, still docked")
			screen.set_tab("world")
			var r1 := InputEventJoypadButton.new()
			r1.button_index = JOY_BUTTON_RIGHT_SHOULDER
			r1.pressed = true
			screen._input(r1)
			_check(screen._tab == "place", "R1 switches to the place tab")
			screen._input(right)
			_check(screen._selected == "Sanbi", "on the place tab the d-pad leaves the map alone")
			screen.set_tab("world")
			_check(screen._away() and screen.go_back() and screen._tab == "place", "back on the world tab returns to his town's panel")
			screen.set_tab("world")
			_check(screen.uses_shoulders, "the map claims the shoulders")
			# #836: R1 goes world, place, Sinoi and round; the travel reel turns
			# on the triggers only on the place tab; the Sinoi tab's battery
			# opens his panel.
			for id in Travel.places():
				var place := str(id) if typeof(id) == TYPE_STRING else str(id.get("id", ""))
				if place != "Sanbi":
					screen.select_place(place)
					if screen._reel != null:
						break
			await process_frame
			var reel: ReelPicker = screen._reel
			_check(reel != null and not reel.triggers, "on the world tab the travel reel doesn't take the triggers")
			screen._input(r1)
			_check(screen._tab == "place" and reel.triggers, "on the place tab it does")
			screen._input(r1)
			_check(screen._tab == "sinoi" and not reel.triggers, "R1 again: the Sinoi tab, and the reel lets go of the triggers")
			_check(screen._battery.has_focus(), "his battery card takes focus")
			screen._input(r1)
			_check(screen._tab == "world", "and round to the world tab")
			var l1 := InputEventJoypadButton.new()
			l1.button_index = JOY_BUTTON_LEFT_SHOULDER
			l1.pressed = true
			screen._input(l1)
			_check(screen._tab == "sinoi", "L1 goes the other way round")
			_check(screen.go_back() and screen._tab == "place", "back on the Sinoi tab returns to his town's panel")
			root.get_node("PadInput").use("touch")
			screen._open_sinoi("energy")
			await process_frame
			var panels := root.find_children("*", "SinoiPanel", true, false)
			_check(panels.size() == 1 and panels[0]._items.size() >= 1 and str(panels[0]._items[0].id) == "energy", "his panel opens on his battery")
			_check(panels.size() == 1 and panels[0]._buttons.get_child_count() >= 1, "with what he can do about it here (sleep)")
			for p in panels:
				p.free()
		else:
			_check(is_equal_approx(screen._map.offset_right, 0.0), "on a phone the map keeps the whole width")
		screen.queue_free()
		await process_frame
	save.save_path = real_path


## The lands past the map's edge (issue #1002; Deovandski, 2026-12-22: "we can
## still port it over, and let the user pick it, but show the \"Too dangerous
## for Sinoi\" warning"): from the lore map (routes.json), at the map's edge,
## picked by a tap or the d-pad, and always off limits.
func _test_edge_lands() -> void:
	var lands := Travel.edge_lands()
	var ids := lands.map(func(e): return str(e.id))
	_check(ids.has("newland") and ids.has("whiteland") and ids.has("woodland") and ids.has("sunland"), "the four lands past the edge come from the lore map (%s)" % [ids])
	for e in lands:
		var id := str(e.id)
		var at := Vector2(float(e.x), float(e.y))
		_check(at.x < 0.03 or at.x > 0.97 or at.y < 0.04 or at.y > 0.96, "%s sits at the map's edge" % id)
		_check(Travel.off_limits_why(id) == "danger" and Travel.find("Sanbi", id).is_empty(), "%s is too dangerous: no way there" % id)
		_check(Travel.off_limits_text(id).begins_with("Too dangerous for Sinoi"), "%s shows the Too dangerous for Sinoi warning" % id)
		_check(Travel.edge_text(id).begins_with("A land past the map's edge"), "%s says which way it lies" % id)
		_check(Travel.point(id) == at, "%s is drawn on its own point" % id)
		_check(MapView.edge_dir(str(e.toward)).length() > 0.99, "%s has a way it lies (%s)" % [id, e.toward])
		var blocked := {"location": "Sanbi", "pearls": 99999}
		_check(str(Travel.go(blocked, id).reason) == "off_limits" and str(blocked.location) == "Sanbi", "travelling to %s is refused" % id)
	_check(Travel.places().all(func(p): return not Travel.is_edge(str(p.id))), "they aren't among the places he travels to")
	_check(MapView.edge_dir("south-west").is_equal_approx(Vector2(-1, 1).normalized()) and MapView.edge_dir("east") == Vector2.RIGHT, "the arrows point the way the lore says")
	if lands.is_empty():
		return
	# A tap on one picks it, like a place.
	var map := MapView.new()
	map.size = Vector2(180, 220)
	root.add_child(map)
	await process_frame
	map.zoom = 1.0
	map.center_on("newland")
	await process_frame
	map.queue_redraw()
	await process_frame
	var picked := ["?"]
	map.picked.connect(func(id: String) -> void: picked[0] = id)
	_tap(map, map.screen_pos("newland"))
	_check(picked[0] == "newland" and map.selected == "newland", "tapping Newland's arrow picks it")
	var hit: Array = map._edge_hits.filter(func(h): return str(h.id) == "newland")
	_check(hit.size() == 1 and Rect2(Vector2.ZERO, map.size).encloses(hit[0].rect.grow(-2.0)), "its name is drawn inside the view")
	if hit.size() == 1:
		_check(map.place_at((hit[0].rect as Rect2).get_center()) == "newland", "tapping its name picks it too")
	map.edge_lands = false
	_check(map.place_at(map.screen_pos("newland")) != "newland", "a map without them can't pick them")
	map.queue_free()
	# On the Play map: the pop-up shows him scared and the warning, and the
	# d-pad reaches it from the nearest place.
	var save := root.get_node("/root/SaveManager")
	var real_path: String = save.save_path
	save.save_path = "user://test_edge_save.json"   # never touch a real save
	save.data = save.default_data()
	save.data.play.intro_seen = true
	save.data.location = "Sanbi"
	var screen: Control = load("res://scenes/play_map.tscn").instantiate()
	root.add_child(screen)
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(201, 426)
	for i in 6:
		await process_frame
	screen.finish_zoom()
	await process_frame
	screen.select_place("newland")
	await process_frame
	var texts: Array = screen._popup.find_children("*", "Label", true, false).map(func(l): return str(l.text))
	_check(texts.any(func(t): return str(t).begins_with("Too dangerous for Sinoi")), "picking Newland shows the Too dangerous for Sinoi warning")
	_check(texts.any(func(t): return str(t).begins_with("A land past the map's edge, to the east.")), "and which way it lies")
	_check(screen._popup.find_children("*", "SinoiReaction", true, false).size() == 1, "with Sinoi scared")
	_check(screen._map.trip.is_empty() and screen._go == null, "and no way to travel there")
	var nearest := ""
	var best := INF
	for p in Travel.places():
		var d: float = screen._map.map_pos(str(p.id)).distance_to(screen._map.map_pos("newland"))
		if d < best:
			best = d
			nearest = str(p.id)
	_check(screen.next_place(nearest, (screen._map.map_pos("newland") - screen._map.map_pos(nearest)).normalized()) == "newland", "the d-pad reaches Newland from %s" % nearest)
	screen.queue_free()
	await process_frame
	save.save_path = real_path


## The map's top bar and bottom row (issue #186): icons, and the map kept
## at the top of its view when it's shorter than the view.
func _test_top_bar() -> void:
	_check(HudIcons.backpack() != null and HudIcons.backpack().get_width() == 9, "the backpack icon is 9 x 9")
	for style in HudIcons.STYLES:
		var plain := HudIcons.level(false, style).get_image()
		var points := HudIcons.level(true, style).get_image()
		_check(plain.get_data() != points.get_data(), "the %s level icon looks different with a skill point waiting" % style)
	var view := MapView.new()
	view.size = Vector2(200, 4000)
	view.align = 0.0
	view.zoom = 1.0
	_check(view.offset.y == 0.0, "with align 0, a map shorter than its view sits at the top")
	view.align = 0.5
	view.zoom = 1.0
	_check(view.offset.y > 0.0, "with align 0.5 it sits in the middle")
	view.free()


## Today's fish under each place's name on the map (Deovandski, 2026-12-13,
## #785): every travelable place with water, each fish once, only fish that
## live there, and why (the weather, the season).
func _test_map_fish() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var rows := MapFish.all(save)
	_check(not rows.is_empty(), "some places have fish biting more today (%d)" % rows.size())
	for place in rows:
		_check(not Travel.off_limits(place) and not Travel.fishing(place).is_empty(), "%s: a place he can go and fish" % place)
		var lives := FishCatalog.at_place(place).map(func(f): return str(f.id))
		var seen := {}
		for f in rows[place]:
			_check(lives.has(str(f.id)) or str(f.id) == "hash", "%s: %s lives there" % [place, f.id])
			_check(not seen.has(str(f.id)), "%s: %s once" % [place, f.id])
			seen[str(f.id)] = true
			_check(not (f.reasons as Array).is_empty(), "%s: %s says why" % [place, f.id])
	for p in ["Hifuna", "Gandew", "Bahyum"]:
		_check(not rows.has(p), "%s, where he never goes: no fish row" % p)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
