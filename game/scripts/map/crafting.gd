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
			for o in options(r, str(id)):
				wanted[o] = true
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
			if not options(r, str(id)).any(func(o): return list.has(o)):
				return false
		return true)


## A material and what can stand in for it ("alt", issue #750: a Cocona
## shell for the vial), the material first.
static func options(r: Dictionary, id: String) -> Array:
	var out := [id]
	for o in (r.get("alt", {}) as Dictionary).get(id, []):
		out.append(str(o))
	return out


## How many of a recipe's material (or what stands in for it) he holds.
static func held_for(bag: Backpack, r: Dictionary, id: String) -> int:
	var n := 0
	for o in options(r, id):
		n += held(bag, o)
	return n


## How many of `item` the backpack holds.
static func held(bag: Backpack, item: String) -> int:
	return bag.fish().filter(func(p): return str(p.item) == item).size()


## Whether he holds everything `r` takes.
static func has_materials(bag: Backpack, r: Dictionary) -> bool:
	var from: Dictionary = r.get("from", {})
	for id in from:
		if held_for(bag, r, str(id)) < int(from[id]):
			return false
	return not from.is_empty()


## Whether he can make `r` now: the materials, the energy, and (issue #753)
## the place: `at` is where the bench is ("fire", "town", "deck"; "" anywhere).
static func can_make(save: Dictionary, bag: Backpack, r: Dictionary, at := "") -> bool:
	return has_materials(bag, r) and int(save.get("play", {}).get("energy", 0)) >= bars() and made_here(r, at)


## Whether `r` can be made at `at` (its "where"; "" means anywhere).
static func made_here(r: Dictionary, at: String) -> bool:
	var where: Array = r.get("where", [])
	return where.is_empty() or at == "" or where.has(at)


# --- Making it ---------------------------------------------------------------------------

## The materials leave the backpack (the least worth first) and the energy
## and the time go, before the craft game: a failed craft loses them. Returns
## the Time Keeper's {"bars", "turned", "outcome"} ("outcome" is what a new
## day brought, Trip.dawn), or {} when he can't make it.
static func start(save: Dictionary, bag: Backpack, r: Dictionary, at := "") -> Dictionary:
	if not can_make(save, bag, r, at):
		return {}
	var from: Dictionary = r.get("from", {})
	var spent := 0
	for id in from:
		# The material itself first, then what stands in for it; the least worth first.
		var pieces := []
		for o in options(r, str(id)):
			var some := bag.fish().filter(func(p): return str(p.item) == o)
			some.sort_custom(func(a, b): return int(a.get("data", {}).get("value", 0)) < int(b.get("data", {}).get("value", 0)))
			pieces.append_array(some)
		for i in int(from[id]):
			spent += int(pieces[i].get("data", {}).get("value", 0))
			bag.remove(pieces[i])
	save.play.backpack = bag.to_dict()
	var out := TimeKeeper.play(save, TimeKeeper.timehunk_seconds() * bars())
	out["spent"] = spent   # what went into it, for its worth (issue #757)
	return out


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


## What a craft makes at quality `q` (issue #753): its "makes", or a "roll"
## (Crack a Cocona: the same in every game for the day and the place), or
## its "bitter" item when it came out Normal (Open a Gosutam pressed too hard).
static func made_item(save: Dictionary, r: Dictionary, q: int) -> String:
	if str(r.get("bitter", "")) != "" and q <= 0:
		return str(r.bitter)
	var roll_id := str(r.get("roll", ""))
	if roll_id != "":
		var table: Dictionary = rules().get(roll_id, {})
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%s|%d|%s" % [roll_id, int(save.get("play", {}).get("day", 1)), str(save.get("location", ""))])
		var sum := 0.0
		for id in table:
			sum += float(table[id])
		var pick := rng.randf() * sum
		for id in table:
			pick -= float(table[id])
			if pick <= 0.0:
				return str(id)
	return str(r.get("makes", ""))


## At least what went into a craft (`spent`, its pieces' worth), plus the
## rules' "worth_over" share for quality `q` (issue #757): a craft never
## loses money, even from a part cut from a 200-pearl fish.
static func worth_over(spent: int, q: int) -> int:
	if spent <= 0:
		return 0
	var over: Array = rules().get("worth_over", [0.0])
	return roundi(spent * (1.0 + float(over[clampi(q, 0, over.size() - 1)])))


