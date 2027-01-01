extends SceneTree
## Weather (issue #145): the same every time you look, by climate, and it
## changes which fish bite.

var _failures := 0


func _init() -> void:
	# Same day and place: same weather, always.
	_check(Weather.at(5, "Sanbi") == Weather.at(5, "Sanbi"), "the weather doesn't change when you look again")
	for d in range(1, 40):
		_check(Weather.kinds().has(Weather.at(d, "Sanbi")), "day %d's weather is a known kind" % d)
	_test_shared()
	# Every kind turns up over two years at Sanbi.
	var seen := {}
	for d in range(1, 731):
		seen[Weather.at(d, "Sanbi")] = true
	_check(seen.size() == Weather.kinds().size(), "every weather turns up at Sanbi in two years (%s)" % [seen.keys()])
	# Effects.
	_check(Weather.difficulty("storm") > 0.0 and Weather.difficulty("fog") < 0.0 and Weather.difficulty("clear") == 0.0, "storms are harder, fog easier, clear as usual")
	var magatum := FishCatalog.entry("magatum")
	_check(Weather.bite("storm", magatum) == 0.0, "no Magatum in a storm")
	_check(Weather.bite("cloudy", magatum) > 1.0, "more Magatum when it's cloudy")
	_check(Weather.bite("rain", magatum) < 1.0, "fewer Magatum in the rain")
	_check(Weather.bite("clear", magatum) == 1.0, "clear changes nothing")
	var hash_fish := {}
	for f in FishCatalog.entries():
		if f.has("hash_of"):
			hash_fish = f
			break
	if not hash_fish.is_empty():
		_check(Weather.bite("fog", hash_fish) > 1.0, "fog brings out the Hash fish")
	_check(Weather.label("rain") == "Rain", "the name to show")
	_check(Weather.describe("clear") == "Fish bite as usual.", "clear's description")
	_check(Weather.describe("storm").contains("Harder fights.") and Weather.describe("storm").contains("No "), "a storm's description: %s" % Weather.describe("storm"))
	# Trip.pick never gives a fish the weather keeps away.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var got_magatum := false
	var ocean := {}
	for i in 400:
		var f := Trip.pick("ocean", false, rng, "Sanbi", "storm")
		ocean[str(f.get("id", ""))] = true
		if str(Trip.pick("lake", false, rng, "", "storm").get("id", "")) == "karkoi":
			got_magatum = true
	_check(not ocean.has("magatum") and ocean.has("sanbi"), "no Magatum in a stormy ocean off Sanbi (%s)" % [ocean.keys()])
	_check(not got_magatum, "no Karkoi in a stormy lake")
	var clear_ocean := {}
	for i in 400:
		clear_ocean[str(Trip.pick("ocean", false, rng, "", "clear").get("id", ""))] = true
	_check(clear_ocean.has("magatum"), "Magatum is back when it clears up")
	_check(Weather.icon("rain") != null and Weather.icon("rain").get_width() == 9, "each weather has a 9x9 icon")
	# Seasons (issue #160): the weather and the fish change with them.
	_check(Weather.difficulty("snow") > 0.0 and Weather.bite("snow", FishCatalog.entry("bagnazu")) == 0.0, "snow: harder fights, no Bagnazu")
	_check(Weather.icon("snow") != null and Weather.label("snow") == "Snow", "snow has an icon and a name")
	_check(is_equal_approx(Seasons.bite("winter", magatum), 0.4) and Seasons.bite("summer", magatum) > 1.0, "Magatum: few in winter, more in summer")
	_check(Seasons.bite("winter", hash_fish) == 1.0 if not hash_fish.is_empty() else true, "Hash fish don't follow the seasons")
	_check(Seasons.describe("winter").contains("More Sanbi") and Seasons.describe("winter").contains("Fewer"), "the season's description: %s" % Seasons.describe("winter"))
	var counts := {"winter": 0, "summer": 0}
	for season in counts:
		var r := RandomNumberGenerator.new()
		r.seed = 5
		for i in 2000:
			if str(Trip.pick("ocean", false, r, "Sanbi", "", season).get("id", "")) == "magatum":
				counts[season] += 1
	_check(counts.winter * 2 < counts.summer, "a winter trip brings far fewer Magatum than a summer one (%d vs %d)" % [counts.winter, counts.summer])
	_test_chips()
	_test_positive_chips()

	if _failures == 0:
		print("All weather tests passed.")
	quit(1 if _failures > 0 else 0)


