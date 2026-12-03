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
	var shore_day := _ids(Trip.pool("shore", false))
	_check(shore_day.has("magatum") and shore_day.has("sanbi") and not shore_day.has("karkoi"), "shore by day: Magatum and Sanbi")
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
		_check(not base.is_empty() and f.waters == base.waters and f.get("places", []) == base.get("places", []), "%s lives where %s does" % [f.id, base.id])
		_check(f.times == ["night"] and bool(f.get("bounty", false)), "%s bites only at night and pays a bounty" % f.id)
		_check(float(f.size_cm[1]) > float(base.size_cm[1]) and Backpack.parse(f.shape).size() > Backpack.parse(base.shape).size(), "%s is bigger than %s" % [f.id, base.id])
		_check(float(f.sections[0].difficulty[1]) > float(base.sections[0].difficulty[1]), "%s fights harder than %s" % [f.id, base.id])
		_check(FishCatalog.art(str(f.id), 32) != null, "%s has art" % f.id)
	_check(hashes == 5, "every fish has a Hash variant")
	_check(_ids(Trip.pool("shore", true)).has("hash_sanbi") and not _ids(Trip.pool("shore", false)).has("hash_sanbi"), "Hash fish bite at night, not by day")
	_check(_ids(Trip.pool("lake", true, "Flatland")).has("hash_fihi") and not _ids(Trip.pool("lake", true, "Tolerideme")).has("hash_fihi"), "the Hash Fihi stays in Lukewarm Lake")
	var rng := RandomNumberGenerator.new()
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

	# Loans and the loan sharks (issue #49).
	var broke: Dictionary = SaveManagerScript.default_data()
	broke.pearls = 3
	var terms := Trip.loan_terms()
	_check(Trip.can_borrow(broke) and Trip.borrow(broke) and int(broke.pearls) == 3 + terms.amount, "broke: borrow 25")
	_check(not Trip.can_borrow(broke) and int(Trip.loan(broke).owed) == terms.repay and int(Trip.loan(broke).due_day) == 1 + terms.days, "one loan at a time, 35 owed by day 6")
	broke.pearls = 40
	_check(Trip.repay(broke) and int(broke.pearls) == 5 and Trip.loan(broke).is_empty(), "repaying clears it")
	broke.pearls = 0
	Trip.borrow(broke)
	broke.pearls = 0
	for d in terms.days - 1:
		_check(Trip.sleep(broke) == "", "no trouble before the day")
	broke.pearls = 50
	_check(Trip.sleep(broke) == "" and not Trip.loan(broke).is_empty(), "the due day itself is still fine")
	_check(Trip.sleep(broke) == "repaid" and int(broke.pearls) == 15, "past the day it's paid from the purse")
	broke.pearls = 0
	_check(Trip.borrow(broke), "borrow again once the first is paid")
	broke.pearls = 0
	for d in terms.days + 1:
		Trip.sleep(broke)
	_check(broke.play.game_over == true, "unpaid past the day: the loan sharks, game over")
	broke.catches.append({"fish": "karkoi"})
	broke.journal["karkoi"] = {"caught": 1}
	Trip.start_over(broke)
	_check(broke.catches.is_empty() and broke.journal.is_empty() and int(broke.pearls) == 25 and broke.play.game_over == false and Trip.loan(broke).is_empty() and int(broke.play.day) == 1, "starting again from zero")
	_check(Trip.scene_after_sleep("sharks").ends_with("game_over.tscn") and Trip.scene_after_sleep("").ends_with("play_map.tscn"), "the sharks lead to game over")

	# Night: harder and worth more.
	var fish := FishCatalog.entry("karkoi")
	var day_fight := FishFight.new(fish, 120.0)
	var night_fight := FishFight.new(fish, 120.0)
	night_fight.difficulty_bonus = Trip.night_difficulty()
	_check(night_fight.difficulty() > day_fight.difficulty(), "night fights are harder")
	_check(Trip.catch_value({"pearls": 10}, true) == 12 and Trip.catch_value({"pearls": 10}, false) == 10, "night catches are worth more")

	# The catch's data rides along in the backpack and the save.
	var bag := Backpack.new(Trip.backpack_size())
	var piece := bag.add_to_hand("magatum", 0, {"quality": 2, "size_cm": 140.0, "value": 9})
	bag.place(piece, Vector2i(0, 0))
	var back := Backpack.from_dict(JSON.parse_string(JSON.stringify(bag.to_dict())))
	_check(int(back.placed()[0].data.value) == 9 and int(back.placed()[0].data.quality) == 2, "a packed catch keeps its quality and value through a save")

	# The energy bars in the scene.
	var scene := FishingScene.new()
	scene.energy = 7
	_check(scene.energy == 7 and scene.energy_max == 10, "the scene shows energy bars")
	scene.free()

	if _failures == 0:
		print("All trip tests passed.")
	quit(1 if _failures > 0 else 0)


func _ids(fish: Array) -> Array:
	return fish.map(func(f): return str(f.id))


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
