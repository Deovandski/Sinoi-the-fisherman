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
	_test_harpoon_best()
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


## Harpoon Swing's best player throws as the aim passes the fish's middle,
## not as it comes within reach (the health pass, 2026-12-18: at full skill
## Set the Pearl was won 5 times in 8, and less often than at skill 5).
func _test_harpoon_best() -> void:
	var won := 0
	for seed in range(100, 108):
		var mode := LandGames.create("set_the_pearl", SIDE, {"seed": seed}, 0.3)
		var cpu := CpuPlayer.new(mode, 10.0, seed)
		var meter := float(LandGames.rules("set_the_pearl").start)
		while mode.time < float(LandGames.rules("set_the_pearl").time) and meter < 1.0:
			meter = clampf(meter + cpu.play(DT) + mode.step(DT, cpu.fingers), 0.0, 1.0)
			mode.sounds.clear()
		if meter >= 1.0:
			won += 1
	_check(won == 8, "Set the Pearl: the CPU at full skill wins every time (%d of 8)" % won)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
