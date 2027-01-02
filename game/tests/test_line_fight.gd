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
	if OS.get_cmdline_user_args().has("reach"):
		_print_reach()
		quit()
		return
	_test_fish()
	_test_gear()
	_test_dev_only()
	_test_every_line_is_met()
	_test_a_line_too_many()
	_test_steady_player()
	_test_segments()
	_test_hook_weight()
	_test_inputs()
	_test_reel_asks()
	_test_reel_pays()
	_test_strain()
	_test_snap()
	_test_calm_bar()
	_test_reel_inputs()
	_test_reel_by_itself()
	_test_thumb_anywhere()
	_test_strip()
	_test_reel_plan()
	_test_strip_side()
	_test_keys_beside_the_mouse()
	_test_pointer_guess()
	_test_hold_to_play()
	_test_accessibility()
	await _test_screen()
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
	var thumb := []
	while m.state == "play" and m.seconds < 120.0:
		var hands: Dictionary = m.autoplay(DT).fingers
		seen.append([m.seconds, hands[0]])
		thumb.append(hands.get(1, Vector2.INF))   # the reel: a third of a second late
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
		var fingers := {0: seen[0][1] + off}
		if thumb.size() > 20:
			var at: Vector2 = thumb.pop_front()
			if at != Vector2.INF and lapse <= 0.0:
				fingers[1] = at
		_step(m, fingers)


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
		_check(swims.has(f.swim) and f.strength >= 1.0 and f.strength <= 100.0 and f.ways in [1, 2, 3, 4], "%s can be fought" % e.id)
	for id in listed:
		_check(not FishCatalog.entry(id).is_empty() and swims.has(listed[id]), "%s is a fish, and swims a way there is" % id)
	var sanbi := LineRules.fish(FishCatalog.entry("sanbi"))
	_check(sanbi.ways == 3 and sanbi.strength == 60.0, "Sanbi: strength 60, sideways and a diagonal too (%s)" % sanbi)
	var legend := LineRules.fish(FishCatalog.entry("sanbi_legend"))
	_check(legend.ways == LineRules.OPEN and legend.strength == 90.0, "a legend swims any way, half as strong again")
	var young := LineRules.fish(FishCatalog.entry("sanbi_young"))
	_check(young.ways == 2 and young.strength < sanbi.strength, "a young one is weaker, and a line fewer")


func _test_gear() -> void:
	var bars := LineRules.sets().map(func(s): return LineRules.bar(LineRules.set_gear(s)))
	_check(bars == [24.0, 32.0, 38.0, 44.0], "each set's bar is wider than the last (%s)" % [bars])
	var ways := LineRules.sets().map(func(s): return LineRules.set_gear(s).ways)
	_check(ways == [2, 3, 4, 8], "and its rod follows more lines (%s)" % [ways])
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
	_check(m.line == 2 and LineRules.weight_for(m.line) == "medium", "Sanbi runs on a diagonal: a medium rod follows")
	_check(LineRules.weight_for(0) == "light" and LineRules.weight_for(1) == "light" and LineRules.weight_for(3) == "heavy" and LineRules.weight_for(-1) == "", "each line names its rod")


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


# --- The reel --------------------------------------------------------------------------

