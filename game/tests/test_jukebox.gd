extends SceneTree
## The song collection and the home screen's jukebox (issue #953): Deo's
## songs are collected the first time they play, a placeholder isn't, the
## home screen plays the pick only once it's been heard, and a new game keeps
## the collection like the Journal.
##   godot --headless --path game -s res://tests/test_jukebox.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_collect()
	_test_home()
	_test_kept()
	print("JUKEBOX: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _test_collect() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	_check(Jukebox.heard(save).is_empty(), "a new save has heard nothing")
	var songs := Jukebox.songs()
	_check(songs.size() > 3, "there are songs to collect (%d)" % songs.size())
	_check(Jukebox.collect(save, songs[0]), "the first play of a song collects it")
	_check(not Jukebox.collect(save, songs[0]), "the second doesn't again")
	_check(not Jukebox.collect(save, "title"), "a placeholder or a vibe isn't a song")
	_check(not Jukebox.collect(save, ""), "nothing isn't a song")
	_check(not Jukebox.collect(save, "true-sanbi-king-im-here"), "nor is a melody only the prayer plays (#1062)")
	Jukebox.collect(save, songs[2])
	_check(Jukebox.heard(save) == [songs[0], songs[2]], "kept in the order first heard")


func _test_home() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var songs := Jukebox.songs()
	_check(Jukebox.home_track(save) == "title", "no pick: the home screen plays by vibe")
	Jukebox.set_pick(save, songs[1])
	_check(Jukebox.home_track(save) == "title", "a pick not heard yet: still by vibe")
	Jukebox.collect(save, songs[1])
	_check(Jukebox.home_track(save) == songs[1], "a heard pick plays on the home screen")
	Jukebox.set_pick(save, "")
	_check(Jukebox.home_track(save) == "title", "By vibe again")


func _test_kept() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var songs := Jukebox.songs()
	Jukebox.collect(save, songs[0])
	Jukebox.set_pick(save, songs[0])
	Trip.start_over(save)
	_check(Jukebox.heard(save).has(songs[0]), "a new game keeps the collection")
	_check(Jukebox.home_track(save) == songs[0], "and the home screen's pick")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
