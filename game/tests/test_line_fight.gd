extends SceneTree
## Headless tests for the new fishing fight, step one (Deovandski, 2027-01-02;
## white paper chapter 18): what each fish and set of gear is in
## it, the marks on the gauge, a line the rod can't follow, the weighted hook
## with every input, and the Dev Mode screen, which never touches the save.
##   godot --headless --path game -s res://tests/test_line_fight.gd
##   godot --headless --path game -s res://tests/test_line_fight.gd -- reach   # and how many fish a steady player lands with each set
## Exits with code 1 on failure.

const SIDE := 120.0
const DT := 1.0 / 60.0

var _failures := 0
var _pad: Node


func _initialize() -> void:
	await process_frame
	_pad = root.get_node("PadInput")
	_pad.reset_controls()
	_pad.use("touch")
	_test_fish()
	_test_gear()
	_test_dev_only()
	_test_every_line_is_met()
	_test_a_line_too_many()
	_test_steady_player()
	_test_segments()
	_test_hook_weight()
	_test_inputs()
	_test_hold_to_play()
	_test_accessibility()
	await _test_screen()
	if OS.get_cmdline_user_args().has("reach"):
		_print_reach()
	if _failures == 0:
		print("All line fight tests passed.")
	quit(1 if _failures > 0 else 0)


## A fight, as the trip would make it.
func _fight(fish_id: String, set_index: int, seed := 1, rod := {}) -> FightMode:
	var f := LineRules.fish(FishCatalog.entry(fish_id))
	return FightCatalog.create("line_fight", SIDE, {"seed": seed, "fish": f, "gear": LineRules.set_gear(LineRules.sets()[set_index], rod)}, f.strength / 100.0)


## Seconds of real time, as the box steps it.
func _step(m: FightMode, fingers := {}) -> void:
	m.step(DT * FightCatalog.speed(), fingers)


## Plays to the end with the hook as near the bar as a hand can hold it.
func _perfectly(m: FightMode) -> void:
	while m.state == "play" and m.seconds < 120.0:
		_step(m, m.autoplay(DT).fingers)