## An easy fish asks for nothing; a stronger one for more, one state at a time,
## and for no pull right after it turned.
func _test_reel_asks() -> void:
	_check(LineReel.asks(13.0).is_empty(), "the weakest fish: pull at will")
	_check(LineReel.asks(25.0).size() == 2 and LineReel.asks(25.0).has(LineReel.HOLD), "then pull and hold still")
	_check(not LineReel.asks(35.0).has(LineReel.PULL_FAST) and LineReel.asks(50.0).has(LineReel.PULL_FAST), "a strong one wants it fast too")
	_check(LineReel.asks(100.0).size() == 5, "the strongest: all five")
	var easy := _fight("sabala", 0)
	_perfectly(easy)
	_check(easy.reel.ask == LineReel.AT_WILL and easy.state == "caught", "Sabala never asks, and is landed")
	var seen := {}
	for i in 12:
		var m := _fight("sanbi", 3, i + 1)
		var turns := 0
		while m.state == "play" and m.seconds < 120.0:
			_step(m, m.autoplay(DT).fingers)
			seen[m.reel.ask] = true
			if m.turns != turns:
				turns = m.turns
				_check(m.reel.ask <= LineReel.HOLD, "it turned: no pulling (%d)" % m.reel.ask)
	_check(seen.size() == 6, "a strong fish asks for all of them (%s)" % [seen.keys()])


## What a second of turning it at `speed` does when it asks `ask`: to the gauge
## (x), and to the line (y, + strains it).
func _pays(ask: int, speed: float, age := 5.0) -> Vector2:
	var reel := LineReel.new()
	reel.setup({}, 0.6, RandomNumberGenerator.new())
	reel.ask = ask
	reel.age = age
	reel.speed = speed
	reel.strain = 0.5
	var won := reel.step(DT, false)
	return Vector2(won, reel.strain - 0.5) / DT


func _test_reel_pays() -> void:
	_check(_pays(LineReel.AT_WILL, 70.0).x > 0.0 and _pays(LineReel.AT_WILL, 400.0).x > 0.0 and _pays(LineReel.AT_WILL, -400.0).x == 0.0, "at will: any pull brings it in")
	_check(_pays(LineReel.AT_WILL, 400.0).y <= 0.0 and _pays(LineReel.AT_WILL, -400.0).y <= 0.0, "and nothing strains")
	_check(_pays(LineReel.PULL, 70.0).x > 0.0 and _pays(LineReel.PULL, 300.0).x == 0.0 and _pays(LineReel.PULL, 0.0).x == 0.0, "reel in: too fast or too little wins nothing")
	_check(_pays(LineReel.PULL_FAST, 210.0).x > _pays(LineReel.PULL, 70.0).x and _pays(LineReel.PULL_FAST, 70.0).x == 0.0, "fast: brings more, and a slow pull nothing")
	for ask in [LineReel.GIVE_FAST, LineReel.GIVE, LineReel.HOLD, LineReel.PULL, LineReel.PULL_FAST]:
		for speed in [-210.0, -70.0, 0.0, 70.0, 210.0]:
			_check(_pays(ask, speed).x >= 0.0, "the reel never costs the gauge anything")


## The line: the wrong way or too fast strains it, not reeling in half as much,
## and right mends it.
func _test_strain() -> void:
	var full := _pays(LineReel.HOLD, 70.0).y
	_check(full > 0.0 and is_equal_approx(_pays(LineReel.HOLD, -70.0).y, full), "hold: both ways strain the line")
	_check(is_equal_approx(_pays(LineReel.PULL, 300.0).y, full) and is_equal_approx(_pays(LineReel.PULL, -70.0).y, full), "reel in: too fast strains it, and so does letting out")
	_check(is_equal_approx(_pays(LineReel.PULL, 0.0).y, full / 2.0) and is_equal_approx(_pays(LineReel.PULL_FAST, 70.0).y, full / 2.0), "not reeling in, or too little: half as much")
	_check(is_equal_approx(_pays(LineReel.GIVE, 0.0).y, full) and is_equal_approx(_pays(LineReel.GIVE_FAST, -70.0).y, full), "let out: holding on strains it, and so does too little when it's fast")
	_check(_pays(LineReel.GIVE, -210.0).y < 0.0 and _pays(LineReel.PULL, 70.0).y < 0.0 and _pays(LineReel.HOLD, 0.0).y < 0.0, "right mends it, and more line than it needs is fine")
	_check(_pays(LineReel.HOLD, 200.0, 0.1).y <= 0.0, "right after a change nothing strains")
	var weak := LineReel.new()
	weak.setup({}, 0.2, RandomNumberGenerator.new())
	var strong := LineReel.new()
	strong.setup({}, 1.0, RandomNumberGenerator.new())
	_check(weak.num("snap") > strong.num("snap") * 1.5, "a strong fish snaps it sooner")
	_check(ReelView.line_tint(0.1, 0.0) == ReelView.LINE and ReelView.line_tint(0.5, 0.0) == ReelView.YELLOW and ReelView.line_tint(0.9, 0.0) == ReelView.RED, "white, then yellow, then red")
	_check(ReelView.line_tint(0.9, 0.3) != ReelView.RED, "blinking")
	AccessSettings.calm = true
	_check(ReelView.line_tint(0.9, 0.3) == ReelView.RED, "but steady with Reduce flashing and motion")
	AccessSettings.calm = false


