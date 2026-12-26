class_name Science
extends RefCounted
## Forway's scientist (issue #721; Deovandski: "basically bounties for random
## fish, but given by a scientist in Forway ... Prices are 3x market if you
## bring the specific combo of fish the scientist wants"). Data:
## game/data/scientist.json.
##
## Each Vraki month (a season) he posts a few requests, the same in every
## game (seeded by the month and Forway). A request is a combo: kinds of fish
## or Hash finds, so many of each. Handing it over takes those pieces from the
## backpack, pays 'factor' times Forway's market for them, and gives XP. Each
## request once a month; the shop is closed on Forrday.
##
##   Science.requests(save)               # this month's requests
##   Science.can_hand_over(save, bag, r)  # he carries all of it
##   Science.hand_over(save, bag, r)      # {"pearls", "kept", "xp"} or {}
##
## A request can become a quest the player pins (Deovandski, 2026-12-26: "give
## the option to turn the request into a quest that the user can pin"). In the
## save it's a quest (play.quests) of kind "science": {"request": its id,
## "items", "until": the last day she takes it, "paid": once it's done}.
##
##   Science.quest_of(save, r)            # its open quest, or {}
##   Science.add_quest(save, r)           # makes it one, tracked while there's room
##   Science.last_day(day)                # the month's last day she's open

const DATA := "res://data/scientist.json"
const KIND := "science"

static var _config: Dictionary = {}