## After the craft game: made (`won`) it goes in the backpack; failed,
## nothing (the materials are already gone). Returns {"won", "quality",
## "item" (or ""), "value", "packed"}.
static func finish(save: Dictionary, bag: Backpack, r: Dictionary, won: bool, share_left: float, spent := 0) -> Dictionary:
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
	Achievements.add_to_set(save, "craft_games", str(r.get("game", "")))   # Busy Hands
	var item := made_item(save, r, q)
	if item != "":
		var value := maxi(worth(item, q), worth_over(spent, q))
		var data := Junk.catch_data(Junk.entry(item), value, str(save.get("location", "")))
		data["quality"] = q
		data["crafted"] = true
		if str(Junk.entry(item).get("use", "")) == "lamp":   # a Fost Lamp lights for a month (issue #750)
			data["until"] = int(save.get("play", {}).get("day", 1)) + int(rules().get("lamp", {}).get("days", 30))
		var piece := bag.add_to_hand(item, 0, data)
		var cell := bag.first_fit(piece)
		if cell.x >= 0:
			bag.place(piece, cell)
		out.item = item
		out.value = value
		out.packed = cell.x >= 0
		save.play.backpack = bag.to_dict()
	return out


# --- Clean the Catch (issue #745) ----------------------------------------------------------

static func clean_rules() -> Dictionary:
	return rules().get("clean", {})


## The craft game cleaning plays.
static func clean_game() -> String:
	return str(clean_rules().get("game", "clean_the_catch"))


## A fish's parts (fish.json "parts"): the item for each slot, "pouch" for a
## Tainhamu pouch find. Empty: it can't be cleaned (no parts, junk, a Hash fish).
static func parts_of(fish: String) -> Array:
	if Junk.is_junk(fish) or Gear.is_gear(fish) or Market.is_hash(fish):
		return []
	return FishCatalog.entry(fish).get("parts", [])


## A fish's roe (fish.json "roe", issue #938), "" for none: cleaning gives it
## now and then, on top of the parts.
static func roe_of(fish: String) -> String:
	if Junk.is_junk(fish) or Gear.is_gear(fish) or Market.is_hash(fish):
		return ""
	return str(FishCatalog.entry(fish).get("roe", ""))


static func can_clean_piece(piece: Dictionary) -> bool:
	return not parts_of(str(piece.item)).is_empty() or roe_of(str(piece.item)) != ""


## The fish in the backpack he can clean, the least worth first.
static func cleanable(bag: Backpack) -> Array:
	var out := bag.fish().filter(func(p): return can_clean_piece(p))
	out.sort_custom(func(a, b): return int(a.get("data", {}).get("value", 0)) < int(b.get("data", {}).get("value", 0)))
	return out


static func can_clean(save: Dictionary, bag: Backpack) -> bool:
	return not cleanable(bag).is_empty() and int(save.get("play", {}).get("energy", 0)) >= bars()


