extends SceneTree
## Fishing trips (issue #59): fee, energy, which fish bite, night, the
## catch's data in the backpack.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	_check(int(save.pearls) == 25 and Trip.fee() == 5 and Trip.max_energy() == 8, "a new game: 25 pearls, trips cost 5, 8 energy (issue #467)")
	_check(int(save.play.energy) == 8 and int(save.play.day) == 1 and (save.play.trip as Dictionary).is_empty() and TimeKeeper.minute(save) == TimeKeeper.start(), "a new game starts rested on day 1 at sunrise, not on a trip")

	# Play starts the game with 25 pearls, whatever the test screens added.
	var fresh: Dictionary = SaveManagerScript.default_data()
	fresh.pearls = 400
	fresh.play.day = 9
	Trip.begin_game(fresh)
	_check(int(fresh.pearls) == 25 and int(fresh.play.day) == 1 and fresh.location == "Sanbi", "Play starts the game with 25 pearls at Sanbi on day 1")

	# Which fish bite where, and when.
	var shore_day := _ids(Trip.pool("shore", false, "Sanbi"))
	_check(shore_day.has("magatum") and shore_day.has("sanbi") and not shore_day.has("karkoi"), "shore by day at Sanbi: Magatum and Sanbi")
	_check(not _ids(Trip.pool("shore", true)).has("magatum"), "Magatum doesn't bite at night")
	_check(_ids(Trip.pool("lake", false)).has("karkoi") and _ids(Trip.pool("river", true)).has("bagnazu"), "lakes and rivers have Karkoi and Bagnazu")
	for kind in Travel.KINDS:
		for night in [false, true]:
			_check(not Trip.pool(kind, night).is_empty(), "something bites in %s water by %s" % [kind, "night" if night else "day"])
	# The Fihi bites at Lukewarm Lake (Flatland) and the Tolerideme Sea, and less often than the others.
	_check(_ids(Trip.pool("lake", false, "Flatland")).has("fihi"), "the Fihi bites at Lukewarm Lake")
	_check(not _ids(Trip.pool("lake", false, "Sundeath")).has("fihi"), "the Fihi doesn't bite at Sundeath")
	# It lives in the Tolerideme Sea too, at its full bite (Deovandski, 2026-12-22: "Yes for Fihi."; the lore's 'main' since HusbandOutWorld #491).
	_check(_ids(Trip.pool("lake", true, "Tolerideme")).has("fihi") and FishCatalog.habitat_bite(FishCatalog.entry("fihi"), "Tolerideme", "lake") == 1.0, "the Fihi at its full bite in the Tolerideme Sea")
	var r_fihi := RandomNumberGenerator.new()
	r_fihi.seed = 7
	var fihi := 0
	for i in 2000:
		fihi += 1 if str(Trip.pick("lake", false, r_fihi, "Flatland").id) == "fihi" else 0
	# Its share of Lukewarm Lake's bites, against what its bite of 0.5 gives
	# among the lake's other fish (issue #484; the Karkoi left it in #796).
	var total := 0.0
	for f in Trip.pool("lake", false, "Flatland"):
		total += float(f.get("bite", 1.0)) * (Trip.hash_spread("Flatland", "lake") if f.has("hash_of") else 1.0)
	var expected := 2000.0 * 0.5 / total
	_check(fihi > expected * 0.7 and fihi < expected * 1.3, "the Fihi bites about half as often as the others (%d, about %d expected)" % [fihi, int(expected)])
	_check(Travel.fishing("Bahyum").is_empty() and not Travel.fishing("Tolerideme").is_empty(), "Bahyum has nowhere to fish; Tolerideme does")
	# Hash variants (issue #48): night only, from a real fish, bigger and harder.
	var hashes := 0
	for f in FishCatalog.entries():
		if not f.has("hash_of"):
			continue
		hashes += 1
		var base := FishCatalog.entry(str(f.hash_of))
		# Where its fish lives; the Hash Sanbi only out in the ocean (issue #268).
		_check(not base.is_empty() and (f.waters as Array).all(func(w): return (base.waters as Array).has(w)) and f.get("places", []) == base.get("places", []), "%s lives where %s does" % [f.id, base.id])
		_check(f.times == ["night"] and bool(f.get("bounty", false)), "%s bites only at night and pays a bounty" % f.id)
		_check(float(f.size_cm[1]) > float(base.size_cm[1]) and Backpack.parse(f.shape).size() > Backpack.parse(base.shape).size(), "%s is bigger than %s" % [f.id, base.id])
		_check(float(f.sections[0].difficulty[1]) > float(base.sections[0].difficulty[1]), "%s fights harder than %s" % [f.id, base.id])
		_check(FishCatalog.art(str(f.id), 32) != null, "%s has art" % f.id)
	_check(hashes == FishCatalog.entries().filter(func(x): return not x.has("hash_of")).size() - 3, "every fish but the Sabala, the Dock Sanbi and Ptaina has a Hash variant (%d)" % hashes)
	_check(_ids(Trip.pool("ocean", true, "Sanbi")).has("hash_sanbi") and not _ids(Trip.pool("ocean", false, "Sanbi")).has("hash_sanbi"), "Hash fish bite at night, not by day")
	# The Sanbi by the lore (issue #268): young by the Sanbi Kingdom's shore,
	# adult in the ocean, Hash out in the ocean at night, and only around the
	# Sanbi Kingdom.
	var sanbi := FishCatalog.entry("sanbi")
	_check(FishCatalog.age_in(sanbi, "shore") == "young" and FishCatalog.age_in(sanbi, "ocean") == "adult", "the Sanbi is young by the shore and adult in the ocean")
	_check(not _ids(Trip.pool("shore", true, "Sanbi")).has("hash_sanbi") and _ids(Trip.pool("ocean", true, "Sanbi")).has("hash_sanbi"), "the Hash Sanbi is out in the ocean at night")
	_check(_ids(Trip.pool("shore", false, "Sanbi")).has("sanbi") and not _ids(Trip.pool("shore", false, "Deltacross")).has("sanbi"), "the Sanbi keeps to the Sanbi Kingdom")
	_check(FishCatalog.entry("dock_sanbi").get("aka", "") == "Rock Sanbi" and int(FishCatalog.entry("dock_sanbi").pearls[1]) < int(FishCatalog.entry("sanbi").pearls[0]), "the Dock Sanbi (Rock Sanbi) is a meh fish, cheaper than any Sanbi")
	# The World Lore's prices and sizes (Deovandski, 2026-12-06, issue #268).
	var lore := {"sabala": [1, 2], "dock_sanbi": [1, 4], "karkoi": [2, 5], "bagnazu": [2, 6], "magatum": [10, 400]}
	for id in lore:
		_check((FishCatalog.entry(id).pearls as Array).map(func(v): return int(v)) == lore[id], "%s pays %s pearls, as the World Lore says" % [id, lore[id]])
	_check((FishCatalog.entry("sanbi").size_cm as Array).map(func(v): return int(v)) == [40, 110], "an adult Sanbi is 40 to 110 cm")
	_check(_ids(Trip.pool("lake", true, "Flatland")).has("hash_fihi") and not _ids(Trip.pool("lake", true, "Sundeath")).has("hash_fihi"), "the Hash Fihi keeps to its plain fish's lakes")
	var rng := RandomNumberGenerator.new()
	# Hash fish: rarer the farther from Hifuna, most on the sea east of it (issue #254).
	# The Hash bands of the World Lore's waters (issue #254).
	_check(Waters.band("Fuhrair", "lake") == 2 and Waters.band("Flatland", "lake") == 2, "Lukewarm Lake is band 2, its north end too (#904)")
	_check(Waters.band("Tastyleaf", "shore") == 2 and Waters.band("Tolerideme", "lake") == 3 and Waters.band("Sanbi", "ocean") == 4 and Waters.band("Sweetlake", "lake") == 5, "bands from the lore")
	_check(Trip.hash_spread("Tastyleaf", "ocean", "S9") > Trip.hash_spread("Tastyleaf", "shore") and Trip.hash_spread("Tastyleaf", "shore") > Trip.hash_spread("Tolerideme", "lake") and Trip.hash_spread("Tolerideme", "lake") > Trip.hash_spread("Sanbi", "ocean") and Trip.hash_spread("Sanbi", "ocean") > Trip.hash_spread("Sweetlake", "lake"), "a Hash fish bites less in each band down")
	_check(Waters.band("Waterfall", "river") == 0 and Trip.hash_spread("Waterfall", "river") == 0.0, "no Hash fish in Fost Run")
	var fost_rng := RandomNumberGenerator.new()
	fost_rng.seed = 254
	var fost_hash := 0
	for i in 400:
		if Trip.pick("river", true, fost_rng, "Waterfall").has("hash_of"):
			fost_hash += 1
	_check(fost_hash == 0, "a night at Waterfall never hooks a Hash fish (%d)" % fost_hash)
	_check(Trip.hash_spread("", "ocean") == 1.0 and Trip.hash_spread("Nowhere", "ocean") == 1.0 and Trip.hash_spread("Sanbi", "lake") == 1.0, "an unknown place or water changes nothing")
	var every_spot := true
	for p in Travel.places():
		for f in Travel.fishing(str(p.id)):
			# A spot with a name of its own isn't a water region (End Lake, issue #349).
			every_spot = every_spot and (str(f.get("name", "")) != "" or not Waters.water_at(str(p.id), str(f.kind)).is_empty())
	_check(every_spot, "every fishing spot names its water")
	# A Hash fish bites more on Eastreach (Tastyleaf, band 2) than in Sanbi Bay
	# (band 4). Counted on the band's own weight: since #796 the Hash Magatum
	# lives only off Sanbi, so counting bites would also count who lives where.
	_check(Trip.hash_spread("Tastyleaf", "shore") > Trip.hash_spread("Sanbi", "shore"), "night on the shore: Hash fish bite more on Eastreach (band 2) than in Sanbi Bay (band 4)")
	rng.seed = 3
	for i in 20:
		_check(_ids(Trip.pool("ocean", false)).has(str(Trip.pick("ocean", false, rng).id)), "a pick comes from the pool")

	# Setting out.
	var spot := {"kind": "shore", "spot": "sanbi_docks"}
	save.play.clock = TimeKeeper.sunset() + 10.0
	var r := Trip.start(save, "Sanbi", spot)
	_check(r.ok and int(save.pearls) == 20 and Trip.active(save) and save.play.trip.night == true, "setting out pays 5 pearls and records the trip, at night by the Time Keeper")
	for i in Trip.max_energy() - 1:
		Trip.spend_energy(save)
	_check(Trip.spend_energy(save) == 0 and Trip.spend_energy(save) == 0, "the bars run out, and it stops at 0")
	Trip.end(save)
	_check(not Trip.active(save), "the trip ends")
	_check(Trip.start(save, "Sanbi", spot).reason == "tired", "no energy: sleep first")
	Trip.sleep(save)
	_check(int(save.play.energy) == Trip.max_energy() and int(save.play.day) == 2, "sleeping refills energy and starts a new day")
	_check(TimeKeeper.minute(save) == TimeKeeper.start(), "he wakes at sunrise")
	save.pearls = 4
	_check(Trip.start(save, "Sanbi", spot).reason == "pearls" and int(save.pearls) == 4, "can't pay the fee: no trip, nothing taken")

	# Starting again from zero (after game over).
	var broke: Dictionary = SaveManagerScript.default_data()
	broke.catches.append({"fish": "karkoi"})
	broke.journal["karkoi"] = {"caught": 1}
	broke.pearls = 0
	broke.play.day = 9
	Trip.start_over(broke)
	_check(broke.catches.is_empty() and int(broke.pearls) == 25 and broke.play.game_over == false and int(broke.play.day) == 1, "starting again from zero")
	_check(int(broke.journal.karkoi.caught) == 1, "starting again keeps the Journal (#726)")

	# Night: harder and worth more.
	var fish := FishCatalog.entry("karkoi")
	var day_fight := FishFight.new(fish, 120.0)
	var night_fight := FishFight.new(fish, 120.0)
	night_fight.difficulty_bonus = Trip.night_difficulty()
	_check(night_fight.difficulty() > day_fight.difficulty(), "night fights are harder")
	_check(Trip.catch_value({"pearls": 10}, true) == 12 and Trip.catch_value({"pearls": 10}, false) == 10, "night catches are worth more")

	# The catch's data rides along in the backpack and the save.
	var bag := Backpack.new(Bags.size({}))
	var piece := bag.add_to_hand("magatum", 0, {"quality": 2, "size_cm": 140.0, "value": 9})
	bag.place(piece, Vector2i(0, 0))
	var back := Backpack.from_dict(JSON.parse_string(JSON.stringify(bag.to_dict())))
	_check(int(back.placed()[0].data.value) == 9 and int(back.placed()[0].data.quality) == 2, "a packed catch keeps its quality and value through a save")

	# The energy bars in the scene.
	var scene := FishingScene.new()
	scene.energy = 7
	_check(scene.energy == 7 and scene.energy_max == 10, "the scene shows energy bars")
	scene.free()

	# Legends (issue #269): an adult Hash Sanbi is a legend now and then; a
	# young fish never; right after a snapped line, only on the top rod.
	var lrng := RandomNumberGenerator.new()
	lrng.seed = 269
	var hs := FishCatalog.entry("hash_sanbi")
	var at_sea := {"place": "Sanbi", "kind": "ocean"}
	var legends := 0
	for i in 2000:
		var f := Trip.age_roll(hs, at_sea, 3, true, {"rarity": 0.0, "legend": true}, lrng)
		if FishCatalog.is_legend(f):
			legends += 1
			var k := float(f.legend_scale)
			if k < 1.5 or k > 2.0:
				_check(false, "a legend is 1.5 to 2 times the adult (%.2f)" % k)
	var want := FishCatalog.legend_chance(hs) * 2000.0
	_check(legends > want * 0.5 and legends < want * 1.6, "about %d in 2000 Hash Sanbi bites are legends (%d)" % [want, legends])
	var none := true
	for i in 500:
		none = none and not FishCatalog.is_legend(Trip.age_roll(hs, at_sea, 3, true, {"rarity": 1.0, "legend": false}, lrng, true))
	_check(none, "no legend right after a snapped line without the top rod")
	var plain_legends := 0
	for i in 4000:
		if FishCatalog.is_legend(Trip.age_roll(FishCatalog.entry("sanbi"), at_sea, 3, false, {"rarity": 0.0, "legend": true}, lrng)):
			plain_legends += 1
	var want_plain := FishCatalog.legend_chance(FishCatalog.entry("sanbi")) * 4000.0
	_check(plain_legends > want_plain * 0.4 and plain_legends < want_plain * 1.8 and FishCatalog.legend_chance(FishCatalog.entry("sanbi")) < FishCatalog.legend_chance(hs), "a plain Sanbi is a legend now and then, rarer than a Hash one (%d of 4000)" % plain_legends)
	_test_ocean_zones()
	_test_first_fish_homes()
	_test_widened_waters()
	_test_chips_here()
	_test_dusk()
	_test_boiling_lake_708()

	if _failures == 0:
		print("All trip tests passed.")
	quit(1 if _failures > 0 else 0)