static func config() -> Dictionary:
	if _config.is_empty():
		var file := FileAccess.open(DATA, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_config = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _config


static func place() -> String:
	return str(config().get("place", "Forway"))


static func is_here(at: String) -> bool:
	return at == place()


static func open_on(day: int) -> bool:
	return not VrakiDate.is_rest_day(day)


## The month's key ("1024-Asa"): requests are posted and filled by it.
static func month_key(day: int) -> String:
	var d := VrakiDate.of(day)
	return "%d-%s" % [int(d.year), str(d.month)]


static func _day(save: Dictionary) -> int:
	return int(save.get("play", {}).get("day", 1))


## The plain fish that bite in `season` somewhere (never a legend or young
## one: those are variants of a species).
static func _plain(season: String) -> Array:
	return FishCatalog.entries().filter(func(f): return not f.has("hash_of") and Seasons.bite(season, f) > 0.0)


static func _hash_fish() -> Array:
	return FishCatalog.entries().filter(func(f): return f.has("hash_of"))


## The Hash finds and the Kumurso glow: what only he buys.
static func _finds() -> Array:
	return Junk.items().filter(func(e): return bool(e.get("hash", false)) or not bool(e.get("market", true)))


## This month's requests: [{"id", "items": [{"id", "count"}]}], the same in
## every game.
static func requests(save: Dictionary) -> Array:
	var day := _day(save)
	var key := month_key(day)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("scientist|%s|%s" % [key, place()])
	var season := Seasons.of(day)
	var most := int(config().get("count", 2))
	var kinds: Array = config().get("kinds", ["fish"])
	var out := []
	for i in int(config().get("requests", 3)):
		var picks := []
		match str(kinds[i % kinds.size()]):
			"hash_and_fish":
				picks = [_one(_hash_fish(), rng), _one(_plain(season), rng)]
			"finds":
				picks = _some(_finds(), 1 + rng.randi() % 2, rng)
			_:
				picks = _some(_plain(season), 2, rng)
		var items := []
		for p in picks:
			if not p.is_empty() and not items.any(func(x): return x.id == str(p.id)):
				items.append({"id": str(p.id), "count": 1 + rng.randi() % maxi(most, 1)})
		out.append({"id": "%s-%d" % [key, i], "items": items})
	return out


static func _one(pool: Array, rng: RandomNumberGenerator) -> Dictionary:
	return pool[rng.randi() % pool.size()] if not pool.is_empty() else {}


static func _some(pool: Array, n: int, rng: RandomNumberGenerator) -> Array:
	var left := pool.duplicate()
	var out := []
	for i in mini(n, left.size()):
		out.append(left.pop_at(rng.randi() % left.size()))
	return out


## The request's handed-over marks: the save's play.science (since version 61).
static func done(save: Dictionary, request: Dictionary) -> bool:
	return ((save.get("play", {}).get("science", {}) as Dictionary).get(month_key(_day(save)), []) as Array).has(str(request.id))


## The pieces in `bag` that are `id` (any size, quality, shiny or not).
static func carried(bag: Backpack, id: String) -> Array:
	return bag.fish().filter(func(p): return str((p.get("data", {}) as Dictionary).get("fish", p.item)) == id)


static func can_hand_over(save: Dictionary, bag: Backpack, request: Dictionary) -> bool:
	if done(save, request) or not open_on(_day(save)):
		return false
	for it in request.items:
		if carried(bag, str(it.id)).size() < int(it.count):
			return false
	return true


## What one piece is worth to him: Forway's market price today, or its own
## worth when no market there buys it.
static func piece_worth(save: Dictionary, data: Dictionary) -> int:
	var market := Market.price_today(save, data, place()) if Market.buys_piece(place(), data) else 0
	return maxi(market, int(data.get("value", 0)))


## About what a request pays, from the worth of an average one of each
## (before the pieces are picked).
static func estimate(save: Dictionary, request: Dictionary) -> int:
	var total := 0
	for it in request.items:
		var id := str(it.id)
		var e: Dictionary = FishCatalog.entry(id) if not Junk.is_junk(id) else Junk.entry(id)
		var p: Array = e.get("pearls", [0, 0])
		total += roundi((float(p[0]) + float(p[1])) / 2.0) * int(it.count)
	return total * int(config().get("factor", 3))


## Hands the request over: the pieces (the least worth first) leave the
## backpack, he pays 'factor' times their worth (through Forway's share) and
## the XP. Returns {"pearls", "kept", "xp", "levels"}, or {} if he can't.
static func hand_over(save: Dictionary, bag: Backpack, request: Dictionary) -> Dictionary:
	if not can_hand_over(save, bag, request):
		return {}
	var worth := 0
	var xp := 0
	for it in request.items:
		var mine := carried(bag, str(it.id))
		mine.sort_custom(func(a, b): return piece_worth(save, a.get("data", {})) < piece_worth(save, b.get("data", {})))
		for p in mine.slice(0, int(it.count)):
			worth += piece_worth(save, p.get("data", {}))
			var fish := FishCatalog.entry(str(it.id))
			xp += int(config().get("xp", 1)) + (Skills.xp_for(fish, save) if not fish.is_empty() else 0)
			bag.remove(p)
	var pay := worth * int(config().get("factor", 3))
	var split := Loans.garnish(save, pay)
	save.pearls = int(save.get("pearls", 0)) + int(split.kept)
	var levels := Skills.add_xp(save, xp)
	var science: Dictionary = save.play.get("science", {})
	var key := month_key(_day(save))
	var marks: Array = science.get(key, [])
	marks.append(str(request.id))
	science = {key: marks}   # only this month's marks are kept
	save.play.science = science
	save.play.backpack = bag.to_dict()
	var quest := quest_of(save, request)
	if not quest.is_empty():
		quest.state = Quests.DONE
		quest.tracked = false
		quest.paid = int(split.kept)
	return {"pearls": pay, "kept": int(split.kept), "xp": xp, "levels": levels}


# --- A request as a quest ---------------------------------------------------------------

## The last day of `day`'s month she's open: a request can be handed over until then.
static func last_day(day: int) -> int:
	var d := VrakiDate.of(day)
	var last := day + int(VrakiDate.months()[int(d.month_index)].days) - int(d.day)
	while VrakiDate.is_rest_day(last):
		last -= 1
	return last


## Whether `request` can still become a quest: not handed over, and there's a
## day left to do it.
static func can_be_quest(save: Dictionary, request: Dictionary) -> bool:
	return not done(save, request) and _day(save) <= last_day(_day(save))


## The open quest `request` was made into, or {}.
static func quest_of(save: Dictionary, request: Dictionary) -> Dictionary:
	for q in Quests.list(save):
		if str(q.kind) == KIND and str(q.state) == Quests.OPEN and str(q.get("request", "")) == str(request.id):
			return q
	return {}


## Makes `request` a quest, tracked while there's room; returns its id (the
## one it has already, or -1 when it can't be).
static func add_quest(save: Dictionary, request: Dictionary) -> int:
	var q := quest_of(save, request)
	if not q.is_empty():
		return int(q.id)
	if not can_be_quest(save, request):
		return -1
	return Quests.add(save, {"kind": KIND, "request": str(request.id), "items": (request.items as Array).duplicate(true),
		"until": last_day(_day(save)), "tracked": true})


## How much of `items` he carries: [n, all] (never more of one than she asks for).
static func gathered(save: Dictionary, items: Array) -> Array:
	var bag := Bags.backpack(save.play)
	var n := 0
	var all := 0
	for it in items:
		n += mini(carried(bag, str(it.id)).size(), int(it.count))
		all += int(it.count)
	return [n, all]


## A fish's or a find's name, in the language now.
static func item_name(id: String) -> String:
	return TranslationServer.translate(str(Junk.entry(id).get("name", id)) if Junk.is_junk(id) else str(FishCatalog.entry(id).get("name", id)))


## What the quest says (Quests.view): what she wants in its title, so it reads
## on the map and while he fishes.
static func view(save: Dictionary, q: Dictionary) -> Dictionary:
	var items: Array = q.get("items", [])
	var wants := ", ".join(items.map(func(it): return TranslationServer.translate("%s ×%d") % [item_name(str(it.id)), int(it.count)]))
	var progress := []
	var amounts := []
	var text := ""
	if str(q.state) == Quests.DONE:
		text = TranslationServer.translate("Handed over: she paid you %s.")
		amounts = [int(q.get("paid", 0))]
	elif str(q.state) == Quests.FAILED:
		text = TranslationServer.translate("The month ended first. She has new requests now.")
	else:
		progress = gathered(save, items)
		if int(progress[0]) >= int(progress[1]):
			text = TranslationServer.translate("It's all in the backpack. Hand it to the scientist in Forway by %s, and she pays about %s.")
		else:
			text = TranslationServer.translate("Bring all of it at once to the scientist in Forway by %s. She pays about %s.")
		text = text % [VrakiDate.text(int(q.get("until", 0))), "%s"]
		amounts = [estimate(save, {"items": items})]
	return {"title": TranslationServer.translate("The scientist wants %s") % wants, "text": text, "amounts": amounts, "progress": progress, "icon": HudIcons.icon("science")}
