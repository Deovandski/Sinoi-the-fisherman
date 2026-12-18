class_name BotStress
extends RefCounted
## The stress test (issue #333, white paper chapter 14): the CPU player
## plays every fish game and land game at difficulty 0, 5 and 10 and skill
## 0, 5 and 10, a few tries each, as real fights: the meter starts where a
## fight starts it, the box runs at its speed, and the clock is the
## section's. Shared by Debug › CPU stress test (bot_test.gd) and the
## headless check (tests/test_stress.gd).
##
##   for game in BotStress.games():
##       var r := BotStress.fight(game, 5, 10, 1)   # {"caught": bool, "time": seconds}

const DIFFICULTIES := [0, 5, 10]
const SKILLS := [0, 5, 10]
const TRIES := 3
const DT := 1.0 / 60.0
## The benchmark: a game should be winnable in 25 seconds of play
## (Deovandski, 2026-12-10, issue #467: "the CPU stress test will still aim
## for 25 seconds gameplay time per game as benchmark"; fish have no time
## limit since the Time Keeper), and where its meter starts (chapter 06).
const FISH_TIME := 25.0
const FISH_START := 0.25


## Every game the CPU can play: the fish games, then the land games.
## {"id", "name", "land": bool}.
static func games() -> Array:
	var out := []
	for e in FightCatalog.entries():
		out.append({"id": str(e.id), "name": str(e.name), "land": false})
	for g in LandGames.entries():
		out.append({"id": str(g.id), "name": str(g.name), "land": true})
	return out


## One fight of `game` at `difficulty` and `skill` (both 0-10), from `seed`:
## {"caught": true when the meter filled in time, "time": seconds played}.
## With `pad_cursor_time` over 0 a controller plays instead of the CPU player
## (PadBot, issue #520): the best moves, reached with stick cursors that cross
## the pad in that many seconds (`skill` is then unused).
static func fight(game: Dictionary, difficulty: int, skill: int, seed: int, pad_cursor_time := 0.0) -> Dictionary:
	var d := difficulty / 10.0
	var mode: FightMode
	var meter := FISH_START
	var limit := FISH_TIME
	if game.land:
		var rules := LandGames.rules(str(game.id))
		mode = LandGames.create(str(game.id), 120.0, {"seed": seed}, d)
		meter = float(rules.start)
		limit = float(rules.time)
	else:
		mode = FightCatalog.create(str(game.id), 120.0, {"seed": seed}, d)
	if mode == null:
		return {"caught": false, "time": 0.0}
	var cpu: RefCounted = PadBot.new(mode, pad_cursor_time, seed) if pad_cursor_time > 0.0 else CpuPlayer.new(mode, float(skill), seed)
	var speed := FightCatalog.speed()
	var t := 0.0
	while t < limit:
		mode.clock_left = limit - t if game.land else -1.0
		meter += cpu.play(DT * speed)
		meter += mode.step(DT * speed, cpu.fingers)
		mode.sounds.clear()
		meter = clampf(meter, 0.0, 1.0)
		t += DT
		if meter >= 1.0:
			return {"caught": true, "time": t}
		if meter <= 0.0:
			return {"caught": false, "time": t}
	# Time's up: a land game decided by the score says who won (#746).
	return {"caught": game.land and mode.won_at_time_up(), "time": t}


## All the tries of one cell: {"caught": how many, "tries", "time": the
## average time of the catches (0 when none)}.
static func cell(game: Dictionary, difficulty: int, skill: int, tries := TRIES) -> Dictionary:
	var caught := 0
	var time := 0.0
	for i in tries:
		var r := fight(game, difficulty, skill, 100 + i)
		if r.caught:
			caught += 1
			time += float(r.time)
	return {"caught": caught, "tries": tries, "time": time / caught if caught > 0 else 0.0}
