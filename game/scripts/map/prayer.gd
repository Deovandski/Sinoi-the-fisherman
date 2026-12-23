class_name Prayer
extends RefCounted
## The Safe Fishing Prayer (issue #752; the World Lore's Kingdoms.md, Sanbi ›
## Festivals: "Everyday, some people can be seen by the dock flailing their
## arms and feet in a rhythmic beat while looking at the sea and chanting
## fishing songs in hopes it will catch the sea's attention and listen to
## their request"). Once a day at the Sanbi docks Sinoi joins in: the land
## game "safe_fishing_prayer", the village drumming a call and Sinoi drumming
## it back. Won, the sea listened: every fish fight for the rest of that day
## starts a little fuller. Its numbers are land_games.json "prayer".
##
##   Prayer.here("Sanbi")              # true where the docks pray
##   Prayer.done_today(save)           # already prayed today, won or lost
##   Prayer.record(save, won)          # after the game
##   Prayer.head_start(save)           # 0.05 for the rest of a day it was won

const KEY := "prayer"


static func config() -> Dictionary:
	return LandGames.data().get(KEY, {})


## The land game it plays.
static func game() -> String:
	return str(config().get("game", "safe_fishing_prayer"))


static func here(place: String) -> bool:
	return (config().get("places", []) as Array).has(place)


static func _today(save: Dictionary) -> int:
	return int(save.get("play", {}).get("day", 1))


## True once Sinoi prayed today, won or lost: once a day.
static func done_today(save: Dictionary) -> bool:
	var p: Dictionary = save.get("play", {}).get(KEY, {})
	return int(p.get("day", 0)) == _today(save)


## True for the rest of a day the sea listened.
static func blessed(save: Dictionary) -> bool:
	var p: Dictionary = save.get("play", {}).get(KEY, {})
	return int(p.get("day", 0)) == _today(save) and bool(p.get("won", false))


## How much fuller every fish fight starts today (0 unless blessed).
static func head_start(save: Dictionary) -> float:
	return float(config().get("head_start", 0.05)) if blessed(save) else 0.0


## How many bars the village's call has in this season: longer as the year
## goes on (spring's the shortest).
static func phrase(save: Dictionary) -> int:
	return maxi(int((config().get("phrase", {}) as Dictionary).get(Seasons.now(save), 1)), 1)


## The beat the docks drum today (issue #1063): all three come round in every
## three days, in an order drawn for those days, so every game hears the same.
static func beat(save: Dictionary) -> String:
	var day := _today(save) - 1
	var order := PrayerBeats.ids()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("prayer beats|%d" % floori(day / float(order.size())))
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept := order[i]
		order[i] = order[j]
		order[j] = kept
	return order[posmod(day, order.size())]


## The tuning the game gets on top of its own: this season's phrase, today's
## beat, and the bars the village calls today (the same in every game, #636).
static func overrides(save: Dictionary) -> Dictionary:
	return {"phrase": phrase(save), "beat": beat(save), "seed": hash("prayer|%d" % _today(save))}


static func record(save: Dictionary, won: bool) -> void:
	save.play[KEY] = {"day": _today(save), "won": won}