## Endlessboil's Boiling Lake (issue #708): a Sapphire rod and the
## Heat-proof leader, or no trip; then the energy goes twice as fast.
func _test_boiling_lake_708() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 1000
	save.location = "Endlessboil"
	var boil: Dictionary = Travel.fishing("Endlessboil")[0]
	var r := Trip.start(save, "Endlessboil", boil)
	_check(not r.ok and r.reason == "gear" and r.missing == "rod", "the starter rod can't fish the Boiling Lake")
	_check(Gear.missing_text(boil, "rod") != "" and Gear.missing_text(boil, "tackle").contains("Endlessfog"), "it says what's missing and where the tackle is sold")
	var bag := Bags.backpack(save.play)
	for p in bag.pieces.duplicate():
		if Gear.kind_of(str(p.item)) == "rod":
			bag.remove(p)
	Gear.fit_in(bag, "rod_light_sapphire")
	save.play.backpack = bag.to_dict()
	_check(Gear.missing_for(save, boil) == "tackle", "a Sapphire rod, but no Heat-proof leader")
	bag = Bags.backpack(save.play)
	Gear.fit_in(bag, "tackle_heat_leader")
	save.play.backpack = bag.to_dict()
	_check(Gear.missing_for(save, boil) == "", "with both, he can fish it")
	r = Trip.start(save, "Endlessboil", boil)
	_check(r.ok and is_equal_approx(Trip.energy_rate(save), 2.0), "the trip burns energy twice as fast")
	_check(Gear.missing_for(save, Travel.fishing("Sundeath")[0]) == "" and is_equal_approx(Trip.energy_rate(SaveManagerScript.default_data()), 1.0), "other waters need nothing and burn energy as usual")
	_check(Gear.sold_here(Gear.entry("tackle_heat_leader"), "Endlessfog") and not Gear.sold_here(Gear.entry("tackle_heat_leader"), "Sanbi"), "the leader is sold only at Endlessfog")


