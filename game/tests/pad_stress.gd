extends SceneTree
## Controller play across every game (issue #520), at difficulty 5: the CPU
## player at skill 10 and 5 next to PadBot, the best moves reached with stick
## cursors that cross the pad in 0.6 s (FightStage's speed) and 0.3 s. Prints
## a table; it's a measurement, so it fails only on a script error.
##
##   godot --headless --path game -s res://tests/pad_stress.gd

const TRIES := 3


func _init() -> void:
	print("PAD STRESS: caught / %d at difficulty 5" % TRIES)
	print("%-24s %5s %5s %5s %5s %3s" % ["game", "cpu10", "cpu5", "pad.6", "pad.3", "fng"])
	var rows := 0
	for game in BotStress.games():
		var cols := [_cell(game, 10, 0.0), _cell(game, 5, 0.0), _cell(game, 10, 0.6), _cell(game, 10, 0.3)]
		var mode := FightCatalog.create(str(game.id), 120.0, {}, 0.5) if not game.land else LandGames.create(str(game.id), 120.0, {}, 0.5)
		print("%-24s %5d %5d %5d %5d %3d" % [str(game.id).left(24), cols[0], cols[1], cols[2], cols[3], mode.max_fingers() if mode != null else 0])
		rows += 1
	print("PAD STRESS OK %d games" % rows)
	quit(0)


func _cell(game: Dictionary, skill: int, cursor_time: float) -> int:
	var caught := 0
	for i in TRIES:
		if BotStress.fight(game, 5, skill, 100 + i, cursor_time).caught:
			caught += 1
	return caught
