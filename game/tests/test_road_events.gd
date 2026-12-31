extends SceneTree
## Events on the road (issue #253): rolled like the weather, travel takes
## days, what events cost or give, and Danger sense.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	# A night at every circle (issue #260: "1 circle = 1 night").
	_check(RoadEvents.nights_for(13) == 13 and RoadEvents.nights_for(1) == 1, "a trip of 13 circles is 13 nights on the road")

	# Rolled like the weather: the same day, road and circle always roll the same.
	var trip := Travel.find("Sanbi", "Triangle")
	_check(not trip.is_empty() and RoadEvents.plan(12, trip) == RoadEvents.plan(12, trip), "a trip's rolls never change (no rerolls)")
	var differs := false
	for day in range(1, 30):
		differs = differs or RoadEvents.plan(day, trip) != RoadEvents.plan(1, trip)
	_check(differs, "another day, another road")
	var encounters := 0
	var omens := 0
	var circles := 0
	for day in range(1, 200):
		for r in RoadEvents.plan(day, trip):
			if r.kind == "encounter":
				encounters += 1
				var e := RoadEvents.event(str(r.id))
				var leg := RoadEvents.leg_at(trip, int(r.i))
				var region := str(leg.region)
				var here := RoadEvents.spot_at(trip, int(r.i))   # a faction's event: on its ground (#983); a creature's: on its lands (#999)
				_check(RoadEvents.can_meet(e, region, here.get("factions") if here.has("factions") else null, int(here.get("hash", 0)), here), "%s happens in its own region (%s)" % [r.id, region])
			else:
				omens += 1
		circles += int(trip.circles)
	var rate := float(encounters) / circles
	_check(rate > 0.07 and rate < 0.14, "about 10%% of circles hold an encounter (%.3f a circle)" % rate)
	_check(omens > 0, "and omens now and then")

	# The desert's edge (HusbandOutWorld M29; Deovandski, 2026-12-22): its circles roll The Desert's Edge,
	# whatever their road's table; the road's other circles keep the road's.
	var edge := "The Desert's Edge"
	var to_sweetlake := {"circles": 7, "legs": [{"from": "Sundeath", "to": "Sweetlake", "circles": 7}]}
	_check(str(RoadEvents.leg_at(to_sweetlake, 0).region) == edge and str(RoadEvents.leg_at(to_sweetlake, 2).region) == edge, "out of Sundeath toward Sweetlake, the first circles are the desert's edge")
	_check(str(RoadEvents.leg_at(to_sweetlake, 4).region) == "Freeish Forests", "past them, the road's own table (Freeish Forests)")
	var from_sweetlake := {"circles": 7, "legs": [{"from": "Sweetlake", "to": "Sundeath", "circles": 7}]}
	_check(str(RoadEvents.leg_at(from_sweetlake, 6).region) == edge and str(RoadEvents.leg_at(from_sweetlake, 2).region) == "Freeish Forests", "and the same the other way round")
	# On the water (HusbandOutWorld M31; Deovandski, 2026-12-22): a lake or river circle (teal) rolls Lakes &
	# Rivers and a sea circle (deep blue) Sea & Islands, whatever the road's table. The Sweetlake end of the
	# road is two lake circles.
	_check(str(RoadEvents.leg_at(from_sweetlake, 0).region) == "Lakes & Rivers" and str(RoadEvents.leg_at(from_sweetlake, 1).region) == "Lakes & Rivers", "the road's lake circles by Sweetlake roll Lakes & Rivers")
	var to_cruro := {"circles": 10, "legs": [{"from": "Sanbi", "to": "Cruro", "circles": 10}]}
	_check(str(RoadEvents.leg_at(to_cruro, 0).region) == "Sea & Islands" and str(RoadEvents.leg_at(to_cruro, 4).region) == "Lakes & Rivers", "Sanbi to Cruro: Sea & Islands on the sea, then Lakes & Rivers up the river")
	# The Cruro swamps keep their own table (Deovandski, 2026-12-22: "Keep the swamp table"), in deep green.
	_check(str(RoadEvents.leg_at(to_cruro, 9).region) == "Cruro Swamps & Sanbi Coast", "and Cruro Swamps & Sanbi Coast in the swamps")
	var midridge := {"circles": 8, "legs": [{"from": "Sundeath", "to": "Midridge", "circles": 8}]}
	var all_edge := true
	for i in 8:
		all_edge = all_edge and str(RoadEvents.spot_at(midridge, i).get("region", "")) == edge
	_check(all_edge, "every circle from Sundeath to Midridge is the desert's edge")
	_check(not RoadEvents.events_in(edge, null).is_empty(), "the desert's edge has events of its own")

	# The data: every choice does something or is played in a real mode.
	var regions := {}
	for r in Travel.routes():
		regions[str(r.region)] = true
	for e in RoadEvents.config().get("events", []):
		_check(str(e.get("source", "")) != "" and not (e.choices as Array).is_empty(), "%s has a West March source and choices" % e.id)
		for c in e.choices:
			if c.has("play"):
				_check(not LandGames.entry(str(c.play)).is_empty() and c.has("win") and c.has("lose"), "%s: '%s' plays a land game" % [e.id, c.text])
			elif c.has("festival"):   # a festival's three games (#765)
				_check(not Festival.entry(str(c.festival)).is_empty(), "%s: '%s' plays a festival's games" % [e.id, c.text])
			else:
				_check(c.has("do"), "%s: '%s' does something" % [e.id, c.text])
	for region in regions:
		if region != "Hifuna":
			_check(not RoadEvents.events_in(str(region)).is_empty(), "%s has encounters" % region)
	var text := JSON.stringify(RoadEvents.config())
	_check(not text.contains("Pussy") and not text.contains("courtesan") and not text.contains("bastard"), "for all ages: none of the adult West March bits")

	_test_seasons()
	_test_nights()
	_test_effects()
	_test_danger_sense()
	_test_school()
	_test_road_lines_626()
	_test_road_lines_quieter_654()
	_test_forage_747()
	_test_lore_ground_999()
	_test_new_creatures_1001()
	_test_perderhora_1090()
	_test_atlas_numbers()
	_test_joined_road_tables()
	if _failures == 0:
		print("All road event tests passed.")
	quit(1 if _failures > 0 else 0)


