class_name Awake
extends RefCounted
## How long Sinoi has gone without sleep (issue #814; Deovandski, 2026-12-13:
## "He can stay up for 1.5 days, but after that he gets tired and needs to
## sleep. If the player keeps pushing SInoi, he drains energy faster and
## faster, games gets harder and harder and by day 5 Sinoi will collapse.
## There is a chance for gameover with Sinoi Soul dying rather than waking up
## if he collapses."). Pure functions on the save; numbers in sleep.json.
## - Counted on the Time Keeper (played time only). Any night's sleep resets
##   it (Trip.sleep calls slept()).
## - Its stage multiplies how fast his energy goes (Trip.energy_rate, a circle
##   of travel) and adds to every fight's difficulty.
## - At collapse_days he collapses (the collapse scene): a roll from the day
##   says whether his soul leaves (game over) or he wakes the next morning.
##
##   Awake.days(save)        # 2.3
##   Awake.stage(save).id    # "exhausted"
##   if Awake.collapses(save): ...
##
## In the save, play.woke: when he last woke, in minutes on the Time Keeper
## counted from the start of day 0 (see now()).

const PATH := "res://data/sleep.json"

static var _data := {}


static func config() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if typeof(d) == TYPE_DICTIONARY:
				_data = d
	return _data


## The time now, in minutes: a day starts at sunrise (when Trip.dawn counts a
## new day), so day N's sunrise is N x 1440.
static func now(save: Dictionary) -> float:
	var play: Dictionary = save.get("play", {})
	return int(play.get("day", 1)) * TimeKeeper.DAY + fposmod(TimeKeeper.minute(save) - TimeKeeper.start(), TimeKeeper.DAY)


## A new game, or a night's sleep: he's just woken.
static func slept(save: Dictionary) -> void:
	save.play.woke = now(save)


## Days awake (1.0 is a whole Vraki day).
static func days(save: Dictionary) -> float:
	var play: Dictionary = save.get("play", {})
	var woke := float(play.get("woke", now(save)))
	return maxf(now(save) - woke, 0.0) / TimeKeeper.DAY


static func stages() -> Array:
	return config().get("stages", [])


static func stage_for(d: float) -> Dictionary:
	var out: Dictionary = stages()[0] if not stages().is_empty() else {}
	for st in stages():
		if d >= float(st.get("from", 0.0)):
			out = st
	return out


static func stage(save: Dictionary) -> Dictionary:
	return stage_for(days(save))


## How much faster his energy goes (1.0 while rested).
static func drain(save: Dictionary) -> float:
	return float(stage(save).get("drain", 1.0))


## Added to every fight's difficulty (0..1).
static func difficulty(save: Dictionary) -> float:
	return float(stage(save).get("difficulty", 0.0))


static func collapse_days() -> float:
	return float(config().get("collapse_days", 5.0))


## Time to collapse: he's been up for collapse_days (and the game isn't over).
static func collapses(save: Dictionary) -> bool:
	return days(save) >= collapse_days() and not bool(save.get("play", {}).get("game_over", false))


## Whether his soul leaves when he collapses today: the day's own roll, the
## same in every game (#636, "redoing the past").
static func soul_leaves(save: Dictionary) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("collapse|%d" % int(save.get("play", {}).get("day", 1)))
	return rng.randf() < float(config().get("death_chance", 0.25))


## He collapses. Either his soul leaves (the game is over: play.game_over,
## with game_over_why "soul") or he wakes the next morning where he is, with
## little energy, maybe robbed, maybe a fish short. Returns {"dies": bool,
## "robbed": balls taken, "lost": the id of the fish gone ("" for none),
## "outcome": what the night brought, as Trip.sleep says}.
static func collapse(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.play
	if soul_leaves(save):
		play.trip = {}
		play.game_over = true
		play.game_over_why = "soul"
		return {"dies": true, "robbed": 0, "lost": "", "outcome": ""}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("collapse-wake|%d|%s" % [int(play.get("day", 1)), str(save.get("location", ""))])
	var robbed := 0
	if rng.randf() < float(config().get("robbed_chance", 0.5)):
		var share: Array = config().get("robbed_share", [0.2, 0.5])
		robbed = roundi(int(save.get("pearls", 0)) * rng.randf_range(float(share[0]), float(share[1])))
		save.pearls = int(save.get("pearls", 0)) - robbed
	var lost := ""
	if rng.randf() < float(config().get("lost_catch_chance", 0.5)):
		var bag := Bags.backpack(play)
		var fish: Array = bag.fish().filter(func(p): return not str(p.item).begins_with(Food.PREFIX) and not str(p.item).begins_with("junk_"))
		if not fish.is_empty():
			var piece: Dictionary = fish[rng.randi_range(0, fish.size() - 1)]
			lost = str((piece.get("data", {}) as Dictionary).get("fish", piece.item))
			bag.remove(piece)
			play.backpack = bag.to_dict()
	var outcome := Trip.sleep(save)
	if not bool(play.get("game_over", false)):
		play.energy = maxi(ceili(Skills.max_energy(save) * float(config().get("wake_energy", 0.25))), 1)
	return {"dies": false, "robbed": robbed, "lost": lost, "outcome": outcome}
