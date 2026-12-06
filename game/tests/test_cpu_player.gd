extends SceneTree
## Tests for the CPU player (issue #333, white paper chapter 14): every mode
## can play itself; at full skill it fills the meter and beats doing nothing,
## at every difficulty; lower skill plays worse; a seed plays the same run
## again. Run:
##   godot --headless --path game -s res://tests/test_cpu_player.gd

const SIDE := 120.0
const DT := 1.0 / 60.0
const SECONDS := 30.0

var _failures := 0


func _init() -> void:
	var by_skill := {10: 0.0, 5: 0.0, 0: 0.0}
	for e in FightCatalog.entries():
		var id := str(e.id)
		_check(FightCatalog.create(id, SIDE).has_autoplay(), "%s can play itself" % id)
		for d in [0.0, 0.5, 1.0]:
			var good := play(id, d, 10.0, 11)
			var idle := play(id, d, -1.0, 11)
			_check(good > 0.3, "%s at %d: the CPU at full skill fills the meter (%.2f)" % [id, int(d * 10), good])
			_check(idle < good - 0.3, "%s at %d: doing nothing does worse (%.2f vs %.2f)" % [id, int(d * 10), idle, good])
		for skill in by_skill:
			by_skill[skill] += play(id, 0.5, float(skill), 11)
	var count := FightCatalog.entries().size()
	print("CPU skill 10 / 5 / 0, mean meter over %d modes at difficulty 5: %.2f / %.2f / %.2f" % [count, by_skill[10] / count, by_skill[5] / count, by_skill[0] / count])
	_check(by_skill[10] > by_skill[5] and by_skill[5] > by_skill[0], "lower skill plays worse, over all the modes")
	_check(is_equal_approx(play("crab_thieves", 0.5, 4.0, 3), play("crab_thieves", 0.5, 4.0, 3)), "the same seed plays the same run")
	if _failures == 0:
		print("All CPU player tests passed.")
	quit(1 if _failures > 0 else 0)


## Plays `SECONDS` of mode `id` and returns the meter's total change. A
## negative skill doesn't play at all.
static func play(id: String, difficulty: float, skill: float, seed: int) -> float:
	var mode := FightCatalog.create(id, SIDE, {"seed": seed}, difficulty)
	var cpu := CpuPlayer.new(mode, maxf(skill, 0.0), seed)
	var total := 0.0
	while mode.time < SECONDS:
		if skill >= 0.0:
			total += cpu.play(DT)
		total += mode.step(DT, cpu.fingers if skill >= 0.0 else {})
		mode.sounds.clear()
	return total


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
