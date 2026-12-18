class_name Bait
extends RefCounted
## Bait that picks the fish (issue #938, data/bait.json; HusbandOutWorld Q&A
## P19): a fish bites what it eats, so each bait draws the fish one step up
## its food chain. One bait on the hook at a time (Crafting.effects:
## "bait" bites left, "bait_item" which); with it on, bites come sooner like
## the Cut Bait, and its fish bite `factor()` times as often, only where they
## can already bite (Trip.pick).
##
##   Bait.draws("junk_sabala_bait")          # ["sanbi", "magatum", ...]
##   Bait.factor("junk_sabala_bait", fish)   # 3.0 for a Sanbi, 1.0 for a Karkoi

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open("res://data/bait.json", FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = parsed
	return _data


static func rules() -> Dictionary:
	return data().get("rules", {})


## The fish `item` draws ([] for a bait that draws nothing, like the Cut Bait).
static func draws(item: String) -> Array:
	return (data().get("draws", {}) as Dictionary).get(item, [])


## Whether `item` is bait (junk.json 'use': 'bait').
static func is_bait(item: String) -> bool:
	return str(Junk.entry(item).get("use", "")) == "bait"


## A bait that draws certain fish (not the plain Cut Bait).
static func picks_fish(item: String) -> bool:
	return not draws(item).is_empty()


## How much more often `fish` (a fish.json entry, or a young, legend or Hash
## one of it) bites with `item` on the hook.
static func factor(item: String, fish: Dictionary) -> float:
	if item == "":
		return 1.0
	var list := draws(item)
	if list.is_empty():
		return 1.0
	var id := str(fish.get("id", ""))
	var base := str(fish.get("hash_of", fish.get("base", id)))
	if list.has(id) or list.has(base):
		return float(rules().get("factor", 3.0))
	return 1.0


## Bites a piece of bait lasts.
static func bites() -> int:
	return maxi(int(rules().get("bites", 3)), 1)


## The kinds of bait in the backpack: [{"item", "count"}], the plain bait
## first, then by name.
static func carried(bag: Backpack) -> Array:
	var counts := {}
	for p in bag.fish():
		var id := str(p.item)
		if is_bait(id):
			counts[id] = int(counts.get(id, 0)) + 1
	var out := []
	for id in counts:
		out.append({"item": id, "count": counts[id]})
	out.sort_custom(func(a, b):
		if picks_fish(a.item) != picks_fish(b.item):
			return not picks_fish(a.item)
		return tr_name(a.item) < tr_name(b.item))
	return out


static func tr_name(item: String) -> String:
	return TranslationServer.translate(str(Junk.entry(item).get("name", item)))


## How much junk comes up on a line set with `item` (1.0 without bait).
static func line_junk(item: String) -> float:
	if item == "" or not picks_fish(item):
		return 1.0
	return float(rules().get("line", {}).get("junk", 0.5))
