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
	# His hearts with this Cruro (issue #959): each asks less, gives more and
	# counts a Hash, shiny or young fish closer to a whole one.
	var h := hearts(save, place)
	var hc: Dictionary = c.get("hearts", {})
	var generosity := float(c.get("generosity", 1.25)) + float(hc.get("better", 0.06)) * h
	var asks := clampf(1.0 - float(hc.get("asks_less", 0.05)) * h, 0.1, 1.0)
	var lenient := clampf(float(hc.get("lenient", 0.06)) * h, 0.0, 1.0)
	var junk_wants := wants_junk()
	var out := []
	var used := {}
	for n in int(c.get("offers_per_day", 3)):
		# Some offers want junk a Cruro likes (issue #958): ink, feathers,
		# books to write in, shiny things.
		var wants_junk_now := not junk_wants.is_empty() and rng.randf() < float(c.get("junk_share", 0.0))
		var want_id := ""
		if wants_junk_now:
			want_id = str(junk_wants[rng.randi() % junk_wants.size()])
		else:
			var want: Dictionary = plain[rng.randi() % plain.size()]
			# A different fish for each offer, when there are enough.
			var tries := 0
			while used.has(str(want.id)) and tries < 8 and plain.size() > 1:
				want = plain[rng.randi() % plain.size()]
				tries += 1
			want_id = str(want.id)
		used[want_id] = true
		var count := rng.randi_range(int(counts[0]), int(counts[1]))
		var each := junk_worth(want_id) if wants_junk_now else worth(want_id)
		# Dear things come one at a time.
		if each >= 20.0:
			count = 1
		var target := each * count * generosity
		var kind := _pick(weights, rng)
		var offer := {"n": n, "want": want_id, "count": count, "kind": kind, "lenient": lenient}
		if wants_junk_now:
			offer["want_kind"] = "junk"
		match kind:
			"fish":
				var other := plain.filter(func(f): return str(f.id) != want_id)
				other.sort_custom(func(a, b): return absf(worth(str(a.id)) - target) < absf(worth(str(b.id)) - target))
				var pick: Dictionary = other[rng.randi() % mini(2, other.size())]
				offer["give"] = str(pick.id)
				offer["quality"] = clampi(roundi(target / maxf(worth(str(pick.id)), 1.0)) - 1, 0, 3)
			"gear":
				# Gear (issue #958): what he gives is dear, so he asks enough
				# to cover a share of its price, at most max_count.
				var g: Dictionary = c.get("gear", {})
				var max_count := int(g.get("max_count", 6))
				var share := float(g.get("share", 0.6))
				var fits := gear_offered().filter(func(e): return ceili(float(e.pearls) * share / maxf(each * generosity, 0.1)) <= max_count)
				if fits.is_empty():
					offer.kind = "treasure"
					offer["give"] = _near(treasures(), target, rng)
				else:
					# The dearest two that fit: more hearts, better gear.
					fits.sort_custom(func(a, b): return int(a.pearls) > int(b.pearls))
					var pick: Dictionary = fits[rng.randi() % mini(2, fits.size())]
					offer["give"] = str(pick.id)
					offer.count = maxi(1, ceili(float(pick.pearls) * share / maxf(each * generosity, 0.1)))
			"trinket", "treasure":
				offer["give"] = _near(Roundies.trinkets() if kind == "trinket" else treasures(), target, rng)
		# More hearts, he asks less (never under one).
		offer.count = maxi(1, roundi(float(offer.count) * asks))
		offer["worth"] = target
		offer["key"] = "%d|%s|%d" % [day, place, n]
		offer["done"] = done.has(offer.key)
		out.append(offer)
	return out


## The item (trinket or treasure) of `items` nearest `target` in worth, one
## of the two nearest.
static func _near(items_in: Array, target: float, rng: RandomNumberGenerator) -> String:
	var items := items_in.duplicate()
	items.sort_custom(func(a, b): return absf(float(a.pearls) - target) < absf(float(b.pearls) - target))
	return str(items[rng.randi() % mini(2, items.size())].id)


## The junk a Cruro wants (issue #958), A to Z.
static func wants_junk() -> Array:
	var ids: Array = (config().get("wants_junk", {}) as Dictionary).keys().filter(func(id): return not Junk.entry(str(id)).is_empty())
	ids.sort()
	return ids


## What a piece of junk is worth to a Cruro.
static func junk_worth(id: String) -> float:
	return float((config().get("wants_junk", {}) as Dictionary).get(id, 1.0))


## The gear a Cruro may give (issue #958): rods, reels and tackle, no legend
## rod and nothing only one market sells.
static func gear_offered() -> Array:
	return (Gear.rods() + Gear.reels() + Gear.tackle()).filter(func(e):
		return int(e.get("pearls", 0)) > 0 and not bool(e.get("legend", false)) and (e.get("sold_at", []) as Array).is_empty())


# --- Hearts (issue #959) ---------------------------------------------------

static func max_hearts() -> int:
	return int(config().get("hearts", {}).get("max", 10))


static func points(save: Dictionary, place: String) -> int:
	return int((save.get("play", {}).get("cruro_hearts", {}) as Dictionary).get(place, 0))


