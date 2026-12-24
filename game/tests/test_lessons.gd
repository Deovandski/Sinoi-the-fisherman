extends SceneTree
## Headless tests for the mini-games' lessons (issue #1064; white paper
## chapter 14, "The lesson"): every one of them, for every fish game and land
## game, shows its presses long enough to see, ends well and isn't long; the
## controls under it are the ones the game is really played with; a first card
## never starts by itself before its lesson has played through; How to play
## opens from the paused menu. Run from the repo root:
##   godot --headless --path game -s res://tests/test_lessons.gd
##   godot --headless --path game -s res://tests/test_lessons.gd -- list    # and a line for each
## Exits with code 1 on failure.

const SIDE := 92.0
const FRAME := 1.0 / 30.0
## The least a press is on the picture (seconds): shorter, and it's missed.
const SEEN := 0.25
const LONGEST := 11.0

var _failures := 0
var _pad: Node


func _initialize() -> void:
	await process_frame
	_pad = root.get_node("PadInput")
	var list := OS.get_cmdline_user_args().has("list")
	for e in FightCatalog.all_entries():
		_lesson(str(e.id), FightCatalog.create(str(e.id), 150.0, {}, 0.5), list)
	for e in LandGames.entries():
		_lesson("land:" + str(e.id), LandGames.create(str(e.id), 150.0, {}, 0.5), list)
	_test_plan_kept()
	_test_controls()
	_test_devices()
	_test_settings()
	_test_first_card()
	_test_demo_hands()
	await _test_how_to_play()
	if _failures == 0:
		print("All lesson tests passed.")
	quit(1 if _failures > 0 else 0)


## A lesson that's ready to play.
func _made(mode: FightMode) -> Lesson:
	var lesson := Lesson.new(mode, SIDE)
	while lesson.plan.is_empty():
		lesson.rehearse(1000000)
	for i in 200:
		if not lesson.ready():
			lesson.tick(0.0)
	return lesson


func _lesson(id: String, mode: FightMode, list: bool) -> void:
	if not mode.has_autoplay():
		_check(false, "%s can be played by the CPU, so it can be taught" % id)
		return
	var lesson := _made(mode)
	var seconds := 0.0
	var down := {}      # hand -> seconds down in a row
	var least := INF    # the shortest press
	var pressed := 0
	var moved := 0.0
	var was := {}
	var went_well := false
	while lesson.loops == 0 and seconds < 30.0:
		lesson.tick(FRAME)
		if not lesson.ready():
			continue
		seconds += FRAME
		went_well = went_well or lesson.good > 0.0
		for h in lesson.hands():
			if was.has(h.who):
				moved += (was[h.who] as Vector2).distance_to(h.at)
			was[h.who] = h.at
			if h.down:
				if not down.has(h.who):
					pressed += 1
				down[h.who] = float(down.get(h.who, 0.0)) + FRAME
			elif down.has(h.who):
				least = minf(least, down[h.who])
				down.erase(h.who)
	if list:
		print("%-26s %4.1f s, %d presses, shortest %.2f s, moved %d px, %s" % [id, seconds, pressed, least, moved, "a success" if went_well else "steady"])
	_check(pressed > 0, "%s: somebody plays" % id)
	_check(least >= SEEN - FRAME, "%s: a press can be seen (%.2f s)" % [id, least])
	_check(lesson.finished, "%s: it comes to an end" % id)
	_check(went_well or bool(lesson.plan.steady), "%s: and it's a success" % id)
	_check(seconds >= 1.5 and seconds <= LONGEST, "%s: neither rushed nor long (%.1f s)" % [id, seconds])


## Made once a session: the second time a game is met it starts at once.
func _test_plan_kept() -> void:
	_made(FightCatalog.create("tap_tempo", 150.0, {}, 0.5))
	_check(not Lesson.new(FightCatalog.create("tap_tempo", 150.0, {}, 0.5), SIDE).plan.is_empty(), "the plan is kept")
	var easy := _made(FightCatalog.create("tap_tempo", 150.0, {}, 1.0))
	_check(easy.ready() and is_equal_approx(easy.mode.difficulty, Lesson.rule("difficulty")), "always an easy round, however hard the fight is")