func _save_with_fish() -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 100
	var bag := Bags.backpack(save.play)
	for v in [5, 30, 12]:
		var p := bag.add_to_hand("sabala", 0, {"fish": "sabala", "value": v, "caught_at": "f%d" % v})
		bag.place(p, bag.first_fit(p))
	var hook := bag.add_to_hand("tackle_gilded_hook")
	bag.place(hook, bag.first_fit(hook))
	save.play.backpack = bag.to_dict()
	return save


func _test_effects() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var save := _save_with_fish()
	var lines := RoadEvents.apply(save, {"pearls_pct": 0.15, "min": 3}, rng)
	_check(int(save.pearls) == 85 and int(lines[0].amount) == -15, "a toll takes a share of the purse")
	save.pearls = 4
	RoadEvents.apply(save, {"pearls_pct": 0.1, "min": 5}, rng)
	_check(int(save.pearls) == 0, "never more than he has")
	save = _save_with_fish()
	lines = RoadEvents.apply(save, {"fish": -1}, rng)
	var left := Bags.backpack(save.play).fish()
	var values := left.map(func(p): return int(p.data.value))
	_check(left.size() == 2 and not values.has(30) and lines[0].what == "fish", "bandits take the best fish")
	lines = RoadEvents.apply(save, {"tackle": -1}, rng)
	var bag := Bags.backpack(save.play)
	_check(lines[0].what == "tackle" and bag.pieces.filter(func(p): return Gear.kind_of(str(p.item)) == "tackle").is_empty() and Gear.carried(bag).rod.id == "rod_light_pearl", "they can take tackle, never the rod")
	lines = RoadEvents.apply(save, {"tackle": -1}, rng)
	_check(lines[0].what == "nothing", "no tackle left: nothing to take")
	var p := Skills.progress(save)
	p.level = 3
	p.xp = 2
	RoadEvents.apply(save, {"xp": -5}, rng)
	_check(int(p.xp) == 0 and int(p.level) == 3, "losing XP never drops a level")
	save.play.energy = 3
	RoadEvents.apply(save, {"energy": -5}, rng)
	_check(int(save.play.energy) == 0, "energy never goes below empty")
	RoadEvents.apply(save, {"energy": 2}, rng)
	_check(int(save.play.energy) == 2, "and can come back")
	lines = RoadEvents.apply(save, {"days": 1, "trinket": 1}, rng)
	_check(lines.any(func(l): return l.what == "days") and not (save.play.trinkets as Dictionary).is_empty(), "a lost day is reported for the road to sleep; a trinket is added")


