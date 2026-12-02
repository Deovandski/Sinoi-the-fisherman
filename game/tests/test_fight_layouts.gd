extends SceneTree
## Headless tests for the fight-box layouts (data/fight_layouts.json) and how
## the stage maps fingers in each. Run from the repo root:
##   godot --headless --path game -s res://tests/test_fight_layouts.gd
## Exits with code 1 on failure.

var _failures := 0


func _initialize() -> void:
	# The stage needs a running tree (its _ready builds the boxes).
	await process_frame
	_test_data()
	_test_two_boxes()
	_test_one_box()
	_test_speed()
	_test_lost_ref_one_box()
	if _failures == 0:
		print("All fight layout tests passed.")
	quit(1 if _failures > 0 else 0)


func _test_data() -> void:
	var entries := FightLayouts.entries()
	_check(entries.size() >= 2, "at least two layouts")
	_check(str(entries[0].id) == "two_boxes", "the decided two-box layout comes first")
	var ids := {}
	for e in entries:
		for key in ["id", "name", "short", "boxes", "gap", "speed"]:
			_check(e.has(key), "%s has '%s'" % [e.get("id", "?"), key])
		_check(not ids.has(e.id), "%s id is unique" % e.id)
		ids[e.id] = true
		_check(int(e.boxes) in [1, 2], "%s has 1 or 2 boxes" % e.id)
		_check(float(e.gap) >= 0.0 and float(e.gap) <= 60.0, "%s gap is 0-60 px" % e.id)
		_check(float(e.speed) >= 0.5 and float(e.speed) <= 1.0, "%s speed is 50-100%%" % e.id)
		if int(e.boxes) == 2:
			_check(float(e.gap) == 0.0, "%s: two boxes have no gap" % e.id)
	_check(FightLayouts.current().id == "two_boxes", "the default is two boxes")


func _stage(layout_id: String) -> FightStage:
	var stage := FightStage.new()
	stage.size = Vector2(180, 274)
	root.add_child(stage)
	FightLayouts.select(_index_of(layout_id))
	stage.set_layout(FightLayouts.current())
	stage.play(FightCatalog.create("slide_guide", stage.pad_side(), {"seed": 1}, 0.5))
	return stage


func _test_two_boxes() -> void:
	var stage := _stage("two_boxes")
	_check(not stage.one_box(), "two boxes: not one box")
	_check(stage.gap() == 0.0, "two boxes: no gap")
	var bottom := stage.bottom_rect()
	_check(stage._to_pad(bottom.position + Vector2(10, 10)).is_equal_approx(Vector2(10, 10)), "two boxes: a finger plays where it is, in the bottom box")
	_check(stage.top_rect().end.y < bottom.position.y, "two boxes: shadow box above the play box")
	stage.queue_free()


func _test_one_box() -> void:
	var stage := _stage("one_box_gap32_85")
	var box := stage.top_rect()
	_check(stage.one_box(), "gap 32: one box")
	_check(stage.gap() == 32.0, "gap 32: the touch counts 32 px above the finger")
	_check(box.end.y + 32.0 <= stage.size.y, "gap 32: room under the box for the finger band")
	_check(box.position.y >= FightStage.MIDDLE, "gap 32: room above the box for the meter")
	_check(stage._to_pad(box.position + Vector2(10, 50)).is_equal_approx(Vector2(10, 18)), "gap 32: a finger 50 px down plays 18 px down")
	_check(stage._touch_zone().has_point(Vector2(box.get_center().x, box.end.y + 30.0)), "gap 32: a finger 30 px under the box counts (it plays the bottom edge)")
	_check(not stage._touch_zone().has_point(Vector2(box.get_center().x, box.end.y + 40.0)), "gap 32: a finger 40 px under the box doesn't")
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.pressed = true
	press.position = Vector2(box.get_center().x, box.end.y + 20.0)
	stage._input(press)
	_check(stage._pad_touches.has(0), "gap 32: pressing under the box starts play")
	_check(stage.pad_side() == _stage_side_two_boxes(), "the box is the same size in both layouts")
	stage.queue_free()
	var big := _stage("one_box_gap32_85_big")
	var big_box := big.top_rect()
	_check(big.pad_side() > _stage_side_two_boxes(), "big: the box is bigger (%d vs %d)" % [big.pad_side(), _stage_side_two_boxes()])
	_check(big_box.position.x >= 0.0 and big_box.end.x <= big.size.x, "big: the box fits the width")
	_check(big_box.position.y >= FightStage.MIDDLE and big_box.end.y + 32.0 <= big.size.y, "big: room for the meter and the finger band")
	big.queue_free()
	var direct := _stage("one_box_direct")
	_check(direct.one_box() and direct.gap() == 0.0, "no gap: one box, finger on top")
	_check(direct._to_pad(direct.top_rect().position + Vector2(10, 10)).is_equal_approx(Vector2(10, 10)), "no gap: a finger plays where it is")
	direct.queue_free()


func _test_speed() -> void:
	var stage := _stage("one_box_gap32_80")
	stage._process(1.0)
	_check(is_equal_approx(stage.mode.time, 0.8), "80%%: one second of play moves the fight 0.8 s (got %.3f)" % stage.mode.time)
	stage.queue_free()
	var normal := _stage("two_boxes")
	normal._process(1.0)
	_check(is_equal_approx(normal.mode.time, 1.0), "two boxes: normal speed")
	normal.queue_free()


func _test_lost_ref_one_box() -> void:
	var stage := _stage("one_box_gap32_85")
	stage.play(FightCatalog.create("lost_ref", stage.pad_side(), {"seed": 2}, 0.5))
	var lost := stage.mode
	_check(lost.one_box, "one box: the mode is told")
	lost.state = FightMode.Pads.TOP_ONLY
	_check(stage.gap() == 0.0, "Lost Ref in one box: the gap goes away")
	_check(stage._active_rect() == stage.top_rect(), "Lost Ref in one box: still the same box")
	lost.state = FightMode.Pads.NORMAL
	_check(stage.gap() == 32.0, "Lost Ref in one box: the gap comes back")
	stage.queue_free()
	FightLayouts.select(0)


func _stage_side_two_boxes() -> float:
	var stage := _stage("two_boxes")
	var side := stage.pad_side()
	stage.queue_free()
	return side


func _index_of(id: String) -> int:
	var entries := FightLayouts.entries()
	for i in entries.size():
		if entries[i].id == id:
			return i
	return 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