## Ocean zones (issue #432): each coastal city's zones, the boat chart's data,
## what a zone does to the bite, and what a zone farther out costs.
func _test_ocean_zones() -> void:
	var tri := Waters.zones("Triangle")
	_check(tri.map(func(z): return str(z.water)) == ["S11", "S3", "S12", "S6"], "Triangle sails to Stormwater, Midwater, Whiteland Sea and Otherside Strait")
	_check(Waters.zones("Endlessfog")[0].water == "S7", "Endlessfog's first zone is still Fogwater")
	for p in ["Tastyleaf", "Ganyrami", "Freeish"]:
		_check(not Waters.spot(p, "ocean").is_empty() and Waters.zones(p).size() >= 2, "%s has ocean zones" % p)
	_check(Waters.zones("Freeish") == Waters.zones("Ganyrami"), "Freeish and Ganyrami share the same zones")
	_check(Waters.zones("Flatland").is_empty(), "no ocean, no zones")
	var every := true
	for p in Travel.places():
		for z in Waters.zones(str(p.id)):
			var w := Waters.entry(str(z.water))
			every = every and str(w.get("group", "")) == "salt" and not (Waters.zone_map(str(z.water)).get("shapes", []) as Array).is_empty() and str(Waters.zone_map(str(z.water)).get("where", "")) != ""
	_check(every, "every zone is a salt water with shapes and the lore's line (water_map.json)")
	# The pick is remembered; the first zone until then.
	var save: Dictionary = SaveManagerScript.default_data()
	_check(Waters.picked_zone(save, "Triangle") == "S11", "the first zone until he picks one")
	Waters.pick_zone(save, "Triangle", "S3")
	_check(Waters.picked_zone(save, "Triangle") == "S3", "the zone he picked is remembered")
	Waters.pick_zone(save, "Triangle", "S99")
	_check(Waters.picked_zone(save, "Triangle") == "S11", "a zone the city doesn't have falls back to the first")
	# What a zone does to the bite.
	_check(Waters.band("", "", "S9") == 1 and Waters.band("", "", "S11") == 5, "a zone's own Hash band (Badwater 1, Stormwater 5)")
	_check(Trip.hash_spread("Tastyleaf", "ocean", "S9") > Trip.hash_spread("Tastyleaf", "ocean", "S8"), "Badwater has more Hash fish than Eastreach")
	_check(Waters.is_deep("S3") and Waters.is_deep("S6") and not Waters.is_deep("S11"), "Midwater and Otherside Strait have The Deep; Stormwater doesn't")
	_check(Waters.zone_bite("S3", FishCatalog.entry("hash_magatum")) > 1.0 and Waters.zone_bite("S3", FishCatalog.entry("sabala")) < 1.0, "The Deep: heavier fish bite more, light ones less")
	_check(Waters.zone_bite("S4", FishCatalog.entry("ptaina")) > 1.0 and Waters.zone_bite("S5", FishCatalog.entry("ptaina")) == 1.0, "the Ptaina leans to Deltamouth, near the Shared Delta")
	_check(Waters.zone_bite("S8", FishCatalog.entry("hash_sanbi")) > 1.0, "a Hash fish leans the way its plain fish does")
	_check(Waters.zone_bite("", FishCatalog.entry("sanbi")) == 1.0, "no zone changes nothing")
	var deep := 0
	var plain := 0
	var zrng := RandomNumberGenerator.new()
	zrng.seed = 432
	for i in 600:
		if str(Trip.pick("ocean", false, zrng, "Ganyrami", "", "", 0.0, Callable(), "S4").id) == "ptaina":
			deep += 1
		if str(Trip.pick("ocean", false, zrng, "Ganyrami", "", "", 0.0, Callable(), "S5").id) == "ptaina":
			plain += 1
	_check(deep > plain, "more Ptaina in Deltamouth than in Ganyrami Bay (%d vs %d of 600)" % [deep, plain])
	var rewards := FishCatalog.rewards().duplicate()
	var big := 0.0
	var usual := 0.0
	for i in 400:
		usual += float(CatchReward.roll(FishCatalog.entry("ptaina"), 0, 0.5, zrng, rewards).size_cm)
	rewards["size_push"] = Waters.size_push("S3")
	for i in 400:
		big += float(CatchReward.roll(FishCatalog.entry("ptaina"), 0, 0.5, zrng, rewards).size_cm)
	_check(Waters.size_push("S3") > 0.0 and big > usual, "fish run bigger in The Deep")
	# A zone farther out costs more pearls and days at sea (Deovandski: "both day and cost").
	var ocean := Waters.spot("Triangle", "ocean").duplicate()
	ocean["water"] = "S6"
	_check(Trip.fee_for("Triangle", ocean) == Trip.fee() + 2 * Waters.step_pearls() and Trip.days_for("Triangle", ocean) == 2 * Waters.step_days(), "Otherside Strait is two steps out: more pearls, two days")
	ocean["water"] = "S11"
	_check(Trip.fee_for("Triangle", ocean) == Trip.fee() and Trip.days_for("Triangle", ocean) == 0, "the first zone costs the usual fee, no days")
	_check(Trip.fee_for("Sanbi", {"kind": "shore", "spot": "sanbi_docks"}) == Trip.fee(), "the shore costs the usual fee")
	save.pearls = 100
	save.location = "Triangle"
	save.play.energy = 4
	ocean["water"] = "S6"
	var r := Trip.start(save, "Triangle", ocean)
	# The nights at sea pay Itanema's keep too (#839).
	var keep := int(ItanemaCare.config().daily_pearls) * Trip.days_for("Triangle", ocean)
	_check(r.ok and int(save.pearls) == 100 - Trip.fee_for("Triangle", ocean) - keep, "sailing out pays the zone's fee (and her keep for the nights at sea)")
	_check(int(save.play.day) == 3 and str(save.play.trip.get("water", "")) == "S6", "two nights on deck, then he fishes Otherside Strait")
	_check(int(save.play.energy) >= 4, "a night on deck never takes energy away")
	_check(Waters.picked_zone(save, "Triangle") == "S6", "the zone he sailed to is remembered")
	save.pearls = 6
	Trip.end(save)
	_check(Trip.start(save, "Triangle", ocean).reason == "pearls" and int(save.pearls) == 6 and int(save.play.day) == 3, "can't pay for a far zone: no trip, no days pass")


