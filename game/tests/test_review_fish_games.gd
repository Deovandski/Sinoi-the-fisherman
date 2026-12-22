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


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