## What cleaning a fish (its backpack data) gives, the same in every game: by
## the day, the place, the fish, its size and quality (CLAUDE.md, the same
## rolls). [{"item", "value"}, ...]: Fish Meal first, then its parts. They're
## worth "factor" times the fish between them (the pouch find its own roll).
static func parts_for(data: Dictionary, place: String, day: int) -> Array:
	var fish := str(data.get("fish", ""))
	var slots := parts_of(fish)
	var roe := roe_of(fish)
	if slots.is_empty() and roe == "":
		return []
	var rules_c := clean_rules()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("clean|%d|%s|%s|%d|%d" % [day, place, fish, int(data.get("size_cm", 0)), int(data.get("quality", 0))])
	var counts: Array = rules_c.get("parts", [[1, 1]])
	var range_q: Array = counts[clampi(int(data.get("quality", 0)), 0, counts.size() - 1)]
	var n := rng.randi_range(int(range_q[0]), int(range_q[1]))
	var budget := roundi(float(data.get("value", 0)) * float(rules_c.get("factor", 1.1)))
	var meal := str(rules_c.get("meal", "junk_fish_meal"))
	var mp: Array = Junk.entry(meal).get("pearls", [0, 1])
	var meal_value := mini(rng.randi_range(int(mp[0]), int(mp[1])), budget)
	var out := [{"item": meal, "value": meal_value}]
	var cut := []   # the parts that share the budget (indexes into out)
	for i in (n if not slots.is_empty() else 0):
		var slot := str(slots[i % slots.size()])
		if slot == "pouch":
			var find := _pouch_find(rng)
			var fp: Array = Junk.entry(find).get("pearls", [0, 0])
			out.append({"item": find, "value": rng.randi_range(int(fp[0]), int(fp[1]))})
		else:
			out.append({"item": slot, "value": 0})
			cut.append(out.size() - 1)
	# Now and then its roe too (issue #938), worth its own roll.
	if roe != "" and rng.randf() < float(rules_c.get("roe", 0.3)):
		var rp: Array = Junk.entry(roe).get("pearls", [1, 1])
		out.append({"item": roe, "value": rng.randi_range(int(rp[0]), int(rp[1]))})
	# The rest of the budget, split by the parts' usual worth (a belly is worth
	# more than the oil); every part at least 1.
	var left := maxi(budget - meal_value, 0)
	var weights := []
	var total := 0.0
	for k in cut:
		var pp: Array = Junk.entry(str(out[k].item)).get("pearls", [1, 1])
		weights.append(maxf(float(pp[0]) + float(pp[1]), 1.0))
		total += weights[-1]
	var given := 0
	for i in cut.size():
		var v := left - given if i == cut.size() - 1 else roundi(left * weights[i] / total)
		v = maxi(v, 1)
		given += v
		out[cut[i]].value = v
	return out


static func _pouch_find(rng: RandomNumberGenerator) -> String:
	var table: Dictionary = clean_rules().get("pouch", {"junk_somebodys_false_teeth": 1})
	var sum := 0.0
	for id in table:
		sum += float(table[id])
	var roll := rng.randf() * sum
	for id in table:
		roll -= float(table[id])
		if roll <= 0.0:
			return str(id)
	return str(table.keys()[-1])


## The fish leaves the backpack and the energy and the time go, before the
## craft game: a failed cleaning loses the fish. Returns the Time Keeper's
## result with "fish" (the fish's data, for clean()), or {} when he can't.
static func start_clean(save: Dictionary, bag: Backpack, piece: Dictionary) -> Dictionary:
	if not can_clean_piece(piece) or int(save.get("play", {}).get("energy", 0)) < bars() or not bag.pieces.has(piece):
		return {}
	var data: Dictionary = (piece.get("data", {}) as Dictionary).duplicate()
	data["fish"] = str(piece.item)
	bag.remove(piece)
	save.play.backpack = bag.to_dict()
	var out := TimeKeeper.play(save, TimeKeeper.timehunk_seconds() * bars())
	out["fish"] = data
	return out


## After the craft game: cleaned (`won`), the meal and the parts go in the
## backpack (what doesn't fit, in his hands). Returns {"won", "items": [{item,
## value, packed}], "value", "packed"}.
static func clean(save: Dictionary, bag: Backpack, fish_data: Dictionary, won: bool) -> Dictionary:
	var out := {"won": won, "items": [], "value": 0, "packed": true}
	if not won:
		return out
	Achievements.count(save, "crafts")   # a craft; not a recipe, so Jack of All Trades still means the recipes
	Achievements.add_to_set(save, "craft_games", clean_game())   # Busy Hands
	Achievements.add_to_set(save, "cleaned", str(fish_data.get("fish", "")))   # A Cut Above
	var place := str(save.get("location", ""))
	for p in parts_for(fish_data, place, int(save.get("play", {}).get("day", 1))):
		var data := Junk.catch_data(Junk.entry(str(p.item)), int(p.value), place)
		data["crafted"] = true
		data["from_fish"] = str(fish_data.get("fish", ""))
		var piece := bag.add_to_hand(str(p.item), 0, data)
		var cell := bag.first_fit(piece)
		if cell.x >= 0:
			bag.place(piece, cell)
		else:
			out.packed = false
		out.items.append({"item": str(p.item), "value": int(p.value), "packed": cell.x >= 0})
		out.value += int(p.value)
	save.play.backpack = bag.to_dict()
	return out


