class_name Egua
extends RefCounted
## Sinoi's Egua (issue #279; game/data/eguas.json): a child or an adult Egua,
## bought at a market (the lore's price at Forway's and the kingdoms'
## stables, a bit more elsewhere). It cuts every trip's fare, adds saddlebag
## tabs to his backpack, makes trouble on the road less likely, gives road
## escapes a head start, and costs a pearl a night to keep. One at a time,
## in save.play.egua ({"kind": "child"} or {}).
##
##   Egua.kind(save)                  # "child", "adult" or ""
##   Egua.price_at("Cruro", day, "child")
##   Egua.buy(save, "child", place)   # "" when bought, else why not

const PATH := "res://data/eguas.json"

static var _data := {}


static func config() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {"kinds": []}
	return _data


static func kinds() -> Array:
	return config().get("kinds", [])


static func entry(kind_id: String) -> Dictionary:
	for k in kinds():
		if str(k.id) == kind_id:
			return k
	return {}


## The Egua he has: "child", "adult", or "" (none).
static func kind(save: Dictionary) -> String:
	var e: Variant = save.get("play", {}).get("egua", {})
	var k := str((e as Dictionary).get("kind", "")) if typeof(e) == TYPE_DICTIONARY else ""
	return k if not entry(k).is_empty() else ""


static func owns(save: Dictionary) -> bool:
	return kind(save) != ""


## The saddlebag tabs his Egua adds to the backpack (0 with none): one for
## a child, two for an adult (issue #307).
static func tabs(play: Dictionary) -> int:
	var e: Variant = play.get("egua", {})
	if typeof(e) != TYPE_DICTIONARY:
		return 0
	return int(entry(str((e as Dictionary).get("kind", ""))).get("tabs", 0))


## Those tabs as rows of the backpack's grid (a tab is Bags.tab_size().y rows).
static func rows(play: Dictionary) -> int:
	return tabs(play) * Bags.tab_size().y


## What every trip's fare is multiplied by (1 with no Egua).
static func fare_factor(save: Dictionary) -> float:
	return float(entry(kind(save)).get("fare", 1.0)) if owns(save) else 1.0


## Taken off the chance of an encounter at every circle.
static func encounter_cut(save: Dictionary) -> float:
	return float(config().get("encounter_cut", 0.05)) if owns(save) else 0.0


## Added to a land game's starting meter on the road.
static func escape_bonus(save: Dictionary) -> float:
	return float(config().get("escape", 0.1)) if owns(save) else 0.0


## Its picture (placeholder until the illustrator's).
static func icon(kind_id: String) -> Texture2D:
	return Gear.icon("egua_" + kind_id)


static func upkeep() -> int:
	return int(config().get("upkeep", 1))


static func is_stable(place: String) -> bool:
	return (config().get("stables", []) as Array).has(place)


## What `kind_id` costs at `place` on `day`: the lore's price at a stable,
## else a markup that changes by the day and the place.
static func price_at(place: String, day: int, kind_id: String) -> int:
	var base := int(entry(kind_id).get("pearls", 0))
	if is_stable(place):
		return base
	var m: Array = config().get("markup", [1.1, 1.4])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("egua|%s|%d|%s" % [place, day, kind_id])
	return roundi(base * rng.randf_range(float(m[0]), float(m[1])))


## What a market pays for his Egua (half the lore's price).
static func sell_price(save: Dictionary) -> int:
	return roundi(int(entry(kind(save)).get("pearls", 0)) * float(config().get("sell_back", 0.5)))


## The Eguas a market offers him: every kind but his own.
static func offers(save: Dictionary) -> Array:
	return kinds().filter(func(k): return str(k.id) != kind(save))


## Gives him an Egua of `kind_id` (bought, or found on the road): his
## backpack grows by its tabs.
static func give(save: Dictionary, kind_id: String) -> void:
	save.play["egua"] = {"kind": kind_id}
	var bag := Bags.backpack(save.play)   # sized with the new saddlebags
	save.play.backpack = bag.to_dict()


## A night's keep: a pearl while he has an Egua and a pearl to pay with.
static func nightly(save: Dictionary) -> int:
	if not owns(save):
		return 0
	var cost := mini(upkeep(), int(save.get("pearls", 0)))
	save.pearls = int(save.get("pearls", 0)) - cost
	return cost