## The hook always in the bar, and the reel never touched: the line snaps, with
## a warning at each colour. An easy fish's never does.
func _test_snap() -> void:
	var m := _fight("sanbi", 3)
	var creaks := 0
	while m.state == "play" and m.seconds < 120.0:
		_step(m, {0: m.autoplay(DT).fingers[0]})
		creaks += m.sounds.count("creak")
		m.sounds.clear()
	_check(m.state == "snapped" and not m.missing and m.reel.strain >= 1.0 and creaks >= 2, "nobody on the reel: a strong fish snaps the line (%s, %d creaks)" % [m.state, creaks])
	_check(m.seconds > 5.0, "not at once (%.1f s)" % m.seconds)
	var easy := _fight("sabala", 0)
	while easy.state == "play" and easy.seconds < 120.0:
		_step(easy, {0: easy.autoplay(DT).fingers[0]})
	_check(easy.state == "caught" and easy.reel.strain == 0.0, "an easy fish is landed without the reel too, only later")


## Reeling in, the bar slows to a third.
func _test_calm_bar() -> void:
	var m := _fight("sabala", 0)
	var was: float = m.speed()
	for i in 60:
		m.on_buttons = true
		m.pad_second(Vector2.DOWN, true)
		_step(m)
	_check(absf(m.speed() / was - 0.3) < 0.03, "reeling in: the bar at a third (%.2f)" % (m.speed() / was))
	for i in 120:
		m.pad_second(Vector2.ZERO)
		_step(m)
	_check(m.speed() > was * 0.95, "let go: as fast as before")


