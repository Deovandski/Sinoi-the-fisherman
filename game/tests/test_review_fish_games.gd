extends SceneTree
## Tests for the fishing games of the mini game review of 2026-12-22 (issues
## #1023 to #1028): the one rule each game is about. That every one plays
## itself and beats doing nothing is test_cpu_player.gd's. Run:
##   godot --headless --path game -s res://tests/test_review_fish_games.gd

const SIDE := 120.0
const DT := 1.0 / 60.0

var _failures := 0


func _init() -> void:
	_test_bow_to_it()
	_test_tempt_fish()
	_test_off_the_rocks()
	_test_pump_reel()
	_test_four_rods()
	_test_down_and_back()
	_test_deep_drop_big_fish()
	_test_land_unchanged()
	if _failures == 0:
		print("All review fish game tests passed.")
	quit(1 if _failures > 0 else 0)


## Which fish fight with `id`, read from fish.json.
func _fish_on(id: String) -> Array:
	return FishCatalog.entries().filter(func(f): return f.sections.any(func(s): return str(s.mode) == id)).map(func(f): return str(f.id))


## Bow to It (#1023): let go as it leaps, hold again as it lands.
func _test_bow_to_it() -> void:
	var at := {0: Vector2(60, 100)}
	var pulls = FightCatalog.create("bow_to_it", SIDE, {"seed": 2}, 0.3)
	var bows = FightCatalog.create("bow_to_it", SIDE, {"seed": 2}, 0.3)
	var worst := 0.0
	var best := 0.0
	for f in 900:
		worst = minf(worst, pulls.step(DT, at))
		best = maxf(best, bows.step(DT, at if bows.wants_hold() else {}))
	_check(is_equal_approx(worst, -pulls.num("snap", 0.0)), "bow to it: holding through a leap snaps progress back (%.2f)" % worst)
	_check(best >= bows.num("fill", 1.0), "bow to it: letting go, then holding, fills a big step (%.2f)" % best)
	var slack = FightCatalog.create("bow_to_it", SIDE, {"seed": 2}, 0.3)
	_check(slack.step(DT, {}) < 0.0, "bow to it: a slack line while it swims drains")
	_check(_fish_on("bow_to_it").has("tarukapa") and _fish_on("bow_to_it").has("hash_serrame"), "bow to it: the Tarukapa and the Serrame fight with it")


## Tempt the Fish (#1024): twitch at its eyes, not too much, then hold still.
func _test_tempt_fish() -> void:
	var at_eyes = FightCatalog.create("tempt_fish", SIDE, {"seed": 3}, 0.3)
	var far = FightCatalog.create("tempt_fish", SIDE, {"seed": 3}, 0.3)
	for f in 60:
		var wiggle := sin(f * 0.2) * 6.0
		at_eyes.step(DT, {0: Vector2(100, at_eyes.eye + wiggle)})
		far.step(DT, {0: Vector2(100, (100.0 if far.eye < 60.0 else 25.0) + wiggle)})
	_check(at_eyes.interest > 0.2 and far.interest <= 0.0, "tempt the fish: only twitches at its eyes tempt it (%.2f, %.2f)" % [at_eyes.interest, far.interest])
	var wild = FightCatalog.create("tempt_fish", SIDE, {"seed": 3, "tease": 0.0}, 0.3)
	var worst := 0.0
	for f in 120:
		worst = minf(worst, wild.step(DT, {0: Vector2(100, wild.eye + (6.0 if f % 8 < 4 else -6.0))}))
	_check(worst <= -wild.num("spook", 1.0), "tempt the fish: too much twitching puts it off")
	var ready = FightCatalog.create("tempt_fish", SIDE, {"seed": 3}, 0.3)
	ready.mood = 1   # READY
	ready.left = 2.0
	ready.lure = ready.eye
	var got := 0.0
	for f in 90:
		got = maxf(got, ready.step(DT, {0: Vector2(100, ready.eye)}))
	_check(got > ready.num("fill", 1.0) * 0.9, "tempt the fish: holding still, it strikes (%.2f)" % got)
	_check(_fish_on("tempt_fish").has("luchuka") and _fish_on("net_sweep").has("tobilula"), "tempt the fish: the Luchuka's, and Net Sweep went to the Tobilula")


