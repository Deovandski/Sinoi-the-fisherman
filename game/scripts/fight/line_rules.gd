class_name LineRules
## The new fishing fight's numbers (data/line_fight.json; white paper chapter
## 18): what a fish and a set of gear are in it. The fight itself is
## scripts/fight/modes/line_fight.gd.
##
##   var fish := LineRules.fish(FishCatalog.entry("sanbi"))   # {"strength", "ways", "swim"}
##   var gear := LineRules.gear(Gear.entry("rod_medium_pearl"), "pearl", "", 3)
##   var mode := FightCatalog.create("line_fight", side, {"fish": fish, "gear": gear}, fish.strength / 100.0)

const PATH := "res://data/line_fight.json"

## The lines, in the order a rod learns them: up and down, left and right,
## and the two diagonals. y runs down.
const LINES := [Vector2(0, 1), Vector2(1, 0), Vector2(0.70710678, 0.70710678), Vector2(0.70710678, -0.70710678)]
## A legend isn't on a line: it swims any way, in open water.
const OPEN := 8

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_data = parsed
		else:
			push_error("LineRules: can't read %s" % PATH)
	return _data


static func _part(name: String) -> Dictionary:
	return data().get(name, {})


## A fight number for a fish of `k` (its strength, 0 to 1).
static func num(key: String, k := 0.0) -> float:
	return blend(_part("fight").get(key, 0.0), k)


## A number, or a pair blended by `k`.
static func blend(value: Variant, k: float) -> float:
	return lerpf(float(value[0]), float(value[1]), k) if value is Array else float(value)


# --- Fish -----------------------------------------------------------------------------

## What a fish (FishCatalog.entry()) is in the fight. A young one is weaker and
## a weight lighter already (FishCatalog.young()); a legend swims any way.
static func fish(e: Dictionary) -> Dictionary:
	var s := strength(e)
	return {
		"strength": s,
		"ways": _ways(e, s),
		"swim": swim(e),
	}


## How many lines it turns onto: as many as the lightest rod for it follows,
## but the very first fish only swim up and down ('plain').
static func _ways(e: Dictionary, s: float) -> int:
	if FishCatalog.is_legend(e):
		return OPEN
	var weight := Gear.fish_weight(e)
	if weight == "light" and s <= float(_part("gear").plain):
		return 1
	return int(_part("gear").ways.get(weight, 1))


## 1 to 100: the average of its sections' difficulties.
static func strength(e: Dictionary) -> float:
	if FishCatalog.is_legend(e):
		return minf(roundf(strength(FishCatalog.entry(str(e.id))) * num("legend")), 100.0)
	var sections: Array = e.get("sections", [])
	var sum := 0.0
	for s in sections:
		sum += (float(s.difficulty[0]) + float(s.difficulty[1])) / 2.0
	return clampf(roundf(100.0 * sum / maxi(sections.size(), 1)), 1.0, 100.0)


## How it moves: its own, or a Hash fish's plain fish's.
static func swim(e: Dictionary) -> String:
	return str(_part("fish").get(str(e.get("hash_of", e.get("id", ""))), "wanderer"))


# --- Gear -----------------------------------------------------------------------------

## What a rod (Gear.entry()), a reel's ball, a bobber's ball and his level are
## in the fight. "" is no reel (the starter's) or no bobber.
static func gear(rod: Dictionary, reel := "", bobber := "", level := 0) -> Dictionary:
	var g := _part("gear")
	return {
		"ways": int(g.ways.legend) if bool(rod.get("legend", false)) else int(g.ways.get(str(rod.get("weight", "light")), 1)),
		"hold": float(g.hold.get(str(rod.get("ball", "")), 0.0)),
		"brake": float(g.brake.get(reel, 0.0)),
		"spare": float(g.spare.get(reel, 0.0)),
		"bobber": float(g.bobber.get(bobber, 0.0)),
		"level": level,
	}


static func sets() -> Array:
	return data().get("sets", [])


## The gear of a Dev Mode set, with another rod if one is given.
static func set_gear(s: Dictionary, rod := {}) -> Dictionary:
	return gear(rod if not rod.is_empty() else Gear.entry(str(s.rod)), str(s.reel), str(s.bobber), int(s.level))


## How wide the bar is, out of a box of 120.
static func bar(g: Dictionary) -> float:
	var b := _part("bar")
	return float(b.base) + minf(float(b.level_most), floorf(int(g.get("level", 0)) / float(b.levels))) + float(g.get("bobber", 0.0))


## Whether a rod of `ways` follows a fish of `ways` everywhere it goes.
static func follows(gear_ways: int, fish_ways: int) -> bool:
	return gear_ways >= fish_ways


## The rod weight that follows LINES[line]: "light", "medium" or "heavy"; ""
## (-1, open water) is the legends' rod.
static func weight_for(line: int) -> String:
	if line >= 0:
		for weight: String in ["light", "medium", "heavy"]:
			if line < int(_part("gear").ways[weight]):
				return weight
	return ""


## Where a fish goes, in words.
static func ways_text(ways: int) -> String:
	match ways:
		1:
			return TranslationServer.translate("Up and down")
		2:
			return TranslationServer.translate("Up, down and sideways")
		3:
			return TranslationServer.translate("Sideways and a diagonal too")
		4:
			return TranslationServer.translate("Every line, diagonals too")
		_:
			return TranslationServer.translate("Any way, in open water")


## Whether the settings that are only about this fight are offered: while it's
## in Dev Mode only, to a game that has Dev Mode unlocked.
static func offered(save: Dictionary) -> bool:
	return not bool(FightCatalog.entry("line_fight").get("dev", false)) or DevMode.on(save)