## Issue #375: a huge school passes the boat (only on the water); won, Sinoi
## lands a fish from where the boat is, bigger than a usual catch.
func _test_school() -> void:
	var e := RoadEvents.event("passing_school")
	_check(not e.is_empty() and RoadEvents.is_good(e) and (e.regions as Array) == ["Sea & Islands"], "the school only passes boats, and it's no trouble")
	_check(str(e.choices[0].get("play", "")) == "into_the_school" and int(e.choices[0].win.get("catch", 0)) == 1, "casting into it plays Into the School, and winning lands a fish")
	var trip := Travel.find("Sanbi", "Triangle")
	if not trip.is_empty():
		var first := RoadEvents.near_place(trip, 0)
		var last := RoadEvents.near_place(trip, int(trip.circles) - 1)
		_check(first != last and [first, last].has(str(trip.legs[0].from)), "the fish come from the nearer port (%s, then %s)" % [first, last])
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# Bigger kinds bite likelier: at Sanbi's ocean the Magatum (up to 200 cm)
	# beats the Sabala (up to 45 cm), unlike at the dock.
	var count := {}
	for i in 400:
		var f := RoadEvents.school_fish("Sanbi", 40, rng)
		count[str(f.get("id", ""))] = int(count.get(str(f.get("id", "")), 0)) + 1
	_check(int(count.get("magatum", 0)) > int(count.get("sabala", 0)) and not count.has("") and not count.keys().any(func(k): return str(k).begins_with("hash_")), "bigger kinds are likelier, no Hash fish by day (%s)" % str(count))
	# Sizes are rolled as on a hot streak: well up the fish's range.
	var save := _save_with_fish()
	var before: int = Bags.backpack(save.play).pieces.size()
	var caught: int = save.catches.size()
	var sizes := 0.0
	var tops := 0.0
	for i in 20:
		var line := RoadEvents.land_school_fish(save, "Sanbi", rng)
		var fish := FishCatalog.entry(str(save.catches[-1].fish))
		var r: Array = fish.size_cm
		sizes += (float(line.size_cm) - float(r[0])) / (float(r[1]) - float(r[0]))
		tops += 1.0
	_check(sizes / tops > 0.6, "school fish run big: on average %.0f%% up their size range" % (100.0 * sizes / tops))
	_check(save.catches.size() == caught + 20 and Bags.backpack(save.play).pieces.size() >= before, "each one counts as a catch and goes into the backpack (or its hand)")
	var lines := RoadEvents.apply(save, {"catch": 1, "at": "Sanbi"}, rng)
	_check(lines.size() == 1 and str(lines[0].what) == "catch" and str(lines[0].name) != "", "the effect says what he caught")


func _test_danger_sense() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var none := Skills.senses_danger(save)
	_check(not none.count and not none.names and int(none.slips) == 0, "no Danger sense: the road is a surprise")
	var p := Skills.progress(save)
	p.skills["danger"] = 1
	_check(Skills.senses_danger(save).count and not Skills.senses_danger(save).names, "a point: how many encounters wait")
	p.skills["danger"] = 2
	_check(Skills.senses_danger(save).names and int(Skills.senses_danger(save).slips) == 0, "two: what they are")
	p.skills["danger"] = 5
	_check(int(Skills.senses_danger(save).slips) == 3 and Skills.max_level("danger") == 5, "from three, slip past one more a point")
	_check(Skills.NAMES.has("danger") and Skills.new_progress().skills.has("danger"), "Danger sense is one of Sinoi's skills")


## Each season makes one kind of trouble likelier (issue #260): bandits in
## summer, fauna in spring, people in fall, weather in winter; plants (flora,
## issue #901) are likelier in summer and rarer in winter.
func _test_seasons() -> void:
	for e in RoadEvents.config().get("events", []):
		_check(str(e.get("kind", "")) in ["fauna", "bandits", "people", "weather", "flora", "hash"], "%s has a kind" % e.id)
	var days := {}
	for day in range(1, 400):
		var season := Seasons.of(day)
		if not days.has(season):
			days[season] = []
		days[season].append(day)
	_check(days.size() == 4, "a year has four seasons")
	_check(RoadEvents.encounter_chance("summer") > RoadEvents.encounter_chance("winter"), "more trouble in summer than in winter")
	var trip := Travel.find("Sanbi", "Endlessfog")   # Sea & Islands: smugglers (bandits) and a lot of fauna
	var share := {}
	for season in ["summer", "winter"]:
		var bandits := 0
		var all := 0
		# Every day of the season, every circle of the road: the day must stay
		# in its season (the roll reads the season from the day).
		for d in days[season]:
			for k in int(trip.circles):
				var r := RoadEvents.roll(int(d), trip, k)
				if r.get("kind", "") == "encounter":
					all += 1
					if str(RoadEvents.event(str(r.id)).kind) == "bandits":
						bandits += 1
		share[season] = float(bandits) / maxi(all, 1)
	_check(share.summer > share.winter, "bandits are likelier in summer (%.2f) than in winter (%.2f)" % [share.summer, share.winter])
	_check(str(RoadEvents.event("wild_steen").kind) == "flora" and str(RoadEvents.event("falling_greenbread").kind) == "flora", "Wild Steen and Falling Greenbread are plants")
	var steen := RoadEvents.event("wild_steen")
	_check(RoadEvents.weight(steen, "summer") > RoadEvents.weight(steen, "spring") and RoadEvents.weight(steen, "winter") < RoadEvents.weight(steen, "fall"), "plants are likelier in summer and rarer in winter")
	_check(not RoadEvents.event("merchants_camp").is_empty() and RoadEvents.is_good(RoadEvents.event("merchants_camp")) and not RoadEvents.is_good(RoadEvents.event("blue_wozens")), "the merchants' campfire is a good event; the Blue Wozens aren't")


