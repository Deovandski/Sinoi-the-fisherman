extends SceneTree
## Who is in the streets of the towns (CityLife; white paper chapter 9, "The
## streets"). Run headless:
##   godot --headless --path game -s res://tests/test_city_life.gd   # look for CITY LIFE OK
## - people walk only on ground, boats only on the water, and wagons never swim;
## - a larger town has more of them, a village a few, and nobody walks at Cruro or
##   inside an embassy;
## - traders come in and leave again by day, and none sets out at night;
## - wherever a trader may stop, in every town, there's a way out again;
## - Deltacross's ferry has a boat at every stop at all hours, and most of them
##   crossing in the early morning;
## - an embassy has its guard and its Wingas, more often at Sunnulow; another town
##   on a road sees one fly over; none flies inside Sundeath's mountain;
## - with Reduce flashing and motion everybody stands still;
## - a frame costs next to nothing, in the town with the most people.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	AccessSettings.calm = false
	_test_ground()
	_test_how_many()
	_test_traders()
	_test_ways_out()
	_test_ferry()
	_test_sky()
	_test_calm()
	_test_cost()
	if _failures == 0:
		print("CITY LIFE OK")
	quit(1 if _failures > 0 else 0)


func _life(place: String, view := "", night := false, sunnulow := false) -> CityLife:
	var life := CityLife.new()
	root.add_child(life)
	life.show_view(place, view if view != "" else CityViews.entry(place), night, sunnulow)
	return life


## `seconds` go by.
func _pass(life: CityLife, seconds: float, each := Callable()) -> void:
	for i in int(seconds * 20.0):
		life._process(0.05)
		if each.is_valid():
			each.call()


func _views() -> Array:
	var out := []
	for p in Travel.places():
		if not Travel.is_edge(str(p.id)):
			for v in CityViews.all(str(p.id)):
				out.append([str(p.id), v])
	return out


func _test_ground() -> void:
	for pair in _views():
		var life := _life(pair[0], pair[1])
		if life.folk.is_empty():
			life.free()
			continue
		var rows := CityViews.rows(pair[1])
		var wrong := {}
		_pass(life, 12.0, func():
			for w in life.folk:
				# Off the middle of their cell, a walker may graze the next one.
				var cell := Vector2i((((life._spot(w).at as Vector2) - (w.off as Vector2)) / CityViews.CELL).floor())
				if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[cell.y].length():
					wrong[w.look + " off the picture"] = true
				elif not (CityLife.KEEL if w.look == "boat" else CityLife.FOOT).has(rows[cell.y][cell.x]):
					wrong["%s on %s" % [w.look, rows[cell.y][cell.x]]] = true)
		_check(wrong.is_empty(), "%s: everybody keeps to their ground (%s)" % [pair[1], wrong.keys()])
		_check(life.folk.any(func(w): return w.far.size() > 1), "%s: and they move" % pair[1])
		life.free()


func _count(life: CityLife, look: String) -> int:
	return life.folk.filter(func(w): return w.look == look).size()


func _test_how_many() -> void:
	var sanbi := _life("Sanbi")
	var small := _life("Cocona Island")
	_check(_count(sanbi, "people") == 70, "Sanbi's streets are full (%d)" % _count(sanbi, "people"))
	_check(_count(small, "people") == 4, "a village has a few (%d)" % _count(small, "people"))
	_check(_count(sanbi, "wagon") > 0 and _count(sanbi, "boat") > 0, "and it has wagons and boats")
	_check(_count(small, "wagon") == 0 and _count(small, "boat") > 0, "an island has boats and no wagon")
	_check(_life("Cruro").folk.filter(func(w): return w.look != "boat").is_empty(), "nobody walks at Cruro")
	for p in ["Sanbi", "Forway"]:
		var way := CityViews.way_to(p, "embassy")
		_check(_life(p, str(way.to)).folk.is_empty(), "%s: nobody inside its embassy" % p)
	_check(_count(_life("Gandew", "gandew-inside"), "people") > 20, "inside Gandew's mountain people walk too")


func _test_traders() -> void:
	var life := _life("Sanbi")
	var were := {}
	_pass(life, 150.0, func():
		for i in life.folk.size():
			var w: Dictionary = life.folk[i]
			if w.look != "people":
				were[i] = (were.get(i, {}) as Dictionary).merged({bool(w.inside): true}))
	_check(were.values().all(func(s): return s.size() == 2), "every trader came in and left again (%s)" % [were])
	life.show_view("Sanbi", "Sanbi", true)
	_pass(life, 90.0)   # who was on the way gets there
	var off := []
	_pass(life, 30.0, func():
		for w in life.folk:
			if w.look != "people" and life._spot(w).moves:
				off.append(w.look))
	_check(off.is_empty(), "at night no trader sets out (%s)" % [off.slice(0, 3)])


