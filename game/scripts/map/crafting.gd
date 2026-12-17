class_name Crafting
extends RefCounted
## Crafting (issue #351; data/crafting.json). Sinoi makes something out of
## the junk he fishes up, where he stops for a while: the inn, a city (home
## in Sanbi), a fire on the road, and on a boat (Deovandski: "while
## traveling, home (inn, campfire, home, in a city, or on boat travelling) so
## not from backpack"). A craft takes an energy bar and a timehunk, and its
## craft game decides it: made well it's worth more, failed and the materials
## are lost (Deovandski: "lose them").
##
##   Crafting.notice(save, bag)                 # he has held what's in the bag
##   Crafting.known(save)                       # the recipes he can see
##   Crafting.can_make(save, bag, recipe)       # he holds it all and has energy
##   var spent := Crafting.start(save, bag, recipe)   # materials and energy go
##   var made := Crafting.finish(save, bag, recipe, won, share_left)

const PATH := "res://data/crafting.json"

static var _data := {}


static func config() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		if typeof(parsed) != TYPE_DICTIONARY:
			push_error("Crafting: can't read %s" % PATH)
			return {}
		_data = parsed
	return _data


static func rules() -> Dictionary:
	return config().get("rules", {})


static func recipes() -> Array:
	return config().get("recipes", [])


static func recipe(id: String) -> Dictionary:
	for r in recipes():
		if str(r.id) == id:
			return r
	return {}


## The craft games (a third family, next to fish games and land games).
static func games() -> Array:
	return config().get("games", [])


static func game(id: String) -> Dictionary:
	for g in games():
		if str(g.id) == id:
			return g
	return {}


## The energy bars (and timehunks) one craft takes.
static func bars() -> int:
	return maxi(int(rules().get("bars", 1)), 1)


# --- What he knows -----------------------------------------------------------------------

static func seen(save: Dictionary) -> Array:
	var play: Dictionary = save.get("play", {})
	if typeof(play.get("craft_seen")) != TYPE_ARRAY:
		play["craft_seen"] = []
	return play.craft_seen


## Remembers every material in `bag` he holds now (each recipe's "from").
## Returns whether a new recipe showed up.
static func notice(save: Dictionary, bag: Backpack) -> bool:
	var before := known(save).size()
	var list := seen(save)
	var wanted := {}
	for r in recipes():
		for id in (r.get("from", {}) as Dictionary):
			wanted[str(id)] = true
	for p in bag.fish():
		var id := str(p.item)
		if wanted.has(id) and not list.has(id):
			list.append(id)
	return known(save).size() > before


## The recipes he can see: he has held every one of its materials.
static func known(save: Dictionary) -> Array:
	var list := seen(save)
	return recipes().filter(func(r):
		for id in (r.get("from", {}) as Dictionary):
			if not list.has(str(id)):
				return false
		return true)


## How many of `item` the backpack holds.
static func held(bag: Backpack, item: String) -> int:
	return bag.fish().filter(func(p): return str(p.item) == item).size()


## Whether he holds everything `r` takes.
static func has_materials(bag: Backpack, r: Dictionary) -> bool:
	var from: Dictionary = r.get("from", {})
	for id in from:
		if held(bag, str(id)) < int(from[id]):
			return false
	return not from.is_empty()


## Whether he can make `r` now: the materials and the energy.
static func can_make(save: Dictionary, bag: Backpack, r: Dictionary) -> bool:
	return has_materials(bag, r) and int(save.get("play", {}).get("energy", 0)) >= bars()


# --- Making it ---------------------------------------------------------------------------

## The materials leave the backpack (the least worth first) and the energy
## and the time go, before the craft game: a failed craft loses them. Returns
## the Time Keeper's {"bars", "turned", "outcome"} ("outcome" is what a new
## day brought, Trip.dawn), or {} when he can't make it.
static func start(save: Dictionary, bag: Backpack, r: Dictionary) -> Dictionary:
	if not can_make(save, bag, r):
		return {}
	var from: Dictionary = r.get("from", {})
	for id in from:
		var pieces := bag.fish().filter(func(p): return str(p.item) == str(id))
		pieces.sort_custom(func(a, b): return int(a.get("data", {}).get("value", 0)) < int(b.get("data", {}).get("value", 0)))
		for i in int(from[id]):
			bag.remove(pieces[i])
	save.play.backpack = bag.to_dict()
	return TimeKeeper.play(save, TimeKeeper.timehunk_seconds() * bars())


## The quality a craft gets (0 Normal .. 3 Prime) from the share of its
## clock still left when the meter filled.
static func quality_for(share_left: float) -> int:
	var steps: Array = rules().get("quality", [0.5, 0.3, 0.15])
	for i in steps.size():
		if share_left >= float(steps[i]):
			return steps.size() - i
	return 0


static func quality_name(q: int) -> String:
	var names: Array = FishCatalog.rewards().get("quality_names", ["Normal", "Fine", "Great", "Prime"])
	return str(names[clampi(q, 0, names.size() - 1)])


