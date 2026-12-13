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


## The ones still to find are red with a (?) (Deovandski, 2026-12-13, #781).
func _test_missing_marked() -> void:
	var some := FishPlacesMap.parts(Vector2i(2, 6))
	_check(str(some[2][0]) == "6(?)" and some[2][1] == FishPlacesMap.MISSING, "6 still to find reads \"6(?)\" in red")
	var done := FishPlacesMap.parts(Vector2i(8, 0))
	_check(str(done[2][0]) == "0" and done[2][1] == FishPlacesMap.FOUND, "none left: a green 0, no (?)")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
