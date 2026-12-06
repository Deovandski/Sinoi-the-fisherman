extends SceneTree
## Headless tests for the fight box (scripts/fight/fight_stage.gd): the gap
## between finger and play point, modes without a gap, the speed, and the
## transition between a fish's sections. Run from the repo root:
##   godot --headless --path game -s res://tests/test_fight_box.gd
## Exits with code 1 on failure.

var _failures := 0


func _initialize() -> void:
	# The stage needs a running tree (its _ready builds the box).
	await process_frame
	_test_gap()
	_test_no_gap()
	_test_speed()
	_test_transition()
	_test_intro()
	_test_seasons()
	_test_finger_colours()
	if _failures == 0:
		print("All fight box tests passed.")
	quit(1 if _failures > 0 else 0)


func _stage(mode_id := "slide_guide") -> FightStage:
	var stage := FightStage.new()
	stage.size = Vector2(180, 274)
	root.add_child(stage)
	stage.play(FightCatalog.create(mode_id, stage.pad_side(), {"seed": 1}, 0.5))
	return stage


func _press(stage: FightStage, at: Vector2, index := 0) -> void:
	var press := InputEventScreenTouch.new()
	press.index = index
	press.pressed = true
	press.position = at
	stage._input(press)


func _test_gap() -> void:
	var stage := _stage()
	var box := stage.box_rect()
	_check(stage.gap() == 40.0, "the touch counts 40 px above the finger")
	_check(box.end.y + 40.0 <= stage.size.y, "room under the box for the finger band")
	_check(box.position.y >= FightStage.MIDDLE, "room above the box for the meter")
	_check(stage._to_pad(box.position + Vector2(10, 50)).is_equal_approx(Vector2(10, 10)), "a finger 50 px down plays 10 px down")
	_check(stage._touch_zone().has_point(Vector2(box.get_center().x, box.end.y + 38.0)), "a finger 38 px under the box counts (it plays the bottom edge)")
	_check(not stage._touch_zone().has_point(Vector2(box.get_center().x, box.end.y + 48.0)), "a finger 48 px under the box doesn't")
	_press(stage, Vector2(box.get_center().x, box.end.y + 20.0))
	_check(stage._pad_touches.has(0), "pressing under the box starts play")
	stage.queue_free()


func _test_no_gap() -> void:
	var gapped := _stage()
	var box := gapped.box_rect()
	gapped.queue_free()
	for id in ["reel_spin", "beat_notes"]:
		var stage := _stage(id)
		_check(stage.gap() == 0.0, "%s: no gap" % id)
		_check(stage.box_rect() == box, "%s: the box stays in the same place" % id)
		_check(stage._to_pad(box.position + Vector2(10, 10)).is_equal_approx(Vector2(10, 10)), "%s: a finger plays right where it is" % id)
		_check(not stage._touch_zone().has_point(Vector2(box.get_center().x, box.end.y + 20.0)), "%s: the band under the box doesn't count" % id)
		stage.queue_free()


func _test_speed() -> void:
	var stage := _stage()
	stage._intro_left = 0.0
	stage._process(1.0)
	_check(is_equal_approx(stage.mode.time, 0.8), "one second of play moves the fight 0.8 s (got %.3f)" % stage.mode.time)
	stage.queue_free()


func _test_transition() -> void:
	var stage := _stage()
	var box := stage.box_rect()
	_press(stage, Vector2(box.get_center().x, box.end.y + 20.0))
	stage._process(0.1)
	stage.switch_to(FightCatalog.create("reel_spin", stage.pad_side(), {"seed": 1}, 0.5), "Section 2/3: Reel Spin")
	_check(stage.switching(), "a new section starts with the warning")
	_check(stage._pad_touches.is_empty(), "fingers stop counting when the mode changes")
	_check(stage._banner.contains("Reel Spin") and stage._banner.contains("\n"), "the warning names the mode, and says where the finger goes when the gap changes")
	var judged := [0]
	stage.ticked.connect(func(_d: float, _j: Vector2) -> void: judged[0] += 1)
	stage._process(0.5)
	_check(stage.mode.time == 0.0 and judged[0] == 0, "nothing plays during the warning")
	_press(stage, box.get_center())
	_check(stage._pad_touches.is_empty(), "a press during the warning doesn't count")
	stage._process(FightStage.WARN_TIME)
	_check(not stage.switching() and stage._flash_left > 0.0, "then the box flashes and play starts")
	stage._process(0.1)
	_check(stage.mode.time > 0.0 and judged[0] == 1, "the new mode is playing")
	stage.switch_to(FightCatalog.create("beat_notes", stage.pad_side(), {"seed": 1}, 0.5), "Section 3/3: Beat Notes")
	_check(stage._banner.ends_with("\n" + TranslationServer.translate("Finger right on the box")), "every section says where the finger goes, even when it stays the same (issue #255)")
	# A press under the box in a mode played right on it says where to play.
	stage._process(FightStage.WARN_TIME + 0.1)
	stage._banner = ""
	stage._wrong_spot_at = -10000
	_press(stage, Vector2(box.get_center().x, box.end.y + 10.0))
	_check(stage._pad_touches.is_empty() and stage._banner == TranslationServer.translate("Finger right on the box"), "tapping under the box in Beat Notes says: finger right on the box")
	stage.queue_free()


