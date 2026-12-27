extends SceneTree
## Junk, treasure, End Lake and the net (issue #349): a bite that isn't a
## fish is still a short, easy fight; junk takes backpack room, sells for
## what it's worth (Forway pays more for spent nari stones) or is tossed;
## embassies pay for cleaning it up; End Lake is nearly all junk; a net,
## from a boat only, hauls several light or medium fish and more junk.
##   godot --headless --path game -s res://tests/test_junk.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_items()
	_test_rolls()
	_test_backpack()
	_test_market()
	_test_cleanup()
	_test_end_lake()
	_test_net()
	_test_new_line_junk()
	_test_plants_where_they_grow_1000()
	if _failures == 0:
		print("JUNK OK")
	quit(1 if _failures > 0 else 0)


func _test_items() -> void:
	var items := Junk.items()
	_check(items.size() >= 15, "junk and treasure from the World Lore (%d)" % items.size())
	var treasure := 0
	for e in items:
		var id := str(e.id)
		_check(id.begins_with(Junk.PREFIX) and str(e.get("name", "")) != "" and str(e.get("lore", "")) != "", "%s: an id, a name and a line of lore" % id)
		_check((e.get("pearls", []) as Array).size() == 2 and not (e.get("shape", []) as Array).is_empty(), "%s: a worth and a shape" % id)
		_check(FishCatalog.art(id, 16) != null and FishCatalog.art(id, 32) != null, "%s: a picture at 16 and 32 px" % id)
		_check(FishCatalog.entry(id) == e and Junk.is_junk(id), "%s: found like a fish, but it's junk" % id)
		_check(not FishCatalog.entries().has(e), "%s: never in the fish list" % id)
		if Junk.is_treasure(id):
			treasure += 1
	_check(treasure >= 6, "treasure too: rings, a pearl, gold, jewelry and the leather bag (%d)" % treasure)
	_check(bool(Junk.entry("junk_leather_bag_of_balls").get("purse", false)), "the leather bag's balls go into the purse")


func _test_rolls() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var junk := 0
	for i in 2000:
		if not Junk.roll("ocean", "Sanbi", "summer", rng).is_empty():
			junk += 1
	var want := Junk.chance("ocean") * 2000.0
	_check(absf(junk - want) < want * 0.3, "the ocean's junk comes up about as often as it says (%d of 2000)" % junk)
	_check(Junk.chance("ocean") > Junk.chance("lake"), "more of an ocean thing (Deo)")
	var sure := {"junk": 1.0}
	var item := Junk.roll("lake", "Forway", "summer", rng, sure)
	_check(not item.is_empty() and bool(item.junk) and str(item.weight) == "light", "a spot that's all junk always gives junk, light enough for any rod")
	_check((item.sections as Array).size() == 1, "one section (Deo: \"one easy section\")")
	var d: Array = item.sections[0].difficulty
	_check(float(d[1]) <= 0.2 and FightCatalog.entry(str(item.sections[0].mode)).size() > 0, "an easy one, of a real mini-game")
	_check(Junk.roll("ocean", "Sanbi", "summer", rng, {"junk": 0.0}).is_empty(), "a spot with no junk gives none")
	_check(Junk.chance("ocean", {}, 2.0) == Junk.chance("ocean") * 2.0, "a net brings up more")
	# Seasons and places.
	for i in 300:
		var j := Junk.pick_item("junk", "lake", "Forway", "summer", rng)
		_check(str(j.id) != "junk_rakuja_vine", "no Rakuja vine in summer (it grows where it's cold)")
		_check(str(j.id) != "junk_white_coral", "white coral only near Cruroland")
		_check(str(j.id) != "junk_half_eaten_fish", "a half-eaten fish is an ocean thing")
	var winter := 0
	for i in 300:
		if str(Junk.pick_item("junk", "lake", "Tolerideme", "winter", rng).id) == "junk_rakuja_vine":   # where it grows (#1000)
			winter += 1
	_check(winter > 0, "Rakuja vines in winter (%d)" % winter)


func _test_backpack() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var bag := Bags.backpack(save.play)
	var rng := RandomNumberGenerator.new()
	var e := Junk.entry("junk_old_boot")
	var piece := bag.add_to_hand("junk_old_boot", 0, Junk.catch_data(e, Junk.worth(e, rng), "Sanbi"))
	_check(Backpack.shape_of("junk_old_boot").size() == 3, "an old boot takes three cells")
	_check(FishCatalog.piece_name(piece) == "Old Boot", "it's called what the lore calls it")
	_check(not Grill.grillable(FishCatalog.entry("junk_half_eaten_fish")), "a half-eaten fish is never grilled")
	_check(Grill.choices(save).is_empty(), "nothing to grill with only junk")


