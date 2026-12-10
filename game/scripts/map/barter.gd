class_name Barter
extends RefCounted
## Cruro barter (issue #206, game/data/barter.json): Cruro has no market;
## a Cruro there writes a few offers in his journal each game day. Each wants
## some of one fish (any quality) and gives one thing worth a bit more:
## another fish, a White Roundie trinket or a Cruro treasure. A Hash fish
## counts for less ("Not every Cruro wants to eat it"), and a shiny one even
## less (issue #360: "Cruro dislike the shiny fish, preferring hash"). Each offer can be
## taken once a day. Treasures are kept with the trinkets (play.trinkets) and
## markets buy them.
##
##   for offer in Barter.offers(save, "Cruro"): ...
##   var done := Barter.take(save, bag, offer)   # {"ok", "gave": [pieces], "got": {...}}

const PATH := "res://data/barter.json"

static var _config := {}


static func config() -> Dictionary:
	if _config.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
		_config = d if typeof(d) == TYPE_DICTIONARY else {"places": []}
	return _config


## True if a Cruro barters at `place`.
static func at(place: String) -> bool:
	return (config().get("places", []) as Array).has(place)


static func treasures() -> Array:
	return config().get("treasures", [])


static func treasure(id: String) -> Dictionary:
	for t in treasures():
		if str(t.id) == id:
			return t
	return {}


## The plain fish a Cruro asks for or gives (no Hash fish).
static func plain_fish() -> Array:
	return FishCatalog.entries().filter(func(f): return not f.has("hash_of"))


## A fish's usual worth: the middle of its pearls range.
static func worth(fish: String) -> float:
	var p: Array = FishCatalog.entry(fish).get("pearls", [1, 1])
	return (float(p[0]) + float(p[1])) / 2.0