func _ids(fish: Array) -> Array:
	return fish.map(func(f): return str(f.id))


## The game's first fish live in their own waters (HusbandOutWorld Q18,
## #796): the Karkoi around the Deltacross ferry, not at Cruro or
## Tolerideme; and no spot ever hooks a fish from far away.
func _test_first_fish_homes() -> void:
	var where := func(id: String) -> Array:
		var out := []
		for p in Travel.places():
			for f in FishCatalog.at_place(str(p.id)):
				if str(f.id) == id and not out.has(str(p.id)):
					out.append(str(p.id))
		return out
	var karkoi: Array = where.call("karkoi")
	_check(karkoi.has("Deltacross") and karkoi.has("Freeish") and not karkoi.has("Cruro") and not karkoi.has("Tolerideme"), "the Karkoi around the Deltacross ferry, not Cruro or Tolerideme (%s)" % [karkoi])
	var bagnazu: Array = where.call("bagnazu")
	_check(bagnazu.has("Cruro") and bagnazu.has("Forway") and not bagnazu.has("Flatland"), "the Bagnazu in the Cruro Swamps and End Lake (%s)" % [bagnazu])
	# Fost Run is one of its 'also' waters (#996): it bites there, fewer, but isn't listed there.
	_check(not bagnazu.has("Waterfall") and FishCatalog.lives_at(FishCatalog.entry("bagnazu"), "Waterfall", "river"), "the Bagnazu also found in Fost Run")
	var magatum: Array = where.call("magatum")
	_check(magatum.has("Sanbi") and not magatum.has("Flatland"), "the Magatum off Fostwater, in salt water only (%s)" % [magatum])
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for p in Travel.places():
		var id := str(p.id)
		if Travel.off_limits(id):
			continue
		for spot in Travel.fishing(id):
			var kind := str(spot.kind)
			# Where it lives or is also found, fewer (#996).
			var lives := FishCatalog.entries().filter(func(f): return FishCatalog.lives_at(f, id, kind)).map(func(f): return str(f.id))
			for night in [false, true]:
				for i in 6:
					var fish := Trip.pick(kind, night, rng, id)
					_check(lives.has(str(fish.id)), "%s %s %s: %s lives there" % [id, kind, "night" if night else "day", fish.id])


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)


