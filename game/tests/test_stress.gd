extends SceneTree
## The stress test, headless (issue #333, white paper chapter 14): the CPU
## player plays every fish game and land game at difficulty 0, 5 and 10 and
## skill 0, 5 and 10 (one real fight each, to keep CI quick; Debug › CPU
## stress test plays three) and prints the table. It fails only on what must
## hold: every fight runs, and more skill never catches less over a game's
## three difficulties. Games even the best CPU can't win in time are printed
## as notes for balancing, not failures. Run:
##   godot --headless --path game -s res://tests/test_stress.gd

const TRIES := 1

var _failures := 0


func _init() -> void:
	var totals := {}
	for s in BotStress.SKILLS:
		totals[s] = 0
	var notes := []
	print("%-18s %s" % ["", "   ".join(BotStress.DIFFICULTIES.map(func(d): return "d%-5d" % d))])
	for game in BotStress.games():
		var row := "%-18s" % str(game.id).left(18)
		var by_skill := {}
		for d in BotStress.DIFFICULTIES:
			for s in BotStress.SKILLS:
				var c := BotStress.cell(game, d, s, TRIES)
				_check(int(c.tries) == TRIES, "%s plays" % game.id)
				row += " %d" % int(c.caught)
				by_skill[s] = int(by_skill.get(s, 0)) + int(c.caught)
				totals[s] += int(c.caught)
				if d == 0 and s == 10 and int(c.caught) == 0:
					notes.append("%s: the CPU at full skill doesn't catch it in time, even at difficulty 0" % game.id)
			row += " |"
		print(row)
		_check(int(by_skill[10]) >= int(by_skill[0]), "%s: skill 10 catches at least as many as skill 0" % game.id)
	print("Caught at skill 0 / 5 / 10: %d / %d / %d" % [totals[0], totals[5], totals[10]])
	_check(totals[10] > totals[5] and totals[5] > totals[0], "over every game, more skill catches more")
	for n in notes:
		print("NOTE: " + n)
	if _failures == 0:
		print("All stress test checks passed.")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
