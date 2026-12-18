class_name Competitions
extends RefCounted
## Fishing competitions (issue #725): about 20 a year all over the map, on the
## same dates every year (data/competitions.json, the issue's list, built as
## listed: Deovandski, 2026-12-18). Sinoi takes part by fishing at the
## competition's spot on its days; the catches there count by its type
## (biggest, most, fastest, kinds, legend). Once it's over, the map tells him
## where he placed against the other fishermen (a seeded roll of the
## competition and the year, #636) and pays the prize. A win counts toward
## the Champion achievement and puts a ribbon in the Journal.
##
##   Competitions.on_at(save, "Sanbi", "sanbi_docks")   # the one on there today, or ""
##   Competitions.on_catch(save, catch, minute)         # a trip catch counts
##   Competitions.due_notice(save)                      # a heads-up for the map, or {}
##   Competitions.due_result(save)                      # a finished one to tell, or {}
##   Competitions.settle(save, result)                  # tells it: pays, counts the win
##
## In the save, play.competitions: {id: {"year", "count", "kinds", "biggest",
## "first", "legend", "rank", "prize", "told"}}, one per competition, for the
## year he last took part.

const PATH := "res://data/competitions.json"
const KEY := "competitions"

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = parsed
	return _data


static func all() -> Array:
	return data().get("competitions", [])


static func entry(id: String) -> Dictionary:
	for c in all():
		if str(c.id) == id:
			return c
	return {}


static func length(c: Dictionary) -> int:
	return maxi(int(c.get("days", 1)), 1)


## The game day competition `c` starts on in `year`.
static func start_in(c: Dictionary, year: int) -> int:
	return VrakiDate.day_of(year, str(c.month), int(c.day))


## The start of the year's competition `c` that `day` falls in or comes
## before: this year's if it isn't over yet, else next year's.
static func next_start(c: Dictionary, day: int) -> int:
	var year := int(VrakiDate.of(day).year)
	for y in [year - 1, year, year + 1]:
		var s := start_in(c, y)
		if day < s + length(c):
			return s
	return start_in(c, year + 1)


## Whether `c` is on, on game day `day`.
static func on(c: Dictionary, day: int) -> bool:
	var s := next_start(c, day)
	return day >= s and day < s + length(c)


## The competition on at `place` today ("" for none); with `spot`, only one
## held at that spot.
static func on_at(save: Dictionary, place: String, spot := "") -> String:
	var day := _day(save)
	for c in all():
		if str(c.place) == place and (spot == "" or str(c.spot) == spot) and on(c, day):
			return str(c.id)
	return ""


## The competitions at `place`, the soonest first: [{"id", "start", "on"}].
static func at_place(save: Dictionary, place: String) -> Array:
	var day := _day(save)
	var out := []
	for c in all():
		if str(c.place) == place:
			out.append({"id": str(c.id), "start": next_start(c, day), "on": on(c, day)})
	out.sort_custom(func(a, b): return int(a.start) < int(b.start))
	return out


## The competitions on, on `day` (for the calendar).
static func on_day(day: int) -> Array:
	return all().filter(func(c): return on(c, day))


