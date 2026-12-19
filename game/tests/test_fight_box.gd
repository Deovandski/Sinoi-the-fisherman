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
	_test_looks()
	_test_baked_look()
	_test_finger_colours()
	_test_guides_off()
	_test_header_686()
	_test_beside()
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


func _release(stage: FightStage, at: Vector2, index := 0) -> void:
	var lift := InputEventScreenTouch.new()
	lift.index = index
	lift.pressed = false
	lift.position = at
	stage._input(lift)


## Issue #384: above difficulty 7 the touch guides (corner arrows, pointers,
## ticks) go; up to 7 they show.
func _test_guides_off() -> void:
	var stage := FightStage.new()
	stage.size = Vector2(180, 300)
	root.add_child(stage)
	for d in [0.0, 0.7, 0.71, 1.0]:
		stage.play(FightCatalog.create("crab_thieves", stage.pad_side(), {"seed": 1}, d))
		_check(stage.guides_on() == (d <= 0.7), "difficulty %.0f: the guides %s" % [d * 10.0, "show" if d <= 0.7 else "are off"])
	# The fight's difficulty can climb mid-fight: the guides follow it.
	stage.play(FightCatalog.create("crab_thieves", stage.pad_side(), {"seed": 1}, 0.5))
	stage.mode.difficulty = 0.9
	_check(not stage.guides_on(), "a fight that gets harder turns them off")
	stage.queue_free()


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
	# One second of 60 FPS frames (one 1 s frame would be a freeze, capped by
	# the fight clock, #449).
	for i in 60:
		stage._process(1.0 / 60.0)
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
	_check(stage._banner.contains("Reel Spin") and stage._banner_kind == "slide", "the warning names the mode and shows its touch helper (issue #333)")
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
	_check(stage._banner_kind == "tap" and not stage._banner.contains("\n"), "every section shows how it's played, with the helper and no words (issues #255, #333)")
	# A press under the box in a mode played right on it says where to play.
	stage._process(FightStage.WARN_TIME + 0.1)
	stage._banner = ""
	stage._wrong_spot_at = -10000
	_press(stage, Vector2(box.get_center().x, box.end.y + 10.0))
	_check(stage._pad_touches.is_empty() and stage._banner == "" and stage._banner_kind == "tap", "tapping under the box in Beat Notes shows its touch helper: the finger goes on the box (issue #333)")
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

	# The first time a mini-game shows, its card holds 3 s (issue #347).
	var save := {}
	_check(FightStage.first_time_hold(save, "slide_guide") == FightStage.FIRST_HOLD and FightStage.FIRST_HOLD == 3.0, "the first time, the card holds 3 s")
	_check(FightStage.first_time_hold(save, "slide_guide") == 0.0 and (save.seen_modes as Array).has("slide_guide"), "after that it doesn't: the save remembers")
	_check(FightStage.first_time_hold(save, "land:run_for_it") == FightStage.FIRST_HOLD, "each mini-game holds once, land games too")
	var held := _stage()
	var first := card.duplicate()
	first["hold"] = FightStage.FIRST_HOLD
	held.play(FightCatalog.create("slide_guide", held.pad_side(), {"seed": 1}, 0.5), first)
	var under := Vector2(held.box_rect().get_center().x, held.box_rect().end.y + 20.0)
	_press(held, under)
	_check(held.holding() and held.intro_showing() and held._pad_touches.is_empty(), "during the hold a touch doesn't start the fight")
	_release(held, under)
	held._process(2.9)
	_check(held.holding(), "it still holds at 2.9 s")
	held._process(0.2)
	_check(not held.holding() and held.intro_showing(), "after 3 s it lets go, and the card waits for a touch")
	_press(held, under)
	_check(not held.intro_showing() and held._pad_touches.has(0), "then a touch starts the fight")
	held.queue_free()


## The mini-games' looks (issue #576): every look but the full-colour one
## puts the style shader on the box, with its own colours; River Run draws
## its LCD itself, so the box has none then.
func _test_looks() -> void:
	var stage := _stage()
	stage.look = Styles.LCD
	var m := stage._look_material as ShaderMaterial
	_check(m != null and m.shader.resource_path == FightStage.STYLE_SHADER, "looks: the LCD look puts the style shader on the box")
	for s in Styles.of_kind(Styles.MINIGAMES):
		stage.look = str(s.id)
		var mat := stage._look_material as ShaderMaterial
		if Styles.look_settings(str(s.id)).is_empty():
			_check(mat == null or mat.shader.resource_path == FightStage.SEASON_SHADER, "looks: %s is the full-colour look" % s.id)
		else:
			_check(mat != null and Color(mat.get_shader_parameter("backdrop")).is_equal_approx(Color(str(s.look.backdrop))), "looks: %s gets its own backdrop" % s.id)
			_check(int(mat.get_shader_parameter("keep_count")) == 5, "looks: %s keeps the five signals apart" % s.id)
	# The LCD leans to the season (Deovandski, #576: "yes").
	stage.look = Styles.LCD
	stage.season = ""
	var plain := Color((stage._look_material as ShaderMaterial).get_shader_parameter("backdrop"))
	stage.season = "fall"
	var fall := Color((stage._look_material as ShaderMaterial).get_shader_parameter("backdrop"))
	_check(not plain.is_equal_approx(fall), "looks: the LCD screen leans to the season's tint")
	stage.look = "red"
	var red_fall := Color((stage._look_material as ShaderMaterial).get_shader_parameter("backdrop"))
	_check(red_fall.is_equal_approx(Color(str(Styles.look_settings("red").backdrop))), "looks: the other looks keep their own screen")
	stage.season = ""
	stage.look = Styles.LCD
	stage.play(FightCatalog.create("river_run", stage.pad_side()))
	_check(stage._look_material == null and stage.mode.look == Styles.LCD, "looks: River Run draws its LCD itself")
	stage.look = "greenish"
	_check(stage._look_material != null, "looks: River Run takes the shader for the other looks")
	stage.look = Styles.LCD
	stage.season = "winter"
	_check(stage.mode.screen_tint.a > 0.0, "looks: River Run's own LCD leans to the season too")
	stage.queue_free()