## Vraki's own weather, the same in every game (issue #1173): the Atlas's
## examples come out as they are there, and each place has its climate.
func _test_shared() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/vraki_weather_examples.json"))
	var w := Weather.vraki()
	var wrong := 0
	for e in data.examples:   # day, half timehunk, x, y, climate, weather, degrees, humidity, wetness, fog, wind
		var got := w.at(int(e[0]), int(e[1]), float(e[2]), float(e[3]), w.climate(str(e[4])))
		if str(got.kind) != str(e[5]) or absf(float(got.temp) - float(e[6])) > 0.00001 or absf(float(got.humidity) - float(e[7])) > 0.00001 or absf(float(got.wet) - float(e[8])) > 0.00001 or bool(got.fog) != bool(e[9]):
			wrong += 1
	_check(data.examples.size() >= 400 and wrong == 0, "the Atlas's %d examples (%d wrong)" % [data.examples.size(), wrong])
	_check(VrakiDate.day_number(1) == 1015 * 365 + 85 + 110 + 85 + 38, "day 1 is Adrian 39th, 1015 A.G., as the Atlas counts days")
	for p in Travel.places():
		_check(not Weather.spot(str(p.id)).is_empty() and Weather.climate(str(p.id)).has("odds"), "%s has a spot and a climate" % p.id)
	_check(Weather.at(5, "Nowhere at all") == "clear", "a place that isn't on the map is clear")
	var days := {}
	for place in ["Sanbi", "Gandew", "Endlessfog", "Endlessboil", "Triangle", "Waterfall", "Old Fuhrair"]:
		var n := {}
		for d in range(1, 731):
			var kind := Weather.at(d, place)
			n[kind] = int(n.get(kind, 0)) + 1
			if kind == "snow" and place == "Sanbi":
				_check(Seasons.of(d) == "winter", "snow at Sanbi only in winter (day %d)" % d)
		days[place] = n
	_check(int(days.Gandew.clear) > 500, "Gandew is mostly clear (%d of 730 days)" % days.Gandew.clear)
	_check(int(days.Endlessfog.fog) > 200 and not days.Endlessfog.has("clear"), "Endlessfog never clears up (%s)" % days.Endlessfog)
	_check(int(days.Triangle.storm) > 2 * int(days.Sanbi.storm), "Triangle's coast has the storms (%d, Sanbi %d)" % [days.Triangle.storm, days.Sanbi.storm])
	_check(int(days.Waterfall.rain) > 2 * int(days.Sanbi.rain), "it rains at Waterfall (%d, Sanbi %d)" % [days.Waterfall.rain, days.Sanbi.rain])
	_check(not days.Endlessboil.has("snow") and not days.Endlessfog.has("snow"), "no snow in Endlessboil or Endlessfog")
	_check(int(days["Old Fuhrair"].get("snow", 0)) > int(days.Sanbi.get("snow", 0)), "more snow up in the mountains")


## Weather and seasons as chips (issue #284).
func _test_chips() -> void:
	var rain := Weather.changes("rain")
	var e := Weather.effects("rain")
	_check(int(rain.fight) == (1 if Weather.difficulty("rain") > 0.001 else (-1 if Weather.difficulty("rain") < -0.001 else 0)), "the weather's fights")
	for id in rain.more:
		_check(float(e.bite[id]) > 1.0, "%s bites more in the rain" % id)
	for id in rain.fewer:
		_check(float(e.bite[id]) < 1.0, "%s bites less in the rain" % id)
	var clear := Weather.changes("clear")
	_check(clear.more.is_empty() and clear.fewer.is_empty() and int(clear.fight) == 0, "clear weather changes nothing")
	var winter := Seasons.changes("winter")
	_check(not winter.more.is_empty() and not winter.fewer.is_empty(), "winter changes some fish")
	for f in FishCatalog.entries():
		var b := Seasons.bite("winter", f)
		var where := "more" if b > 1.0 else ("fewer" if b < 1.0 and b > 0.0 else ("none" if b <= 0.0 else ""))
		_check(where == "" or (winter[where] as Array).has(f.id), "%s is under %s in winter" % [f.id, where])
	# Dark until caught, or sensed.
	var save := {"journal": {"sanbi": {"caught": 1}}, "play": {"progress": {"level": 1, "xp": 0, "points": 0, "skills": {"sense": 0}}}}
	_check(FishChips._known(save, "sanbi") and not FishChips._known(save, "fihi"), "a caught fish shows; an uncaught one is dark")
	var order: Array = Skills.config().skills.sense.order
	save.play.progress.skills.sense = 1
	_check(FishChips._known(save, str(order[0])), "Fish sense shows the fish it covers")
	_check(not FishChips._known(save, "hash"), "Hash fish stay dark until one's caught or sensed")
	save.journal["hash_sanbi"] = {"caught": 1}
	_check(FishChips._known(save, "hash"), "then they show")
	var row := FishChips.new(Weather.icon("rain"), rain, save, "Rain", Weather.describe("rain"))
	var chips := row.get_children().filter(func(c): return c is FishChips.Chip).size()
	_check(chips == rain.more.size() + rain.fewer.size() + rain.none.size() + (1 if int(rain.fight) != 0 else 0), "a chip per change (%d)" % chips)
	row.free()


## The map's place pop-up and a trip show only the fish there will be more
## of (issue #494).
func _test_positive_chips() -> void:
	var winter := Seasons.changes("winter")
	var save := {"journal": {}, "play": {"progress": {"level": 1, "xp": 0, "points": 0, "skills": {"sense": 0}}}}
	var row := FishChips.new(Seasons.icon("winter"), winter, save, "Winter", Seasons.describe("winter"), true)
	var chips := row.get_children().filter(func(c): return c is FishChips.Chip)
	_check(chips.size() == winter.more.size() + (1 if int(winter.get("fight", 0)) != 0 else 0), "only the more-of fish (%d of %d)" % [chips.size(), winter.more.size() + winter.fewer.size() + winter.none.size()])
	_check(chips.all(func(c): return c.mark > 0 or c.fight), "no red or grey fish")
	row.free()
	_check(FishChips.has_positive({"more": ["sanbi"], "fewer": [], "none": []}) and not FishChips.has_positive({"more": [], "fewer": ["sanbi"], "none": ["fihi"]}), "a row of only fewer fish isn't shown")
	var fewer := FishChips.new(null, {"more": [], "fewer": ["sanbi"], "none": []}, save, "Fog", "Fewer fish.", true)
	_check(not fewer.get_children().any(func(c): return c is Label and c.text == "Fewer fish."), "and fewer left out isn't \"as usual\"")
	fewer.free()


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", label)