func _test_market() -> void:
	var boot := {"fish": "junk_old_boot", "junk": true, "value": 0}
	_check(not Market.buys_piece("Sanbi", boot) and Junk.price(boot, "Sanbi") == 0, "an old boot is worth nothing: only tossed")
	var stone := {"fish": "junk_spent_nari_stone", "junk": true, "value": Junk.worth(Junk.entry("junk_spent_nari_stone"), RandomNumberGenerator.new())}
	_check(Market.price(stone, "Forway", 1) == 35, "Forway pays 35 for a spent nari stone (World Lore Q&A, Prices Q7)")
	for town in ["Sanbi", "Tolerideme", "Freeish", "Gandew", "Deltacross"]:
		_check(Market.price(stone, town, 1) == 25, "%s pays 25, half of a fresh one" % town)
	var ring := {"fish": "junk_gold_ring", "junk": true, "value": 90}
	_check(Market.price(ring, "Sanbi", 3) == Market.price(ring, "Sanbi", 9), "treasure has no daily swing")
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 0
	var bag := Bags.backpack(save.play)
	bag.add_to_hand("junk_gold_ring", 0, ring)
	bag.add_to_hand("junk_old_boot", 0, boot)
	var sold := Market.sell(save, bag, bag.pieces.duplicate(), "Sanbi")
	_check(int(sold.earned) == Market.price_today(save, ring, "Sanbi") and bag.pieces.size() == 2, "the ring sells; the boot stays to be tossed")


func _test_cleanup() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 0
	var bag := Bags.backpack(save.play)
	for i in 5:
		bag.add_to_hand("junk_old_boot", 0, {"fish": "junk_old_boot", "junk": true, "value": 0})
	bag.add_to_hand("junk_gold_ring", 0, {"fish": "junk_gold_ring", "junk": true, "value": 80})
	var per_day := int(Junk.cleanup().get("per_day", 3))
	bag.add_to_hand("junk_spent_nari_stone", 0, {"fish": "junk_spent_nari_stone", "junk": true, "value": 25})
	_check(Junk.pieces(bag).size() == 5, "neither treasure nor a spent nari stone is junk to clean up for 2 pearls")
	for i in per_day:
		_check(Junk.hand_in(save, bag, "Sanbi") == int(Junk.cleanup().pearls), "Forway pays for a piece of junk")
	_check(Junk.hand_in(save, bag, "Sanbi") == -1 and Junk.cleanup_left(save, "Sanbi") == 0, "up to %d a day" % per_day)
	_check(Junk.cleanup_left(save, "Forway") == per_day, "each embassy pays its own")
	_check(int(save.pearls) == per_day * int(Junk.cleanup().pearls) and Junk.pieces(bag).size() == 5 - per_day, "paid, and the junk is gone")
	save.play.day = int(save.play.day) + 1
	_check(Junk.cleanup_left(save, "Sanbi") == per_day, "more tomorrow")


func _test_end_lake() -> void:
	var lake := {}
	for f in Travel.fishing("Forway"):
		if str(f.get("spot", "")) == "end_lake":
			lake = f
	_check(not lake.is_empty() and str(lake.kind) == "lake", "Forway has End Lake (Deo: \"YES! Add it!\")")
	_check(Travel.fishing_name(lake) == "End Lake", "it's called End Lake on the map")
	var spot := SpotCatalog.spot("end_lake")
	_check(Junk.chance("lake", spot) >= 0.85 and str(spot.boat) == "shore", "nearly everything there is junk, fished from the bank")
	_check(Waters.spot("Forway", "shore").get("spot", "") == "forway_docks", "Forway's coast is still there, with its own docks (#838)")


func _test_net() -> void:
	_check(Gear.nets().size() == 4 and Gear.kind_of("net_pearl") == "net", "a net for each ball")
	_check(Trip.net_can_haul(FishCatalog.entry("karkoi")) and Trip.net_can_haul(FishCatalog.entry("sanbi")), "a net hauls light and medium fish")
	_check(not Trip.net_can_haul(FishCatalog.entry("fihi")) and not Trip.net_can_haul(FishCatalog.entry("hash_karkoi")), "never a heavy or a Hash fish (Deo)")
	_check(not Trip.net_can_haul(FishCatalog.entry("sanbi" + FishCatalog.LEGEND_SUFFIX)), "never a legend")
	var nets := Gear.nets()
	for i in nets.size() - 1:
		_check(float(nets[i + 1].quality) > float(nets[i].quality) and float(nets[i + 1].junk) < float(nets[i].junk), "a better net: better fish, less junk")
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 10000
	var bag := Bags.backpack(save.play)
	var offered := (Gear.offers(bag).tackle as Array).map(func(e): return str(e.id))
	_check(offered.has("net_pearl") and offered.has("net_sapphire"), "nets on the tackle stall")
	_check(Gear.buy(save, "net_pearl") == "", "bought a pearl net")
	bag = Bags.backpack(save.play)
	_check(str(Gear.carried(bag).net.id) == "net_pearl", "he carries it")
	_check(not (Gear.offers(bag).tackle as Array).map(func(e): return str(e.id)).has("net_pearl"), "the stall offers better nets only")
	_check(Gear.buy(save, "net_amethyst") == "", "bought a better one")
	bag = Bags.backpack(save.play)
	_check(bag.pieces.filter(func(p): return Gear.kind_of(str(p.item)) == "net").size() == 1, "it replaced the old one")
	_check(MarketCounter.tab_of("net_pearl") == "tackle", "nets sit on the tackle stall")
	# Energy drains twice as fast with the net out (Deo).
	var a: Dictionary = SaveManagerScript.default_data()
	var b: Dictionary = SaveManagerScript.default_data()
	TimeKeeper.play(a, TimeKeeper.timehunk_seconds() * 2.0)
	TimeKeeper.play(b, TimeKeeper.timehunk_seconds() * 2.0, 2.0)
	_check(int(a.play.energy) - int(b.play.energy) == 2 and float(a.play.clock) == float(b.play.clock), "twice the energy for the same time on the clock")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)


