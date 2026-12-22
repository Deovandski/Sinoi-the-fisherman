extends SceneTree
## A fish's waters as chips in the Journal (issue #923): the Journal keeps the
## waters each fish was caught in, those chips come first and in gold, only
## the first 3 show with a "+N" that opens the rest, a fish kept to places
## gets place chips and one of any water its kind's chip, and each chip says
## where Sinoi fishes it from.

var _failures := 0


func _init() -> void:
	_test_journal_keeps_waters()
	_test_gold_first()
	_test_places_and_kinds()
	_test_fished_from()
	_test_also_once_caught()
	await process_frame   # the row needs the tree
	_test_more_button()
	if _failures == 0:
		print("WATER CHIPS OK")
	quit(1 if _failures > 0 else 0)


func _catch(water: String) -> Dictionary:
	return {"fish": "magatum", "pearls": 0, "quality": 1, "size_cm": 90.0, "streak": 0, "caught_at": "2026-12-18T10:00:00",
		"day": 3, "place": "Forway", "night": false, "spot": "forway_docks", "water": water}


func _test_journal_keeps_waters() -> void:
	var journal := {}
	Journal.record(journal, _catch("S3"))
	Journal.record(journal, _catch("S1"))
	Journal.record(journal, _catch("S3"))
	_check(journal.magatum.get("waters", []) == ["S3", "S1"], "each water once, in the order first caught there (%s)" % str(journal.magatum.get("waters")))
	Journal.record(journal, _catch(""))
	_check((journal.magatum.waters as Array).size() == 2, "a catch in no water region (End Lake) adds none")


func _test_gold_first() -> void:
	var tobilula := FishCatalog.entry("tobilula")
	var chips := WaterChips.chips_for(tobilula, ["S8", "S10"])
	_check(chips.size() == (tobilula.habitat as Array).size(), "a chip per water it lives in (%d)" % chips.size())
	_check(str(chips[0].water) == "S10" and str(chips[1].water) == "S8" and bool(chips[0].got) and bool(chips[1].got), "where he's caught it first, in the fish's own order")
	_check(chips[0].color == WaterChips.GOLD and chips[2].color != WaterChips.GOLD, "those in gold, the rest not")
	_check(chips[2].color == WaterChips.SALT, "salt water in its own colour")
	var karkoi := WaterChips.chips_for(FishCatalog.entry("karkoi"), [])
	_check(not karkoi.is_empty() and karkoi[0].color == WaterChips.FRESH, "fresh water in its own")
	_check(str(chips[0].sentence).contains(TranslationServer.translate("You've caught it here.")), "a chip says he caught it there")


func _test_places_and_kinds() -> void:
	var dock := WaterChips.chips_for(FishCatalog.entry("dock_sanbi"), ["S1"])
	_check(not dock.is_empty() and str(dock[0].get("place", "")) == "Sanbi" and bool(dock[0].got), "a fish kept to places: a chip per place, Sanbi in gold where he caught it")
	var dugoshi := FishCatalog.entry("dugoshi").duplicate()
	dugoshi.erase("habitat")
	var anywhere := WaterChips.chips_for(dugoshi, [])
	_check(anywhere.size() == 2 and str(anywhere[0].get("kind", "")) == "shore", "a fish of any water of its kind: a chip per kind")


func _test_fished_from() -> void:
	var midwater := WaterChips.fished_from("S3")
	_check((midwater.fish as Array).has("Forway"), "Midwater is fished from Forway's docks (%s)" % str(midwater.fish))
	_check((midwater.sail as Array).has("Triangle"), "and sailed to from Triangle (%s)" % str(midwater.sail))
	var hifuna := WaterChips.fished_from("F12")
	_check((hifuna.fish as Array).is_empty() and (hifuna.sail as Array).is_empty(), "nobody fishes the Hifuna Lakes")


## A water the fish is only also found in (#996) isn't a chip until he
## catches it there; then it's a gold one, after its own waters he has.
func _test_also_once_caught() -> void:
	var magatum := FishCatalog.entry("magatum")
	var none := WaterChips.chips_for(magatum, [])
	_check(none.size() == (magatum.habitat as Array).size(), "only where it lives (%d)" % none.size())
	var caught := WaterChips.chips_for(magatum, ["S3", "S1"])
	_check(caught.size() == none.size() + 1 and str(caught[0].water) == "S1" and str(caught[1].water) == "S3" and bool(caught[1].got), "Midwater once caught there, in gold after Sanbi Bay")


func _test_more_button() -> void:
	var row := WaterChips.make(FishCatalog.entry("sabala"), ["S8"])
	root.add_child(row)
	var shown := row.get_children().filter(func(c): return c is HintChip).size()
	var more := row.get_children().filter(func(c): return c.is_in_group("water_chips_more"))
	_check(shown == WaterChips.LIMIT and more.size() == 1, "the first 3, then +N (%d chips)" % shown)
	_check(str((more[0] as Button).text).contains("+%d" % (row.count() - WaterChips.LIMIT)), "+N counts the rest")
	(more[0] as Button).pressed.emit()
	var after := row.get_children().filter(func(c): return c is HintChip and not c.is_queued_for_deletion()).size()
	_check(after == row.count(), "pressed, it shows every water (%d)" % after)
	var short := WaterChips.make(FishCatalog.entry("trutawa"), [])
	_check(short.get_children().filter(func(c): return c.is_in_group("water_chips_more")).is_empty(), "four waters show whole: no +1")
	row.queue_free()
	short.free()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