## Nights on the road (issue #260): campfires and road inns.
func _test_nights() -> void:
	var main := Travel.find("Sanbi", "Forway")
	var other := Travel.find("Freeish", "Ganyrami")   # a land road off the main roads (sea lanes have no inns, #282; Sanbi to Cruro is by boat since #994)
	# A road inn only where the World Lore names one (#806).
	var named := 0
	var only_named := true
	for trip in [main, other]:
		for i in int(trip.circles):
			var inn := RoadNights.inn_at(trip, i)
			only_named = only_named and ((inn != "") == (RoadNights.name_at(trip, i) != ""))
			if inn != "":
				named += 1
	_check(only_named and named == 2, "road inns stand only where the lore names one (%d between Sanbi and Forway, none to Ganyrami)" % named)
	var sea := Travel.find("Sanbi", "Endlessfog")
	_check(range(int(sea.circles)).all(func(k): return RoadNights.inn_at(sea, k) == ""), "sea lanes have none (issue #282)")
	var back := Travel.find("Forway", "Sanbi")
	var same := true
	for i in int(main.circles):
		same = same and RoadNights.inn_at(main, i) == RoadNights.inn_at(back, int(main.circles) - 1 - i)
	_check(same, "the road inns stand where they stand, whichever way he walks")
	var tiers := {}
	for r in RoadNights.all():
		tiers[r.tier] = int(tiers.get(r.tier, 0)) + 1
	_check(int(tiers.get("pearl", 0)) > int(tiers.get("amethyst", 0)) + int(tiers.get("aquamarine", 0)) and int(tiers.get("amethyst", 0)) > 0 and not tiers.has("sapphire"), "most road inns are pearl inns, a few better, none sapphire: %s" % tiers)
	_check(RoadNights.price("pearl") == Inn.price("pearl") and RoadNights.price("amethyst") > Inn.price("amethyst"), "the better road inns cost more than in town")
	var ids := RoadNights.options(main, 0).map(func(o): return str(o.id))
	_check(ids.has("campfire") and not ids.has("rough"), "a main road has a campfire, and rough is no longer a road night (#783)")
	ids = RoadNights.options(other, 0, "merchants").map(func(o): return str(o.id))
	_check(ids.has("campfire") and not ids.has("rough") and ids[0] == "merchants", "every road has one too (#783); the merchants' campfire comes first when they invite him")
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = "Forway"
	save.play.energy = 0
	RoadNights.sleep(save, "campfire", 0)
	var camp := int(save.play.energy)
	save.play.energy = 0
	RoadNights.sleep(save, "rough", 0)
	_check(camp > int(save.play.energy), "a campfire beats sleeping rough (%d > %d)" % [camp, save.play.energy])
	save.play.energy = 0
	var pearls := int(save.pearls)
	RoadNights.sleep(save, "merchants", 0)
	_check(int(save.pearls) == pearls - int(ItanemaCare.config().daily_pearls) and str(save.play.buff) == "amethyst" and int(save.play.energy) >= Skills.max_energy(save), "the merchants' campfire is free (the night pays only Itanema's keep, #839) and as good as an amethyst inn")
	save.pearls = 0
	_check(RoadNights.sleep(save, "amethyst", RoadNights.price("amethyst")) == "poor", "a road inn needs paying for")


## Land forage (issue #747): loot from won land games and road choices, and
## finds by the roadside, never on the line.
func _test_forage_747() -> void:
	var forage := Junk.items().filter(func(e): return str(e.get("kind", "")) == "forage")
	_check(forage.size() == 11, "eleven forage items, Grubs (#938), Buzeta and Wood Yabuca (#1001) too (%d)" % forage.size())
	for e in forage:
		_check(float(e.get("weight", 0)) == 0.0 and FishCatalog.art(str(e.id), 16) != null, "%s never comes up on the line, and has its picture" % e.id)
	for f in RoadEvents.config().get("forage", []):
		_check(Junk.is_junk(str(f.item)) and str(Junk.entry(str(f.item)).get("kind", "")) == "forage", "%s by the roadside is forage" % f.item)
	# Every loot names a real item (or "junk").
	for e in RoadEvents.config().events:
		for c in e.choices:
			for key in ["do", "win", "lose"]:
				for l in (c.get(key, {}) as Dictionary).get("loot", []):
					_check(str(l.item) == "junk" or Junk.is_junk(str(l.item)), "%s's loot %s is an item" % [e.id, l.item])
	# A won Greenbread Catch (Duck and Dodge until #761): core and beans, the same every time.
	var win: Dictionary = RoadEvents.event("falling_greenbread").choices[0].win
	var got := {}
	for seed in 40:
		var save: Dictionary = SaveManagerScript.default_data()
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		for l in RoadEvents.apply(save, win, rng):
			if str(l.what) == "found":
				got[str(l.name)] = true
				_check(int(l.amount) >= 1 and bool(l.packed), "found %d %s, in the backpack" % [int(l.amount), l.name])
		var bag := Bags.backpack(save.play)
		_check(bag.fish().all(func(p): return str(Junk.entry(str(p.item)).get("kind", "")) == "forage"), "only forage went in")
	_check(got.has("Greenbread Core") and got.has("Greenbread Beans"), "a won catch gives Greenbread core and beans (%s)" % str(got.keys()))
	var save2: Dictionary = SaveManagerScript.default_data()
	var r1 := RandomNumberGenerator.new()
	r1.seed = 7
	var a := RoadEvents.apply(save2, win, r1)
	var save3: Dictionary = SaveManagerScript.default_data()
	var r2 := RandomNumberGenerator.new()
	r2.seed = 7
	_check(a == RoadEvents.apply(save3, win, r2), "the same roll gives the same loot")
	# The bandits' leftovers: line junk.
	var bandits: Dictionary = RoadEvents.event("bandit_leftovers").choices[0].win
	var junk_found := false
	for seed in 20:
		var save: Dictionary = SaveManagerScript.default_data()
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		RoadEvents.apply(save, bandits, rng)
		for p in Bags.backpack(save.play).fish():
			junk_found = junk_found or str(Junk.entry(str(p.item)).get("kind", "")) == "junk"
	_check(junk_found, "the bandits left line junk behind")
	# By the roadside: some circles, only what grows in the road's region.
	var trip := Travel.find("Forway", "Freeish")
	var finds := 0
	for day in range(1, 300):
		for r in RoadEvents.plan(day, trip):
			if r.kind == "forage":
				finds += 1
				var spot := RoadEvents.spot_at(trip, int(r.i))
				var region := str(spot.region)
				var grows := false
				for f in RoadEvents.config().forage:
					if str(f.item) == str(r.item):   # where the World Lore puts its plant (#999), else the region
						grows = RoadEvents.lore_match(f, spot) > 0.0 if RoadEvents.grounded(f) else (f.regions as Array).has(region)
				_check(grows and int(r.count) >= 1, "%s grows in %s" % [r.item, region])
	_check(finds > 0, "Sinoi finds something by the roadside now and then (%d)" % finds)
	_check(RoadEvents.roadside("Gandew Desert", RandomNumberGenerator.new()).is_empty(), "nothing to pick in the desert")
	var picked: Dictionary = SaveManagerScript.default_data()
	var words := RoadEvents.forage_words(picked, {"kind": "forage", "item": "junk_lehuj", "count": 2})
	_check(words.contains("Lehuj") and Bags.backpack(picked.play).fish().size() == 2, "picked by the roadside: two Lehuj in the backpack")