## A steady person: sees the bar a fifth of a second late, aims with a wobble,
## looks away now and then, and needs a moment after a turn.
func _steadily(m: FightMode, seed: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var seen := []
	var off := Vector2.ZERO
	var to := Vector2.ZERO
	var swap := 0.0
	var nap := 2.0
	var lapse := 0.0
	var turns := 0
	var turned := -9.0
	while m.state == "play" and m.seconds < 120.0:
		seen.append([m.seconds, m.autoplay(DT).fingers[0]])
		if m.turns != turns:
			turns = m.turns
			turned = m.seconds
		nap -= DT
		if nap <= 0.0:
			nap = r.randf_range(1.5, 5.5)
			lapse = r.randf_range(0.2, 0.55)
		lapse = maxf(0.0, lapse - DT)
		var late := 0.19 + (0.14 if m.seconds - turned < 0.8 else 0.0) + (0.3 if lapse > 0.0 else 0.0)
		while seen.size() > 1 and seen[1][0] <= m.seconds - late:
			seen.pop_front()
		swap -= DT
		if swap <= 0.0:
			swap = 0.35
			to = Vector2(r.randf_range(-10.0, 10.0), r.randf_range(-10.0, 10.0))
		off += (to - off) * minf(1.0, DT * 5.0)
		_step(m, {0: seen[0][1] + off})


func _landed(fish_id: String, set_index: int, tries := 20) -> int:
	var n := 0
	for i in tries:
		var m := _fight(fish_id, set_index, i + 1)
		_steadily(m, i + 100)
		n += 1 if m.state == "caught" else 0
	return n


# --- What a fish and the gear are ----------------------------------------------------

func _test_fish() -> void:
	var swims: Dictionary = LineRules.data().swims
	var listed: Dictionary = LineRules.data().fish
	for e in FishCatalog.entries():
		var f := LineRules.fish(e)
		_check(listed.has(str(e.get("hash_of", e.id))), "%s has its own way to swim in line_fight.json" % e.id)
		_check(swims.has(f.swim) and f.strength >= 1.0 and f.strength <= 100.0 and f.ways in [1, 2, 4], "%s can be fought" % e.id)
	for id in listed:
		_check(not FishCatalog.entry(id).is_empty() and swims.has(listed[id]), "%s is a fish, and swims a way there is" % id)
	var sanbi := LineRules.fish(FishCatalog.entry("sanbi"))
	_check(sanbi.ways == 2 and sanbi.strength == 60.0, "Sanbi: strength 60, up, down and sideways (%s)" % sanbi)
	var legend := LineRules.fish(FishCatalog.entry("sanbi_legend"))
	_check(legend.ways == LineRules.OPEN and legend.strength == 90.0, "a legend swims any way, half as strong again")
	var young := LineRules.fish(FishCatalog.entry("sanbi_young"))
	_check(young.ways == 1 and young.strength < sanbi.strength, "a young one is weaker, and a line fewer")


func _test_gear() -> void:
	var bars := LineRules.sets().map(func(s): return LineRules.bar(LineRules.set_gear(s)))
	_check(bars == [24.0, 32.0, 38.0, 44.0], "each set's bar is wider than the last (%s)" % [bars])
	var ways := LineRules.sets().map(func(s): return LineRules.set_gear(s).ways)
	_check(ways == [1, 2, 4, 8], "and its rod follows more lines (%s)" % [ways])
	for r in Gear.rods():
		var g := LineRules.gear(r)
		_check((g.ways == LineRules.OPEN) == bool(r.get("legend", false)), "%s: only the legends' rod goes into open water" % r.id)
	var worst := LineRules.gear(Gear.starter())
	_check(worst.brake == 0.0 and worst.hold == 0.0 and worst.bobber == 0.0, "the starter rod helps with nothing")


## Only Dev Mode has it: no list of fish games, and no fish.
func _test_dev_only() -> void:
	_check(not FightCatalog.entry("line_fight").is_empty() and not FightCatalog.entries().any(func(e): return e.id == "line_fight"), "it isn't in the list of fish games yet")
	for e in FishCatalog.entries():
		_check(not (e.sections as Array).any(func(s): return s.mode == "line_fight"), "%s doesn't fight this way on a trip yet" % e.id)
	_check(FightCatalog.entries().all(func(e): return not FightCatalog.create(e.id, SIDE).draws_water()), "every other game keeps the box's own water")


# --- The fight -----------------------------------------------------------------------

## With a rod that follows, a fish has turned onto every line it has before
## it's landed: how else would he know what the rod was for?
func _test_every_line_is_met() -> void:
	for id in ["sanbi", "magatum", "tarukapa", "hash_lyngame"]:
		var caught := 0
		for i in 30:
			var m := _fight(id, 3, i + 1)
			_perfectly(m)
			caught += 1 if m.state == "caught" else 0
			_check(m.state != "caught" or m._seen.size() == int(m.fish.ways), "%s: landed only after all its lines (%s)" % [id, m._seen])
		_check(caught == 30, "%s: a perfect hand always lands it with the best gear (%d of 30)" % [id, caught])


## Without the rod for it, even a perfect hand loses the fish, at the turn.
func _test_a_line_too_many() -> void:
	for pair in [["sanbi", 0], ["magatum", 0], ["tarukapa", 0], ["tarukapa", 1], ["sanbi_legend", 2], ["sabala_legend", 0]]:
		for i in 30:
			var m := _fight(pair[0], pair[1], i + 1)
			_perfectly(m)
			if m.state != "snapped" or not m.missing:
				_check(false, "%s with the %s set: the line snaps (%s)" % [pair[0], LineRules.sets()[pair[1]].name, m.state])
	var m := _fight("sanbi", 0)
	_perfectly(m)
	_check(m.line == 1 and LineRules.weight_for(m.line) == "medium", "Sanbi runs sideways: a medium rod follows")
	_check(LineRules.weight_for(0) == "light" and LineRules.weight_for(2) == "heavy" and LineRules.weight_for(3) == "heavy" and LineRules.weight_for(-1) == "", "each line names its rod")


func _test_steady_player() -> void:
	_check(_landed("sabala", 0) >= 16, "day one: a steady player lands Sabala")
	_check(_landed("sanbi", 0) == 0, "and no Sanbi")
	_check(_landed("sanbi", 2) >= 14, "aquamarine gear: Sanbi too")
	_check(_landed("hash_samiena", 2) < 10 and _landed("hash_samiena", 3) >= 10, "the strongest wait for sapphire")


func _test_segments() -> void:
	var m := _fight("tarukapa", 3)
	_check(m.segments().size() == 4 and m.segment() == 0, "a fish on four lines has a gauge of four parts")
	_check(is_equal_approx(m.segments()[0], m.segment_start()) and m.segments()[1] == 0.0, "it starts a part of the way into the first")
	_check(_fight("sabala", 0).segments().size() == 1 and _fight("sabala_legend", 3).segments().size() == 1, "one line, or open water: one part")
	var last := 0
	while m.state == "play":
		_step(m, m.autoplay(DT).fingers)
		_check(m.segment() >= last, "the parts only go forward")
		last = m.segment()
	_check(last == 3 and m.segments() == [1.0, 1.0, 1.0, 1.0], "and all are full when it's landed")


# --- The hook -----------------------------------------------------------------------------

func _test_hook_weight() -> void:
	var m := _fight("sabala", 0)
	var far := Vector2(SIDE / 2.0, SIDE - 4.0)
	_step(m, {0: far})
	_check(m.hook > 0.0 and m.hook <= 250.0 * DT + 0.01, "the hook doesn't jump to the hand (%.1f)" % m.hook)
	for i in 60:
		_step(m, {0: far})
	_check(absf(m.hook - 56.0) < 1.0, "it's there within a second, and never past the line's end (%.1f)" % m.hook)
	var was: float = m.hook
	_step(m)
	_check(absf(m.hook - was) < 0.1, "a lifted finger leaves the hook where it was")


## The same place on the line for a finger, a mouse, a stick and the arrows.
func _test_inputs() -> void:
	var spot := Vector2(60, 100)
	for how in ["touch", "mouse", "stick", "arrows"]:
		var m := _fight("sabala", 0)
		for i in 60:
			match how:
				"touch":
					_step(m, {0: spot})
				"mouse":
					m.on_mouse = true
					m.hover_at = spot
					_step(m)
				"stick":
					m.on_buttons = true
					m.pad_axis(Vector2(0, pow(40.0 / 60.0, 2.0)))   # as PadInput gives two thirds of a push
					_step(m)
				"arrows":
					m.on_buttons = true
					m.pad_arrows = Vector2.DOWN if m._hand.y < 40.0 else Vector2.ZERO
					m.pad_axis(m.pad_arrows)
					_step(m)
		_check(absf(m.hook - 40.0) < 4.0, "%s holds the hook there (%.1f)" % [how, m.hook])
	# The stage hands a controller over, with no cursor in the box.
	_pad.use("pad")
	_pad.fake = {"stick1": Vector2.ZERO, "arrows": Vector2.DOWN}
	var stage := _stage(_fight("sabala", 0))
	for i in 30:
		stage._process(DT)
	_check(stage.mode.hook > 20.0 and stage.cursors().is_empty(), "the d-pad moves it through the box, with no cursor (%.1f)" % stage.mode.hook)
	_pad.fake = {}
	_pad.use("touch")
	stage.queue_free()


func _stage(m: FightMode) -> FightStage:
	var stage := FightStage.new()
	stage.size = Vector2(180, 274)
	root.add_child(stage)
	stage.play(m)
	return stage


## Hold to play: a finger held still, or A on a controller, finds the bar.
func _test_hold_to_play() -> void:
	for how in ["touch", "pad"]:
		for on in [false, true]:
			_pad.set_hold_to_play(on)
			_pad.use(how)
			var stage := _stage(_fight("karkoi", 0, 3))
			if how == "touch":
				stage._press(0, stage.box_rect().position + Vector2(20, 20) + Vector2(0, stage.gap()), true)
			else:
				_pad.fake = {"button%d" % JOY_BUTTON_A: true, "stick1": Vector2.ZERO, "arrows": Vector2.ZERO}
			for i in 360:
				stage._process(DT)
			if on:
				_check(stage.mode.state == "play" and stage.mode.kept() > 0.85 or stage.mode.state == "caught", "%s, Hold to play on: a still hand keeps the hook in the bar (%.2f)" % [how, stage.mode.kept()])
			else:
				_check(stage.mode.kept() < 0.8, "%s, off: it doesn't (%.2f)" % [how, stage.mode.kept()])
			_pad.fake = {}
			stage.queue_free()
	_pad.set_hold_to_play(false)
	_pad.use("touch")


func _test_accessibility() -> void:
	var plain := _fight("sabala", 0)
	AccessSettings.generous = true
	_check(_fight("sabala", 0).half > plain.half * 1.25, "Generous timing widens the bar")
	AccessSettings.generous = false
	_check(plain.draws_water() and plain.own_look("lcd"), "it shows the scene's water, in no tailor's look")
	AccessSettings.high_contrast = true
	_check(not plain.draws_water() and plain.contrast_match() == FightMode.GREEN, "High contrast: the plain dark box, and the bar in white")
	AccessSettings.high_contrast = false


# --- The Dev Mode screen --------------------------------------------------------------

func _test_screen() -> void:
	var saves := root.get_node("SaveManager")
	var before := JSON.stringify(saves.data)
	var screen: Node = load("res://scenes/line_test.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	_check(screen._fish.size() > FishCatalog.entries().size(), "every fish, and the legends")
	_check(screen._stage.intro_showing(), "the first fight opens on its card, with the lesson")
	screen.start()
	_check(not screen._stage.intro_showing(), "the next ones start at once")
	await _play_out(screen)
	_check(screen._dialog.visible and screen._stage.mode.state == "caught", "a landed fish has its card")
	var was: int = screen._index
	screen._dialog._choose(1)
	_check(screen._index == was + 1 and screen._stage.mode.state == "play" and not screen._stage.held, "Stronger fish: the next one up, and it's on")
	for i in screen._fish.size():
		if screen._fish[i].entry.id == "sanbi" and screen._key(screen._fish[i].entry) == "sanbi":
			screen._index = i
	screen.start()
	await _play_out(screen)
	_check(screen._dialog.visible and screen._stage.mode.state == "snapped", "Sanbi on a light rod snaps the line, and the card says so")
	screen._dialog._choose(1)
	_check(str(screen._rod.weight) == "medium" and str(screen._rod.ball) == "pearl" and screen._rod_pick.selected == screen._rods.find(screen._rod), "Use that rod: a medium pearl rod, and the list shows it")
	screen._pick_set(0)
	screen._use_rod("")
	_check(bool(screen._rod.get("legend", false)), "a legend's is the legends' rod")
	_check(JSON.stringify(saves.data) == before, "the save is never touched")
	screen.queue_free()


func _play_out(screen: Node) -> void:
	for i in 60 * 60:
		if screen._dialog.visible:
			return
		var m: FightMode = screen._stage.mode
		if m.state == "play":
			var box: Rect2 = screen._stage.box_rect()
			screen._stage._press(0, box.position + m.autoplay(DT).fingers[0] + Vector2(0, screen._stage.gap()), true)
		screen._stage._process(DT)
		screen._process(DT)


func _print_reach() -> void:
	for s in LineRules.sets().size():
		var n := 0
		for e in FishCatalog.entries():
			n += 1 if _landed(str(e.id), s, 20) >= 10 else 0
		print("  %s: a steady player lands %d of %d fish" % [LineRules.sets()[s].name, n, FishCatalog.entries().size()])


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", label)