## The trip's weather and season chips show only fish that can bite at the
## spot now (#800).
func _test_chips_here() -> void:
	var here: Array = Trip.biting("shore", false, "Sanbi").map(func(f): return str(f.id))
	_check(not here.is_empty(), "something bites at Sanbi's shore by day")
	var far := ""
	for f in FishCatalog.entries():
		if not here.has(str(f.id)) and not f.has("hash_of"):
			far = str(f.id)
			break
	var c := Trip.changes_here({"more": [here[0], far], "fewer": [far], "fight": 1}, "shore", false, "Sanbi")
	_check(c.more == [here[0]], "a fish that bites here stays, one from elsewhere goes")
	_check((c.fewer as Array).is_empty() and int(c.fight) == 1, "every list is trimmed, a fight change stays")
	# Sundeath by night has nothing of the hour: the day's fish count (#796).
	var night: Array = Trip.biting("lake", true, "Sundeath")
	_check(not night.is_empty(), "the other hour's fish where nothing of the hour lives")
	# Every weather and season row on every spot lists only fish that bite there.
	var ok := true
	for p in Travel.places():
		var id := str(p.id) if typeof(p) == TYPE_DICTIONARY else str(p)
		for spot in Travel.fishing(id):
			var kind := str(spot.get("kind", "shore"))
			var water := str(spot.get("water", "")) if kind == "ocean" else ""
			for night_now in [false, true]:
				var ids: Array = Trip.biting(kind, night_now, id, water).map(func(f): return str(f.id))
				for k in Weather.kinds():
					for fish in Trip.changes_here(Weather.changes(k), kind, night_now, id, water).get("more", []):
						if str(fish) != "hash" and not ids.has(str(fish)):
							ok = false
	_check(ok, "no weather row lists a fish that doesn't bite at the spot")



