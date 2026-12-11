extends SceneTree
## Weather (issue #145): the same every time you look, by climate, and it
## changes which fish bite.

var _failures := 0


func _init() -> void:
	# Same day and place: same weather, always.
	_check(Weather.at(5, "Sanbi") == Weather.at(5, "Sanbi"), "the weather doesn't change when you look again")
	for d in range(1, 40):
		_check(Weather.kinds().has(Weather.at(d, "Sanbi")), "day %d's weather is a known kind" % d)
	# Climates: places of their own, else the market region, else default.
	_check(Weather.climate_of("Triangle") == "Triangle", "Triangle has its own climate")
	_check(Weather.climate_of("Nowhere at all") == "default", "an unknown place uses default")
	# The desert is mostly clear; Endlessfog is mostly foggy.
	var clear := 0
	var fog := 0
	for d in range(1, 301):
		if Weather.at(d, "Gandew") == "clear":
			clear += 1
		if Weather.at(d, "Endlessfog") == "fog":
			fog += 1
	_check(clear > 200, "Gandew is mostly clear (%d of 300 days)" % clear)
	_check(fog > 100, "Endlessfog is often foggy (%d of 300 days)" % fog)
	# Every kind turns up somewhere over a year at Sanbi.
	var seen := {}
	for d in range(1, 366):
		seen[Weather.at(d, "Sanbi")] = true
	_check(seen.size() == Weather.kinds().size(), "every weather turns up at Sanbi in a year (%s)" % [seen.keys()])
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
	# Seasons (issue #160): the weather's odds and the fish change with them.
	var snow_days := 0
	var summer_snow := 0
	var warm_snow := 0
	for d in range(1, 366 * 2):
		var w := Weather.at(d, "Sanbi")
		if w == "snow":
			snow_days += 1
			if Seasons.of(d) != "winter":
				summer_snow += 1
		if Weather.at(d, "Endlessfog") == "snow" or Weather.at(d, "Gandew") == "snow":
			warm_snow += 1
	_check(snow_days > 0 and summer_snow == 0, "snow falls at Sanbi only in winter (%d days in two years)" % snow_days)
	_check(warm_snow == 0, "no snow in warm places (Endlessfog, the desert)")
	var winter := Weather.season_odds("sanbi_coast", "winter")
	var summer := Weather.season_odds("sanbi_coast", "summer")
	_check(float(winter.snow) > 0.0 and float(winter.rain) < float(summer.rain), "winter turns most of the rain to snow")
	_check(float(summer.clear) > float(Weather.season_odds("sanbi_coast", "fall").clear), "summer is clearer than fall")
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