## Issue #999: creatures and plants on the road only where the World Lore puts
## them (HusbandOutWorld #445, habitats.json), circle by circle.
func _test_lore_ground_999() -> void:
	var data := RoadEvents.lands_data()   # from habitats.json (#998), the circles' lands from routes.json
	_check(not Travel.routes().is_empty() and Travel.routes().all(func(r): return (r.get("lands", []) as Array).size() == int(r.circles)), "every road has its circles' lands")
	_check(not (data.get("entries", {}) as Dictionary).is_empty() and (data.entries as Dictionary).values().all(func(x): return (x.main as Array).all(func(l): return (data.areas as Dictionary).has(str(l)))), "the lore's entries, by their land areas only")
	var entries: Dictionary = data.get("entries", {})
	var areas: Dictionary = data.get("areas", {})
	var all: Array = (RoadEvents.config().events as Array) + (RoadEvents.config().forage as Array)
	var spots := []   # every circle of every road, from both ends
	for r in Travel.routes():
		for way in [[str(r.from), str(r.to)], [str(r.to), str(r.from)]]:
			var trip := {"circles": int(r.circles), "legs": [{"from": way[0], "to": way[1], "via": str(r.get("via", "")), "circles": int(r.circles)}]}
			for i in int(r.circles):
				spots.append(RoadEvents.spot_at(trip, i))
	_check(spots.size() > 100, "the roads' circles are known (%d)" % spots.size())
	for e in all.filter(func(x): return RoadEvents.grounded(x)):
		var id := str(e.get("id", e.get("item", "")))
		for name in RoadEvents.lore_names(e):
			_check(entries.has(name), "%s: %s is a World Lore entry with lands" % [id, name])
		for land in e.get("lands", []):
			_check(areas.has(str(land)), "%s: %s is a lore area" % [id, land])
		var somewhere := spots.filter(func(sp): return RoadEvents.lore_match(e, sp) > 0.0)
		_check(not somewhere.is_empty(), "%s happens on some road (%d circles)" % [id, somewhere.size()])
		_check(somewhere.all(func(sp): return str(sp.region) != "Sea & Islands"), "%s: never on a sea lane" % id)
		_check(not RoadEvents.can_meet(e, "The Plains", null, 5), "%s: never where the circle isn't known" % id)
	# Deovandski, on #999: the Wood People on the plateau or close to Tastyleaf, never the Freeish Forests.
	var wood := RoadEvents.event("wood_people")
	for sp in spots:
		var near_tasty := (str(sp.from) == "Tastyleaf" and int(sp.k) < 2) or (str(sp.to) == "Tastyleaf" and int(sp.n) - 1 - int(sp.k) < 2)
		var fits := str(sp.region) != "Sea & Islands" and ((sp.lands as Array).has("buhraies-plains") or near_tasty)
		_check(RoadEvents.can_meet(wood, str(sp.region), null, int(sp.get("hash", 5)), sp) == fits, "the Wood People: %s - %s circle %d" % [sp.from, sp.to, sp.k])
	_check(spots.any(func(sp): return str(sp.from) == "Old Fuhrair" and RoadEvents.lore_match(wood, sp) == 0.0), "no Wood People between Old Fuhrair and Freeish")
	var hifuna := RoadEvents.event("hifuna_wood_people")
	var hifuna_at := {}
	for sp in spots.filter(func(sp): return RoadEvents.lore_match(hifuna, sp) > 0.0):
		hifuna_at["%s-%s" % [sp.from, sp.to]] = true
	_check(hifuna_at.has("Cruro-Tastyleaf") and hifuna_at.has("Tastyleaf-Hifuna") and hifuna_at.has("Flatland-Hifuna") and not hifuna_at.has("Forway-Bahyum"), "the Hifuna Wood People near Tastyleaf and Hifuna only (%s)" % ", ".join(hifuna_at.keys()))
	# The desert's events in the desert, not the Fuhrair Mountains.
	for id in ["sandstorm", "saynas", "sundeath_patrol"]:
		var e := RoadEvents.event(id)
		_check(spots.all(func(sp): return str(sp.from) != "Flatland" or str(sp.to) != "Fuhrair" or RoadEvents.lore_match(e, sp) == 0.0), "%s: not in the Fuhrair Mountains" % id)
		_check(spots.any(func(sp): return str(sp.to) == "Gandew" and RoadEvents.lore_match(e, sp) > 0.0), "%s: on the way to Gandew" % id)
	# Rarer where the lore has it only "also": a Wozen pack on the plains.
	var wozen := RoadEvents.event("wozen_pack")
	var forest := {"region": "Freeish Forests", "lands": ["freeish-forests"]}
	var plains := {"region": "The Plains", "lands": ["plains"]}
	_check(RoadEvents.lore_match(wozen, forest) == 1.0 and RoadEvents.lore_match(wozen, plains) > 0.0 and RoadEvents.lore_match(wozen, plains) < 1.0, "a Wozen pack is likelier in the forest than on the plains")
	_check(RoadEvents.weight(wozen, "fall", forest) > RoadEvents.weight(wozen, "fall", plains), "and weighs so")
	# Real trips: everything met or picked fits the circle it's on.
	for pair in [["Forway", "Bahyum"], ["Old Fuhrair", "Freeish"], ["Flatland", "Gandew"], ["Cruro", "Tastyleaf"]]:
		var trip := Travel.find(pair[0], pair[1])
		for day in range(1, 250):
			for x in RoadEvents.plan(day, trip):
				var e: Dictionary = RoadEvents.event(str(x.id)) if x.kind == "encounter" else {}
				if x.kind == "forage":
					for f in RoadEvents.config().forage:
						if str(f.item) == str(x.item):
							e = f
				if RoadEvents.grounded(e):
					_check(RoadEvents.lore_match(e, RoadEvents.spot_at(trip, int(x.i))) > 0.0, "%s - %s: %s where the lore puts it" % [pair[0], pair[1], x.get("id", x.get("item", ""))])