static func state(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.get("play", {})
	if typeof(play.get(KEY)) != TYPE_DICTIONARY:
		play[KEY] = {}
	return play[KEY]


static func record(save: Dictionary, id: String) -> Dictionary:
	return state(save).get(id, {})


static func _day(save: Dictionary) -> int:
	return int(save.get("play", {}).get("day", 1))


## The fish game a competition plays every fight with ("" for none): the
## Sanbi Fish Catch Fish is fished by hand (#736).
static func mode_at(save: Dictionary, place: String, spot: String) -> String:
	var id := on_at(save, place, spot)
	return str(entry(id).get("mode", "")) if id != "" else ""


## A trip catch: counts for the competition on at its spot today. `minute`
## is the world's clock when it was landed (for the fastest catch).
static func on_catch(save: Dictionary, catch: Dictionary, minute: float) -> void:
	if bool(catch.get("junk", false)):
		return
	var id := on_at(save, str(catch.get("place", "")), str(catch.get("spot", "")))
	if id == "":
		return
	var c := entry(id)
	var year := int(VrakiDate.of(next_start(c, _day(save))).year)
	var r: Dictionary = state(save).get(id, {})
	if int(r.get("year", -1)) != year:
		r = {"year": year, "count": 0, "kinds": [], "biggest": 0.0, "first": -1.0, "legend": false, "rank": 0, "prize": 0, "told": false}
	r.count = int(r.count) + 1
	var kinds: Array = r.kinds
	if not kinds.has(str(catch.get("fish", ""))):
		kinds.append(str(catch.get("fish", "")))
	r.biggest = maxf(float(r.biggest), float(catch.get("size_cm", 0.0)))
	if float(r.first) < 0.0:
		r.first = fposmod(minute - TimeKeeper.start(), TimeKeeper.DAY)
	if bool(catch.get("legend", false)):
		r.legend = true
	state(save)[id] = r


## His result in `r` for competition type `type`.
static func score(r: Dictionary, type: String) -> float:
	match type:
		"biggest":
			return float(r.get("biggest", 0.0))
		"most":
			return float(r.get("count", 0))
		"fastest":
			return float(r.get("first", -1.0))
		"kinds":
			return float((r.get("kinds", []) as Array).size())
		"legend":
			return 1.0 if bool(r.get("legend", false)) else 0.0
	return 0.0


## The other fishermen's results, first to third, for competition `id` in
## `year`: the same in every game (#636). [] for a Legendary hunt.
static func rivals(id: String, year: int) -> Array:
	var c := entry(id)
	var type := str(c.get("type", ""))
	var ranges: Array = data().get("rivals", {}).get(type, [])
	if ranges.is_empty():
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = ("competition|%s|%d" % [id, year]).hash()
	var biggest := _biggest_at(str(c.get("place", "")), str(c.get("spot", "")))
	var out := []
	for r in ranges:
		var v := rng.randf_range(float(r[0]), float(r[1]))
		match type:
			"biggest":
				v = roundf(v * biggest)
			"kinds":
				v = minf(roundf(v), float(_kinds_at(str(c.get("place", "")), str(c.get("spot", "")))))
			_:
				v = roundf(v)
		out.append(v)
	return out


## The largest a grown fish that bites at that spot gets, in cm.
static func _biggest_at(place: String, spot: String) -> float:
	var top := 0.0
	for f in _fish_at(place, spot):
		top = maxf(top, float((f.get("size_cm", [0, 0]) as Array).max()))
	return maxf(top, 20.0)


static func _kinds_at(place: String, spot: String) -> int:
	return maxi(_fish_at(place, spot).size(), 1)


static func _fish_at(place: String, spot: String) -> Array:
	var kind := ""
	for f in Travel.fishing(place):
		if str(f.get("spot", "")) == spot:
			kind = str(f.get("kind", ""))
	return FishCatalog.at_place(place).filter(func(f): return kind == "" or FishCatalog.lives_at(f, place, kind))


## Where he placed: 1 to 3, or 4 for no ribbon (0 when he caught nothing).
static func rank(id: String, year: int, r: Dictionary) -> int:
	var type := str(entry(id).get("type", ""))
	if int(r.get("count", 0)) <= 0:
		return 0
	var mine := score(r, type)
	if type == "legend":
		return 1 if mine > 0.0 else 4
	var place := 1
	for v in rivals(id, year):
		var better := float(v) < mine if type == "fastest" else float(v) > mine
		if better:
			place += 1
	return mini(place, 4)


## The prize for a place.
static func prize(id: String, place: int) -> int:
	if place < 1 or place > 3:
		return 0
	if str(entry(id).get("type", "")) == "legend":
		return int(data().get("legend_prize", 150)) if place == 1 else 0
	var prizes: Array = data().get("prizes", [60, 30, 15])
	return int(prizes[place - 1]) if place - 1 < prizes.size() else 0


## A competition he took part in that's over and not told yet: {"id",
## "year", "rank", "prize", "mine", "rivals"} or {}.
static func due_result(save: Dictionary) -> Dictionary:
	var day := _day(save)
	for c in all():
		var r := record(save, str(c.id))
		if r.is_empty() or bool(r.get("told", false)):
			continue
		var end := start_in(c, int(r.year)) + length(c)
		if day < end:
			continue
		var place := rank(str(c.id), int(r.year), r)
		return {"id": str(c.id), "year": int(r.year), "rank": place, "prize": prize(str(c.id), place),
			"mine": score(r, str(c.type)), "rivals": rivals(str(c.id), int(r.year)), "start": start_in(c, int(r.year))}
	return {}


## Tells a result: keeps the place, pays the prize, counts a win.
static func settle(save: Dictionary, result: Dictionary) -> void:
	var r := record(save, str(result.id))
	if r.is_empty() or bool(r.get("told", false)):
		return
	r.told = true
	r.rank = int(result.rank)
	r.prize = int(result.prize)
	save.pearls = int(save.get("pearls", 0)) + int(result.prize)
	if int(result.rank) == 1:
		Achievements.count(save, "competitions_won")
	_ribbon(save, result)


## A ribbon in the Journal for a place in the top three.
static func _ribbon(save: Dictionary, result: Dictionary) -> void:
	if int(result.rank) < 1 or int(result.rank) > 3:
		return
	var play: Dictionary = save.get("play", {})
	if typeof(play.get("ribbons")) != TYPE_ARRAY:
		play["ribbons"] = []
	(play.ribbons as Array).append({"id": str(result.id), "year": int(result.year), "rank": int(result.rank)})


static func ribbons(save: Dictionary) -> Array:
	return save.get("play", {}).get("ribbons", [])


## The heads-up to give today: {"key", "id", "days", "start"} or {}. One for
## each competition, `notice_days` before it starts; a missed one still shows
## inside its window. Shown once (play.news_seen, as the festival's).
static func due_notice(save: Dictionary) -> Dictionary:
	var day := _day(save)
	var seen: Array = save.get("play", {}).get("news_seen", [])
	var soonest := {}
	for c in all():
		var start := next_start(c, day)
		var left := start - day
		if left <= 0 or left > int(data().get("notice_days", 20)):
			continue
		var key := "competition|%s|%d" % [str(c.id), start]
		if seen.has(key):
			continue
		if soonest.is_empty() or left < int(soonest.days):
			soonest = {"key": key, "id": str(c.id), "days": left, "start": start}
	return soonest


## What wins, in words.
static func type_text(type: String) -> String:
	match type:
		"biggest":
			return TranslationServer.translate("The biggest single fish wins.")
		"most":
			return TranslationServer.translate("The most fish in the day wins.")
		"fastest":
			return TranslationServer.translate("The first fish landed after sunrise wins.")
		"kinds":
			return TranslationServer.translate("The most kinds of fish in the day wins.")
		"legend":
			return TranslationServer.translate("Land a legend during its days.")
	return ""


## Where and how long, in words: "At Sanbi's docks, Asa 5th, 1016 A.G."
static func when_text(c: Dictionary, start: int) -> String:
	var spot := TranslationServer.translate(str(SpotCatalog.spot(str(c.spot)).get("name", c.place)))
	var out := TranslationServer.translate("At %s, on %s.") % [spot, VrakiDate.text(start)]
	if length(c) > 1:
		out = TranslationServer.translate("At %s, for %d days from %s.") % [spot, length(c), VrakiDate.text(start)]
	return out.replace("..", ".")   # a date that ends in "A.G." before the sentence's own full stop
