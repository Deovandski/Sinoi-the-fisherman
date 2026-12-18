extends SceneTree
## Fish records per place (issue #954): the Journal keeps each fish's record
## at every place, news() says which record a catch breaks before it's
## recorded, the catch card's words, and the Journal's Records by place.
##   godot --headless --path game -s res://tests/test_fish_records.gd

var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_places()
	_test_news()
	_test_words()
	print("FISH RECORDS: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _catch(fish: String, place: String, cm: float, quality := 0, day := 3) -> Dictionary:
	return {"fish": fish, "place": place, "size_cm": cm, "quality": quality, "day": day, "caught_at": "x"}


func _test_places() -> void:
	var j := {}
	Journal.record(j, _catch("sanbi", "Sanbi", 30.0, 1, 2))
	Journal.record(j, _catch("sanbi", "Sanbi", 25.0, 2, 3))
	Journal.record(j, _catch("sanbi", "Waterfall", 40.0, 0, 5))
	var places: Dictionary = j.sanbi.places
	_check(places.size() == 2, "a record for each place")
	var s: Dictionary = places.Sanbi
	_check(int(s.caught) == 2 and is_equal_approx(float(s.biggest_cm), 30.0) and int(s.best_quality) == 2 and int(s.first_day) == 2, "Sanbi's record: 2 caught, 30 cm, best 2, first on day 2 (%s)" % s)
	_check(is_equal_approx(float(j.sanbi.biggest_cm), 40.0), "the overall biggest still counts")


func _test_news() -> void:
	var j := {}
	_check(Journal.news(j, _catch("sanbi", "Sanbi", 30.0)).is_empty(), "the first of a kind: no record (its own moment)")
	Journal.record(j, _catch("sanbi", "Sanbi", 30.0))
	_check(Journal.news(j, _catch("sanbi", "Sanbi", 31.0)) == ["biggest"], "bigger than any: the biggest yet")
	_check(Journal.news(j, _catch("sanbi", "Sanbi", 20.0)).is_empty(), "smaller here: nothing")
	_check(Journal.news(j, _catch("sanbi", "Waterfall", 10.0)) == ["first_here"], "the first at a new place")
	Journal.record(j, _catch("sanbi", "Waterfall", 10.0))
	_check(Journal.news(j, _catch("sanbi", "Waterfall", 12.0)) == ["place_biggest"], "the biggest at this place, not ever")
	_check(Journal.news(j, _catch("sanbi", "Waterfall", 35.0)) == ["biggest"], "the biggest ever wins over the place's")
	# An entry from before version 92 (no places): the first catch there reads as the first here.
	var old := {"sanbi": {"caught": 5, "biggest_cm": 50.0}}
	_check(Journal.news(old, _catch("sanbi", "Sanbi", 20.0)) == ["first_here"], "an old entry: the first one counted here")


func _test_words() -> void:
	_check(Journal.news_text("biggest", "Sanbi", "Waterfall") == "New record! The biggest Sanbi yet.", "the biggest yet, in words")
	_check(Journal.news_text("place_biggest", "Sanbi", "Waterfall") == "New record! The biggest Sanbi at Waterfall.", "the place's record, in words")
	_check(Journal.news_text("first_here", "Sanbi", "Waterfall") == "The first Sanbi at Waterfall!", "the first here, in words")
	var j := {}
	Journal.record(j, _catch("sanbi", "Sanbi", 30.0, 1))
	Journal.record(j, _catch("sanbi", "Waterfall", 45.0, 2))
	var info := Journal.records_info(FishCatalog.entry("sanbi"), j.sanbi)
	var text := str(info.text)
	_check(text.find("Waterfall") < text.find("Sanbi:") and text.find("Waterfall") >= 0, "biggest place first: " + text)
	_check(text.contains("1 caught") and text.contains("45.0 cm"), "how many and the biggest")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