## Issue #1001: the creatures and plants the World Lore now puts on Sinoi's
## roads, each only on its lands.
func _test_new_creatures_1001() -> void:
	var on := func(id: String, a: String, b: String) -> bool:   # met on some circle of the road from a to b
		var e := RoadEvents.event(id)
		if e.is_empty():
			for f in RoadEvents.config().forage:
				if str(f.item) == id:
					e = f
		var n := Travel.circles(a, b).size()
		var trip := {"circles": n, "legs": [{"from": a, "to": b, "circles": n}]}
		for i in n:
			if RoadEvents.lore_match(e, RoadEvents.spot_at(trip, i)) > 0.0:
				return true
		return false
	_check(on.call("monica_swarm", "Forway", "Flatland") and not on.call("monica_swarm", "Old Fuhrair", "Freeish"), "a Monica Swarm on the lower plains")
	_check(on.call("sand_worm", "Flatland", "Gandew") and not on.call("sand_worm", "Flatland", "Fuhrair"), "a Sand Worm in the desert, not the mountains")
	_check(on.call("wooly_herd", "Flatland", "Fuhrair") and on.call("wooly_herd", "Old Fuhrair", "Freeish") and not on.call("wooly_herd", "Forway", "Sanbi"), "wild Woolies in the Fuhrair Mountains")
	_check(on.call("koalin", "Forway", "Sanbi") and not on.call("koalin", "Bahyum", "Tolerideme"), "a Koalin in the Sanbi Forests, never up on the plateau")
	_check(on.call("sweet_sting", "Sundeath", "Sweetlake") and not on.call("sweet_sting", "Forway", "Sanbi"), "a Sweet Sting by Sweetlake")
	_check(on.call("brunto", "Blood", "Freeish") and not on.call("brunto", "Bahyum", "Tolerideme"), "a Brunto in the Freeish Region")
	_check(on.call("junk_buzeta", "Freeish", "Ganyrami") and not on.call("junk_buzeta", "Forway", "Flatland"), "Buzeta in the southern forests")
	_check(on.call("junk_wood_yabuca", "Forway", "Bahyum") and not on.call("junk_wood_yabuca", "Sundeath", "Blood"), "Wood Yabuca on the Buhraies Plains")
	var winga := RoadEvents.event("big_winga")
	_check(RoadEvents.lore_match(winga, {"region": "Buhraies Plains", "lands": ["wingarest"]}) == 1.0 and RoadEvents.lore_match(winga, {"region": "The Plains", "lands": ["four-kingdoms"]}) < 1.0, "a Big Winga: at home at Wingarest, rarely over the kingdoms")
	_check(float(Roundies.config().visits.get("Ganyrami", 0.0)) > 0.0 and float(Roundies.config().visits.get("Cocona Island", 0.0)) > 0.0, "White Roundies on Ganyrami Bay's shores too")


