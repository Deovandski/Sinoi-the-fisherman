extends SceneTree
## The illustrator's art first (issue #433): a file in assets/illustrations/
## under the placeholder's path and name wins over the placeholder, and lights
## Illustrator WIP by itself.
##   godot --headless --path game -s res://tests/test_illustrations.gd

var _failures := 0
const TEST_JSON := "res://assets/illustrations/characters/zz_test_only.json"


func _initialize() -> void:
	_test_find()
	_test_status()
	if _failures == 0:
		print("All illustration tests passed.")
	quit(1 if _failures > 0 else 0)


func _test_find() -> void:
	var p := "res://assets/placeholder/characters/sinoi.png"
	_check(Art.find(p) == p and not Art.is_hers(p), "no illustration yet: the placeholder")
	_check(Art.find("res://assets/fish/x.png") == "res://assets/fish/x.png", "a path outside placeholder/ is left alone")
	_check(Art.tex(p) != null, "Art.tex loads the placeholder")
	_check(Art.find("res://assets/placeholder/characters/sinoi") == "res://assets/placeholder/characters/sinoi", "a sheet with no illustration: the placeholder")
	DirAccess.make_dir_recursive_absolute(TEST_JSON.get_base_dir())
	var f := FileAccess.open(TEST_JSON, FileAccess.WRITE)
	f.store_string("{}")
	f.close()
	_check(Art.find("res://assets/placeholder/characters/zz_test_only.json") == TEST_JSON, "her file wins over the placeholder")
	_check(Art.find("res://assets/placeholder/characters/zz_test_only") == "res://assets/placeholder/characters/zz_test_only", "a sheet counts only with both its .json and .png")


func _test_status() -> void:
	_check(AssetStatus.state("characters/zz_test_only") == "wip", "her file lights Illustrator WIP by itself")
	_check(AssetStatus.state("characters/zz_nothing") == "ai", "no file of hers: still AI")
	DirAccess.remove_absolute(TEST_JSON)
	var dir := DirAccess.open(TEST_JSON.get_base_dir())
	if dir != null and dir.get_files().is_empty() and dir.get_directories().is_empty():
		DirAccess.remove_absolute(TEST_JSON.get_base_dir())   # leave the folder as we found it
	_check(AssetStatus.state("characters/zz_test_only") == "ai", "gone again: AI")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", what)
