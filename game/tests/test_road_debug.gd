extends SceneTree
## Dev Mode's road tools (Deovandski, 2026-12-22): the odds the debug world
## map shows on every circle (RoadEvents.odds) are what the road really rolls,
## Debug › Road events is grouped by kind, and every road event has a yellow
## or green review light (RoadEventStatus, data/road_event_status.json).
##   godot --headless --path game -s res://tests/test_road_debug.gd

var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_odds_add_up()
	_test_odds_match_rolls()
	_test_groups()
	_test_status()
	await _test_screens()
	if _failures == 0:
		print("All road debug tests passed.")
	quit(1 if _failures > 0 else 0)


func _test_odds_add_up() -> void:
	var trip := Travel.find("Sanbi", "Triangle")
	for season in Seasons.ALL:
		for i in int(trip.circles):
			var o := RoadEvents.odds(season, trip, i)
			var sum := 0.0
			for id in o.events:
				sum += float(o.events[id])
			_check(absf(sum - float(o.encounter)) < 0.0001, "%s circle %d: the events' odds add up to an encounter's" % [season, i])
			_check(float(o.any) <= 1.0 and absf(float(o.any) - float(o.encounter) - float(o.omen) - float(o.legend) - float(o.forage)) < 0.0001, "%s circle %d: anything is the sum of its parts, at most 1" % [season, i])
	_check(RoadEvents.odds("summer", trip, 999).any == 0.0, "no odds past the trip's end")
	var summer := RoadEvents.odds("summer", trip, 0)
	var winter := RoadEvents.odds("winter", trip, 0)
	_check(float(summer.encounter) > float(winter.encounter), "more trouble in summer than winter (%.3f, %.3f)" % [summer.encounter, winter.encounter])


## Over many days of one season, how often each circle rolls an encounter, a
## sign, a legend and a find is about what odds() says.
func _test_odds_match_rolls() -> void:
	var trip := Travel.find("Sanbi", "Triangle")
	var season := "summer"
	var days := []
	for day in range(1, 6000):
		if Seasons.of(day) == season:
			days.append(day)
	var want := {"encounter": 0.0, "omen": 0.0, "legend": 0.0, "forage": 0.0}
	var got := {"encounter": 0.0, "omen": 0.0, "legend": 0.0, "forage": 0.0}
	for i in int(trip.circles):
		var o := RoadEvents.odds(season, trip, i)
		for k in want:
			want[k] += float(o[k]) * days.size()
		for day in days:
			var r := RoadEvents.roll(day, trip, i)
			if got.has(str(r.get("kind", ""))):
				got[str(r.kind)] += 1.0
	for k in want:
		var expected: float = want[k]
		var seen: float = got[k]
		_check(absf(seen - expected) <= maxf(4.0 * sqrt(expected), 6.0), "%s: rolled %d times, the odds say %.0f (%d days)" % [k, seen, expected, days.size()])


func _test_groups() -> void:
	var seen := {}
	var groups := RoadEvents.groups()
	for g in groups:
		_check(str(g.name) != "" and not (g.events as Array).is_empty(), "group %s has a name and events" % g.kind)
		for e in g.events:
			_check(str(e.kind) == str(g.kind), "%s is in its own kind's group" % e.id)
			_check(not seen.has(str(e.id)), "%s is in one group only" % e.id)
			seen[str(e.id)] = true
	_check(seen.size() == (RoadEvents.config().get("events", []) as Array).size(), "every road event is in a group (%d)" % seen.size())
	_check(str(groups[0].kind) == RoadEvents.KINDS[0], "the groups come in KINDS' order")


func _test_status() -> void:
	var listed: Dictionary = RoadEventStatus.all()
	for e in RoadEvents.config().get("events", []):
		_check(listed.has(str(e.id)), "%s has a review light in road_event_status.json" % e.id)
	_check(listed.has("night"), "the night card has a review light")
	for id in listed:
		_check(id == "night" or not RoadEvents.event(str(id)).is_empty(), "%s in road_event_status.json is a road event" % id)
		_check(RoadEventStatus.STATES.has(str(listed[id])), "%s is review or approved" % id)
	_check(RoadEventStatus.state("no_such_event") == "review", "an event not listed waits for review")
	_check(RoadEventStatus.light("no_such_event") == GameStatus.icon("testing"), "to review is the yellow light")
	_check(RoadEventStatus.group_light([]) == GameStatus.icon("testing"), "an empty group isn't green")


func _test_screens() -> void:
	var road: Node = load("res://scenes/road_test.tscn").instantiate()
	root.add_child(road)
	await process_frame
	await process_frame
	var groups: OptionButton = road.get("_group_picker")
	var events: OptionButton = road.get("_event_picker")
	_check(groups.item_count == RoadEvents.groups().size() + 1, "Road events: a group for each kind, and the nights (%d)" % groups.item_count)
	var lit := 0
	for i in groups.item_count:
		lit += 1 if groups.get_item_icon(i) != null else 0
	_check(lit == groups.item_count, "a light on every group")
	var first: Dictionary = RoadEvents.groups()[0]
	_check(events.item_count == (first.events as Array).size() and events.get_item_icon(0) != null, "the first group's events, each with its light")
	road.call("_pick_group", groups.item_count - 1)
	_check(events.item_count == 1, "the nights group holds the night card")
	road.queue_free()
	await process_frame

	var map: Node = load("res://scenes/world_map.tscn").instantiate()
	root.add_child(map)
	await process_frame
	await process_frame
	var view: MapView = map.get("_map")
	_check(view.marks.size() > 100, "the debug world map marks every circle (%d)" % view.marks.size())
	var shown := view.marks.filter(func(m): return str(m.text) != "")
	_check(not shown.is_empty(), "and their odds")
	map.call("_on_mark", 0)
	_check(view.mark_selected == 0 and str(map.get("_info").text).contains("%"), "a tapped circle tells its odds")
	map.set("_odds_key", "off")
	map.call("_refresh_marks")
	_check(view.marks.is_empty(), "odds off: no marks")
	map.queue_free()
	await process_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", what)
