extends SceneTree
## Cruros (issues #958, #959): some offers want the junk Cruros like (ink,
## feathers, books, shiny things) and some give gear; every trade fills the
## Cruro's hearts, and more hearts ask less, give more and count a Hash fish
## closer to a whole one. The offers stay the same rolls for a day.
##   godot --headless --path game -s res://tests/test_cruro.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")
var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_wants_junk()
	_test_gear()
	_test_hearts()
	_test_kinder()
	_test_same_rolls()
	print("CRURO: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _save(day := 5) -> Dictionary:
	var save: Dictionary = SaveManagerScript.new().default_data()
	save.play = Trip.new_play()
	save["location"] = "Cruro"
	save.play.day = day
	return save


## The first offer over many days that matches `test`, or {} (and its save's day set).
func _find(save: Dictionary, test: Callable) -> Dictionary:
	for d in range(1, 400):
		save.play.day = d
		for o in Barter.offers(save, "Cruro"):
			if test.call(o):
				return o
	return {}


func _test_wants_junk() -> void:
	var wants := Barter.wants_junk()
	for id in ["junk_black_ink", "junk_winga_writing_feather", "junk_soggy_forway_and_you", "junk_gold_ring", "junk_white_coral"]:
		_check(wants.has(id), "a Cruro wants " + id)
	var save := _save()
	var offer := _find(save, func(o): return str(o.get("want_kind", "")) == "junk")
	_check(not offer.is_empty(), "some offers want junk")
	if offer.is_empty():
		return
	var bag := Backpack.new(Vector2i(9, 9))
	_check(not Barter.can_take(bag, offer), "no junk, no trade")
	for i in int(offer.count):
		bag.add_to_hand(str(offer.want), 0, {"value": 1})
	_check(Barter.can_take(bag, offer), "his junk pays: " + str(offer.want))
	var got := Barter.take(save, bag, offer)
	_check(bool(got.ok) and not bag.pieces.any(func(p): return str(p.item) == str(offer.want)), "the junk goes to the Cruro")


func _test_gear() -> void:
	var save := _save()
	var offer := _find(save, func(o): return str(o.kind) == "gear")
	_check(not offer.is_empty(), "some offers give gear")
	if offer.is_empty():
		return
	var e := Gear.entry(str(offer.give))
	_check(not e.is_empty() and not bool(e.get("legend", false)) and (e.get("sold_at", []) as Array).is_empty(), "known gear, no legend rod, nothing only one market sells")
	_check(int(offer.count) >= 1 and int(offer.count) <= int(Barter.config().gear.max_count), "he asks 1 to %d for it (%d)" % [int(Barter.config().gear.max_count), int(offer.count)])
	# Already carried: he can't take it again.
	var bag := Backpack.new(Vector2i(9, 9))
	bag.add_to_hand(str(offer.give))
	_check(Barter.owns_gear(bag, offer) and not Barter.can_take(bag, offer), "gear he already has: no trade")
	# No room: nothing is taken.
	var tiny := Backpack.new(Vector2i(1, 1))
	_fill(tiny, offer)
	var before := tiny.to_dict()
	var shape := Backpack.shape_of(str(offer.give)).size()
	if shape > 1:
		var got := Barter.take(save, tiny, offer)
		_check(not bool(got.ok) and str(got.get("why", "")) == "room", "no room: no trade")
		_check(JSON.stringify(tiny.to_dict()) == JSON.stringify(before), "and nothing was taken")
	var room := Backpack.new(Vector2i(9, 9))
	_fill(room, offer)
	var got2 := Barter.take(save, room, offer)
	_check(bool(got2.ok) and room.pieces.any(func(p): return str(p.item) == str(offer.give)), "traded: the gear is in the backpack")


func _fill(bag: Backpack, offer: Dictionary) -> void:
	var junk := str(offer.get("want_kind", "")) == "junk"
	for i in int(offer.count):
		var piece := bag.add_to_hand(str(offer.want), 0, {"fish": str(offer.want), "value": 3} if not junk else {"value": 1})
		var cell := bag.first_fit(piece)
		if cell.x >= 0:
			bag.place(piece, cell)


func _test_hearts() -> void:
	var save := _save()
	_check(Barter.hearts(save, "Cruro") == 0, "no hearts to start")
	var filled := 0
	for i in 20:
		filled += Barter.add_trade(save, "Cruro", 25.0)
	_check(Barter.hearts(save, "Cruro") == 5 and filled == 5, "20 trades worth 25: 5 hearts (%d)" % Barter.hearts(save, "Cruro"))
	Barter.add_trade(save, "Cruro", 5000.0)
	_check(Barter.points(save, "Cruro") == 500 + 40, "a trade's points are capped at 40")
	save.play.cruro_hearts = {"Cruro": 99999}
	_check(Barter.hearts(save, "Cruro") == Barter.max_hearts(), "never more than %d hearts" % Barter.max_hearts())
	_check(Trip.CARRIED.has("cruro_hearts"), "kept over a new game, like the merchants' hearts")


func _test_kinder() -> void:
	var save := _save(9)
	var cold := Barter.offers(save, "Cruro")
	save.play.cruro_hearts = {"Cruro": 1000}
	var warm := Barter.offers(save, "Cruro")
	var asked_less := false
	var asked_more := false
	for i in cold.size():
		if str(cold[i].want) != str(warm[i].want):
			continue
		if int(warm[i].count) < int(cold[i].count):
			asked_less = true
		if int(warm[i].count) > int(cold[i].count) and str(warm[i].kind) != "gear":
			asked_more = true
	_check(not asked_more, "more hearts never ask more")
	var any_less := asked_less
	for d in range(1, 60):
		save.play.day = d
		save.play.erase("cruro_hearts")
		var a := Barter.offers(save, "Cruro")
		save.play.cruro_hearts = {"Cruro": 1000}
		var b := Barter.offers(save, "Cruro")
		for i in a.size():
			if str(a[i].want) == str(b[i].want) and str(a[i].kind) == str(b[i].kind) and str(a[i].kind) != "gear":
				if int(b[i].count) < int(a[i].count):
					any_less = true
				_check(float(b[i].worth) >= float(a[i].worth), "more hearts give at least as much")
	_check(any_less, "with 10 hearts he asks for fewer")
	# Lenient: a Hash fish counts closer to a whole one.
	var hash_id := ""
	for f in FishCatalog.entries():
		if f.has("hash_of"):
			hash_id = str(f.id)
			break
	var piece := {"item": hash_id, "data": {"fish": hash_id}}
	_check(Barter._counts_as(piece, 0.6) > Barter._counts_as(piece, 0.0) and Barter._counts_as(piece, 1.0) == 1.0, "hearts make a Hash fish count more")


func _test_same_rolls() -> void:
	var a := _save(12)
	var b := _save(12)
	_check(JSON.stringify(Barter.offers(a, "Cruro")) == JSON.stringify(Barter.offers(b, "Cruro")), "two games: the same offers on the same day (#636)")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
