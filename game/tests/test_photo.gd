extends SceneTree
## Take a pic (issue #727): the Journal keeps where its biggest was caught,
## the photo holds a small fish up and stands a big one beside him to scale,
## its backdrop is where the biggest was caught, its record line, the poses
## are Sinoi's own animations, and Say Sanbi! with its camera.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_journal_biggest()
	_test_hold_or_stand()
	_test_backdrops()
	_test_records()
	_test_poses()
	_test_achievement()
	await process_frame   # the card needs the tree
	_test_card()
	if _failures == 0:
		print("PHOTO OK")
	quit(1 if _failures > 0 else 0)


func _catch(size: float, day: int, place: String, spot: String, extra := {}) -> Dictionary:
	var c := {"fish": "sabala", "pearls": 0, "quality": 1, "size_cm": size, "streak": 0, "caught_at": "2026-12-18T10:00:00",
		"day": day, "place": place, "night": false, "spot": spot}
	c.merge(extra, true)
	return c


func _test_journal_biggest() -> void:
	var journal := {}
	Journal.record(journal, _catch(20.0, 3, "Sanbi", "sanbi_docks"))
	var e: Dictionary = journal.sabala
	_check(e.get("biggest", {}) == {"day": 3, "place": "Sanbi", "spot": "sanbi_docks"}, "the first catch is the biggest: where and when (%s)" % str(e.get("biggest")))
	Journal.record(journal, _catch(15.0, 5, "Forway", "forway_docks"))
	_check(int(e.biggest.day) == 3, "a smaller one leaves it")
	Journal.record(journal, _catch(30.0, 9, "Forway", "forway_docks", {"night": true, "shiny": true}))
	_check(int(e.biggest.day) == 9 and str(e.biggest.spot) == "forway_docks" and bool(e.biggest.night) and bool(e.biggest.shiny), "a bigger one takes its place, night and shiny kept")
	_check(not e.biggest.has("legend"), "only what's true is kept")
	_check(SaveManagerScript.VERSION >= 84, "the save's version moved for it (%d)" % SaveManagerScript.VERSION)


func _test_hold_or_stand() -> void:
	_check(PhotoCard.holds(24.0) and PhotoCard.holds(60.0), "up to 60 cm he holds it up")
	_check(not PhotoCard.holds(61.0), "bigger, it stands beside him")
	var sinoi_px := float(PhotoCard.data().sinoi_px)
	_check(is_equal_approx(PhotoCard.stand_px(float(PhotoCard.data().sinoi_cm)), sinoi_px), "a fish his height stands his height")
	_check(PhotoCard.stand_px(340.0) > PhotoCard.stand_px(170.0), "to scale")


func _test_backdrops() -> void:
	var e := {"caught": 2, "biggest_cm": 30.0, "biggest": {"day": 4, "place": "Forway", "spot": "forway_docks"}}
	_check(PhotoCard.home_spot("sabala", e) == "forway_docks", "the backdrop is where the biggest was caught")
	var old := {"caught": 2, "biggest_cm": 30.0}
	var region_spot := PhotoCard.home_spot("sabala", old)
	_check(region_spot != "" and not SpotCatalog.spot(region_spot).is_empty(), "an older Journal uses the fish's own region (%s)" % region_spot)
	var save: Dictionary = SaveManagerScript.default_data()
	save.catches = [_catch(20.0, 2, "Sanbi", "sanbi_docks"), _catch(20.0, 3, "Freeish", "")]
	save.journal = {"sabala": e}
	var spots := PhotoCard.spots_for(save, "forway_docks")
	_check(spots[0] == "forway_docks", "the biggest's spot comes first")
	_check(spots.has("sanbi_docks"), "spots he has fished at are offered")
	_check(spots.size() > 2, "a place without its spot offers its spots (%s)" % str(spots))
	var seen := {}
	for s in spots:
		_check(not seen.has(s), "no spot twice (%s)" % s)
		seen[s] = true


func _test_records() -> void:
	var first := PhotoCard.records({"caught": 1, "biggest": {}})
	_check(first.size() == 1 and str(first[0]).contains("first"), "a first catch says so")
	var lots := PhotoCard.records({"caught": 5, "biggest": {"legend": true, "shiny": true, "night": true}})
	_check(lots.size() == 4, "a legend, shiny, the biggest and at night (%s)" % str(lots))
	_check(PhotoCard.art_id("sabala", {"biggest": {"shiny": true}}) == "sabala" + FishCatalog.SHINY_SUFFIX, "a shiny biggest is drawn shiny")
	_check(PhotoCard.art_id("sabala", {"biggest": {"legend": true}}) == "sabala" + FishCatalog.LEGEND_SUFFIX, "a legend is drawn crowned")
	_check(PhotoCard.art_id("sabala", {}) == "sabala", "else the plain fish")


func _test_poses() -> void:
	var sinoi := Sheet.open("res://assets/placeholder/characters/sinoi")
	_check(PhotoCard.poses().size() >= 2, "a few poses")
	for p in PhotoCard.poses():
		_check(sinoi.has_tag(str(p.tag)), "pose %s is one of Sinoi's animations (%s)" % [p.id, p.tag])
	_check(str(PhotoCard.pose("nope").id) == str(PhotoCard.poses()[0].id), "an unknown pose falls back to the first")


func _test_achievement() -> void:
	var a := Achievements.entry("say_sanbi")
	_check(not a.is_empty() and str(a.stat) == "photos_taken" and int(a.goal) == 1, "Say Sanbi! for the first picture")
	var tex := HudIcons.icon("camera")
	_check(tex != null and tex.get_width() == 9 and tex.get_height() == 9, "the camera icon is drawn")
	var save: Dictionary = SaveManagerScript.default_data()
	var got := Achievements.count(save, "photos_taken")
	_check(got.has("say_sanbi"), "the first picture unlocks it")


func _test_card() -> void:
	var card := PhotoCard.new()
	root.add_child(card)
	var e := {"caught": 3, "biggest_cm": 180.0, "biggest_quality": 1, "biggest": {"day": 12, "place": "Forway", "spot": "forway_docks"}}
	card.setup("magatum", e, "proud", "forway_docks")
	_check(card.size == Vector2i(180, 180), "a square picture, 180 game pixels")
	_check(card.find_children("*", "FishingScene", true, false).size() == 1, "drawn with the fishing scene")
	var labels := card.find_children("*", "Label", true, false)
	var text := ""
	for l in labels:
		text += (l as Label).text + "\n"
	_check(text.contains("180.0"), "its size on the card (%s)" % text.replace("\n", " | "))
	var img := card.picture()
	_check(img.get_width() == 180 * int(PhotoCard.data().scale), "saved %d times bigger" % int(PhotoCard.data().scale))
	card.queue_free()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
