extends SceneTree
## Rods, reels and tackle (issue #45): gear is backpack pieces; the rod's
## weight decides what it can land, its ball makes fights easier; reels give a
## head start, tackle better quality, more pearls and rarer fish.

const SaveManagerScript = preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_data()
	_test_new_game()
	_test_effects()
	_test_market()
	_test_fish_only()
	_test_trip_and_catch()
	if _failures == 0:
		print("All gear tests passed.")
	quit(1 if _failures > 0 else 0)


func _test_data() -> void:
	_check(Gear.rods().size() == 12, "12 rods: 3 weights x 4 balls")
	for r in Gear.rods():
		_check(Gear.kind_of(str(r.id)) == "rod" and Gear.ball_rank(str(r.ball)) >= 0, "%s is a rod" % r.id)
		_check(not Backpack.shape_of(str(r.id)).is_empty(), "%s has a shape" % r.id)
		_check(Gear.icon(str(r.id)) != null, "%s has an icon" % r.id)
	for e in Gear.reels() + Gear.tackle():
		_check(Gear.is_gear(str(e.id)) and Gear.icon(str(e.id)) != null, "%s is gear with an icon" % e.id)
	_check(not Gear.is_gear("sanbi") and Gear.kind_of("sanbi") == "", "a fish isn't gear")
	for weight in ["light", "medium", "heavy"]:
		for i in range(1, 4):
			var cheaper: Dictionary = Gear.entry("rod_%s_%s" % [weight, Gear.BALLS[i - 1]])
			var dearer: Dictionary = Gear.entry("rod_%s_%s" % [weight, Gear.BALLS[i]])
			_check(int(dearer.pearls) > int(cheaper.pearls) and float(dearer.ease) > float(cheaper.ease), "a better ball costs more and eases more (%s)" % dearer.id)
	for f in FishCatalog.entries():
		_check(["light", "medium", "heavy"].has(Gear.fish_weight(f)), "%s has a weight class" % f.id)
	var starter := Gear.starter()
	_check(str(starter.id) == "rod_light_pearl" and int(starter.pearls) == 0, "the starter rod is the light pearl rod, free")


func _test_new_game() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var bag := Bags.backpack(save.play)
	_check(bag.pieces.size() == 1 and str(bag.pieces[0].item) == "rod_light_pearl" and bag.in_grid(bag.pieces[0]), "a new game's backpack holds the starter rod")
	_check(bag.fish().is_empty(), "and no fish")
	var round_trip := Backpack.from_dict(bag.to_dict(), bag.size)
	_check(round_trip.pieces.size() == 1 and str(round_trip.pieces[0].item) == "rod_light_pearl", "gear survives saving and loading")
	# An older save with no rod fishes with the starter.
	var empty := Backpack.new(Vector2i(7, 4))
	_check(str(Gear.carried(empty).rod.id) == "rod_light_pearl", "no rod in the backpack means the starter")


func _test_effects() -> void:
	var bag := Backpack.new(Vector2i(9, 9))
	var fx := Gear.effects(bag)
	var sanbi := FishCatalog.entry("sanbi")
	var magatum := FishCatalog.entry("magatum")
	var fihi := FishCatalog.entry("fihi")
	_check(Gear.can_land(fx, sanbi) and not Gear.can_land(fx, magatum) and not Gear.can_land(fx, fihi), "a light rod lands light fish only")
	_check(is_zero_approx(float(fx.ease)) and is_zero_approx(float(fx.head_start)), "the starter makes nothing easier")
	Gear.fit_in(bag, "rod_medium_aquamarine")
	Gear.fit_in(bag, "reel_amethyst")
	Gear.fit_in(bag, "tackle_quality_bobber")
	Gear.fit_in(bag, "tackle_gilded_hook")
	Gear.fit_in(bag, "tackle_curiosity_lure")
	fx = Gear.effects(bag)
	_check(Gear.can_land(fx, magatum) and not Gear.can_land(fx, fihi), "a medium rod lands medium fish, not heavy")
	_check(is_equal_approx(float(fx.ease), 0.10) and is_equal_approx(float(fx.head_start), 0.06), "the rod's ease and the reel's head start (got %s)" % str(fx))
	_check(float(fx.quality) > 0.0 and float(fx.pearls_bonus) > 0.0 and float(fx.rarity) > 0.0, "the tackle adds up")