## Every way to turn it reaches every speed, and lets go.
func _test_reel_inputs() -> void:
	for how in ["circles", "buttons", "slide", "wheel", "stick circles", "triggers", "stick slide", "keys"]:
		for want in [70.0, 210.0, -70.0, -210.0]:
			var fast: bool = absf(want) > 100.0
			AccessSettings.reel_way = {"buttons": "buttons", "triggers": "buttons", "slide": "slide", "stick slide": "slide"}.get(how, "circles")
			var m := _fight("sabala", 0)
			var plan: Dictionary = m.reel_plan()
			var y := 60.0
			var total := 0.0
			for i in 90:
				var turned: float = want / 100.0 * TAU * i * DT
				match how:
					"circles":
						_step(m, {1: (plan.thumb as Rect2).get_center() + Vector2.from_angle(turned) * 11.0})
					"buttons":
						var at: Vector2 = (plan["in" if want > 0.0 else "out"] as Rect2).get_center()
						_step(m, {} if fast and i in [5, 6, 7, 8] else {1: at})
					"slide":
						y += want * DT
						if absf(y - 60.0) > 50.0:
							y = 60.0
							_step(m)   # lifted, and back to the middle
						_step(m, {1: Vector2(SIDE + 15.0, y)})
					"wheel":
						m.on_mouse = true
						if i % (6 if fast else 18) == 0:
							m.wheel(signf(want))
						_step(m)
					"stick circles":
						m.on_buttons = true
						m.pad_second(Vector2.from_angle(turned))
						_step(m)
					"triggers":
						m.on_buttons = true
						var pull := inverse_lerp(40.0, 260.0, absf(want))
						m.pad_triggers(Vector2(pull, 0.0) if want < 0.0 else Vector2(0.0, pull))
						_step(m)
					"stick slide":
						m.on_buttons = true
						m.pad_second(Vector2(0, want / 260.0))
						_step(m)
					"keys":
						m.on_buttons = true
						m.pad_second(Vector2(0, signf(want)), true, fast)
						_step(m)
				if i >= 30:
					total += m.reel.speed / 60.0
			var band: Vector2 = m.reel.band({70.0: LineReel.PULL, 210.0: LineReel.PULL_FAST, -70.0: LineReel.GIVE, -210.0: LineReel.GIVE_FAST}[want])
			_check(total >= band.x and total <= band.y, "%s turns it at about %d (%.0f)" % [how, want, total])
			_step(m)
			for i in 60:
				m.pad_second(Vector2.ZERO)
				m.pad_triggers(Vector2.ZERO)
				_step(m)
			_check(absf(m.reel.speed) < m.reel.num("still"), "%s let go: still within a second (%.0f)" % [how, m.reel.speed])
	AccessSettings.reel_way = "circles"
	# A circling thumb or stick that stops holds it still at once.
	for how in ["thumb", "stick"]:
		var m := _fight("sabala", 0)
		for i in 90:
			var at := Vector2.from_angle(2.1 * TAU * mini(i, 60) * DT)
			if how == "thumb":
				_step(m, {1: (m.reel_plan().thumb as Rect2).get_center() + at * 11.0})
			else:
				m.on_buttons = true
				m.pad_second(at)
				_step(m)
		_check(absf(m.reel.speed) < m.reel.num("still"), "a resting %s holds it still (%.0f)" % [how, m.reel.speed])
	# Hold to play spares the thumb its circles.
	_pad.hold_to_play = true
	_check(ReelView.way_now() == "buttons", "Hold to play: two buttons in place of circles")
	_pad.hold_to_play = false


func _test_reel_by_itself() -> void:
	AccessSettings.reel_way = "auto"
	var m := _fight("tarukapa", 3)
	while m.state == "play" and m.seconds < 120.0:
		_step(m, {0: m.autoplay(DT).fingers[0]})
	_check(m.state == "caught" and m.reel.right_time > 0.9 * m.reel.asked_time, "By itself: it turns, and right (%.1f of %.1f s)" % [m.reel.right_time, m.reel.asked_time])
	_check(not m.strip_takes(m.strip_rect().get_center(), 1), "and no finger is taken for it")
	AccessSettings.reel_way = "circles"
	_check(not m.reel_plays_itself(), "off: it's the player's")
	AccessSettings.one_hand = true
	_check(m.reel_plays_itself(), "One-hand play turns it too, on touch")
	m.on_mouse = true
	_check(not m.reel_plays_itself(), "but a mouse has its wheel")
	AccessSettings.one_hand = false


## With a finger on the hook, circles work wherever the other thumb goes down.
func _test_thumb_anywhere() -> void:
	for way in ["circles", "buttons", "slide"]:
		AccessSettings.reel_way = way
		var m := _fight("sabala", 0)
		var hook := Vector2(60, 90)
		for i in 60:
			_step(m, {0: hook, 1: Vector2(90, 30) + Vector2.from_angle(2.1 * TAU * i * DT) * 11.0} if i > 5 else {0: hook})
		_check((m.reel.speed > 125.0) == (way == "circles") and absf(m.hook - 30.0) < 2.0, "%s in the box: %s (%.0f, %.1f)" % [way, "the reel's" if way == "circles" else "nothing", m.reel.speed, m.hook])
	AccessSettings.reel_way = "circles"