# --- Take a treasure apart (issue #960) ---------------------------------------------------

## What `item` comes apart into ({} when it doesn't): {part: how many}.
static func apart_of(item: String) -> Dictionary:
	return (rules().get("take_apart", {}) as Dictionary).get(item, {})


## The treasures in the backpack that come apart.
static func apartable(bag: Backpack) -> Array:
	return bag.fish().filter(func(p): return not apart_of(str(p.item)).is_empty())


## Takes `piece` apart: it leaves the backpack and its parts go in (what
## doesn't fit, in his hands). Free and at once. Each part is worth its own
## roll, the same in every game for the day, the place and the piece.
## Returns [{"item", "value", "packed"}] ([] when it doesn't come apart).
static func take_apart(save: Dictionary, bag: Backpack, piece: Dictionary) -> Array:
	var parts := apart_of(str(piece.get("item", "")))
	if parts.is_empty() or not bag.pieces.has(piece):
		return []
	var place := str(save.get("location", ""))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("apart|%d|%s|%s|%d" % [int(save.get("play", {}).get("day", 1)), place, str(piece.item), int(piece.get("data", {}).get("value", 0))])
	bag.remove(piece)
	var out := []
	for id in parts:
		for n in int(parts[id]):
			var range_p: Array = Junk.entry(str(id)).get("pearls", [1, 1])
			var value := rng.randi_range(int(range_p[0]), int(range_p[1]))
			var p := bag.add_to_hand(str(id), 0, Junk.catch_data(Junk.entry(str(id)), value, place))
			var cell := bag.first_fit(p)
			if cell.x >= 0:
				bag.place(p, cell)
			out.append({"item": str(id), "value": value, "packed": cell.x >= 0})
	save.play.backpack = bag.to_dict()
	return out


# --- What a craft leaves on the line -----------------------------------------------------