## Issue #1090: Perderhora's two feet, only on the road along the forest
## northwest of Forway, never a fight, and kindness points to a legend.
func _test_perderhora_1090() -> void:
	var e := RoadEvents.event("perderhora")
	_check(not e.is_empty() and RoadEvents.is_good(e) and not (e.choices as Array).any(func(c): return c.has("play")), "Perderhora is no trouble, and never a fight or a game")
	var met := {}   # road -> its circles, both ways round
	for r in Travel.routes():
		for ends in [[str(r.from), str(r.to)], [str(r.to), str(r.from)]]:
			var trip := {"circles": int(r.circles), "legs": [{"from": ends[0], "to": ends[1], "circles": int(r.circles)}]}
			for i in int(r.circles):
				if RoadEvents.lore_match(e, RoadEvents.spot_at(trip, i)) > 0.0:
					met["%s - %s" % ends] = (met.get("%s - %s" % ends, []) as Array) + [i]
	_check(met == {"Forway - Flatland": [0, 1, 2, 3], "Flatland - Forway": [3, 4, 5, 6]}, "the feet stick out only where Forway's road to Flatland runs along the forest (%s)" % str(met))
	var road := {"circles": 7, "legs": [{"from": "Forway", "to": "Flatland", "circles": 7}]}
	var most := 0.0
	for season in Seasons.ALL:
		for i in 4:
			most = maxf(most, float(RoadEvents.odds(season, road, i).events.get("perderhora", 0.0)))
	_check(most < 0.03, "rare: %.1f%% of those circles at most" % (most * 100.0))
	# Her own dice (#1175): a whole trip meets her 1 time in 10, then 1 in 20,
	# then 1 in 30, in any season.
	for times in 3:
		var before := {"perderhora": times}
		var none := 1.0
		for i in 7:
			none *= 1.0 - float(RoadEvents.odds("winter", road, i, 0.0, before).events.get("perderhora", 0.0))
		_check(absf((1.0 - none) - 1.0 / (10.0 * (times + 1))) < 0.0001, "met %d times: 1 trip in %d (%.4f)" % [times, 10 * (times + 1), 1.0 - none])
		var trips := 0
		for day in range(1, 6001):
			for i in 4:
				if str(RoadEvents.roll(day * 7 + i, road, i, 0.0, false, 0.0, before).get("id", "")) == "perderhora":
					trips += 1
					break
		_check(absf(trips / 6000.0 - 1.0 / (10.0 * (times + 1))) < 0.02, "and so the dice fall (%.3f)" % (trips / 6000.0))
	var walker := {"play": Trip.new_play()}
	RoadEvents.count_met(walker, "perderhora")
	RoadEvents.count_met(walker, "perderhora")
	RoadEvents.count_met(walker, "bandits")
	_check(RoadEvents.met(walker) == {"perderhora": 2}, "only her meetings are counted")
	_check(RoadEvents.roll(9, road, 1) == RoadEvents.roll(9, road, 1, 0.0, false, 0.0, {}), "the same roll in every game")
	var sheet := Sheet.open("res://assets/placeholder/" + str(e.picture))
	_check(sheet != null and sheet.tags.has("idle") and sheet.size == Vector2(144, 48), "the picture is there, 144 x 48")

	# Fruit by the hole: the finger points to a legend near the road, as a quest.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1090
	var save := {"pearls": 10, "play": Trip.new_play()}
	var gift: Dictionary = (e.choices[0].do as Dictionary).merged({"leg": RoadEvents.leg_at(road, 1)})
	var lines := RoadEvents.apply(save, gift, rng)
	var rumours := Quests.list(save).filter(func(q): return str(q.kind) == "rumour")
	_check(str(lines[0].what) == "said" and lines.any(func(l): return str(l.what) == "legend"), "the finger points: said first, then the legend")
	_check(rumours.size() == 1 and str(rumours[0].from) == "finger" and ["Forway", "Flatland"].has(str(rumours[0].place)), "word of a legend at one end of the road, in the quests")
	_check(int(rumours[0].until) == int(save.play.day) + RoadEvents.legend_days(), "it holds as long as any word on the road")
	# The same word again adds no second quest and no line.
	rng.seed = 1090
	var again := RoadEvents.apply(save, gift, rng)
	_check(not again.any(func(l): return str(l.what) == "legend") and Quests.list(save).filter(func(q): return str(q.kind) == "rumour").size() == 1, "a legend he has heard of isn't told twice")
	# Tiptoeing costs nothing, and tugging only a little energy.
	var tiptoe := RoadEvents.apply(save, e.choices[1].do, rng)
	_check(tiptoe.size() == 1 and str(tiptoe[0].what) == "said", "tiptoeing past costs nothing")
	var before := int(save.play.energy)
	RoadEvents.apply(save, e.choices[2].do, rng)
	_check(int(save.play.energy) == before - 1 and int(save.pearls) == 10, "tugging a foot costs a little energy and nothing else")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
	else:
		print("  ok   ", label)


