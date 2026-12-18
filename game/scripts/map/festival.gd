class_name Festival
extends RefCounted
## Festival Day (issue #765): on a festival's days, Sinoi can take part in its
## games: three short land games, one after another, with a combined score,
## a record and a prize. The festivals and their games are land_games.json
## "festivals" (Deovandski, 2026-12-17, picked them: the White Roundie
## festival at Freeish, Shake Belly at Tolerideme, the Great Hunter/Huntress
## competition at Blood, and the village festival on the road). Each is
## played once a year; the games get harder every year (`harder` a year
## since the game's first, up to `hardest`).
##
##   Festival.on_today(save, "Blood")       # the festival on at a place today, or ""
##   Festival.can_play(save, "great_hunter")
##   Festival.difficulty(save)              # this year's
##   Festival.score(won, meter, time_share) # one game's points
##   Festival.finish(save, id, total)       # keeps the score and record, pays: {"prize", "record"}

const KEY := "festivals"


static func config() -> Dictionary:
	return LandGames.data().get("festivals", {})


static func entry(id: String) -> Dictionary:
	return config().get(id, {})


static func games(id: String) -> Array:
	return entry(id).get("games", [])


static func _year(day: int) -> int:
	return int(VrakiDate.of(day).year)


static func _today(save: Dictionary) -> int:
	return int(save.get("play", {}).get("day", 1))


## Whether festival `id` is on, on game day `day`.
static func on(id: String, day: int) -> bool:
	var e := entry(id)
	if str(e.get("when", "")) == "roundies":
		return Roundies.festival_on(day)
	if not e.has("month"):
		return false   # the road's village festival: whenever the event comes up
	var date := VrakiDate.of(day)
	if str(date.month) != str(e.month):
		return false
	var d := int(date.day)
	if e.has("last"):   # the month's last days
		var length := int(VrakiDate.months()[int(date.month_index)].days)
		return d > length - int(e.last)
	return d >= int(e.get("from", 1)) and d < int(e.get("from", 1)) + int(e.get("days", 1))


## The festival on at `place` today, or "".
static func on_today(save: Dictionary, place: String) -> String:
	for id in config():
		if str(entry(id).get("place", "")) == place and on(id, _today(save)):
			return str(id)
	return ""


## Played this year already?
static func played_this_year(save: Dictionary, id: String) -> bool:
	var f: Dictionary = save.get("play", {}).get(KEY, {}).get(id, {})
	return int(f.get("year", -1)) == _year(_today(save))


static func can_play(save: Dictionary, id: String) -> bool:
	return not entry(id).is_empty() and not played_this_year(save, id)


## The best combined score Sinoi ever made at festival `id` (0 for none).
static func record(save: Dictionary, id: String) -> int:
	return int(save.get("play", {}).get(KEY, {}).get(id, {}).get("best", 0))


## This year's difficulty: the land games' usual, and harder every year.
static func difficulty(save: Dictionary) -> float:
	var r: Dictionary = config_rules()
	var years := maxi(_year(_today(save)) - int(VrakiDate.config().get("start", {}).get("year", 0)), 0)
	return minf(float(r.get("base", 0.3)) + years * float(r.get("harder", 0.08)), float(r.get("hardest", 0.85)))


static func config_rules() -> Dictionary:
	return LandGames.data().get("festival_rules", {})


## One game's points: a win, its base plus a bonus for the time to spare; a
## loss, how full the meter got.
static func score(won: bool, meter: float, time_share: float) -> int:
	var r := config_rules()
	if won:
		return int(r.get("win", 100)) + int(round(float(r.get("spare", 50)) * clampf(time_share, 0.0, 1.0)))
	return int(round(float(r.get("loss", 80)) * clampf(meter, 0.0, 1.0)))


## The festival is over: keeps the year's score and the record, and pays the
## prize (a pearl for every `per_pearl` points, more for a new record) unless
## `pay` is false (the road pays it through the event's card). Returns
## {"prize", "record": bool, "best"}.
static func finish(save: Dictionary, id: String, total: int, pay := true) -> Dictionary:
	var r := config_rules()
	var all: Dictionary = save.play.get(KEY, {})
	var f: Dictionary = all.get(id, {})
	var best := int(f.get("best", 0))
	var new_record := total > best
	var prize := int(total / maxi(int(r.get("per_pearl", 15)), 1))
	if new_record and best > 0:
		prize += int(r.get("record_bonus", 10))
	all[id] = {"year": _year(_today(save)), "score": total, "best": maxi(best, total)}
	save.play[KEY] = all
	if pay:
		save["pearls"] = int(save.get("pearls", 0)) + prize
	return {"prize": prize, "record": new_record, "best": maxi(best, total)}