## The lore-consistency review widened six fishes' waters (HusbandOutWorld
## #275, issues #893 and #905), and Fost Run's Bagnazu are young ones.
func _test_widened_waters() -> void:
	var fish := func(id: String) -> Dictionary: return FishCatalog.entry(id)
	_check(FishCatalog.lives_at(fish.call("karkoi"), "Flatland", "lake"), "the Karkoi in Lukewarm Lake too")
	_check(FishCatalog.lives_at(fish.call("bagnazu"), "Freeish", "", "F7") and FishCatalog.lives_at(fish.call("bagnazu"), "", "", "F5"), "the Bagnazu in the lowland rivers too")
	_check(FishCatalog.lives_at(fish.call("magatum"), "Forway", "shore") and FishCatalog.lives_at(fish.call("magatum"), "", "", "S11"), "the Magatum along the coast and out at sea too")
	_check(FishCatalog.lives_at(fish.call("trutawa"), "Blood", "lake") or FishCatalog.lives_at(fish.call("trutawa"), "", "", "F8"), "the Trutawa in the Blood Lakes")
	_check(FishCatalog.lives_at(fish.call("trutawa"), "", "", "F9"), "and Sweetlake")
	_check(FishCatalog.lives_at(fish.call("medgarupa"), "", "", "S3"), "the Medgarupa in Midwater")
	_check(FishCatalog.lives_at(fish.call("tobilula"), "", "", "S11"), "the Tobilula in Stormwater")
	for id in ["karkoi", "bagnazu", "magatum", "trutawa", "medgarupa", "tobilula"]:
		_check(fish.call("hash_" + id).get("habitat") == fish.call(id).get("habitat"), "the Hash %s lives where its plain fish does" % id)
	# Only young Bagnazu in Fost Run (Waterfall's river), adults or young by the day's school elsewhere.
	var bag: Dictionary = fish.call("bagnazu")
	_check(FishCatalog.age_in(bag, "river", "F3") == "young" and FishCatalog.age_in(bag, "river", "F5") == "", "Fost Run's Bagnazu are young")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 20:
		var got := Trip.age_roll(bag, {"place": "Waterfall", "kind": "river"}, 10, false, {}, rng)
		_check(bool(got.get("young", false)), "a Bagnazu on Fost Run's line is young")
		if not bool(got.get("young", false)):
			break


