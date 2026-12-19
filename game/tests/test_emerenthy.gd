extends SceneTree
## Emerenthy as an emergency torch on the road (issue #967): a Pocket item,
## used by itself, one an event: the Blue Wozens at night, a Wozen pack and
## sea fog play two steps easier, and the Wood People guide him past.
##   godot --headless --path game -s res://tests/test_emerenthy.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")
var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_data()
	_test_use()
	print("EMERENTHY: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _test_data() -> void:
	_check(Pocket.is_auto("junk_emerenthy") and Pocket.when("junk_emerenthy") != "", "a Pocket item, used by himself, with its line")
	for id in ["blue_wozens_night", "wozen_pack", "sea_fog"]:
		_check(RoadEvents.torch_for(id) == "easier" and not RoadEvents.event(id).is_empty(), id + " plays easier")
	_check(RoadEvents.torch_for("wood_people") == "pass", "the Wood People guide him past")
	_check(RoadEvents.torch_for("blue_wozens") == "" and RoadEvents.torch_for("merchants_camp") == "", "not by day, not elsewhere")
	_check(is_equal_approx(RoadEvents.torch_ease(), 0.2), "two steps easier")
	for id in ["blue_wozens_night", "wozen_pack", "sea_fog"]:
		var plays := (RoadEvents.event(id).get("choices", []) as Array).any(func(c): return c.has("play"))
		_check(plays, id + " has a game to make easier")


func _test_use() -> void:
	var save: Dictionary = SaveManagerScript.new().default_data()
	save.play = Trip.new_play()
	_check(not RoadEvents.use_torch(save), "none in the backpack: nothing used")
	var bag := Bags.backpack(save.play)
	for i in 2:
		var p := bag.add_to_hand("junk_emerenthy", 0, {"value": 1})
		bag.place(p, bag.first_fit(p))
	save.play.backpack = bag.to_dict()
	_check(RoadEvents.use_torch(save), "one is used")
	var left := Bags.backpack(save.play).pieces.filter(func(p): return str(p.item) == "junk_emerenthy").size()
	_check(left == 1, "one an event (%d left)" % left)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