## Hearts with `place`'s Cruro, 0..max_hearts().
static func hearts(save: Dictionary, place: String) -> int:
	return mini(points(save, place) / maxi(int(config().get("hearts", {}).get("per_heart", 100)), 1), max_hearts())


## A trade worth `worth` pearls: points with the Cruro. Returns the hearts it filled.
static func add_trade(save: Dictionary, place: String, worth: float) -> int:
	var before := hearts(save, place)
	var span: Array = config().get("hearts", {}).get("points", [10, 40])
	var table: Dictionary = save.play.get("cruro_hearts", {})
	table[place] = points(save, place) + clampi(roundi(worth), int(span[0]), int(span[1]))
	save.play["cruro_hearts"] = table
	return hearts(save, place) - before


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
		total += _counts_as(p, float(offer.get("lenient", 0.0)))
	return total


static func can_take(bag: Backpack, offer: Dictionary) -> bool:
	return not bool(offer.get("done", false)) and not owns_gear(bag, offer) and have(bag, offer) + 0.001 >= float(offer.count)


## True when the offer gives gear Sinoi already carries.
static func owns_gear(bag: Backpack, offer: Dictionary) -> bool:
	return str(offer.get("kind", "")) == "gear" and bag.pieces.any(func(p): return str(p.item) == str(offer.get("give", "")))


## Trades: takes the fish (plain ones first, the least valuable first), and
## gives the offer's thing (a fish goes to the backpack's hand). Marks it done
## for today. Returns {"ok", "gave": [items], "got": "fish|trinket|treasure id"}.
static func take(save: Dictionary, bag: Backpack, offer: Dictionary) -> Dictionary:
	if not can_take(bag, offer):
		return {"ok": false}
	var give := str(offer.give)
	# Gear has to fit once the fish are paid (issue #958): tried on a copy
	# first, so a trade that won't fit takes nothing.
	if str(offer.kind) == "gear":
		var copy := Backpack.from_dict(bag.to_dict(), bag.size)
		_pay(copy, offer)
		if not Gear.place_in(copy, give):
			return {"ok": false, "why": "room"}
	var gave := _pay(bag, offer)
	match str(offer.kind):
		"fish":
			bag.add_to_hand(give, 0, traded_fish(give, int(offer.get("quality", 0)), str(save.get("location", ""))))
		"gear":
			Gear.place_in(bag, give)
			Wear.fresh(save, give)
		_:
			var mine: Dictionary = save.play.get("trinkets", {})
			mine[give] = int(mine.get(give, 0)) + 1
			save.play["trinkets"] = mine
	var done: Array = save.play.get("barter_done", [])
	done.append(str(offer.key))
	save.play["barter_done"] = done
	save.play.backpack = bag.to_dict()
	Achievements.count(save, "barters")
	var filled := add_trade(save, str(save.get("location", "")), float(offer.get("worth", 0.0)))
	return {"ok": true, "gave": gave, "got": give, "hearts": filled}


## Takes what `offer` wants out of `bag` (plain fish first, then the least
## valuable) and returns what went.
static func _pay(bag: Backpack, offer: Dictionary) -> Array:
	var payers := _payers(bag, offer)
	var lenient := float(offer.get("lenient", 0.0))
	payers.sort_custom(func(a, b):
		var ha := _counts_as(a, lenient) < 1.0
		var hb := _counts_as(b, lenient) < 1.0
		if ha != hb:
			return not ha
		return int(a.get("data", {}).get("value", 0)) < int(b.get("data", {}).get("value", 0)))
	var paid := 0.0
	var gave := []
	for p in payers:
		if paid + 0.001 >= float(offer.count):
			break
		paid += _counts_as(p, lenient)
		gave.append(str(p.get("data", {}).get("fish", p.item)))
		bag.remove(p)
	return gave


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
	if str(offer.get("want_kind", "")) == "junk":   # issue #958
		return bag.pieces.filter(func(p): return str(p.item) == want)
	return bag.fish().filter(func(p):
		var fish := str(p.get("data", {}).get("fish", p.item))
		return fish == want or str(FishCatalog.entry(fish).get("hash_of", "")) == want)


## What one piece counts for. `lenient` (0..1, from his hearts, issue #959)
## moves a Hash, shiny or young fish that share of the way to a whole one.
static func _counts_as(piece: Dictionary, lenient := 0.0) -> float:
	if Junk.is_junk(str(piece.item)):
		return 1.0
	var fish := str(piece.get("data", {}).get("fish", piece.item))
	var n := float(config().get("hash_counts", 0.5)) if FishCatalog.entry(fish).has("hash_of") else 1.0
	if bool(piece.get("data", {}).get("shiny", false)):   # Cruros dislike shiny fish, preferring Hash (issue #360)
		n = float(config().get("shiny_counts", 0.25))
	if bool(piece.get("data", {}).get("young", false)):   # a young fish counts half (issue #45)
		n *= float(FishCatalog.rules().get("young", {}).get("scale", 0.5))
	return lerpf(n, 1.0, clampf(lenient, 0.0, 1.0))