## Dusk, the last of the day (World Lore: the Rusiara's hours are dusk and
## night): it bites then too, among the day's fish.
func _test_dusk() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var at := func(hunk: String) -> void:
		for i in TimeKeeper.count():
			if str(TimeKeeper.hunks()[i].get("name", "")) == hunk:
				save.play.clock = fposmod(TimeKeeper.start() + (i + 0.5) * TimeKeeper.half_minutes(), 1440.0)
	var ids := func(list: Array) -> Array: return list.map(func(f): return str(f.id))
	var spot := {}
	for p in Travel.places():
		for f in Travel.fishing(str(p.id)):
			var kind := str(f.kind)
			if spot.is_empty() and FishCatalog.lives_at(FishCatalog.entry("rusiara"), str(p.id), kind) and not Trip.pool(kind, false, str(p.id)).is_empty():
				spot = {"place": str(p.id), "kind": kind}
	_check(not spot.is_empty(), "a Rusiara water with fish by day")
	_check(not (ids.call(Trip.biting(spot.kind, false, spot.place)) as Array).has("rusiara"), "no Rusiara by day")
	_check((ids.call(Trip.biting(spot.kind, false, spot.place, "", true)) as Array).has("rusiara"), "a Rusiara at dusk")
	_check((ids.call(Trip.biting(spot.kind, true, spot.place)) as Array).has("rusiara"), "and at night")
	_check(not (ids.call(Trip.biting(spot.kind, false, spot.place, "", true)) as Array).has("hash_rusiara"), "its Hash one only at night")
	# The lore's singer over Sweetlake at dusk.
	_check((ids.call(Trip.biting("lake", false, "Sweetlake", "", true)) as Array).has("rusiara"), "it sings over Sweetlake at dusk")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var seen := {}
	for i in 400:
		seen[str(Trip.pick(spot.kind, false, rng, spot.place).id)] = true
	_check(not seen.has("rusiara"), "never on the line by day")
	for i in 400:
		seen[str(Trip.pick(spot.kind, false, rng, spot.place, "", "", 0.0, Callable(), "", "", false, true).id)] = true
	_check(seen.has("rusiara"), "on the line at dusk")
	at.call("Sunnihigh")
	_check(not TimeKeeper.is_dusk(save), "midday isn't dusk")
	at.call("Sunnuhigh")
	_check(TimeKeeper.is_dusk(save) and not TimeKeeper.is_night(save), "dusk is still day")
	_check(Skills.describe(FishCatalog.entry("rusiara")).contains("at dusk and at night"), "the Journal says when")
