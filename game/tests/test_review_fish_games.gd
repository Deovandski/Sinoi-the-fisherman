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


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
