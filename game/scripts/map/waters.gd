class_name Waters
## The water regions of Vraki and their Hash bands (issue #254), from the
## World Lore's water regions (data/waters.json): Hifuna's radiation leeched
## into the water, so a Hash fish is commonest in band 1 (Hifuna Lakes,
## Badwater) and rarest in band 5, and the Fost stone keeps Fost Run free of
## them. Each fishing spot in places.json names its water.

static var _data: Dictionary = {}
static var _map: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open("res://data/waters.json", FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				_data = parsed
	return _data


## A water region by id ("S1"), or {}.
static func entry(id: String) -> Dictionary:
	for w in data().get("waters", []):
		if str(w.id) == id:
			return w
	return {}


## The fishing spot at `place` for water of `kind` (places.json), or {}.
static func spot(place: String, kind: String) -> Dictionary:
	for f in Travel.fishing(place):
		if str(f.get("kind", "")) == kind:
			return f
	return {}


## Every fishing spot at `place` for water of `kind`: more than one where a
## place has two of a kind (Flatland's Lukewarm Lake and Flatland Lakes, #993).
static func spots_of(place: String, kind: String) -> Array:
	return Travel.fishing(place).filter(func(f): return str(f.get("kind", "")) == kind)


## The water a fishing spot is in, or {} when it isn't known.
static func water_at(place: String, kind: String) -> Dictionary:
	return entry(str(spot(place, kind).get("water", "")))


## The spot's Hash band, 1 (most) to 5 (rarest); 0 where no Hash fish lives
## (no_hash); -1 when the water isn't known. A spot's own "band" wins (the
## north end of Lukewarm Lake, by Fuhrair, is band 1).
static func band(place: String, kind: String, water := "") -> int:
	var s := spot(place, kind) if water == "" else {"water": water}
	var w := entry(str(s.get("water", "")))
	if w.is_empty():
		return -1
	if bool(w.get("no_hash", false)):
		return 0
	return int(s.get("band", w.get("band", 3)))


## How often a Hash fish bites there, times its usual bite: waters.json
## "bands"; 0 where none lives, 1 when the water isn't known.
static func hash_factor(place: String, kind: String, water := "") -> float:
	var b := band(place, kind, water)
	if b < 0:
		return 1.0
	if b == 0:
		return 0.0
	return float(data().get("bands", {}).get(str(b), {}).get("hash", 1.0))


# --- Ocean zones (issue #432) --------------------------------------------------

## The sea zones Sinoi can sail to from `place`'s ocean spot, nearest steps
## first as places.json lists them: [{"water", "steps"}]. A spot without a
## list has one zone, its own water; no ocean, none.
static func zones(place: String) -> Array:
	var s := spot(place, "ocean")
	if s.is_empty():
		return []
	var out := []
	for z in s.get("zones", [{"water": s.get("water", "")}]):
		out.append({"water": str(z.get("water", "")), "steps": int(z.get("steps", 0))})
	return out


## How many steps out zone `water` is from `place` (0 if it isn't one of its).
static func zone_steps(place: String, water: String) -> int:
	for z in zones(place):
		if str(z.water) == water:
			return int(z.steps)
	return 0


## The zone he last picked at `place` (save.play.zones), or its first.
static func picked_zone(save: Dictionary, place: String) -> String:
	var list := zones(place)
	if list.is_empty():
		return ""
	var last := str(save.get("play", {}).get("zones", {}).get(place, ""))
	for z in list:
		if str(z.water) == last:
			return last
	return str(list[0].water)


static func pick_zone(save: Dictionary, place: String, water: String) -> void:
	var play: Dictionary = save.play
	if not play.has("zones"):
		play.zones = {}
	play.zones[place] = water


## How often a fish caught at `place` in water of `kind` (or ocean zone
## `water`) is the shiny version (waters.json "shiny": Fost Run, issue #360).
static func shiny_chance(place: String, kind: String, water := "") -> float:
	var s := spot(place, kind) if water == "" else {"water": water}
	return float(entry(str(s.get("water", ""))).get("shiny", 0.0))


static func rules() -> Dictionary:
	return data().get("zones", {})


## How often a fish bites in a water it is only also found in, fewer,
## sometimes (World Lore habitats 'also', issue #996): waters.json 'also',
## times its usual bite.
static func also_bite() -> float:
	return float(data().get("also", 1.0 / 3.0))


## What one step out costs: pearls on the boat fee, days at sea.
static func step_pearls() -> int:
	return int(rules().get("step", {}).get("pearls", 1))


static func step_days() -> int:
	return int(rules().get("step", {}).get("days", 1))


static func is_deep(water: String) -> bool:
	return bool(entry(water).get("deep", false))


## The fish that lean to `water` (bite more there).
static func leans(water: String) -> Array:
	return entry(water).get("lean", [])


## How much more (or less) often `fish` bites in zone `water`, times its
## usual bite: The Deep by its weight, and its lean (a Hash fish leans the
## way its plain fish does). 1 anywhere else.
static func zone_bite(water: String, fish: Dictionary) -> float:
	if water == "":
		return 1.0
	var k := 1.0
	if is_deep(water):
		k *= float(rules().get("deep", {}).get("bite", {}).get(str(fish.get("weight", "medium")), 1.0))
	var id := str(fish.get("hash_of", fish.get("id", "")))
	if leans(water).has(id):
		k *= float(rules().get("lean", 2.0))
	return k


## How much farther up the size roll goes in zone `water` (The Deep).
static func size_push(water: String) -> float:
	return float(rules().get("deep", {}).get("size_push", 0.0)) if is_deep(water) else 0.0


## The water's name, untranslated ("" when not known).
static func name_of(id: String) -> String:
	return str(entry(id).get("name", ""))


## A sea zone's shapes, colour, label point and lore line (water_map.json,
## generated by tools/water_zones.py), or {}.
static func zone_map(id: String) -> Dictionary:
	if _map.is_empty():
		var f := FileAccess.open("res://data/water_map.json", FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				for z in parsed.get("zones", []):
					_map[str(z.id)] = z
	return _map.get(id, {})
