class_name HalfCruros
extends RefCounted
## The Half-Cruro guild (white paper chapter 9, "The Half-Cruro guild"): Kiko
## and Zico's house in Sanbi for Cruros who left the swamp. Sinoi earns its
## hearts with two good turns a week, on the road and by carrying parcels; at
## three the guild's own boat takes him, at five for less. data/half_cruro.json.
##
##   HalfCruros.hearts(save)             # 0..5
##   HalfCruros.friend(save)             # the boat is open to him
##   HalfCruros.turns(save)              # this week's [{"id", "count", "done"}]
##   HalfCruros.do_turn(save, bag, "dinner")   # {"ok", "pearls", "kept", "hearts"}
##   HalfCruros.deliver(save)            # the parcel, once he's where it goes
##   HalfCruros.news(save)               # {"place", "hearts"} to tell, once
##
## In the save: play.half_cruros {"points", "met"}, kept over a new game like
## the merchants' hearts; play.guild {"week", "done", "parcel", "news"}, this week's.

const PATH := "res://data/half_cruro.json"
const WHO := "half_cruros"   # its id among the road's factions (Factions)

static var _data := {}


static func config() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


## True in the town with the guild's house.
static func here(place: String) -> bool:
	return place == str(config().get("place", ""))


# --- Hearts ------------------------------------------------------------------

static func new_hearts() -> Dictionary:
	return {"points": 0, "met": false}


static func _hearts_of(save: Dictionary) -> Dictionary:
	return save.get("play", {}).get("half_cruros", {})


static func _rule(id: String) -> int:
	return int(config().get("hearts", {}).get(id, 1))


static func max_hearts() -> int:
	return _rule("max")


static func points(save: Dictionary) -> int:
	return int(_hearts_of(save).get("points", 0))


static func hearts(save: Dictionary) -> int:
	return mini(points(save) / maxi(_rule("per_heart"), 1), max_hearts())


## Adds `n` points (never under 0, never past the last heart). Returns the
## hearts it filled.
static func add(save: Dictionary, n: int) -> int:
	var before := hearts(save)
	var table := new_hearts()
	table.merge(_hearts_of(save), true)
	table.points = clampi(int(table.points) + n, 0, _rule("per_heart") * max_hearts())
	save.play["half_cruros"] = table
	return hearts(save) - before


## He has been to the guild's house.
static func met(save: Dictionary) -> bool:
	return bool(_hearts_of(save).get("met", false))


## The first time he comes in: Zico says hi. True that once.
static func say_hi(save: Dictionary) -> bool:
	if met(save):
		return false
	add(save, _points("hello"))
	save.play.half_cruros.met = true
	return true


static func _points(id: String) -> int:
	return int(config().get("points", {}).get(id, 0))


## True when the guild's boat takes him: he knows them, and has the hearts.
static func friend(save: Dictionary) -> bool:
	return met(save) and hearts(save) >= _rule("friend")


static func family(save: Dictionary) -> bool:
	return met(save) and hearts(save) >= _rule("family")


## Pearls a circle on the guild's boat; before he's a friend, what one pays.
static func per_circle(save: Dictionary) -> int:
	return int(config().get("per_circle", {}).get("family" if family(save) else "friend", 0))


## The guild's boat in a few words, here and on the world map: who may ride,
## without saying how, then what it gives him.
static func boat_words(save: Dictionary) -> String:
	if family(save):
		return TranslationServer.translate("Family price. A bunk every night.")
	if friend(save):
		return TranslationServer.translate("A bunk every night. A crew the swamp knows.")
	if met(save) and hearts(save) > 0:
		return TranslationServer.translate("Zico nods. Kiko doesn't, yet.")
	return TranslationServer.translate("Friends of the guild only.")


# --- Good turns --------------------------------------------------------------

## The week's first day (its Freeday) as a game day: the week's name.
static func week(save: Dictionary) -> int:
	var day := int(save.get("play", {}).get("day", 1))
	return day - int(VrakiDate.of(day).weekday_index)


## This week's part of the save, started afresh on Freeday; a parcel he still
## carries stays with him.
static func _week_of(save: Dictionary) -> Dictionary:
	var g: Dictionary = save.get("play", {}).get("guild", {})
	if int(g.get("week", -99)) != week(save):
		var fresh := {"week": week(save), "done": [], "parcel": str(g.get("parcel", ""))}
		if g.has("news"):
			fresh["news"] = g.news
		return fresh
	return g