## New line junk (issue #749): six items from the World Lore, and the Send
## Away Collar, rare on Sanbi's ocean, never sold, let go.
func _test_new_line_junk() -> void:
	for id in ["junk_cocona_shell", "junk_loose_fost_stone", "junk_river_glass", "junk_send_away_collar", "junk_soggy_bread_plate", "junk_someones_picker"]:
		_check(Junk.is_junk(id) and str(Junk.entry(id).kind) == "junk", "%s comes up on the line" % id)
	var collar := Junk.entry("junk_send_away_collar")
	_check(bool(collar.get("release", false)) and not bool(collar.get("market", true)) and int(collar.pearls[1]) == 0, "the collar can't be sold, it's let go")
	_check(collar.places == ["Sanbi"] and collar.waters == ["ocean"], "only on Sanbi's ocean")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var seen := {}
	for i in 6000:
		var j := Junk.pick_item("junk", "ocean", "Sanbi", "summer", rng)
		seen[str(j.get("id", ""))] = int(seen.get(str(j.get("id", "")), 0)) + 1
	_check(seen.has("junk_send_away_collar") and int(seen.junk_send_away_collar) < 6000 / 40, "it does come up, rarely (%d in 6000)" % int(seen.get("junk_send_away_collar", 0)))
	rng.seed = 11
	var elsewhere := false
	for i in 3000:
		if str(Junk.pick_item("junk", "ocean", "Forway", "summer", rng).get("id", "")) == "junk_send_away_collar":
			elsewhere = true
	_check(not elsewhere, "never off Sanbi")


## Issue #1000 (approved by Deovandski, 2026-12-24, without the two Fuhrairs,
## which Sinoi never visits): the vines come up where their plants grow
## (HusbandOutWorld habitats.json): the Rakuja's on the plateau's Tolerideme
## Sea, the Wood People's downstream of the plateau and by Tastyleaf.
func _test_plants_where_they_grow_1000() -> void:
	var found := func(id: String, item_kind: String, kind: String, place: String, season := "winter") -> bool:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1000
		for i in 400:
			if str(Junk.pick_item(item_kind, kind, place, season, rng).get("id", "")) == id:
				return true
		return false
	for place in ["Tolerideme", "Wingarest"]:
		var kind := "lake"
		_check(found.call("junk_rakuja_vine", "junk", kind, place), "a Rakuja vine at %s in winter" % place)
		_check(found.call("junk_hash_rakuja_vine", "hash", kind, place), "a Hash Rakuja vine at %s, on Hash water" % place)
	for pair in [["lake", "Forway"], ["river", "Cruro"], ["shore", "Sanbi"], ["lake", "Blood"], ["lake", "Flatland"], ["river", "Fork Point"], ["lake", "Fuhrair"], ["river", "Old Fuhrair"]]:
		_check(not found.call("junk_rakuja_vine", "junk", pair[0], pair[1]), "no Rakuja vine at %s: it doesn't grow there" % pair[1])
		_check(not found.call("junk_hash_rakuja_vine", "hash", pair[0], pair[1]), "no Hash Rakuja vine at %s" % pair[1])
	for pair in [["lake", "Tolerideme"], ["lake", "Wingarest"], ["river", "Waterfall"], ["shore", "Sanbi"], ["shore", "Tastyleaf"]]:
		_check(found.call("junk_rubbery_vine", "junk", pair[0], pair[1], "summer"), "a Rubbery vine at %s, downstream of the Wood People" % pair[1])
	for pair in [["river", "Freeish"], ["lake", "Forway"], ["river", "Cruro"], ["shore", "Triangle"], ["lake", "Sweetlake"]]:
		_check(not found.call("junk_rubbery_vine", "junk", pair[0], pair[1], "summer"), "no Rubbery vine at %s" % pair[1])
	_check(found.call("junk_hash_lakata_cap", "hash", "river", "Cruro") and found.call("junk_hash_lakata_cap", "hash", "lake", "Flatland"), "the Hash Lakata cap on any Hash lake or river (its Woodland has no Hash water)")