func _test_ways_out() -> void:
	for pair in _views():
		var life := _life(pair[0], pair[1])
		var stuck := []
		for g in life._gates:
			var grid := life._keel if g.boat else life._foot
			var stops: Array = life._stops[g.part]
			for i in range(0, stops.size(), 1 if g.boat else 25):   # every pier, and a street here and there
				if stops[i] != g.cell and grid.get_id_path(stops[i], g.cell).is_empty():
					stuck.append(stops[i])
		_check(stuck.is_empty(), "%s: a way out from every stop (%s)" % [pair[1], stuck.slice(0, 4)])
		_check(life.folk.all(func(w): return w.look == "people" or life._stops.has(w.part)), "%s: every trader has stops" % pair[1])
		life.free()
	# In Ganyrami's picture the river ends before the sea, so no boat gets to its piers.
	_check(_count(_life("Ganyrami"), "boat") == 0 and _count(_life("Tastyleaf"), "boat") > 1, "no boat where none gets in, and Tastyleaf keeps its own")


func _test_ferry() -> void:
	var rows := CityViews.rows("Deltacross")
	var under_way := []
	for hunk in [0, 4, 7, 12]:
		var life := CityLife.new()
		root.add_child(life)
		life.show_view("Deltacross", CityViews.entry("Deltacross"), hunk >= 8, false, hunk)
		_check(life.landings.size() == 6, "Deltacross's ferry has its six stops (%d)" % life.landings.size())
		var wrong := {}
		var called := {}
		_pass(life, 120.0, func():
			for f in life.ferries:
				called[f.to] = true
				var cell := Vector2i(((life._spot(f).at as Vector2) / CityViews.CELL).floor())
				if life._now >= float(f.start) and rows[cell.y][cell.x] != "w":
					wrong[rows[cell.y][cell.x]] = true)
		_check(wrong.is_empty() and called.size() > 2, "its boats keep to the water and go from stop to stop (%s, %s)" % [wrong.keys(), called.keys()])
		under_way.append(life.ferries.size())
		life.show_view("Deltacross", CityViews.entry("Deltacross"), false, false, 0)
		_pass(life, 5.0)
		_check(life.ferries.size() == 3, "and in the morning there are more again")
	_check(under_way == [3, 2, 1, 1], "most in the early morning, fewer towards the night (%s)" % [under_way])
	_check(_life("Sanbi").landings.is_empty(), "a town without a ferry has none")


func _flown(life: CityLife, seconds: float) -> int:
	var all := {}
	_pass(life, seconds, func():
		for f in life.flights:
			all[f.start] = true)
	return all.size()


func _test_sky() -> void:
	var sanbi := _life("Sanbi")
	_check(sanbi.embassy != Vector2.INF, "Sanbi's embassy has its guard")
	var plain := _flown(sanbi, 240.0)
	var late := _flown(_life("Sanbi", "", false, true), 240.0)
	_check(plain > 3 and late > plain, "Wingas come and go, more at Sunnulow (%d, %d)" % [plain, late])
	sanbi = _life("Sanbi")
	var lands: bool = [true, false].all(func(comes):
		var f := {"start": 0.0, "lasts": 10.0, "comes": comes, "angle": 1.0}
		sanbi._now = 9.99 if comes else 0.01
		var s := sanbi._winga(f)
		return (s.at as Vector2).distance_to(sanbi.embassy) < 1.0 and float(s.high) < 1.0)
	_check(lands, "on its doorstep")
	var road := _life("Midridge")
	_check(road.embassy == Vector2.INF and _flown(road, 240.0) > 1, "a town on a road without an embassy sees one fly over")
	_check(_flown(_life("Cocona Island"), 240.0) == 0, "none crosses the sea to an island")
	var under := _life("Sundeath", "Sundeath")
	_check(under.embassy == Vector2.INF and _flown(under, 240.0) == 0 and _count(under, "people") > 0, "inside Sundeath people walk and nothing flies")
	_check(_life("Sundeath").embassy != Vector2.INF, "its Wingas land outside, at the gate")
	var save: Dictionary = SaveManagerScript.default_data()
	var hunk := TimeKeeper.hunks().find_custom(func(h): return str(h.name) == Winga.leaves())
	var hours := range(0, int(TimeKeeper.DAY), 10).filter(func(m):
		save.play.clock = float(m)
		return Winga.leaving(save))
	_check(hunk >= 0 and not hours.is_empty() and hours.all(func(m): return TimeKeeper.index_at(float(m)) == hunk), "Sunnulow is when they leave (%s)" % [hours])


func _test_calm() -> void:
	AccessSettings.calm = true
	var life := _life("Sanbi")
	var at := life.folk.map(func(w): return life._spot(w).at)
	_pass(life, 20.0)
	_check(life.folk.map(func(w): return life._spot(w).at) == at and life.flights.is_empty(), "Reduce flashing and motion: everybody stands still")
	AccessSettings.calm = false


func _test_cost() -> void:
	var life := _life("Sanbi")
	_pass(life, 10.0)
	var most := 0
	var all := 0
	for i in 600:
		var t := Time.get_ticks_usec()
		life._process(0.016)
		var took := Time.get_ticks_usec() - t
		most = maxi(most, took)
		all += took
	print("  a frame in Sanbi: %.2f ms, the longest %.2f ms" % [all / 600000.0, most / 1000.0])
	_check(all / 600 < 2000, "a frame costs little (%d µs)" % (all / 600))


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		push_error("FAIL: " + what)
		print("FAIL: " + what)