## The strip under the box on an upright screen: a thumb on it, the wheel.
func _test_strip() -> void:
	var stage := _stage(_fight("sabala", 0))
	var strip := stage.strip_rect()
	_check(strip.position.y >= stage.box_rect().end.y and strip.end.y <= stage.size.y and strip.position.x >= 0.0 and strip.end.x <= stage.size.x and strip.size.y >= 58.0, "the reel is under the box, on the screen, with room for a thumb (%s)" % strip)
	_check(absf(stage.box_rect().get_center().x - 90.0) <= 1.0 and stage.box_rect().size.x >= 110.0, "and the box in the middle (%s)" % stage.box_rect())
	stage._intro_left = 0.0
	var room: Rect2 = stage.mode.reel_plan().thumb
	var mid := stage.box_rect().position + room.get_center()
	stage._press(4, mid + Vector2(11, 0), true)   # the second finger alone: no hook finger needed
	var hook: Vector2 = stage.mode._hand
	for i in 40:
		stage._drag(4, mid + Vector2.from_angle(1.5 * TAU * i * DT) * 11.0)
		stage._process(DT)
	_check(stage.mode.reel.speed > 60.0 and stage.mode._hand == hook, "a thumb circling there turns the reel, and leaves the hook alone (%.0f)" % stage.mode.reel.speed)
	stage._press(3, stage.box_rect().position + Vector2(60, 90), true)
	stage._drag(3, strip.get_center())   # the hook's finger may stray over the reel: it stays the hook's
	stage._process(DT)
	_check(stage.mode._hooks.has(3) and not stage.mode._thumbs.has(3) and stage._strip_fingers.keys() == [4], "a finger keeps what it went down on")
	stage._press(3, strip.get_center(), false)
	stage._press(4, mid, false)
	for i in 90:
		stage._process(DT)
	var notch := InputEventMouseButton.new()
	notch.button_index = MOUSE_BUTTON_WHEEL_UP
	notch.pressed = true
	_check(stage._wheel(notch) and stage.mode.reel.speed < 0.0, "a notch of the wheel up gives line")
	stage.queue_free()
	var plain := _stage(FightCatalog.create("tap_tempo", SIDE))
	_check(plain.strip_rect() == Rect2() and absf(plain.box_rect().get_center().x - 90.0) <= 1.0, "other games have none, and their box stays in the middle")
	plain.queue_free()
	# The stick on the reel's side, through the stage; the other one has the hook.
	_pad.use("pad")
	for side in ["right", "left"]:
		_pad.set_reel_side(side)
		var n: int = _pad.reel_stick()
		_check(n == (2 if side == "right" else 1), "reel on the %s: stick %d" % [side, n])
		_pad.fake = {"stick%d" % (3 - n): Vector2.ZERO, "arrows": Vector2.ZERO, "second_keys": Vector2.ZERO, "triggers": Vector2.ZERO}
		var held := _stage(_fight("sabala", 0))
		held._intro_left = 0.0
		for i in 60:
			_pad.fake["stick%d" % n] = Vector2.from_angle(TAU * i * DT)
			held._process(DT)
		_check(held.mode.reel.speed > 50.0 and absf(held.mode.hook) < 3.0, "the %s stick turns the reel, not the hook (%.0f, %.1f)" % [side, held.mode.reel.speed, held.mode.hook])
		held.queue_free()
	_pad.fake = {}
	_pad.set_reel_side("auto")
	_pad.use("touch")


func _wide_stage(m: FightMode) -> FightStage:
	var stage := FightStage.new()
	stage.size = Vector2(240, 200)
	root.add_child(stage)
	stage.beside = true
	stage.play(m)
	return stage


