extends SceneTree
## The Journal's fish map (issue #664): at every fishing place, the fish found
## there | the ones still to find; a fish of two places counts at both.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_counts()
	_test_missing_marked()
	if _failures == 0:
		print("FISH PLACES OK")
	quit(1 if _failures > 0 else 0)


func _test_counts() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var c := FishPlacesMap.counts(save, "Sanbi")
	var here := FishCatalog.at_place("Sanbi")
	_check(c.x == 0 and c.y == here.size() and here.size() > 0, "a new game: nothing found at Sanbi, %d to find" % here.size())
	# A fish of Sanbi that also lives somewhere else counts at both.
	var shared := ""
	var other := ""
	for f in here:
		for p in Travel.places():
			var id := str(p.id)
			if id != "Sanbi" and not Travel.fishing(id).is_empty() and FishCatalog.at_place(id).has(f):
				shared = str(f.id)
				other = id
				break
		if shared != "":
			break
	_check(shared != "", "some fish of Sanbi lives in another place too")
	var before := FishPlacesMap.counts(save, other)
	save.journal[shared] = {"caught": 1}
	var a := FishPlacesMap.counts(save, "Sanbi")
	var b := FishPlacesMap.counts(save, other)
	_check(a.x == 1 and a.y == here.size() - 1, "caught at Sanbi: 1 | %d" % a.y)
	_check(b.x == before.x + 1 and b.y == before.y - 1, "and it counts at %s too: %d | %d" % [other, b.x, b.y])


## Only the ones still to find, in red beside the hook's "?" (#781, #832).
func _test_missing_marked() -> void:
	var some := FishPlacesMap.parts(Vector2i(2, 6))
	_check(some.size() == 1 and str(some[0][0]) == "6" and some[0][1] == FishPlacesMap.MISSING, "6 still to find reads \"6\" in red, no found count")
	var save := SaveManagerScript.default_data()
	var badges := FishPlacesMap.new(save).badges()
	_check(not badges.is_empty() and badges.all(func(b): return b.icon == HudIcons.icon("hook_missing")), "every badge has the blue \"?\" icon")
	for fish in FishCatalog.at_place("Sanbi"):
		save.journal[str(fish.id)] = {"caught": 1}
	badges = FishPlacesMap.new(save).badges()
	_check(not badges.any(func(b): return str(b.place) == "Sanbi"), "a place with nothing left to find shows no badge")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
