extends SceneTree
## The Photo album (issue #952): each picture's recipe kept, a cap with
## favourites kept, delete, favourite, counts per fish.
##   godot --headless --path game -s res://tests/test_photo_album.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")
var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_add()
	_test_cap()
	_test_edit()
	print("PHOTO ALBUM: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _save() -> Dictionary:
	var save: Dictionary = SaveManagerScript.new().default_data()
	save.play = Trip.new_play()
	save.play.day = 7
	return save


func _entry() -> Dictionary:
	return {"caught": 3, "biggest_cm": 42.0, "biggest_quality": 1, "biggest": {"day": 5, "place": "Sanbi"}, "first_day": 2,
		"places": {"Sanbi": {"caught": 3}}, "waters": ["sea"]}


func _test_add() -> void:
	var save := _save()
	_check(PhotoAlbum.list(save).is_empty() and PhotoAlbum.newest(save) == -1, "an empty album")
	var e := _entry()
	var i := PhotoAlbum.add(save, "sabala", "proud", "sanbi_docks", e)
	var p: Dictionary = PhotoAlbum.list(save)[i]
	_check(str(p.fish) == "sabala" and str(p.pose) == "proud" and str(p.spot) == "sanbi_docks" and int(p.day) == 7, "the recipe is kept")
	_check(float(p.entry.biggest_cm) == 42.0 and not p.entry.has("places") and not p.entry.has("waters"), "only what the card shows of the catch")
	e.biggest_cm = 80.0
	e.biggest.day = 9
	_check(float(p.entry.biggest_cm) == 42.0 and int(p.entry.biggest.day) == 5, "a copy: a later record doesn't change the old picture")
	_check(PhotoAlbum.count_of(save, "sabala") == 1 and PhotoAlbum.count_of(save, "karkoi") == 0, "counted per fish")


func _test_cap() -> void:
	var save := _save()
	var cap := PhotoAlbum.max_photos()
	PhotoAlbum.add(save, "keeper", "proud", "", _entry())
	PhotoAlbum.toggle_fav(save, 0)
	for n in cap + 5:
		PhotoAlbum.add(save, "f%d" % n, "proud", "", _entry())
	var photos := PhotoAlbum.list(save)
	_check(photos.size() == cap, "never more than %d (%d)" % [cap, photos.size()])
	_check(str(photos[0].fish) == "keeper", "the favourite stays")
	_check(str(photos[photos.size() - 1].fish) == "f%d" % (cap + 4), "the newest is last")
	_check(not photos.any(func(p): return str(p.fish) == "f0"), "the oldest of the rest went")


func _test_edit() -> void:
	var save := _save()
	PhotoAlbum.add(save, "a", "proud", "", _entry())
	PhotoAlbum.add(save, "b", "calm", "", _entry())
	PhotoAlbum.add(save, "a", "flex", "", _entry())
	_check(PhotoAlbum.newest(save, "a") == 2 and PhotoAlbum.newest(save, "b") == 1, "the newest of a fish")
	_check(PhotoAlbum.toggle_fav(save, 1) and not PhotoAlbum.toggle_fav(save, 1), "favourite on and off")
	PhotoAlbum.remove(save, 0)
	_check(PhotoAlbum.list(save).size() == 2 and str(PhotoAlbum.list(save)[0].fish) == "b", "deleted")
	_check(save.has("album") and not save.play.has("album"), "kept with the Journal, outside the game's play")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
