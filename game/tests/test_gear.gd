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
	_test_young()
	_test_sanbi_start()
	_test_legend()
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
	# An adult Sanbi needs a medium rod (issue #268); the young one by the
	# shore is a class lighter, so the starter rod lands it.
	_check(not Gear.can_land(fx, sanbi) and Gear.can_land(fx, FishCatalog.young(sanbi)) and not Gear.can_land(fx, magatum) and not Gear.can_land(fx, fihi), "a light rod lands light fish only (and the young Sanbi)")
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
	var tackle_only := (offers.tackle as Array).filter(func(t): return Gear.kind_of(str(t.id)) == "tackle")
	_check(offers.reels.size() == 4 and tackle_only.size() == 3, "every reel and tackle, when he has none")
	_check(offers.tackle.size() == 3 + Gear.nets().size(), "and every net, on the tackle stall (issue #349)")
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


## Young and adult (Deovandski, 2026-12-04): a young fish is half the adult in
## everything, a weight class lighter; the school's mix changes by day and night.
func _test_young() -> void:
	var adult := FishCatalog.entry("sanbi")
	var y := FishCatalog.young(adult)
	_check(bool(y.young) and str(y.id) == "sanbi" and str(y.item) == "sanbi_young", "a young Sanbi keeps its id; its piece is sanbi_young")
	_check(is_equal_approx(float(y.size_cm[1]), float(adult.size_cm[1]) * 0.5) and int(y.pearls[1]) == roundi(float(adult.pearls[1]) * 0.5), "half the size and the pearls")
	for i in adult.sections.size():
		_check(is_equal_approx(float(y.sections[i].difficulty[1]), float(adult.sections[i].difficulty[1]) * 0.5), "half the difficulty (section %d)" % i)
	_check(Backpack.shape_of("sanbi_young").size() == 3 and Backpack.shape_of("sanbi").size() == 6, "half the backpack cells")
	_check(str(FishCatalog.young(FishCatalog.entry("magatum")).weight) == "light" and str(FishCatalog.young(FishCatalog.entry("fihi")).weight) == "medium", "a weight class lighter")
	_check(Gear.can_land(Gear.effects(Backpack.new(Vector2i(7, 4))), FishCatalog.young(FishCatalog.entry("magatum"))), "so the starter rod lands a young Magatum")
	_check(FishCatalog.entry("sanbi_young").get("young", false) and FishCatalog.entry("nope_young").is_empty(), "entry() knows young pieces")
	for f in FishCatalog.entries():
		var cells := Backpack.shape_of(str(f.id)).size()
		var half := Backpack.shape_of(str(f.id) + "_young").size()
		_check(half >= 1 and half < cells or cells == 1, "%s young takes fewer cells (%d of %d)" % [f.id, half, cells])
	var bag := Backpack.new(Vector2i(7, 4))
	bag.place(bag.add_to_hand("sanbi_young", 0, {"fish": "sanbi", "young": true}), Vector2i(0, 0))
	var back := Backpack.from_dict(bag.to_dict(), bag.size)
	_check(back.pieces.size() == 1 and back.in_grid(back.pieces[0]), "a young fish survives saving and loading")
	_check(FishCatalog.piece_name(back.pieces[0]) == "Young Sanbi", "it's called a Young Sanbi")
	_check(Skills.xp_for(y) == 1 and Skills.xp_for(FishCatalog.young(FishCatalog.entry("hash_sanbi"))) == 1 and Skills.xp_for(FishCatalog.entry("hash_sanbi")) == 2, "half the XP, at least 1")
	# The school: the same all day, different from day to day and between day and night.
	var seen := {}
	var differs := false
	for d in range(1, 30):
		var day := FishCatalog.young_share("Sanbi", d, false)
		_check(day >= 0.15 and day <= 0.85 and day == FishCatalog.young_share("Sanbi", d, false), "the share stays in range and holds all day (%d)" % d)
		differs = differs or absf(day - FishCatalog.young_share("Sanbi", d, true)) > 0.05
		seen[FishCatalog.school("Sanbi", d, false)] = true
	_check(differs and seen.size() == 3, "it changes between day and night, and every mix shows up (%s)" % str(seen.keys()))
	# Fish sense reads it, from the first point.
	var save: Dictionary = SaveManagerScript.default_data()
	_check(not Skills.senses_school(save), "no Fish sense, no sense of the school")
	save.play.progress.skills.sense = 1
	_check(Skills.senses_school(save) and Skills.school_text("young") != Skills.school_text("adult"), "one point of Fish sense reads it")
	# Bounties want a grown Hash fish; a young one counts half in a barter.
	var hb := Backpack.new(Vector2i(9, 9))
	hb.place(hb.add_to_hand("hash_sanbi_young", 0, {"fish": "hash_sanbi", "young": true}), Vector2i(0, 0))
	var bounty := {"fish": "hash_sanbi", "reward": 10, "key": "t", "done": false}
	_check(Loans.claim_bounty(save, hb, bounty).is_empty() and hb.pieces.size() == 1, "a young Hash fish doesn't claim a bounty")