## Off the Rocks (#1025): pulled into open water it fills, left to the rocks it drains.
func _test_off_the_rocks() -> void:
	var led = FightCatalog.create("off_the_rocks", SIDE, {"seed": 4}, 0.4)
	var left = FightCatalog.create("off_the_rocks", SIDE, {"seed": 4}, 0.4)
	var good := 0.0
	var bad := 0.0
	var rubbed := false
	for f in 600:
		good += led.step(DT, led.autoplay(DT).fingers)
		bad += left.step(DT, {})
		rubbed = rubbed or left.rubbing
		_check(led.fish.x >= 0.0 and led.fish.x <= SIDE and led.fish.y >= 0.0 and led.fish.y <= SIDE, "off the rocks: the fish stays in the box")
	_check(good > 0.3 and bad < 0.0 and rubbed, "off the rocks: led away it fills, left alone it finds a rock (%.2f, %.2f)" % [good, bad])
	# There's always a way through: rocks never touch each other.
	var apart := true
	for s in 12:
		var m = FightCatalog.create("off_the_rocks", SIDE, {"seed": s}, 1.0)
		for f in 900:
			if f % 30 == 0:
				for a in m.rocks:
					for b in m.rocks:
						if not is_same(a, b):
							apart = apart and (a.at as Vector2).distance_to(b.at) > float(a.r) + float(b.r) + 14.0
			m.step(DT, {})
	_check(apart, "off the rocks: there's room between the rocks, even at the hardest")
	_check(_fish_on("off_the_rocks").has("ormorea") and _fish_on("off_the_rocks").has("kasabodi"), "off the rocks: the Ormorea and the Kasabodi fight with it")


## Pump and Reel (#1026): a slow lift and a wind gain line; a jerk strains it.
func _test_pump_reel() -> void:
	var calm := {"seed": 5, "every": 99.0, "drain": 0.0}   # no runs
	var m = FightCatalog.create("pump_reel", SIDE, calm, 0.3)
	var up := 0.0
	var down := 0.0
	var r := 0.0
	while r < 1.0:
		r += m.num("lift", 1.0) * 0.8 * DT
		up += m.step(DT, {0: Vector2(90, m.y_of(minf(r, 1.0)))})
	for f in 20:
		m.step(DT, {0: Vector2(90, m.y_of(1.0))})
	while r > 0.0:
		r -= m.num("wind", 1.7) * 0.8 * DT
		down += m.step(DT, {0: Vector2(90, m.y_of(maxf(r, 0.0)))})
	_check(absf(up) < 0.001 and down > m.num("fill", 1.0) * 0.85, "pump and reel: the lift loads the line, the wind down fills the meter (%.2f, %.2f)" % [up, down])
	var jerk = FightCatalog.create("pump_reel", SIDE, calm, 0.3)
	var worst := 0.0
	for f in 600:
		worst = minf(worst, jerk.step(DT, {0: Vector2(90, 17 if f % 40 < 20 else 103)}))
	_check(worst <= -jerk.num("snap", 1.0) * 0.99, "pump and reel: jerking the rod snaps progress back")
	# A finger that only wobbles through a run isn't pulling.
	var rest = FightCatalog.create("pump_reel", SIDE, {"seed": 5, "every": 0.1, "run": 3.0}, 0.3)
	for f in 240:
		rest.step(DT, {0: Vector2(90, 60.0 + sin(f * 0.03) * 3.0)})
	_check(rest.tension < 0.2, "pump and reel: resting through a run is safe (%.2f)" % rest.tension)
	_check(_fish_on("pump_reel").has("magatum") and _fish_on("pump_reel").has("seijau"), "pump and reel: the Magatum and the Seijau fight with it")