func _test_market() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 50
	var offers := Gear.offers(Bags.backpack(save.play))
	_check(not offers.rods.is_empty() and offers.rods.size() <= 6, "a market offers rods")
	for r in offers.rods:
		_check(str(r.id) != "rod_light_pearl", "not the one he has")
	_check(offers.reels.size() == 4 and offers.tackle.size() == 3, "every reel and tackle, when he has none")
	_check(Gear.buy(save, "rod_medium_pearl") == "pearls", "can't buy without the pearls")
	save.pearls = 500
	_check(Gear.buy(save, "rod_medium_pearl") == "" and int(save.pearls) == 400, "buying a medium rod pays for it")
	var bag := Bags.backpack(save.play)
	var rods := bag.pieces.filter(func(p): return Gear.kind_of(str(p.item)) == "rod")
	_check(rods.size() == 1 and str(rods[0].item) == "rod_medium_pearl", "the new rod replaces the old one")
	_check(Gear.buy(save, "rod_medium_pearl") == "owned", "can't buy the one he carries")
	_check(Gear.buy(save, "reel_pearl") == "" and Gear.buy(save, "reel_amethyst") == "", "reels can be bought")
	bag = Bags.backpack(save.play)
	_check(bag.pieces.filter(func(p): return Gear.kind_of(str(p.item)) == "reel").size() == 1, "one reel at a time")
	# No room: fill the backpack with fish first.
	var full := {"pearls": 5000, "play": {"bag": "", "backpack": Gear.starting_backpack(Vector2i(7, 4))}}
	var packed := Bags.backpack(full.play)
	while true:
		var p := packed.add_to_hand("karkoi")
		var cell := packed.first_fit(p)
		if cell.x < 0:
			packed.remove(p)
			break
		packed.place(p, cell)
	for y in packed.size.y:   # and every cell the fish leave
		for x in packed.size.x:
			if packed.piece_at(Vector2i(x, y)).is_empty():
				packed.place(packed.add_to_hand("reel_pearl"), Vector2i(x, y))
	full.play.backpack = packed.to_dict()
	_check(Gear.buy(full, "tackle_gilded_hook") == "room" and int(full.pearls) == 5000, "no room, no sale, no pearls taken")
	_check(Gear.buy(full, "rod_heavy_pearl") == "room", "a rod that doesn't fit isn't bought")
	_check(str(Gear.carried(Bags.backpack(full.play)).rod.id) == "rod_light_pearl", "and he keeps his old rod")


func _test_fish_only() -> void:
	var bag := Backpack.from_dict(Gear.starting_backpack(Vector2i(7, 4)), Vector2i(7, 4))
	var fish := bag.add_to_hand("sanbi", 0, {"fish": "sanbi", "value": 20})
	bag.place(fish, bag.first_fit(fish))
	_check(bag.fish().size() == 1 and str(bag.fish()[0].item) == "sanbi", "fish() leaves the gear out")
	var save := {"pearls": 0, "catches": [], "journal": {}, "play": {"day": 1, "loans": Loans.new_loans()}}
	var sold := Market.sell(save, bag, bag.pieces.duplicate(), "Sanbi")
	_check(bag.pieces.size() == 1 and Gear.is_gear(str(bag.pieces[0].item)), "selling everything still leaves the rod (sold %s)" % str(sold))
	var view := BackpackView.new()
	view.bag = bag
	view.selected = bag.pieces[0]
	var said := []
	view.refused.connect(func(r): said.append(r))
	view.throw_back()
	_check(bag.pieces.size() == 1 and not said.is_empty(), "gear can't be thrown back")
	view.free()


func _test_trip_and_catch() -> void:
	# Rarity: with a curiosity lure, fish that bite less often come up more.
	var rng := RandomNumberGenerator.new()
	var counts := [0, 0]
	for i in 2:
		rng.seed = 7
		for n in 3000:
			var f := Trip.pick("lake", true, rng, "Flatland", "", "", 1.0 if i == 1 else 0.0)
			if float(f.get("bite", 1.0)) < 1.0:
				counts[i] += 1
	_check(counts[1] > counts[0], "a curiosity lure brings rarer fish (%d vs %d of 3000)" % [counts[1], counts[0]])
	# Only fish the rod can land, right after a snap.
	rng.seed = 3
	var light := Gear.effects(Backpack.new(Vector2i(7, 4)))
	for n in 200:
		var f := Trip.pick("lake", false, rng, "Flatland", "", "", 0.0, func(x): return Gear.can_land(light, x))
		_check(Gear.can_land(light, f), "after a snap, only fish the rod can land bite (%s)" % f.id)
		if not Gear.can_land(light, f):
			break
	# Tackle on the catch: better quality, more pearls.
	var sanbi := FishCatalog.entry("sanbi")
	var plain := FishCatalog.rewards().duplicate()
	var tackled := plain.duplicate()
	tackled["quality_bonus"] = 1.0
	tackled["pearls_bonus"] = 0.5
	var r1 := RandomNumberGenerator.new()
	var r2 := RandomNumberGenerator.new()
	var q := [0, 0]
	var p := [0, 0]
	for n in 500:
		r1.seed = n
		r2.seed = n
		var a := CatchReward.roll(sanbi, 0, 0.5, r1, plain)
		var b := CatchReward.roll(sanbi, 0, 0.5, r2, tackled)
		q[0] += int(a.quality)
		q[1] += int(b.quality)
		p[0] += int(a.pearls)
		p[1] += int(b.pearls)
	_check(q[1] > q[0] and p[1] > p[0], "tackle raises quality and pearls (quality %d vs %d, pearls %d vs %d)" % [q[1], q[0], p[1], p[0]])


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", what)