## What a made item is worth at quality `q`: its "pearls" range, the bottom
## at Normal, the top at Prime.
static func worth(item: String, q: int) -> int:
	var p: Array = Junk.entry(item).get("pearls", [0, 0])
	var top := maxf(float(FishCatalog.rewards().get("quality_names", [0, 0, 0, 0]).size() - 1), 1.0)
	return roundi(lerpf(float(p[0]), float(p[1]), clampf(q / top, 0.0, 1.0)))


## After the craft game: made (`won`) it goes in the backpack; failed,
## nothing (the materials are already gone). Returns {"won", "quality",
## "item" (or ""), "value", "packed"}.
static func finish(save: Dictionary, bag: Backpack, r: Dictionary, won: bool, share_left: float) -> Dictionary:
	var out := {"won": won, "quality": 0, "item": "", "value": 0, "packed": true}
	if not won:
		return out
	var q := quality_for(share_left)
	out.quality = q
	# Achievements (issue #513): a craft, a Prime one, and the recipes made.
	Achievements.count(save, "crafts")
	if q >= 3:
		Achievements.count(save, "prime_crafts")
	Achievements.add_to_set(save, "recipes", str(r.get("id", "")))
	var item := str(r.get("makes", ""))
	if item != "":
		var value := worth(item, q)
		var data := Junk.catch_data(Junk.entry(item), value, str(save.get("location", "")))
		data["quality"] = q
		data["crafted"] = true
		var piece := bag.add_to_hand(item, 0, data)
		var cell := bag.first_fit(piece)
		if cell.x >= 0:
			bag.place(piece, cell)
		out.item = item
		out.value = value
		out.packed = cell.x >= 0
		save.play.backpack = bag.to_dict()
	return out


# --- What a craft leaves on the line -----------------------------------------------------

static func effects(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.get("play", {})
	if typeof(play.get("crafted")) != TYPE_DICTIONARY:
		play["crafted"] = {}
	return play.crafted


## Cut bait on the hook: how many bites still come sooner.
static func bait_left(save: Dictionary) -> int:
	return int(effects(save).get("bait", 0))


## A cast with cut bait on: the wait's share (1.0 without), and one bait used.
static func use_bait(save: Dictionary) -> float:
	var left := bait_left(save)
	if left <= 0:
		return 1.0
	effects(save)["bait"] = left - 1
	return clampf(float(rules().get("bait", {}).get("wait", 0.5)), 0.05, 1.0)


## Rakuja gel on the reel: snow doesn't make fights harder.
static func has_gel(save: Dictionary) -> bool:
	return bool(effects(save).get("gel", false))


## The Night-Sight Gel on (issue #755): night bites come a little sooner.
static func has_night_gel(save: Dictionary) -> bool:
	return bool(effects(save).get("night", false))


## A night cast's wait, as a share of the usual (1.0 by day or without the gel).
static func night_wait(save: Dictionary, night: bool) -> float:
	if not night or not has_night_gel(save):
		return 1.0
	return clampf(float(rules().get("night", {}).get("wait", 0.8)), 0.05, 1.0)


## What the weather adds to a fight, with the gel on (snow adds nothing).
static func weather_difficulty(save: Dictionary, weather: String) -> float:
	if weather == "snow" and has_gel(save):
		return minf(Weather.difficulty(weather), 0.0)
	return Weather.difficulty(weather)


## On a trip, what he carries goes to use by itself (issue #508): a Cut
## Bait onto the hook when none is on it, a Rakuja Gel onto the reel when it
## snows and none is on it, a Night-Sight Gel when it's night and none is on
## (issue #755). Each takes one from the backpack (the least worth first).
## Returns the items used ("junk_cut_bait", "junk_rakuja_gel", "junk_night_sight_gel").
static func use_carried(save: Dictionary, bag: Backpack, weather: String, night := false) -> Array:
	var used := []
	for p in bag.fish():
		var id := str(p.item)
		match str(Junk.entry(id).get("use", "")):
			"bait":
				if bait_left(save) <= 0 and not used.has(id):
					_take_one(bag, id)
					effects(save)["bait"] = int(rules().get("bait", {}).get("bites", 3))
					used.append(id)
			"gel":
				if weather == "snow" and not has_gel(save) and not used.has(id):
					_take_one(bag, id)
					effects(save)["gel"] = true
					used.append(id)
					Achievements.count(save, "gel_used")   # Cold Hands (issue #513)
			"night":
				if night and not has_night_gel(save) and not used.has(id):
					_take_one(bag, id)
					effects(save)["night"] = true
					used.append(id)
	if not used.is_empty():
		save.play.backpack = bag.to_dict()
	return used


static func _take_one(bag: Backpack, item: String) -> void:
	var pieces := bag.fish().filter(func(p): return str(p.item) == item)
	pieces.sort_custom(func(a, b): return int(a.get("data", {}).get("value", 0)) < int(b.get("data", {}).get("value", 0)))
	bag.remove(pieces[0])


## A fishing trip is over: the gels have worn off.
static func trip_over(save: Dictionary) -> void:
	if typeof(save.get("play", {}).get("crafted")) == TYPE_DICTIONARY:
		save.play.crafted.erase("gel")
		save.play.crafted.erase("night")
