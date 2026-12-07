class_name Waters
## The water regions of Vraki and their Hash bands (issue #254), from the
## World Lore's water regions (data/waters.json): Hifuna's radiation leeched
## into the water, so a Hash fish is commonest in band 1 (Hifuna Lakes,
## Badwater) and rarest in band 5, and the Fost stone keeps Fost Run free of
## them. Each fishing spot in places.json names its water.

static var _data: Dictionary = {}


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


## The water a fishing spot is in, or {} when it isn't known.
static func water_at(place: String, kind: String) -> Dictionary:
	return entry(str(spot(place, kind).get("water", "")))


## The spot's Hash band, 1 (most) to 5 (rarest); 0 where no Hash fish lives
## (no_hash); -1 when the water isn't known. A spot's own "band" wins (the
## north end of Lukewarm Lake, by Fuhrair, is band 1).
static func band(place: String, kind: String) -> int:
	var s := spot(place, kind)
	var w := entry(str(s.get("water", "")))
	if w.is_empty():
		return -1
	if bool(w.get("no_hash", false)):
		return 0
	return int(s.get("band", w.get("band", 3)))


## How often a Hash fish bites there, times its usual bite: waters.json
## "bands"; 0 where none lives, 1 when the water isn't known.
static func hash_factor(place: String, kind: String) -> float:
	var b := band(place, kind)
	if b < 0:
		return 1.0
	if b == 0:
		return 0.0
	return float(data().get("bands", {}).get(str(b), {}).get("hash", 1.0))
