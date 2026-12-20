extends Node
## The road's circles (issue #456): every road's circles come from the lore
## map's data, one point per circle; the journey stops Sinoi on each, zooms
## in, draws the trip's circles as stepping stones (darker where he slept,
## with where he slept above them, and the road inns known ahead), and
## remembers where he slept. Run:
##   godot --headless --path game res://tests/route_stones.tscn   # look for STONES OK

var _failures := 0


func _ready() -> void:
	await get_tree().process_frame
	_test_circles()
	_test_two_roads()
	await _test_journey()
	if _failures == 0:
		print("STONES OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _test_circles() -> void:
	var short := []
	for r in Travel.routes():
		if Travel.circles(str(r.from), str(r.to), str(r.get("via", ""))).size() != int(r.circles):
			short.append("%s-%s" % [r.from, r.to])
	_check(short.is_empty(), "every road has one circle on the map per circle it takes (not: %s)" % [short])
	var there := Travel.circles("Forway", "Sanbi")
	var back := Travel.circles("Sanbi", "Forway")
	var path := Travel.path("Forway", "Sanbi")
	_check(there.size() == 6 and (there[0].at as Vector2).is_equal_approx(path[1]) and (there[5].at as Vector2).is_equal_approx(path[6]), "Forway to Sanbi: its 6 circles, between its two towns")
	_check(not back.is_empty() and (back[0].at as Vector2).is_equal_approx(there[5].at) and (back[5].at as Vector2).is_equal_approx(there[0].at), "and the way back meets them the other way round")
	_check((there[0].color as Color).is_equal_approx(Color("00e5e5")), "a circle has its colour from the lore map (Forway to Sanbi is cyan, #994)")
	_check(Travel.circles("Sanbi", "Nowhere").is_empty(), "no circles where there's no road")


## Two roads between the same places (issue #987): Triangle to Endlessfog is 15
## circles by the north, or 17 by Sandwich. The trip takes the shorter, and its
## leg draws that road's own circles, never the other's. The player picks the
## destination, never the road (Deovandski, 2026-12-19): the southern road is
## how Triangle reaches Sandwich, 8 circles.
func _test_two_roads() -> void:
	var north := Travel.circles("Triangle", "Endlessfog")
	var south := Travel.circles("Triangle", "Endlessfog", "Sandwich")
	_check(north.size() == 15 and south.size() == 17, "Triangle to Endlessfog: 15 circles by the north, 17 by Sandwich")
	_check(not (north[0].at as Vector2).is_equal_approx(south[0].at), "the two roads leave Triangle on different circles")
	_check((north[14].at as Vector2).is_equal_approx(south[16].at), "and meet at Endlessfog's last circle")
	var back := Travel.circles("Endlessfog", "Triangle", "Sandwich")
	_check(back.size() == 17 and (back[0].at as Vector2).is_equal_approx(south[16].at), "the Sandwich road the other way round")
	_check(Travel.path("Triangle", "Endlessfog", "Sandwich").size() == 19, "its path: Triangle, its 17 circles, Endlessfog")
	_check(Travel.circles("Triangle", "Endlessfog", "Nowhere").is_empty(), "no circles for a road that isn't there")
	var trip := Travel.find("Triangle", "Endlessfog")
	_check(int(trip.get("circles", 0)) == 15 and str(trip.legs[0].get("via", "x")) == "", "the trip takes the shorter road, by the north")
	_check(Travel.circles(str(trip.legs[0].from), str(trip.legs[0].to), str(trip.legs[0].via)).size() == int(trip.legs[0].circles), "and its leg draws that road's own circles")
	_check(Travel.water(trip) == "all" and Travel.is_water("Triangle", "Endlessfog", "Sandwich"), "both are at sea")
	var to_sandwich := Travel.find("Triangle", "Sandwich")
	_check(int(to_sandwich.get("circles", 0)) == 8 and to_sandwich.legs.size() == 1, "Triangle to Sandwich: 8 circles, the southern road (not round by Endlessfog)")
	var stones := Travel.circles("Triangle", "Sandwich")
	_check(stones.size() == 8 and (stones[0].at as Vector2).is_equal_approx(south[1].at), "it leaves Triangle on the Sandwich road's second circle (269)")


func _test_journey() -> void:
	var sm := get_node("/root/SaveManager")
	sm.save_path = "user://route_stones_save.json"   # never touch a real save
	sm.data = sm.default_data()
	var save: Dictionary = sm.data
	save.play.intro_seen = true
	save.location = "Forway"
	save.play.journey = {"from": "Forway", "to": "Sanbi", "day": 1, "at": 2, "slips": 0, "nights": 2, "back": false, "walked": 2, "sleep": "", "camp": "", "way": "shared", "slept": {"0": "campfire", "1": "pearl"}}
	var j: JourneyScreen = load("res://scenes/journey.tscn").instantiate()
	get_tree().root.add_child(j)
	await get_tree().process_frame
	j._busy = true
	var dots := Travel.circles("Forway", "Sanbi")
	var on := true
	for k in dots.size():
		on = on and j._point_at(j._stops[k + 1]).is_equal_approx(dots[k].at)
	_check(on, "each stop on the road is a circle on the map")
	var map: MapView = j._map
	_check(is_equal_approx(map.zoom, JourneyScreen.ZOOM) and JourneyScreen.ZOOM == 2.0, "the map is twice as close on the road")
	_check(map.stones.size() == 6, "the trip's 6 circles are on the map")
	_check(bool(map.stones[0].passed) and bool(map.stones[1].passed) and not bool(map.stones[2].passed), "the circles he slept at are marked")
	_check(map.stones[0].icon == HudIcons.icon("campfire") and map.stones[1].icon == HudIcons.icon("inn"), "with where he slept: a campfire, then a road inn")
	var inns := true
	for k in range(2, 6):
		inns = inns and (map.stones[k].icon == HudIcons.icon("inn")) == (RoadNights.inn_at(j._trip, k) != "")
	_check(inns, "the road inns ahead show before he gets there")
	_check(not map.stones_back, "the chevrons point to Sanbi")
	j._sleep({"id": "campfire", "price": 0}, 2, 0)
	_check(str(save.play.journey.slept.get("2", "")) == "campfire" and bool(map.stones[2].passed), "a night is remembered on its circle")
	j.queue_free()
	for p in sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _check(ok: bool, what: String) -> void:
	if ok:
		print("ok   " + what)
	else:
		_failures += 1
		push_error("FAIL: " + what)