## Beside the box it's on the side of the hand that turns it, unless a setting
## says otherwise.
func _test_strip_side() -> void:
	var stage := _wide_stage(_fight("sabala", 0))
	for c in [["touch", false], ["pad", false], ["mouse", true], ["keys", true]]:
		_pad.use(c[0])
		for handed in [false, true]:
			AccessSettings.left_handed = handed
			stage._process(DT)
			var left: bool = stage.strip_rect().end.x <= stage.box_rect().position.x
			_check(left == (c[1] != handed) and stage.strip_rect().position.x >= 0.0 and stage.strip_rect().end.x <= stage.size.x, "%s%s: the reel is on the %s" % [c[0], ", left-handed" if handed else "", "left" if c[1] != handed else "right"])
		AccessSettings.left_handed = false
		for side in ["left", "right"]:
			_pad.set_reel_side(side)
			stage._process(DT)
			_check((stage.strip_rect().end.x <= stage.box_rect().position.x) == (side == "left"), "%s, set to %s: it's there" % [c[0], side])
		_pad.set_reel_side("auto")
	_pad.swap_sticks = true
	_pad.use("pad")
	_check(_pad.reel_left() and _pad.reel_stick() == 2, "Swap the sticks: the left stick turns it, so it's on the left")
	_pad.swap_sticks = false
	_pad.use("touch")
	stage.queue_free()


## Everything of the reel's fits its place, whatever the hand and the setting.
func _test_reel_plan() -> void:
	for r: Rect2 in [Rect2(0, 0, 168, 58), Rect2(0, 0, 168, 80), Rect2(0, 0, 38, 60), Rect2(0, 0, 38, 84), Rect2(0, 0, 66, 150), Rect2(0, 0, 80, 190)]:
		for hand in [false, true]:
			for touch in [false, true]:
				var under := r.size.x > r.size.y
				var plan := ReelView.plan(r, under, hand, touch)
				var round := Rect2(plan.reel, Vector2.ZERO).grow(plan.radius + 6.0)
				var parts := [round, plan.plate, plan.thumb, plan["in"], plan["out"], plan.track, plan.hint]
				parts = parts.filter(func(p): return p == round or p == plan.plate or p.size.y >= ReelView.ROOM)
				_check(parts.all(func(p): return r.grow(1.0).encloses(p)), "the reel's parts stay in %s (%s)" % [r, parts])
				_check(not round.grow(-1.0).intersects(plan.plate) and not round.intersects(plan.thumb), "and apart in %s (%s)" % [r, parts])


func _key(code: Key, down := true) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	return e


## A hand on the mouse or a trackpad, the other on W and S.
func _test_keys_beside_the_mouse() -> void:
	_pad.use("mouse")
	var stage := _stage(_fight("sabala", 0))
	stage._intro_left = 0.0
	stage._process(DT)
	stage.mode.hover_at = Vector2(60, 100)
	_pad._input(_key(KEY_S))
	_check(_pad.kind == "mouse", "S in the fight: still a mouse player")
	_pad.fake = {"second_keys": Vector2.DOWN}
	for i in 45:
		stage._process(DT)
	_check(stage.mode.reel.speed > 50.0 and absf(stage.mode.hook - (100.0 - stage.mode.side / 2.0) * 120.0 / stage.mode.side) < 2.0, "S turns the reel while the mouse has the hook (%.0f, %.1f)" % [stage.mode.reel.speed, stage.mode.hook])
	_pad.fake = {"second_keys": Vector2.UP, "down2": true}
	for i in 45:
		stage._process(DT)
	_check(stage.mode.reel.speed < -125.0, "W with Shift gives line fast (%.0f)" % stage.mode.reel.speed)
	_pad.fake = {}
	for i in 90:
		stage._process(DT)
	_check(absf(stage.mode.reel.speed) < stage.mode.reel.num("still"), "and let go, it's still")
	_pad._input(_key(KEY_LEFT))
	_check(_pad.kind == "keys", "an arrow key: a keyboard player")
	for left in get_nodes_in_group("fight_stage"):   # the earlier tests' too
		left.free()
	_pad.use("mouse")
	_pad._input(_key(KEY_S))
	_check(_pad.kind == "keys", "S out of a fight: a keyboard player")
	_pad.use("touch")