static func effects(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.get("play", {})
	if typeof(play.get("crafted")) != TYPE_DICTIONARY:
		play["crafted"] = {}
	return play.crafted


## Bait on the hook: how many bites still come sooner.
static func bait_left(save: Dictionary) -> int:
	return int(effects(save).get("bait", 0))


## Which bait is on the hook (issue #938): "" for none. The Cut Bait's own
## bites from before #938 count as the Cut Bait.
static func bait_item(save: Dictionary) -> String:
	if bait_left(save) <= 0:
		return ""
	return str(effects(save).get("bait_item", "junk_cut_bait"))


## The bait this cast went out with (issue #938): what draws the bite that
## follows. Set by use_bait(), "" when none was on.
static func cast_bait(save: Dictionary) -> String:
	return str(effects(save).get("cast_bait", ""))


## A cast with bait on: the wait's share (1.0 without), and one bite of it
## used. Remembers which bait the cast took (cast_bait()).
static func use_bait(save: Dictionary) -> float:
	var left := bait_left(save)
	if left <= 0:
		effects(save)["cast_bait"] = ""
		return 1.0
	effects(save)["cast_bait"] = bait_item(save)
	effects(save)["bait"] = left - 1
	return clampf(float(rules().get("bait", {}).get("wait", 0.5)), 0.05, 1.0)


## Puts one `item` from the backpack on the hook (issue #938): it lasts
## Bait.bites() bites, and what was on the hook before is spent. It's also his
## pick, so it goes on by itself when the last one's done. False when he has none.
static func hook_bait(save: Dictionary, bag: Backpack, item: String) -> bool:
	if not bag.fish().any(func(p): return str(p.item) == item):
		return false
	_take_one(bag, item)
	effects(save)["bait"] = Bait.bites()
	effects(save)["bait_item"] = item
	effects(save)["bait_pick"] = item
	return true


## Takes the bait off the hook (issue #938: a line set from a boat takes it):
## the bait that was on, "" for none.
static func take_bait(save: Dictionary) -> String:
	var item := bait_item(save)
	effects(save)["bait"] = 0
	effects(save)["bait_item"] = ""
	return item


## Rakuja gel on the reel: snow doesn't make fights harder.
static func has_gel(save: Dictionary) -> bool:
	return bool(effects(save).get("gel", false))


## The Night-Sight Gel on (issue #755): night bites come a little sooner.
static func has_night_gel(save: Dictionary) -> bool:
	return bool(effects(save).get("night", false))


## The Lure Glow Gel is on the lure (issue #966).
static func has_glow(save: Dictionary) -> bool:
	return bool(effects(save).get("glow", false))


## A night cast's wait, as a share of the usual (1.0 by day or with nothing
## on). The Night-Sight Gel and a Hotasol Lantern (issue #750) don't add up:
## the better one counts.
static func night_wait(save: Dictionary, night: bool) -> float:
	if not night:
		return 1.0
	var share := 1.0
	if has_night_gel(save):
		share = minf(share, clampf(float(rules().get("night", {}).get("wait", 0.8)), 0.05, 1.0))
	if has_lantern(save):
		share = minf(share, clampf(float(rules().get("lantern", {}).get("wait", 0.8)), 0.05, 1.0))
	return share


## A Hotasol Lantern lit for this trip (issue #750).
static func has_lantern(save: Dictionary) -> bool:
	return bool(effects(save).get("lantern", false))


## A Luchuka Tooth Hook on the line: how many fights still get its head start.
static func hook_left(save: Dictionary) -> int:
	return int(effects(save).get("hook", 0))


## A fight's head start from the hook (0.0 without), and one fight used.
static func use_hook(save: Dictionary) -> float:
	var left := hook_left(save)
	if left <= 0:
		return 0.0
	effects(save)["hook"] = left - 1
	return float(effects(save).get("hook_start", rules().get("hook", {}).get("head_start", 0.02)))


## A fish got away: a Nutaranha Line in the backpack gives it a second try,
## once a trip (issue #750). Takes the line; returns whether it held.
static func use_line(save: Dictionary, bag: Backpack) -> bool:
	if bool(effects(save).get("line_used", false)):
		return false
	var lines := bag.fish().filter(func(p): return str(Junk.entry(str(p.item)).get("use", "")) == "line")
	if lines.is_empty():
		return false
	_take_one(bag, str(lines[0].item))
	effects(save)["line_used"] = true
	save.play.backpack = bag.to_dict()
	return true


## Girdol Tea drunk today (issue #753): steady hands, whatever the craving.
static func steady(save: Dictionary) -> bool:
	return int(effects(save).get("tea_day", -1)) == int(save.get("play", {}).get("day", 1))


## The Steen craving's shake, unless he drank Girdol Tea today.
static func shake(save: Dictionary) -> int:
	return 0 if steady(save) else Steen.shake(save)


## A Ride the Swell lost on the road: a Tarukapa Charm gets him through, and
## it's spent (issue #753). Returns whether it did.
static func use_charm(save: Dictionary, bag: Backpack) -> bool:
	var charms := bag.fish().filter(func(p): return str(Junk.entry(str(p.item)).get("use", "")) == "charm")
	if charms.is_empty():
		return false
	_take_one(bag, str(charms[0].item))
	save.play.backpack = bag.to_dict()
	return true


## A lit Fost Lamp in the backpack (issue #750): made fewer than "days" ago.
static func has_lamp(save: Dictionary) -> bool:
	var play: Dictionary = save.get("play", {})
	var day := int(play.get("day", 1))
	for p in Bags.backpack(play).fish():
		if str(Junk.entry(str(p.item)).get("use", "")) == "lamp" and int(p.get("data", {}).get("until", 0)) > day:
			return true
	return false


## The days a Fost Lamp (its backpack data) still lights, from `day` (0: spent).
static func lamp_days(data: Dictionary, day: int) -> int:
	return maxi(int(data.get("until", 0)) - day, 0)


## What the weather adds to a fight, with the gel on (snow adds nothing).
static func weather_difficulty(save: Dictionary, weather: String) -> float:
	if weather == "snow" and has_gel(save):
		return minf(Weather.difficulty(weather), 0.0)
	return Weather.difficulty(weather)


## On a trip, what he carries goes to use by itself (issue #508): a Cut
## Bait onto the hook when none is on it, a Rakuja Gel onto the reel when it
## snows and none is on it, a Night-Sight Gel when it's night and none is on
## (issue #755). Each takes one from the backpack (the least worth first).
## (issue #755), a Lure Glow Gel at dusk or at night (issue #966).
## Returns the items used ("junk_cut_bait", "junk_rakuja_gel", "junk_night_sight_gel").
static func use_carried(save: Dictionary, bag: Backpack, weather: String, night := false) -> Array:
	var used := []
	for p in bag.fish():
		var id := str(p.item)
		match str(Junk.entry(id).get("use", "")):
			"bait":
				# The plain bait (the Cut Bait) goes on by itself, and a bait
				# that picks the fish only when it's his pick (issue #938).
				var mine := str(effects(save).get("bait_pick", ""))
				if bait_left(save) <= 0 and used.filter(func(u): return Bait.is_bait(str(u))).is_empty() \
						and (not Bait.picks_fish(id) or id == mine) and _bait_first(bag, id, mine):
					_take_one(bag, id)
					effects(save)["bait"] = int(rules().get("bait", {}).get("bites", 3))
					effects(save)["bait_item"] = id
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
			"glow":   # issue #966: on the lure at dusk or at night
				if (night or LureGlow.time(save)) and not has_glow(save) and not used.has(id):
					_take_one(bag, id)
					effects(save)["glow"] = true
					used.append(id)
			"lantern":   # issue #750: lit once it's night
				if night and not has_lantern(save) and not used.has(id):
					_take_one(bag, id)
					effects(save)["lantern"] = true
					used.append(id)
			"tea":   # issue #753: when the craving shakes his hands
				if Steen.shake(save) > 0 and not steady(save) and not used.has(id):
					var teas := bag.fish().filter(func(h): return str(h.item) == id)
					teas.sort_custom(func(a, b): return int(a.get("data", {}).get("quality", 0)) > int(b.get("data", {}).get("quality", 0)))   # the best brew first
					var strong := int(teas[0].get("data", {}).get("quality", 0)) <= 0
					bag.remove(teas[0])
					effects(save)["tea_day"] = int(save.play.get("day", 1))
					if strong:   # too strong: it costs a bar
						save.play.energy = maxi(int(save.play.get("energy", 0)) - int(rules().get("tea", {}).get("strong_bars", 1)), 0)
						used.append(id + ":strong")
					else:
						used.append(id)
			"hook":   # issue #750: tied on when none is
				if hook_left(save) <= 0 and not used.has(id):
					var hooks := bag.fish().filter(func(h): return str(h.item) == id)
					hooks.sort_custom(func(a, b): return int(a.get("data", {}).get("value", 0)) < int(b.get("data", {}).get("value", 0)))
					var prime := int(hooks[0].get("data", {}).get("quality", 0)) >= 3
					bag.remove(hooks[0])
					var hr: Dictionary = rules().get("hook", {})
					effects(save)["hook"] = int(hr.get("fights", 3))
					effects(save)["hook_start"] = float(hr.get("prime" if prime else "head_start", 0.02))
					used.append(id)
	if not used.is_empty():
		save.play.backpack = bag.to_dict()
	return used


## Of the baits that may go on by themselves, his pick comes first (issue #938).
static func _bait_first(bag: Backpack, id: String, mine: String) -> bool:
	if id == mine or mine == "":
		return true
	return not bag.fish().any(func(p): return str(p.item) == mine)


static func _take_one(bag: Backpack, item: String) -> void:
	var pieces := bag.fish().filter(func(p): return str(p.item) == item)
	pieces.sort_custom(func(a, b): return int(a.get("data", {}).get("value", 0)) < int(b.get("data", {}).get("value", 0)))
	bag.remove(pieces[0])


## A fishing trip is over: the gels have worn off.
static func trip_over(save: Dictionary) -> void:
	if typeof(save.get("play", {}).get("crafted")) == TYPE_DICTIONARY:
		save.play.crafted.erase("gel")
		save.play.crafted.erase("night")
		save.play.crafted.erase("glow")        # issue #966
		save.play.crafted.erase("lantern")     # issue #750
		save.play.crafted.erase("line_used")