## The intro card (issue #133): a touch starts the fight; otherwise it starts
## by itself after FightStage.INTRO_TIME (7 s) while a bar fills.
func _test_intro() -> void:
	var card := {"title": "Karkoi", "body": "Slide Guide", "footer": "1 section"}
	var stage := _stage()
	stage.play(FightCatalog.create("slide_guide", stage.pad_side(), {"seed": 1}, 0.5), card)
	_check(stage.intro_showing() and stage.intro_progress() == 0.0, "the card shows, the bar empty")
	stage._process(3.5)
	_check(stage.intro_showing() and is_equal_approx(stage.intro_progress(), 0.5), "at 3.5 s the card still waits (no more 3 s start) and the bar is half full")
	_check(stage.mode.time == 0.0, "nothing plays while the card waits")
	var box := stage.box_rect()
	_press(stage, Vector2(box.get_center().x, box.end.y + 20.0))
	_check(not stage.intro_showing() and stage._pad_touches.has(0), "a touch under the box starts the fight at once")
	stage.queue_free()
	var waiting := _stage()
	waiting.play(FightCatalog.create("slide_guide", waiting.pad_side(), {"seed": 1}, 0.5), card)
	waiting._process(FightStage.INTRO_TIME - 0.1)
	_check(waiting.intro_showing(), "just before 7 s it still waits")
	waiting._process(0.2)
	_check(not waiting.intro_showing() and FightStage.INTRO_TIME == 7.0, "after 7 s it starts by itself")
	waiting.queue_free()


## The box takes the season's colours (issue #173), summer included.
func _test_seasons() -> void:
	for season in Seasons.ALL:
		_check(not FightCatalog.season_look(season).is_empty(), "seasons: %s has a look in fight_modes.json" % season)
	var stage := _stage()
	_check(stage._view.material == null, "seasons: no season, no recolouring")
	stage.season = "winter"
	var m := stage._view.material as ShaderMaterial
	_check(m != null and m.shader != null, "seasons: winter puts the season shader on the box")
	if m != null:
		var look := FightCatalog.season_look("winter")
		_check(Color(m.get_shader_parameter("water_to")).is_equal_approx(Color(str(look.water))), "seasons: the box's water takes winter's colour")
		_check(int(m.get_shader_parameter("keep_count")) == 5, "seasons: the signal colours are kept as they are")
	stage.season = ""
	_check(stage._view.material == null, "seasons: no season is the plain look again")
	stage.season = "summer"
	_check(stage._view.material != null, "seasons: summer has its own look (dark and sunny)")
	stage.queue_free()


## Two fingers are ordered left to right, whichever touched first, so Twin
## Drift aims the left finger at its left (gold) square (issues #242, #333).
func _test_finger_colours() -> void:
	var stage := _stage("twin_drift")
	var box := stage.box_rect()
	stage._intro_left = 0.0
	var y := box.end.y + 20.0
	_press(stage, Vector2(box.end.x - 20.0, y), 0)    # the right finger first
	_press(stage, Vector2(box.position.x + 20.0, y), 1)
	var order := stage.fingers_left_to_right()
	_check(order.size() == 2 and int(order[0]) == 1 and int(order[1]) == 0, "the left finger comes first, and so is aimed at the gold square (got %s)" % str(order))
	stage.queue_free()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
