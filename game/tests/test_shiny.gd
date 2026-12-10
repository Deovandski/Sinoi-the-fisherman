extends SceneTree
## Shiny fish from Fost Run (issue #360; Deovandski, World Lore Q&A › World
## Map W4): about 1 in 4 fish caught there is the shiny version, the same
## fish in everything but its look; Forway and Waterfall pay double for it.
##   godot --headless --path game -s res://tests/test_shiny.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_where()
	_test_same_fish()
	_test_art()
	_test_price()
	_test_cruro()
	_test_journal()
	if _failures == 0:
		print("SHINY OK")
	quit(1 if _failures > 0 else 0)


func _test_where() -> void:
	_check(is_equal_approx(Waters.shiny_chance("Waterfall", "river"), 0.25), "Fost Run (Waterfall's river): 1 in 4")
	var others := true
	for p in Travel.places():
		for f in Travel.fishing(str(p.id)):
			if str(p.id) == "Waterfall" and str(f.kind) == "river":
				continue
			if Waters.shiny_chance(str(p.id), str(f.kind)) > 0.0:
				others = false
				print("  also shiny: %s %s" % [p.id, f.kind])
	_check(others, "nowhere else")
	_check(Waters.hash_factor("Waterfall", "river") == 0.0, "and still no Hash fish there")


func _test_same_fish() -> void:
	var plain := FishCatalog.entry("sabala")
	var s := FishCatalog.entry("sabala" + FishCatalog.SHINY_SUFFIX)
	_check(FishCatalog.is_shiny(s) and not FishCatalog.is_shiny(plain), "\"<id>_shiny\" is the shiny one")
	_check(s.size_cm == plain.size_cm and s.pearls == plain.pearls and s.shape == plain.shape and str(s.weight) == str(plain.weight), "the same size, pearls, room and weight")
	var young := FishCatalog.entry("sabala_young_shiny")
	_check(FishCatalog.is_shiny(young) and bool(young.get("young", false)) and young.shape == FishCatalog.entry("sabala_young").shape, "a young one can be shiny too")
	_check(FishCatalog.age_suffix({"young": true, "shiny": true}) == "_young_shiny" and FishCatalog.age_suffix({"shiny": true}) == "_shiny", "its backpack piece ends in _shiny")
	_check(FishCatalog.piece_name({"item": "sabala_shiny", "data": {"fish": "sabala", "shiny": true}}) == "Shiny Sabala", "its name says so")


func _test_art() -> void:
	var plain := FishCatalog.art("sabala", 32)
	var s := FishCatalog.art("sabala_shiny", 32)
	_check(plain != null and s != null and s != plain, "it has its own art")
	var a := plain.get_image()
	var b := s.get_image()
	a.decompress()
	b.decompress()
	var brighter := 0
	var darker := 0
	for y in a.get_height():
		for x in a.get_width():
			var pa := a.get_pixel(x, y)
			if pa.a > 0.5:
				var d := b.get_pixel(x, y).get_luminance() - pa.get_luminance()
				if d > 0.01:
					brighter += 1
				elif d < -0.01:
					darker += 1
	_check(brighter > 0 and darker == 0, "shinier, never darker (%d pixels brighter)" % brighter)
	_check(FishCatalog.art("sabala_young_shiny", 16) != null and FishCatalog.art("sabala_legend_shiny", 16) != null, "young and legend ones shine too")


func _test_price() -> void:
	var plain := {"fish": "sabala", "value": 20}
	var s := {"fish": "sabala", "value": 20, "shiny": true}
	for place in ["Forway", "Gandew"]:
		_check(Market.price(s, place, 5) >= Market.price(plain, place, 5) * 2 - 1 and is_equal_approx(Market.looks_factor(place), 2.0), "%s pays double for the looks" % place)
	_check(is_equal_approx(Market.looks_factor("Freeish"), 1.5) and Market.likes_shiny("Freeish"), "Freeish pays 1.5 times")
	_check(Market.price(s, "Deltacross", 5) == Market.price(plain, "Deltacross", 5) and not Market.likes_shiny("Deltacross"), "elsewhere, the usual price")
	_check(not Market.likes_shiny("Waterfall"), "Waterfall, where they bite, pays the usual price")


## Cruros dislike shiny fish, preferring Hash (Deovandski, 2026-12-10).
func _test_cruro() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var bag := Bags.backpack(save.play)
	bag.add_to_hand("sabala_shiny", 0, {"fish": "sabala", "shiny": true, "value": 10})
	bag.add_to_hand("hash_karkoi", 0, {"fish": "hash_karkoi", "value": 30})
	var shiny_offer := {"want": "sabala", "count": 1}
	var hash_offer := {"want": "karkoi", "count": 1}
	_check(is_equal_approx(Barter.have(bag, shiny_offer), 0.25), "a shiny fish counts a quarter to a Cruro")
	_check(Barter.have(bag, hash_offer) > Barter.have(bag, shiny_offer), "less than a Hash one")


func _test_journal() -> void:
	var journal := {}
	Journal.record(journal, {"fish": "sabala", "size_cm": 20.0, "quality": 0, "caught_at": "x"})
	Journal.record(journal, {"fish": "sabala", "size_cm": 21.0, "quality": 0, "caught_at": "y", "shiny": true})
	_check(int(journal.sabala.caught) == 2 and int(journal.sabala.get("shiny", 0)) == 1, "the journal counts the shiny ones")


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