## Easier fish at the start (Deovandski, 2026-12-04): the Sanbi Kingdom, by day.
func _test_sanbi_start() -> void:
	for id in ["sabala", "dock_sanbi"]:
		var f := FishCatalog.entry(id)
		_check(not f.is_empty() and Gear.fish_weight(f) == "light" and FishCatalog.art(id, 16) != null, "%s is a light fish with art" % id)
		for sec in f.sections:
			_check(float(sec.difficulty[1]) <= 0.25, "%s is an easy fight" % id)
	var day := Trip.pool("shore", false, "Sanbi").map(func(f): return str(f.id))
	_check(day.has("sabala") and day.has("dock_sanbi"), "both bite on Sanbi's shore by day (%s)" % str(day))
	var light := Gear.effects(Backpack.new(Vector2i(7, 4)))
	# As they bite there: the Sanbi by the shore is a young one (issue #268).
	var landable := Trip.pool("shore", false, "Sanbi").filter(func(f): return Gear.can_land(light, FishCatalog.young(f) if FishCatalog.age_in(f, "shore") == "young" else f))
	_check(landable.size() >= 3, "most of Sanbi's daytime shore fish suit the starter rod (%d)" % landable.size())


## Legends (issue #269): 150-200% of the adult, only the top rod holds one.
func _test_legend() -> void:
	var able := FishCatalog.entries().filter(func(f): return FishCatalog.can_be_legend(f)).map(func(f): return str(f.id))
	_check(able.size() == FishCatalog.entries().size(), "any fish can be a legend (%s)" % str(able))
	var r: Array = FishCatalog.legend_rules().scale
	_check(is_equal_approx(float(r[0]), 1.5) and is_equal_approx(float(r[1]), 2.0), "a legend is 150-200%")
	var adult := FishCatalog.entry("hash_sanbi")
	var l := FishCatalog.legend(adult, 1.5)
	_check(FishCatalog.is_legend(l) and not FishCatalog.is_legend(adult) and not FishCatalog.can_be_legend(l) and not FishCatalog.can_be_legend(FishCatalog.young(adult)), "a legend is marked; a legend or a young one can't become one")
	_check(is_equal_approx(float(l.size_cm[1]), float(adult.size_cm[1]) * 1.5) and int(l.pearls[1]) == roundi(float(adult.pearls[1]) * 1.5), "1.5 times the size and pearls")
	_check((l.sections as Array).size() == (adult.sections as Array).size() + 1, "one more section")
	var harder := true
	for i in (adult.sections as Array).size():
		var a: Array = adult.sections[i].difficulty
		var b: Array = l.sections[i].difficulty
		harder = harder and float(b[0]) >= float(a[0]) and float(b[1]) <= 1.0 and is_equal_approx(float(b[1]), minf(float(a[1]) * 1.5, 1.0))
	_check(harder, "harder in every section, never past the top of the scale")
	_check(str(FishCatalog.entry("hash_sanbi_legend").item) == "hash_sanbi_legend" and FishCatalog.is_legend(FishCatalog.entry("hash_sanbi_legend")), "a legend's piece names it")
	_check(FishCatalog.display_name(l) == "Legendary Hash Sanbi", "its name says so (%s)" % FishCatalog.display_name(l))
	_check(FishCatalog.art("hash_sanbi_legend", 16) != null, "it looks like its adult")
	_check(FishCatalog.age_suffix({"legend": true}) == "_legend" and FishCatalog.age_suffix({"young": true}) == "_young" and FishCatalog.age_suffix({}) == "", "the backpack suffix")
	# Every legend fits a backpack tab, turned or not.
	for id in able:
		var bag := Backpack.new(Vector2i(7, 4))
		bag.page_rows = 4
		var piece := bag.add_to_hand(id + "_legend")
		_check(bag.first_fit_in(piece, 0) != Vector2i(-1, -1), "a legend %s fits an empty tab" % id)
		_check(Backpack.parse(FishCatalog.entry(id + "_legend").shape).size() > Backpack.parse(FishCatalog.entry(id).shape).size(), "a legend %s takes more room" % id)
	# Only the top rod holds a legend.
	var heavy := {"weight": Gear.weight_rank("heavy"), "legend": false}
	var top := {"weight": Gear.weight_rank("heavy"), "legend": true}
	_check(Gear.can_land(heavy, adult) and not Gear.can_land(heavy, l) and Gear.can_land(top, l), "a heavy rod lands the Hash Sanbi, not its legend; the top rod does")
	_check(Gear.legend_rods().map(func(x): return str(x.id)) == ["rod_heavy_sapphire"], "the heavy sapphire rod is the top rod")
	var bag2 := Backpack.new(Vector2i(7, 4))
	Gear.fit_in(bag2, "rod_heavy_sapphire")
	_check(bool(Gear.effects(bag2).legend), "carrying it lets Sinoi hold legends")
	_check(Gear.about(Gear.entry("rod_heavy_sapphire")) != Gear.about(Gear.entry("rod_heavy_aquamarine")), "the top rod says it holds legends")
	# How often: the chance, doubled by the Curiosity lure (rarity 1).
	var plain := FishCatalog.entry("sanbi")
	_check(FishCatalog.legend_chance(plain) > 0.0 and FishCatalog.legend_chance(adult) > FishCatalog.legend_chance(plain), "any fish can be a legend, a Hash fish more often")
	_check(is_equal_approx(FishCatalog.legend_chance(adult, 1.0), FishCatalog.legend_chance(adult) * 2.0), "rarer-fish tackle doubles it")
	# The crown (#269): the adult's art with a sapphire crown on its head, drawn in code.
	for px in [32, 16, 12]:
		var a := FishCatalog.art("hash_sanbi", px).get_image()
		var c := FishCatalog.art("hash_sanbi_legend", px).get_image()
		var blue := 0
		for y in c.get_height():
			for x in c.get_width():
				if c.get_pixel(x, y).is_equal_approx(FishCatalog.CROWN_COLORS.S) and not a.get_pixel(x, y).is_equal_approx(FishCatalog.CROWN_COLORS.S):
					blue += 1
		_check(c.get_size() == a.get_size() and blue > 0, "a legend wears a sapphire crown at %d px (%d px of it)" % [px, blue])
	_check(FishCatalog.art("hash_sanbi_legend", 32) == FishCatalog.art("hash_sanbi_legend", 32), "the crowned art is made once")
	# XP: its scale times as much.
	_check(Skills.xp_for(l) == ceili(Skills.xp_for(adult) * 1.5), "a legend gives more XP")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", what)