static func done(save: Dictionary, id: String) -> bool:
	return (_week_of(save).get("done", []) as Array).has(id)


static func _mark(save: Dictionary, id: String) -> void:
	var g := _week_of(save)
	(g.done as Array).append(id)
	save.play["guild"] = g


static func _rng(save: Dictionary, what: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("half_cruro|%d|%s" % [week(save), what])
	return rng


## The two good turns of the week, the same in every game: something to write
## with, and dinner.
static func turns(save: Dictionary) -> Array:
	var out := []
	for id in ["write", "dinner"]:
		var span: Array = config().get(id, {}).get("count", [1, 1])
		out.append({"id": id, "count": _rng(save, id).randi_range(int(span[0]), int(span[1])), "done": done(save, id)})
	return out


static func turn(save: Dictionary, id: String) -> Dictionary:
	for t in turns(save):
		if str(t.id) == id:
			return t
	return {}


## What he carries that would do for a good turn, the least worth first.
static func payers(save: Dictionary, bag: Backpack, id: String) -> Array:
	var out := []
	if id == "write":
		var items: Array = config().get("write", {}).get("items", [])
		out = bag.pieces.filter(func(p): return items.has(str(p.item)))
	else:
		out = bag.fish().filter(func(p): return HomeTank.is_fish(p) and not Market.is_hash(str((p.get("data", {}) as Dictionary).get("fish", p.item))))
	out.sort_custom(func(a, b): return worth(save, a, id) < worth(save, b, id))
	return out


## What the guild pays for a piece: the market's price, and for something to
## write with never less than one costs there.
static func worth(save: Dictionary, piece: Dictionary, id: String) -> int:
	var pearls := Market.price_today(save, piece.get("data", {}), str(config().get("place", "")))
	return maxi(pearls, int(config().get("write", {}).get("least", 0))) if id == "write" else pearls


static func can_do(save: Dictionary, bag: Backpack, id: String) -> bool:
	var t := turn(save, id)
	return not t.is_empty() and not bool(t.done) and payers(save, bag, id).size() >= int(t.count)


## Hands over what a good turn asks (the least worth first) and is paid for
## it, less Forway's share while he owes. Returns {"ok", "pearls", "kept",
## "hearts": how many it filled}.
static func do_turn(save: Dictionary, bag: Backpack, id: String) -> Dictionary:
	if not can_do(save, bag, id):
		return {"ok": false}
	var pearls := 0
	for p in payers(save, bag, id).slice(0, int(turn(save, id).count)):
		pearls += worth(save, p, id)
		bag.remove(p)
	var kept := int(Loans.garnish(save, pearls).kept)
	save.pearls = int(save.get("pearls", 0)) + kept
	save.play.backpack = bag.to_dict()
	_mark(save, id)
	return {"ok": true, "pearls": pearls, "kept": kept, "hearts": add(save, _points("turn"))}


# --- Parcels -----------------------------------------------------------------

## Where the parcel he carries goes ("" none).
static func parcel(save: Dictionary) -> String:
	return str((save.get("play", {}).get("guild", {}) as Dictionary).get("parcel", ""))


## Where this week's parcel goes, the same in every game.
static func parcel_to(save: Dictionary) -> String:
	var towns: Array = config().get("parcel", {}).get("to", [])
	return str(towns[_rng(save, "parcel").randi() % towns.size()]) if not towns.is_empty() else ""


static func can_carry(save: Dictionary) -> bool:
	return friend(save) and parcel(save) == "" and not done(save, "parcel")


## Takes this week's parcel along (it takes no room).
static func carry(save: Dictionary) -> bool:
	if not can_carry(save):
		return false
	_mark(save, "parcel")
	save.play.guild.parcel = parcel_to(save)
	return true


## Hands the parcel over where it goes, as the map opens there; what's to
## tell waits in "news" for a moment with nothing else on the map. True when
## it did.
static func deliver(save: Dictionary) -> bool:
	var to := parcel(save)
	if to == "" or to != str(save.get("location", "")) or not (save.get("play", {}).get("journey", {}) as Dictionary).is_empty():
		return false
	save.play.guild.parcel = ""
	save.play.guild["news"] = {"place": to, "hearts": add(save, _points("parcel"))}
	return true


## The parcel handed over and not told yet, once: {"place", "hearts": how many
## it filled}, {} for none.
static func news(save: Dictionary) -> Dictionary:
	var g: Dictionary = save.get("play", {}).get("guild", {})
	var out: Dictionary = g.get("news", {})
	g.erase("news")
	return out