## #626: Sinoi's road lines: forty-nine of them (Deo cut one of the fifty), picked from what fits (the way,
## the purse, the catch, where he's going), never the same line twice running.
## Issue #654: after a line, the next four circles are quieter (70%, 50%,
## 30%, 10% less), then back to the usual chance; nights don't change.
func _test_road_lines_quieter_654() -> void:
	var c := RoadLines.chance("circle")
	var want := [0.3, 0.5, 0.7, 0.9, 1.0, 1.0]
	for k in want.size():
		var got := RoadLines.chance("circle", k + 1)
		_check(absf(got - c * want[k]) < 0.0001, "road lines #654: circle %d after a line: %.3f (want %.3f)" % [k + 1, got, c * want[k]])
	_check(RoadLines.chance("circle") == c, "road lines #654: before his first line, the usual chance")
	_check(RoadLines.chance("night", 1) == RoadLines.chance("night"), "road lines #654: a night's chance doesn't change")


func _test_road_lines_626() -> void:
	var lines: Dictionary = RoadLines.data().get("lines", {})
	var count := 0
	for m in lines:
		count += (lines[m] as Array).size()
	_check(count == 49, "forty-nine road lines (fifty, less the one Deo cut) (%d)" % count)
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 1000
	var home := Travel.find("Forway", "Sanbi")
	var m := RoadLines.moments(save, home, "walk", false)
	_check(m.has("walk") and m.has("rich") and m.has("to_sanbi") and not m.has("broke"), "walking home rich (%s)" % [m])
	save.pearls = 3
	m = RoadLines.moments(save, home, "private", true)
	_check(m.has("boat") and m.has("broke") and not m.has("wagon"), "on the water, broke (%s)" % [m])
	m = RoadLines.moments(save, home, "ride_escort", false, "start")
	_check(m.has("start") and not m.has("ride"), "setting off says a start line (%s)" % [m])
	_check(RoadLines.moments(save, home, "shared", false).has("wagon"), "the Shared Wagon says wagon lines")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var last := ""
	var repeats := 0
	for i in 200:
		var line := RoadLines.pick(save, home, "shared", false, rng, "night")
		if line == last:
			repeats += 1
		last = line
	_check(repeats == 0 and last != "", "never the same line twice running")


## Where each event happens and how likely it is comes from Vraki Atlas
## (data/encounters.json, tools/encounters.py; Deovandski, 2026-12-26: "have
## that game just inherit it"), laid over the game's own words and choices.
func _test_atlas_numbers() -> void:
	var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RoadEvents.ATLAS_PATH))
	var mine: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RoadEvents.PATH))
	var config := RoadEvents.config()
	for section in ["chances", "seasons", "danger", "ground"]:
		_check(not mine.has(section) and not (atlas[section] as Dictionary).is_empty() and config[section] == atlas[section], "'%s' is the Atlas's" % section)
	for i in (mine.events as Array).size():
		var e: Dictionary = config.events[i]
		_check(str(e.id) == str(mine.events[i].id), "%s keeps its place, which the rolls go by" % e.id)
		if not bool(e.get("own", false)):
			var line: Dictionary = atlas.events.get(str(e.id), {})
			_check(not line.is_empty() and line.keys().all(func(k): return not mine.events[i].has(k) and e[k] == line[k]), "%s happens where the Atlas says" % e.id)
	for f in config.forage:
		_check(bool(f.get("own", false)) or f.has("lore") or f.has("regions"), "%s grows where the Atlas says" % f.item)


## The boat from Minala to Forway joins two roads (Travel._pass_through): its
## last circle is the plains outside Forway, not the river (circle 111 of the
## lore map, found by comparing the game's odds with the Atlas's).
func _test_joined_road_tables() -> void:
	for ends in [["Minala", "Forway"], ["Forway", "Minala"]]:
		var trip := {"circles": 4, "legs": [{"from": ends[0], "to": ends[1], "circles": 4}]}
		var tables := range(4).map(func(i): return str(RoadEvents.leg_at(trip, i).region))
		if ends[0] == "Forway":
			tables.reverse()
		_check(tables == ["Lakes & Rivers", "Lakes & Rivers", "Lakes & Rivers", "The Plains"], "%s to %s: three circles of river, then the plains (%s)" % [ends[0], ends[1], ", ".join(tables)])