## On a controller and the keyboard every game shows the parts it's played
## with, and the lesson uses them.
func _test_controls() -> void:
	for dev: String in ["pad", "keys"]:
		_pad.use(dev)
		for e in FightCatalog.all_entries():
			var id := str(e.id)
			var lesson := _made(FightCatalog.create(id, 150.0, {}, 0.5))
			var used := false
			var shown := 0
			var t := 0.0
			while lesson.loops == 0 and t < 30.0:
				lesson.tick(FRAME)
				t += FRAME
				if not lesson.ready():
					continue
				var hands := LessonHands.set_out(lesson.mode, lesson.hands(), dev)
				var list := LessonHands.controls(lesson.mode, hands)
				shown = maxi(shown, list.size())
				for c in list:
					used = used or bool(c.get("lit", false)) or (c.get("tilt", Vector2.ZERO) as Vector2).length() > 0.15 or c.get("way", Vector2.ZERO) != Vector2.ZERO
					if c.kind == "button" and int(c.button) >= 0:
						var own: Array = PadInput.FACE if lesson.mode.face_buttons() else lesson.mode.pad_buttons()
						_check(own.has(c.button), "%s: button %d is one it's played with" % [id, c.button])
			_check(shown > 0 and used, "%s: its lesson on %s uses its controls" % [id, dev])
	_pad.use("touch")


## Whoever picks up something else sees it at once, in the same lesson.
func _test_devices() -> void:
	_pad.use("touch")
	_check(LessonHands.device() == "touch", "a finger by default")
	var follow := FightCatalog.create("slide_guide", 150.0)
	var below := ModePreview.below(follow, 100.0, 100.0)
	_pad.use("mouse")
	_check(LessonHands.device() == "mouse" and ModePreview.below(follow, 100.0, 100.0) < below, "a mouse needs no room for the finger gap")
	# Two fingers: the CPU plays the second for a mouse (the mouse helper).
	var lesson := _made(FightCatalog.create("twin_drift", 150.0, {}, 0.5))
	lesson.tick(FRAME)
	var hands := LessonHands.set_out(lesson.mode, lesson.hands(), "mouse")
	_check(hands.size() == 2 and not hands[0].helper and hands[1].helper, "the mouse helper's finger is marked as the CPU's")
	hands = LessonHands.set_out(lesson.mode, lesson.hands(), "pad")
	_check(hands.size() == 2 and not hands[1].helper, "a controller plays both")
	_pad.use("touch")


func _test_settings() -> void:
	var lesson := _made(FightCatalog.create("twin_drift", 150.0, {}, 0.5))
	lesson.tick(FRAME)
	AccessSettings.one_hand = true
	_check(LessonHands.set_out(lesson.mode, lesson.hands(), "touch")[1].helper, "One-hand play: the CPU has the second finger here too")
	AccessSettings.one_hand = false
	var hold: bool = _pad.hold_to_play
	_pad.hold_to_play = true
	lesson = _made(FightCatalog.create("slide_guide", 150.0, {}, 0.5))
	for i in 60:
		lesson.tick(FRAME)
	var hands := LessonHands.set_out(lesson.mode, lesson.hands(), "touch")
	_check(hands[0].has("assist") and hands[0].at == hands[0].start, "Hold to play: the finger rests and the game moves")
	_pad.hold_to_play = hold


