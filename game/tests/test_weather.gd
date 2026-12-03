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
		var f := Trip.pick("ocean", false, rng, "", "storm")
		ocean[str(f.get("id", ""))] = true
		if str(Trip.pick("lake", false, rng, "", "storm").get("id", "")) == "karkoi":
			got_magatum = true
	_check(not ocean.has("magatum") and ocean.has("sanbi"), "no Magatum in a stormy ocean, only Sanbi (%s)" % [ocean.keys()])
	_check(not got_magatum, "no Karkoi in a stormy lake")
	var clear_ocean := {}
	for i in 400:
		clear_ocean[str(Trip.pick("ocean", false, rng, "", "clear").get("id", ""))] = true
	_check(clear_ocean.has("magatum"), "Magatum is back when it clears up")
	_check(Weather.icon("rain") != null and Weather.icon("rain").get_width() == 9, "each weather has a 9x9 icon")
	if _failures == 0:
		print("All weather tests passed.")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", label)