## The box takes the season's colours (issue #173), summer included.
# The look colours the finished box once (issue #965): the box is drawn
# plainly into a CanvasGroup, whose material is the look's baked twin, with
# the same settings; nothing drawn in the box carries a shader of its own.
func _test_baked_look() -> void:
	var stage := _stage()
	stage.look = Styles.LCD
	var look := stage._look_material as ShaderMaterial
	var baked := stage._group.material as ShaderMaterial
	_check(stage._view.material == null and stage._view.get_parent() == stage._group, "baked: the box draws plainly inside the group")
	_check(baked != null and baked.shader.resource_path.ends_with("box_style_baked.gdshader"), "baked: the group has the look's baked shader")
	if baked != null and look != null:
		_check(Color(baked.get_shader_parameter("backdrop")).is_equal_approx(Color(look.get_shader_parameter("backdrop"))), "baked: the same backdrop as the look")
	stage.look = Styles.FULL_COLOUR
	stage.season = "winter"
	baked = stage._group.material as ShaderMaterial
	_check(baked != null and baked.shader.resource_path.ends_with("season_box_baked.gdshader"), "baked: the season's colours are baked too")
	AccessSettings.high_contrast = true
	stage.look = Styles.LCD
	_check(stage._group.material is ShaderMaterial and (stage._group.material as ShaderMaterial).shader.resource_path.ends_with("box_style_baked.gdshader"), "baked: high contrast too")
	AccessSettings.high_contrast = false


func _test_seasons() -> void:
	for season in Seasons.ALL:
		_check(not FightCatalog.season_look(season).is_empty(), "seasons: %s has a look in fight_modes.json" % season)
	var stage := _stage()
	stage.look = Styles.FULL_COLOUR   # the seasons show in the full-colour look (#576)
	_check(stage._look_material == null, "seasons: no season, no recolouring")
	stage.season = "winter"
	var m := stage._look_material as ShaderMaterial
	_check(m != null and m.shader != null, "seasons: winter puts the season shader on the box")
	if m != null:
		var look := FightCatalog.season_look("winter")
		_check(Color(m.get_shader_parameter("water_to")).is_equal_approx(Color(str(look.water))), "seasons: the box's water takes winter's colour")
		_check(int(m.get_shader_parameter("keep_count")) == 5, "seasons: the signal colours are kept as they are")
	stage.season = ""
	_check(stage._look_material == null, "seasons: no season is the plain look again")
	stage.season = "summer"
	_check(stage._look_material != null, "seasons: summer has its own look (dark and sunny)")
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


## Landscape (issue #552): the stage beside the scene, the box at its full
## height, the line coming in at the box's near side.
func _test_beside() -> void:
	var stage := _stage()
	var tall := stage.box_rect()
	stage.size = Vector2(234, 246)
	stage.beside = true
	var box := stage.box_rect()
	_check(box.size.x > tall.size.x, "beside: the box is bigger than under the scene (%s)" % box.size)
	_check(Rect2(Vector2.ZERO, stage.size).encloses(box), "beside: the box stays on the stage")
	_check(box.end.y + FightCatalog.box_gap() <= stage.size.y, "beside: the finger band fits under the box")
	_check(stage.meter_top() >= 0.0, "beside: the meter fits above the box")
	_check(stage.line_target() == Vector2(box.position.x, box.get_center().y), "beside: the line comes in at the box's side")
	stage.beside = false
	stage.size = Vector2(180, 274)
	_check(stage.box_rect() == tall, "back under the scene: the box as before")
	stage.queue_free()


## The box's header (#686): a mode's pops go there, newest first, and fade.
func _test_header_686() -> void:
	var m := FightCatalog.create("tap_tempo", 120.0)
	_check(m.last_pop().is_empty(), "header: nothing to say at first")
	m.pop(Vector2(10, 10), "Miss", FightMode.RED)
	m.pop(Vector2(20, 10), "Perfect", FightMode.GREEN)
	_check(m.last_pop()[0] == "Perfect" and (m.last_pop()[1] as Color) == FightMode.GREEN, "header: the newest pop, in its colour")
	m.step(FightMode.POP_TIME + 0.05, {})
	_check(m.last_pop().is_empty() or m.last_pop()[0] != "Perfect", "header: a pop fades after its time")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