## Four Rods (#1027): the third dip, not the first two, and not too late.
func _test_four_rods() -> void:
	var m = FightCatalog.create("four_rods", SIDE, {"seed": 6}, 0.0)
	var soon := 0.0
	var hooked := 0.0
	while m.time < 20.0 and hooked <= 0.0:
		m.step(DT, {})
		for i in 4:
			if int(m.floats[i].dip) == 1 and soon == 0.0:
				soon = m.touch(0, m.float_at(i, 1), true)
			elif int(m.floats[i].dip) == 3:
				hooked = m.touch(0, m.float_at(i, 3), true)
	_check(soon < 0.0 and is_equal_approx(hooked, m.num("fill", 0.0)), "four rods: the first dip is too soon, the third hooks (%.2f, %.2f)" % [soon, hooked])
	var lazy = FightCatalog.create("four_rods", SIDE, {"seed": 6}, 0.0)
	var lost := 0.0
	for f in 600:
		lost += lazy.step(DT, {})
	_check(lost < 0.0, "four rods: floats left alone lose their bait")
	var pad = FightCatalog.create("four_rods", SIDE, {"seed": 6}, 0.0)
	pad.floats[2].dip = 3
	pad.floats[2].left = 0.5
	pad.pad_button(JOY_BUTTON_A, true)
	_check(pad.step(DT, {}) > 0.0, "four rods: A pulls the third rod on a controller")
	_check(_fish_on("four_rods").has("hotasol") and _fish_on("four_rods").has("piraspa"), "four rods: the Hotasol and the Piraspa fight with it")


## Down and Back (#1028): nibbles only count back at the top, and staying too
## long loses them.
func _test_down_and_back() -> void:
	var easy := {"seed": 7, "arms": 0, "creep": 99.0}
	var m = FightCatalog.create("down_and_back", SIDE, easy, 0.3)
	var at := {0: Vector2(100, 15)}
	var below := 0.0
	while m.nibbles < 3 and m.time < 20.0:
		below = maxf(below, m.step(DT, at))
	var carried: float = m.bag
	var banked := 0.0
	for f in 90:
		banked = maxf(banked, m.step(DT, {}))
	_check(below <= 0.0 and carried > 0.1 and banked > carried * 0.95, "down and back: nibbles fill the meter only at the top (%.2f carried, %.2f banked)" % [carried, banked])
	var greedy = FightCatalog.create("down_and_back", SIDE, {"seed": 7, "arms": 0}, 0.3)
	var worst := 0.0
	for f in 900:
		worst = minf(worst, greedy.step(DT, at))
	_check(is_equal_approx(worst, -greedy.num("drain", 0.0)), "down and back: the webs close on a line that never comes up")
	_check(_fish_on("down_and_back").has("nutaranha") and _fish_on("down_and_back").has("bozumola"), "down and back: the Nutaranha and the Bozumola fight with it")


## Deep Drop (#1030): each stretch ends with the big fish. The lure in its
## mouth fills a big step; beside it, nothing is lost.
func _test_deep_drop_big_fish() -> void:
	for beside in [false, true]:
		var m = FightCatalog.create("deep_drop", SIDE, {"seed": 8, "big_swim": 0.0, "spacing": 99.0}, 0.3)
		while m.big.is_empty() and m.time < 30.0:
			m.step(DT, {})
		_check(not m.big.is_empty(), "deep drop: a stretch ends with the big fish")
		m.lure_x = float(m.big.x) + (m.mouth() + 6.0 if beside else 0.0)
		var best := 0.0
		var worst := 0.0
		while not m.big.is_empty() and m.time < 60.0:
			var got: float = m.step(DT, {})
			best = maxf(best, got)
			worst = minf(worst, got)
		if beside:
			_check(best <= 0.0 and worst >= 0.0, "deep drop: missing its mouth costs nothing")
		else:
			_check(is_equal_approx(best, m.num("bite", 0.0)), "deep drop: into its mouth fills a big step (%.2f)" % best)


## The craft and land games on the changed games' code play as before (#1030).
func _test_land_unchanged() -> void:
	_check(FightCatalog.create("slingshot_cast", SIDE).rises() and not LandGames.create("crack_the_cocona", SIDE).rises(), "a fish rises in Slingshot Cast, not in Crack the Cocona")
	_check(FightCatalog.create("twin_drift", SIDE).num("fish", 0.0) > 0.0 and LandGames.create("set_the_stone", SIDE).num("fish", 0.0) == 0.0, "Twin Drift has two fish, Set the Stone its squares")
	for id in ["tie_the_hook", "lace_the_pouch"]:
		_check(is_equal_approx(LandGames.create(id, SIDE, {}, 0.0).num("fill", 0.0), 0.2) and is_equal_approx(LandGames.create(id, SIDE, {}, 1.0).num("fill", 0.0), 0.15), "%s fills as it did before Knot Tying got faster" % id)
	_check(FightCatalog.land_only("swell_ride") and not FightCatalog.land_only("wave_ride"), "Ride the Swell keeps the skiff, Wave Ride has the fish")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