## Deovandski, 2026-12-24: "Keep the 3 seconds, but never start by itself
## before the lesson has played once".
func _test_first_card() -> void:
	var stage := FightStage.new()
	stage.size = Vector2(180, 274)
	root.add_child(stage)
	stage.play(FightCatalog.create("fish_balls", stage.pad_side(), {}, 0.5), {"title": "x", "hold": FightStage.FIRST_HOLD})
	var t := 0.0
	var let_go := -1.0
	var last := 1.0
	var back := false
	while stage.intro_showing() and t < 40.0:
		stage._process(FRAME)
		stage._preview._process(FRAME)
		t += FRAME
		if let_go < 0.0 and not stage.holding():
			let_go = t
		back = back or stage.intro_progress() < 1.0 - last - 0.02
		last = 1.0 - stage.intro_progress()
	_check(absf(let_go - 3.0) < 0.1, "a touch can start it after 3 s (%.1f)" % let_go)
	_check(stage._preview.taught() and t > 7.0, "it waits for a long lesson to finish (%.1f s)" % t)
	_check(t < 40.0, "then starts by itself")
	_check(not back, "the yellow border only ever runs down")
	stage.queue_free()


## The Demo's hands: a tap of one frame stays long enough to be seen.
func _test_demo_hands() -> void:
	var mode := FightCatalog.create("shadow_taps", 150.0, {"seed": 3}, 0.5)
	var cpu := CpuPlayer.new(mode, 10.0, 1)
	var hands := DemoHands.new()
	var down := 0.0
	var least := INF
	var taps := 0
	for i in 900:
		cpu.play(1.0 / 60.0)
		mode.step(1.0 / 60.0, cpu.fingers)
		hands.tick(1.0 / 60.0, cpu)
		if hands.hands(mode.center())[0].down:
			down += 1.0 / 60.0
		elif down > 0.0:
			least = minf(least, down)
			down = 0.0
			taps += 1
	_check(taps > 3 and least >= SEEN - 0.02, "%d taps in the Demo, the shortest on show %.2f s" % [taps, least])


func _test_how_to_play() -> void:
	var scene := Control.new()
	scene.size = Vector2(180, 320)
	root.add_child(scene)
	current_scene = scene
	_check(HowToPlayPanel.stage(self) == null, "no fight, no lesson to offer")
	var stage := FightStage.new()
	stage.size = Vector2(180, 274)
	scene.add_child(stage)
	stage.play(LandGames.create("run_for_it", stage.pad_side()), {"title": "x", "name": "Run for It", "hint": "Run!"})
	_check(HowToPlayPanel.stage(self) == stage, "the fight behind the menu is found")
	_check(stage.how_to_play().name == "Run for It" and stage.how_to_play().hint == "Run!", "a land game gives its own name and rules")
	stage.switch_to(FightCatalog.create("tap_tempo", stage.pad_side()), "x")
	_check(stage.how_to_play().name == FightCatalog.entry("tap_tempo").name, "a fish's next section is its own game")
	_pad.use("touch")
	_check(stage.can_pause(), "a finger has a pause button")
	_check(stage._pause.position.y + stage._pause.size.y <= stage.box_rect().position.y, "none of it over the box")
	_pad.use("pad")
	_check(not stage.can_pause(), "a controller has Menu")
	_pad.use("touch")
	_pad.open_settings()
	await process_frame
	_check(paused, "Settings pauses the fight")
	var how: Button = null
	for n in get_nodes_in_group("closes_on_back"):
		if n is SettingsPanel:
			for b in n.box.get_children():
				if b is Button and b.text == n.tr("How to play"):
					how = b
	_check(how != null, "with How to play on it")
	if how != null:
		how.pressed.emit()
		for i in 3:
			await process_frame
		var open := get_nodes_in_group("closes_on_back").filter(func(n): return n is HowToPlayPanel)
		_check(open.size() == 1 and paused, "it opens, and the fight still waits")
		if not open.is_empty():
			for i in 20:
				await process_frame
			_check(open[0].preview.lesson != null and open[0].preview.can_process(), "the lesson plays meanwhile")
			open[0].close()
			for i in 3:
				await process_frame
			_check(not paused, "closing it goes back to the fight")
	paused = false
	scene.queue_free()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