func _wheel(factor: float, button := MOUSE_BUTTON_WHEEL_DOWN) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = true
	e.factor = factor
	return e


func _test_pointer_guess() -> void:
	var g := PointerGuess.new()
	_check(g.hear(_key(KEY_A), 0.0, true) == "", "nobody knows before the first scroll")
	_check(g.hear(_wheel(3.0), 1.0, true) == "mouse", "a browser's notch of 100 pixels: a mouse")
	_check(PointerGuess.new().hear(_wheel(0.9), 1.0, true) == "mouse", "Firefox's 3 lines: a mouse")
	_check(PointerGuess.new().hear(_wheel(1.0), 1.0, false) == "mouse", "a notch in the desktop build: a mouse")
	_check(PointerGuess.new().hear(InputEventPanGesture.new(), 1.0, false) == "trackpad", "a pan gesture: a trackpad")
	g = PointerGuess.new()
	_check(g.hear(_wheel(0.06), 1.0, true) == "trackpad", "a few pixels: a trackpad")
	for i in 20:
		_check(g.hear(_wheel(4.5), 1.0 + i * 0.016, true) == "trackpad", "the big steps of the same swipe don't change that")
	_check(g.hear(_wheel(3.0), 5.0, true) == "trackpad" and g.hear(_wheel(3.0), 6.0, true) == "mouse", "another pointer: believed the second time")
	_check(is_equal_approx(PointerGuess.notches(_wheel(3.0), true), 1.0) and is_equal_approx(PointerGuess.notches(_wheel(0.9, MOUSE_BUTTON_WHEEL_UP), true), -1.0) and is_equal_approx(PointerGuess.notches(_wheel(1.0), false), 1.0), "a notch is a notch in every browser")
	# The setting wins over the guess, and is kept.
	_pad.use("mouse")
	_pad.pointer_seen = ""
	_check(_pad.reel_on_keys(), "not known yet: W and S, which work with both")
	_pad.pointer_seen = "mouse"
	_check(not _pad.reel_on_keys(), "a mouse: its wheel")
	_pad.set_pointer("trackpad")
	_pad.set_reel_side("right")
	_pad.load_controls()
	_check(_pad.pointer == "trackpad" and _pad.reel_side == "right" and _pad.pointer_seen == "mouse", "the settings and the guess are kept")
	_check(_pad.reel_on_keys() and not _pad.reel_left(), "and they win")
	_pad.reset_controls()
	_check(_pad.pointer == "auto" and _pad.reel_side == "auto", "Reset to default: Automatic again")
	_pad.use("touch")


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
	screen._stage.mode.reel.strain = 2.0
	await _play_out(screen)
	_check(screen._dialog.visible and screen._stage.mode.state == "snapped" and not screen._stage.mode.missing, "a strained line snaps, and has its card")
	AccessSettings.reel_way = "auto"
	screen._dialog._choose(0)
	await _play_out(screen)
	AccessSettings.reel_way = "circles"
	_check(screen._dialog.visible and screen._stage.mode.state == "snapped" and screen._stage.mode.missing, "and so does a light rod, and the card says so")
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


## One set at a time with its number after "reach" (0 to 3).
func _print_reach() -> void:
	var args := OS.get_cmdline_user_args()
	var only: int = int(args[args.find("reach") + 1]) if args.size() > args.find("reach") + 1 else -1
	for s in LineRules.sets().size():
		if only >= 0 and s != only:
			continue
		var n := 0
		for e in FishCatalog.entries():
			n += 1 if _landed(str(e.id), s, 20) >= 10 else 0
		print("  %s: a steady player lands %d of %d fish" % [LineRules.sets()[s].name, n, FishCatalog.entries().size()])


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", label)