## Today's offers at `place`: [{"n", "key", "want", "count", "kind" (fish,
## trinket, treasure), "give", "quality" (for fish), "done"}]. The same all day.
static func offers(save: Dictionary, place: String) -> Array:
	if not at(place):
		return []
	var day := int(save.get("play", {}).get("day", 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("barter|%d|%s" % [day, place])
	var c := config()
	var counts: Array = c.get("want_count", [1, 3])
	var weights: Dictionary = c.get("gives", {"fish": 1})
	var plain := plain_fish()
	var done: Array = save.get("play", {}).get("barter_done", [])
	var out := []
	var used := {}
	for n in int(c.get("offers_per_day", 3)):
		var want: Dictionary = plain[rng.randi() % plain.size()]
		# A different fish for each offer, when there are enough.
		var tries := 0
		while used.has(str(want.id)) and tries < 8 and plain.size() > 1:
			want = plain[rng.randi() % plain.size()]
			tries += 1
		used[str(want.id)] = true
		var count := rng.randi_range(int(counts[0]), int(counts[1]))
		# Dear fish come one at a time.
		if worth(str(want.id)) >= 20.0:
			count = 1
		var target := worth(str(want.id)) * count * float(c.get("generosity", 1.25))
		var kind := _pick(weights, rng)
		var offer := {"n": n, "want": str(want.id), "count": count, "kind": kind}
		match kind:
			"fish":
				var other := plain.filter(func(f): return str(f.id) != str(want.id))
				other.sort_custom(func(a, b): return absf(worth(str(a.id)) - target) < absf(worth(str(b.id)) - target))
				var pick: Dictionary = other[rng.randi() % mini(2, other.size())]
				offer["give"] = str(pick.id)
				offer["quality"] = clampi(roundi(target / maxf(worth(str(pick.id)), 1.0)) - 1, 0, 3)
			"trinket", "treasure":
				var items: Array = (Roundies.trinkets() if kind == "trinket" else treasures()).duplicate()
				items.sort_custom(func(a, b): return absf(float(a.pearls) - target) < absf(float(b.pearls) - target))
				offer["give"] = str(items[rng.randi() % mini(2, items.size())].id)
		offer["key"] = "%d|%s|%d" % [day, place, n]
		offer["done"] = done.has(offer.key)
		out.append(offer)
	return out


static func _pick(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k in weights:
		total += float(weights[k])
	var roll := rng.randf() * total
	for k in weights:
		roll -= float(weights[k])
		if roll < 0.0:
			return str(k)
	return str(weights.keys()[0])


## How much of the fish `offer` wants Sinoi has: a plain one counts 1, a Hash
## one hash_counts, a shiny one shiny_counts (less: Cruros dislike them).
static func have(bag: Backpack, offer: Dictionary) -> float:
	var total := 0.0
	for p in _payers(bag, offer):
		total += _counts_as(p)
	return total


static func can_take(bag: Backpack, offer: Dictionary) -> bool:
	return not bool(offer.get("done", false)) and have(bag, offer) + 0.001 >= float(offer.count)


## Trades: takes the fish (plain ones first, the least valuable first), and
## gives the offer's thing (a fish goes to the backpack's hand). Marks it done
## for today. Returns {"ok", "gave": [items], "got": "fish|trinket|treasure id"}.
static func take(save: Dictionary, bag: Backpack, offer: Dictionary) -> Dictionary:
	if not can_take(bag, offer):
		return {"ok": false}
	var payers := _payers(bag, offer)
	payers.sort_custom(func(a, b):
		var ha := _counts_as(a) < 1.0
		var hb := _counts_as(b) < 1.0
		if ha != hb:
			return not ha
		return int(a.get("data", {}).get("value", 0)) < int(b.get("data", {}).get("value", 0)))
	var paid := 0.0
	var gave := []
	for p in payers:
		if paid + 0.001 >= float(offer.count):
			break
		paid += _counts_as(p)
		gave.append(str(p.get("data", {}).get("fish", p.item)))
		bag.remove(p)
	var give := str(offer.give)
	match str(offer.kind):
		"fish":
			bag.add_to_hand(give, 0, traded_fish(give, int(offer.get("quality", 0)), str(save.get("location", ""))))
		_:
			var mine: Dictionary = save.play.get("trinkets", {})
			mine[give] = int(mine.get(give, 0)) + 1
			save.play["trinkets"] = mine
	var done: Array = save.play.get("barter_done", [])
	done.append(str(offer.key))
	save.play["barter_done"] = done
	save.play.backpack = bag.to_dict()
	Achievements.count(save, "barters")
	return {"ok": true, "gave": gave, "got": give}


## A fish from a trade, as a catch's data in the backpack.
static func traded_fish(fish: String, quality: int, place: String) -> Dictionary:
	var e := FishCatalog.entry(fish)
	var p: Array = e.get("pearls", [1, 1])
	var s: Array = e.get("size_cm", [10, 20])
	var t := 0.35 + 0.15 * quality
	return {"fish": fish, "quality": quality, "size_cm": snappedf(lerpf(float(s[0]), float(s[1]), t), 0.1),
		"value": roundi(lerpf(float(p[0]), float(p[1]), t)), "night": false, "place": place, "caught_at": "", "traded": true}


static func _payers(bag: Backpack, offer: Dictionary) -> Array:
	var want := str(offer.want)
	return bag.fish().filter(func(p):
		var fish := str(p.get("data", {}).get("fish", p.item))
		return fish == want or str(FishCatalog.entry(fish).get("hash_of", "")) == want)


static func _counts_as(piece: Dictionary) -> float:
	var fish := str(piece.get("data", {}).get("fish", piece.item))
	var n := float(config().get("hash_counts", 0.5)) if FishCatalog.entry(fish).has("hash_of") else 1.0
	if bool(piece.get("data", {}).get("shiny", false)):   # Cruros dislike shiny fish, preferring Hash (issue #360)
		n = float(config().get("shiny_counts", 0.25))
	if bool(piece.get("data", {}).get("young", false)):   # a young fish counts half (issue #45)
		n *= float(FishCatalog.rules().get("young", {}).get("scale", 0.5))
	return n
