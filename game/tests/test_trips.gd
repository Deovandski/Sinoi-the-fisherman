extends SceneTree
## Fishing trips (issue #59): fee, energy, which fish bite, night, the
## catch's data in the backpack.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	_check(int(save.pearls) == 25 and Trip.fee() == 5 and Trip.max_energy() == 10, "a new game: 25 pearls, trips cost 5, 10 energy")
	_check(int(save.play.energy) == 10 and int(save.play.day) == 1 and (save.play.trip as Dictionary).is_empty(), "a new game starts rested on day 1, not on a trip")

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
	# The Fihi bites only at Lukewarm Lake (Flatland), and less often.
	_check(_ids(Trip.pool("lake", false, "Flatland")).has("fihi"), "the Fihi bites at Lukewarm Lake")
	_check(not _ids(Trip.pool("lake", true, "Tolerideme")).has("fihi") and not _ids(Trip.pool("lake", false)).has("fihi"), "the Fihi bites nowhere else")
	var r_fihi := RandomNumberGenerator.new()
	r_fihi.seed = 7
	var fihi := 0
	for i in 2000:
		if str(Trip.pick("lake", false, r_fihi, "Flatland").id) == "fihi":
			fihi += 1
	_check(fihi > 250 and fihi < 550, "the Fihi bites about half as often as the others (%d of 2000)" % fihi)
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
	_check(hashes == 5, "every fish has a Hash variant")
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
	_check(_ids(Trip.pool("lake", true, "Flatland")).has("hash_fihi") and not _ids(Trip.pool("lake", true, "Tolerideme")).has("hash_fihi"), "the Hash Fihi stays in Lukewarm Lake")
	var rng := RandomNumberGenerator.new()
	# Hash fish: rarer the farther from Hifuna, most on the sea east of it (issue #254).
	# The Hash bands of the World Lore's waters (issue #254).
	_check(Waters.band("Fuhrair", "lake") == 1 and Waters.band("Flatland", "lake") == 2, "Lukewarm Lake is band 1 at its north end, band 2 elsewhere")
	_check(Waters.band("Tastyleaf", "shore") == 2 and Waters.band("Tolerideme", "lake") == 3 and Waters.band("Sanbi", "ocean") == 4 and Waters.band("SweetLake", "lake") == 5, "bands from the lore")
	_check(Trip.hash_spread("Fuhrair", "lake") > Trip.hash_spread("Tastyleaf", "shore") and Trip.hash_spread("Tastyleaf", "shore") > Trip.hash_spread("Tolerideme", "lake") and Trip.hash_spread("Tolerideme", "lake") > Trip.hash_spread("Sanbi", "ocean") and Trip.hash_spread("Sanbi", "ocean") > Trip.hash_spread("SweetLake", "lake"), "a Hash fish bites less in each band down")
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
			every_spot = every_spot and not Waters.water_at(str(p.id), str(f.kind)).is_empty()
	_check(every_spot, "every fishing spot names its water")
	var near_hash := 0
	var far_hash := 0
	var hrng := RandomNumberGenerator.new()
	hrng.seed = 254
	for i in 400:
		if FishCatalog.entry(str(Trip.pick("shore", true, hrng, "Tastyleaf").id)).has("hash_of"):
			near_hash += 1
		if FishCatalog.entry(str(Trip.pick("shore", true, hrng, "Sanbi").id)).has("hash_of"):
			far_hash += 1
	_check(near_hash > far_hash, "night on the shore: more Hash bites on Eastreach (Tastyleaf, band 2) than in Sanbi Bay (band 4) (%d vs %d of 400)" % [near_hash, far_hash])
	rng.seed = 3
	for i in 20:
		_check(_ids(Trip.pool("ocean", false)).has(str(Trip.pick("ocean", false, rng).id)), "a pick comes from the pool")

	# Setting out.
	var spot := {"kind": "shore", "spot": "sanbi_docks"}
	var r := Trip.start(save, "Sanbi", spot, true)
	_check(r.ok and int(save.pearls) == 20 and Trip.active(save) and save.play.trip.night == true, "setting out pays 5 pearls and records the trip")
	for i in 9:
		Trip.spend_energy(save)
	_check(Trip.spend_energy(save) == 0 and Trip.spend_energy(save) == 0, "ten bites use up the energy, and it stops at 0")
	Trip.end(save)
	_check(not Trip.active(save), "the trip ends")
	_check(Trip.start(save, "Sanbi", spot, false).reason == "tired", "no energy: sleep first")
	Trip.sleep(save)
	_check(int(save.play.energy) == 10 and int(save.play.day) == 2, "sleeping refills energy and starts a new day")
	save.pearls = 4
	_check(Trip.start(save, "Sanbi", spot, false).reason == "pearls" and int(save.pearls) == 4, "can't pay the fee: no trip, nothing taken")

	# Starting again from zero (after game over).
	var broke: Dictionary = SaveManagerScript.default_data()
	broke.catches.append({"fish": "karkoi"})
	broke.journal["karkoi"] = {"caught": 1}
	broke.pearls = 0
	broke.play.day = 9
	Trip.start_over(broke)
	_check(broke.catches.is_empty() and broke.journal.is_empty() and int(broke.pearls) == 25 and broke.play.game_over == false and int(broke.play.day) == 1, "starting again from zero")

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

	if _failures == 0:
		print("All trip tests passed.")
	quit(1 if _failures > 0 else 0)


func _ids(fish: Array) -> Array:
	return fish.map(func(f): return str(f.id))


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
