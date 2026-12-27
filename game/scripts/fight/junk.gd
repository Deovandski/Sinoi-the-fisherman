class_name Junk
extends RefCounted
## Junk and treasure on the line (issue #349; data/junk.json). Every item
## comes from the World Lore (Natural and Crafted Resources › Junk &
## Treasure). Sometimes a bite isn't a fish: it's still a short, easy fight,
## and Sinoi only finds out what it was once it's landed. An item is a
## backpack piece like a fish ("junk_old_boot"), so FishCatalog.entry() finds
## it (its name, lore, shape and art), but it's never a fish: no journal, no
## XP, never grilled, bartered or given away.
##
##   var junk := Junk.roll("ocean", "Sanbi", "summer", rng)    # {} when it's a fish
##   var worth := Junk.worth(junk, rng)
##   Junk.price(data, "Forway")                                 # a spent stone sells for more there

const PATH := "res://data/junk.json"
const PREFIX := "junk_"
const TOY_PREFIX := "junk_toy_"   # Itanema's gifts, carried (issue #729)

static var _data := {}


static func config() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
		if _data.has("items"):
			(_data.items as Array).append_array(_toys())
	return _data


## Itanema's gifts as backpack pieces he can carry home (issue #729): one
## item each, "junk_toy_<gift>", kind "toy", made from itanema.json (the
## one source of their names and lines). Never on the line, never sold.
static func _toys() -> Array:
	var out := []
	var f := FileAccess.open("res://data/itanema.json", FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
	if not d is Dictionary:
		return out
	for g in (d as Dictionary).get("gifts", []):
		var doll := str(g.id).begins_with("doll_")
		out.append({"id": TOY_PREFIX + str(g.id), "kind": "toy", "gift": str(g.id), "name": str(g.name), "lore": str(g.about),
			"pearls": [0, 0], "market": false, "shape": ["X", "X"] if doll else ["XX"], "weight": 0})
	return out


static func rules() -> Dictionary:
	return config().get("rules", {})


static func items() -> Array:
	return config().get("items", [])


static func is_junk(id: String) -> bool:
	return id.begins_with(PREFIX) and not entry(id).is_empty()


static func is_treasure(id: String) -> bool:
	return str(entry(id).get("kind", "")) == "treasure"


static func entry(id: String) -> Dictionary:
	for e in items():
		if str(e.id) == id:
			return e
	return {}


## How likely a bite is junk: the spot's own "junk" (End Lake), else the
## kind of water's, times `factor` (a net brings up more).
static func chance(kind: String, spot := {}, factor := 1.0) -> float:
	var base := float(spot.get("junk", rules().get("chance", {}).get(kind, 0.0)))
	return clampf(base * factor, 0.0, 1.0)


## Something that bit, if it's junk or treasure: an item (with a fight of
## one easy section) or {} when it's a fish. `spot` is spots.json's entry
## for where he fishes; `factor` is the net's (issue #349).
static func roll(kind: String, place: String, season: String, rng: RandomNumberGenerator, spot := {}, factor := 1.0, band := -1) -> Dictionary:
	if rng.randf() >= chance(kind, spot, factor):
		return {}
	# On Hash water, a share of it is a Hash find (issue #721): by the water's band.
	if rng.randf() < hash_share(band):
		var found := pick_item("hash", kind, place, season, rng)
		if not found.is_empty():
			return as_catch(found, rng)
	var treasure := rng.randf() < float(spot.get("treasure", rules().get("treasure", 0.1)))
	var pick := pick_item("treasure" if treasure else "junk", kind, place, season, rng)
	if pick.is_empty():
		pick = pick_item("junk", kind, place, season, rng)
	return as_catch(pick, rng) if not pick.is_empty() else {}


## How much of what isn't a fish is a Hash find on water of Hash `band`
## (issue #721): junk.json › rules › hash › share; none in band 4 or off Hash water.
static func hash_share(band: int) -> float:
	return float((rules().get("hash", {}).get("share", {}) as Dictionary).get(str(band), 0.0))


## An item of `item_kind` ("junk" or "treasure"; "hash": any Hash find) for
## this water, place and season, by weight. Hash finds come up only as "hash".
static func pick_item(item_kind: String, kind: String, place: String, season: String, rng: RandomNumberGenerator) -> Dictionary:
	var pool := []
	var total := 0.0
	for e in items():
		var hash_find := bool(e.get("hash", false))
		if (item_kind == "hash") != hash_find or (not hash_find and str(e.get("kind", "junk")) != item_kind):
			continue
		var waters: Array = e.get("waters", [])
		var places: Array = e.get("places", [])
		if (not waters.is_empty() and not waters.has(kind)) or (not places.is_empty() and not places.has(place)):
			continue
		var w := float(e.get("weight", 1.0)) * float(e.get("seasons", {}).get(season, 1.0))
		if w > 0.0:
			pool.append([e, w])
			total += w
	if total <= 0.0:
		return {}
	var r := rng.randf() * total
	for p in pool:
		r -= float(p[1])
		if r < 0.0:
			return p[0]
	return pool[-1][0]


## The item as something on the line: light, one easy section (Deovandski:
## "one easy section, so it's still the game and you don't know it's junk
## until it's landed").
static func as_catch(e: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var c := e.duplicate(true)
	var fight: Dictionary = rules().get("fight", {})
	var modes: Array = fight.get("modes", ["slide_guide"])
	c["junk"] = true
	c["weight"] = "light"
	c["sections"] = [{"mode": str(modes[rng.randi() % modes.size()]), "difficulty": fight.get("difficulty", [0.05, 0.15])}]
	return c


## What a landed item is worth, rolled once.
static func worth(e: Dictionary, rng: RandomNumberGenerator) -> int:
	var p: Array = e.get("pearls", [0, 0])
	return rng.randi_range(int(p[0]), int(p[1]))


## A market's factor for an item: Forway pays more for spent nari stones.
static func factor(place: String, id: String) -> float:
	for rule in ["stone_buyers", "meal_buyers"]:   # meal: Gandew and Tolerideme farm with it (issue #745)
		var buyers: Dictionary = rules().get(rule, {})
		if id == str(buyers.get("item", "")) and (buyers.get("places", []) as Array).has(place):
			return float(buyers.get("factor", 1.0))
	# A fish part some places pay more for (Sanbi Scales and Magatum Belly at Sanbi).
	return float((entry(id).get("markets", {}) as Dictionary).get(place, 1.0))


## What `place`'s market sells to carry (issue #753, rules "shop": Sanbi
## Salt at Sanbi; bait, issue #938): [{"item", "pearls"}], by name.
static func shop_at(place: String) -> Array:
	var out := []
	var shop: Dictionary = rules().get("shop", {})
	for item in shop:
		var places: Array = shop[item].get("places", [])
		if places.has(place) or places.has("*"):   # "*": every market (Grubs, issue #938)
			out.append({"item": str(item), "pearls": int(shop[item].get("pearls", 1))})
	out.sort_custom(func(a, b): return str(TranslationServer.translate(str(entry(a.item).get("name", "")))) < str(TranslationServer.translate(str(entry(b.item).get("name", "")))))   # str(): StringNames don't sort by their letters
	return out


## Buys one `item` from `place`'s shop into the backpack. Returns {"ok",
## "reason": "pearls" | "room" | "shop" | ""}.
static func buy(save: Dictionary, bag: Backpack, item: String, place: String) -> Dictionary:
	var price := -1
	for s in shop_at(place):
		if str(s.item) == item:
			price = int(s.pearls)
	if price < 0:
		return {"ok": false, "reason": "shop"}
	if int(save.get("pearls", 0)) < price:
		return {"ok": false, "reason": "pearls"}
	var e := entry(item)
	var piece := bag.add_to_hand(item, 0, catch_data(e, int((e.get("pearls", [0, 0]) as Array)[0]), place))
	var cell := bag.first_fit(piece)
	if cell.x < 0:
		bag.remove(piece)
		return {"ok": false, "reason": "room"}
	bag.place(piece, cell)
	save.pearls = int(save.pearls) - price
	save.play.backpack = bag.to_dict()
	return {"ok": true, "reason": ""}


## Whether `place` buys Fish Meal in bulk (issue #745).
static func is_meal_buyer(place: String) -> bool:
	return (rules().get("meal_buyers", {}).get("places", []) as Array).has(place)


## A fish part, cut at the craft bench (issue #745).
static func is_part(id: String) -> bool:
	return str(entry(id).get("kind", "")) == "part"


static func is_stone_buyer(place: String) -> bool:
	return (rules().get("stone_buyers", {}).get("places", []) as Array).has(place)


## What a piece of junk (its data: "fish" the item, "value" its worth) sells
## for at `place` (0: worthless, nobody buys it).
static func price(catch_data: Dictionary, place: String, barter := 1.0) -> int:
	var id := str(catch_data.get("fish", ""))
	var value := float(catch_data.get("value", 0))
	if value <= 0.0:
		return 0
	return maxi(1, roundi(value * factor(place, id) * barter))


## The data a landed item keeps in the backpack.
static func catch_data(e: Dictionary, value: int, place: String) -> Dictionary:
	return {"fish": str(e.id), "junk": true, "value": value, "place": place,
		"caught_at": Time.get_datetime_string_from_system(true)}


# --- Cleaning up (junk bounties) -----------------------------------------------------

static func cleanup() -> Dictionary:
	return rules().get("cleanup", {})


## How many pieces of junk Forway still pays for at `place` today.
static func cleanup_left(save: Dictionary, place: String) -> int:
	var day := int(save.get("play", {}).get("day", 1))
	var done: Array = Loans.loans(save).get("bounties_done", [])
	var used := 0
	for k in done:
		if str(k).begins_with("%d|%s|junk|" % [day, place]):
			used += 1
	return maxi(int(cleanup().get("per_day", 3)) - used, 0)


## The junk in the backpack that Forway pays to clean up: not treasure, nor
## what he made (issue #351), nor what sells for far more ("cleanup": false).
static func pieces(bag: Backpack) -> Array:
	return bag.fish().filter(func(p): return is_junk(str(p.item)) and str(entry(str(p.item)).get("kind", "junk")) == "junk" and not bool(entry(str(p.item)).get("hash", false)) and bool(entry(str(p.item)).get("cleanup", true)))


## Whether any market buys this item ('market': false: only Forway's scientist, issue #721).
static func sold_at_markets(id: String) -> bool:
	return bool(entry(id).get("market", true))


# --- Hash pieces: proof for an embassy's Hash bounty (issue #721) ----------------------

static func is_proof(id: String) -> bool:
	return str(entry(id).get("kind", "")) == "hash_piece"


## The Hash pieces in the backpack.
static func proofs(bag: Backpack) -> Array:
	return bag.fish().filter(func(p): return is_proof(str(p.item)))


static func proof_pearls() -> int:
	return int(rules().get("hash", {}).get("proof_pearls", 15))


## How many Hash pieces `place`'s embassy still pays for today.
static func proof_left(save: Dictionary, place: String) -> int:
	var day := int(save.get("play", {}).get("day", 1))
	var used := 0
	for k in Loans.loans(save).get("bounties_done", []):
		if str(k).begins_with("%d|%s|proof|" % [day, place]):
			used += 1
	return maxi(int(rules().get("hash", {}).get("proof_per_day", 2)) - used, 0)


## Hands one Hash piece in as proof at `place`'s embassy. Returns what he kept
## (less Forway's share while he owes it), or -1.
static func hand_in_proof(save: Dictionary, bag: Backpack, place: String) -> int:
	var mine := proofs(bag)
	if proof_left(save, place) <= 0 or mine.is_empty():
		return -1
	bag.remove(mine[0])
	var split := Loans.garnish(save, proof_pearls())
	save.pearls = int(save.get("pearls", 0)) + int(split.kept)
	var day := int(save.play.get("day", 1))
	var done: Array = Loans.loans(save).get("bounties_done", [])
	done.append("%d|%s|proof|%d" % [day, place, done.size()])
	Loans.loans(save)["bounties_done"] = done
	return int(split.kept)


## Whether Sinoi made it (crafting.json, issue #351): it never bites.
static func is_crafted(id: String) -> bool:
	return str(entry(id).get("kind", "")) == "crafted"


## Hands one piece of junk in at `place`'s embassy: it leaves the backpack,
## the pay (less Forway's share while he owes it) goes in his purse. Returns
## what he kept, or -1 if it couldn't.
static func hand_in(save: Dictionary, bag: Backpack, place: String) -> int:
	if cleanup_left(save, place) <= 0:
		return -1
	var junk := pieces(bag)
	if junk.is_empty():
		return -1
	# The least worth first: what nobody buys.
	junk.sort_custom(func(a, b): return int(a.get("data", {}).get("value", 0)) < int(b.get("data", {}).get("value", 0)))
	bag.remove(junk[0])
	Achievements.count(save, "junk_handed")   # Clean Waters (issue #513)
	var split := Loans.garnish(save, int(cleanup().get("pearls", 2)))
	save.pearls = int(save.get("pearls", 0)) + int(split.kept)
	var day := int(save.play.get("day", 1))
	var done: Array = Loans.loans(save).get("bounties_done", [])
	done.append("%d|%s|junk|%d" % [day, place, done.size()])
	Loans.loans(save)["bounties_done"] = done
	return int(split.kept)
