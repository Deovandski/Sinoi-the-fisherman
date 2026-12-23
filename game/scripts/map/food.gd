class_name Food
extends RefCounted
## Restaurants (issue #712; Deovandski, 2026-12-13: "Food and gear. Both.
## Let's create a restaurant option, and have different places offer
## different options from the world lore"). Every dish comes from the World
## Lore's Food/Drink lists, in game/data/restaurants.json.
##
## A dish eaten on the spot gives energy bars back now. A take-away dish goes
## in the backpack as a piece ("food_<dish id>", a Gear kind, so markets never
## buy it), and he eats it during a fishing trip (eat_carried). Waterfall's
## Finger Cake Pack feeds him six times and stays, empty, for a refill.
##
##   Food.menu("Sanbi")                       # the dishes a town serves
##   Food.eat_here(save, dish)                # pay, eat, bars back
##   Food.take_away(save, bag, dish)          # pay, into the backpack
##   Food.eat_carried(save, bag)              # mid-trip: the next bite

const PREFIX := "food_"
const DATA := "res://data/restaurants.json"

static var _config: Dictionary = {}


static func config() -> Dictionary:
	if _config.is_empty():
		var file := FileAccess.open(DATA, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_config = parsed if typeof(parsed) == TYPE_DICTIONARY else {"dishes": []}
	return _config


static func dishes() -> Array:
	return config().get("dishes", [])


static func dish(id: String) -> Dictionary:
	if is_made_snack(id):   # a made snack (issue #753): eaten like a dish
		var e := Junk.entry(id)
		return {"id": id, "name": str(e.name), "energy": int(e.get("bars", 1)), "uses": 1}
	id = id.trim_prefix(PREFIX)
	for d in dishes():
		if str(d.id) == id:
			return d
	return {}


## The dish's 16 px picture (issue #1072), eaten here or taken away: the
## illustrator's when it exists, else the placeholder (null for an unknown one).
static func icon(d: Dictionary) -> Texture2D:
	var kind := str(d.get("icon", ""))
	return Art.tex("res://assets/placeholder/food/food_%s_icon16.png" % kind) if kind != "" else null


## A snack he made at the craft bench (issue #753: Salted Sabala, Roasted
## Greenbread Beans, Cocona Water, Gosutam Flesh): a junk item whose "use" is "food".
static func is_made_snack(item: String) -> bool:
	return item.begins_with(Junk.PREFIX) and str(Junk.entry(item).get("use", "")) == "food"


## Anything he can eat from the backpack: a take-away dish or a made snack.
static func is_snack(item: String) -> bool:
	return item.begins_with(PREFIX) or is_made_snack(item)


## False for a village or a fishing spot (Deovandski on #710: a village is a
## market only; a fishing spot has nothing at all).
static func serves_food(place: String) -> bool:
	return not ["village", "fishing_spot"].has(str(Travel.place(place).get("kind", "")))


## The dishes `place` serves (none in a village or a fishing spot).
static func menu(place: String) -> Array:
	if not serves_food(place):
		return []
	return dishes().filter(func(d): return (d.get("places", []) as Array).has(place))


static func has_restaurant(place: String) -> bool:
	return not menu(place).is_empty()


## The take-away dishes as backpack pieces, for Gear (kind "food").
static func carried_entries() -> Array:
	var out := []
	for d in dishes():
		if bool(d.get("take", false)):
			out.append({"id": PREFIX + str(d.id), "name": str(d.name), "about": str(d.about),
				"shape": d.get("shape", ["X"]), "pearls": int(d.pearls), "energy": int(d.energy),
				"uses": int(d.get("uses", 1)), "icon": str(d.get("icon", "")), "food": true})
	return out


## The bars `d` would give him now: its energy, or all the way to full.
static func bars_for(save: Dictionary, d: Dictionary) -> int:
	var now := int(save.get("play", {}).get("energy", 0))
	var top := Skills.max_energy(save)
	if bool(d.get("full", false)):
		return maxi(top - now, 0)
	return clampi(int(d.get("energy", 1)), 0, maxi(top - now, 0))


static func _give(save: Dictionary, bars: int) -> int:
	var play: Dictionary = save.play
	var before := int(play.get("energy", 0))
	play.energy = maxi(before, mini(before + bars, Skills.max_energy(save)))
	return int(play.energy) - before


## Why he can't have `d` here now ("" when he can): too few pearls, already
## full (for a dish eaten here), or no room in the backpack (to take away).
static func why_not(save: Dictionary, bag: Backpack, d: Dictionary, take: bool) -> String:
	if int(save.get("pearls", 0)) < int(d.pearls):
		return TranslationServer.translate("Not enough balls.")
	if take:
		var piece := bag.add_to_hand(PREFIX + str(d.id))
		var room := false
		for turns in 4:
			piece.rot = turns
			if bag.first_fit(piece).x >= 0:
				room = true
				break
		bag.remove(piece)
		return "" if room else TranslationServer.translate("No room in the backpack.")
	if bars_for(save, d) <= 0:
		return TranslationServer.translate("Sinoi is already full of energy.")
	return ""


## Eats `d` on the spot: pays and gives the bars back. Returns the bars he got
## (-1 if he couldn't).
static func eat_here(save: Dictionary, d: Dictionary) -> int:
	if why_not(save, null, d, false) != "":
		return -1
	save.pearls = int(save.pearls) - int(d.pearls)
	return _give(save, bars_for(save, d))


## Buys `d` to take away: pays and packs it (with its uses). Returns true
## when it went in.
static func take_away(save: Dictionary, bag: Backpack, d: Dictionary) -> bool:
	if not bool(d.get("take", false)) or why_not(save, bag, d, true) != "":
		return false
	var piece := bag.add_to_hand(PREFIX + str(d.id), 0, {"left": int(d.get("uses", 1))})
	for turns in 4:
		piece.rot = turns
		var cell := bag.first_fit(piece)
		if cell.x >= 0:
			bag.place(piece, cell)
			save.pearls = int(save.pearls) - int(d.pearls)
			save.play.backpack = bag.to_dict()
			return true
	bag.remove(piece)
	return false


## How many bites of food he carries (a pack counts each cake left).
static func bites(bag: Backpack) -> int:
	var n := 0
	for p in bag.pieces:
		if is_snack(str(p.item)):
			n += int((p.get("data", {}) as Dictionary).get("left", 1))
	return n


## The snacks he carries, one entry per kind (#802: the out-of-energy card's
## reel): [{"item", "left"}], bites left counted over every piece of it, in
## the backpack's order.
static func snack_kinds(bag: Backpack) -> Array:
	var out := []
	var at := {}
	for p in bag.pieces:
		var item := str(p.item)
		var left := int((p.get("data", {}) as Dictionary).get("left", 1))
		if not is_snack(item) or left <= 0:
			continue
		if at.has(item):
			out[at[item]].left = int(out[at[item]].left) + left
		else:
			at[item] = out.size()
			out.append({"item": item, "left": left})
	return out


## Mid-trip (the trip screen's Eat): the next bite he carries, the snack
## first, then the pack; or a bite of `item` only (#802). Returns {"name",
## "bars"}, or {} with nothing to eat.
## An empty pack stays in the backpack for a refill; a snack is gone.
static func eat_carried(save: Dictionary, bag: Backpack, item := "") -> Dictionary:
	var food := bag.pieces.filter(func(p): return is_snack(str(p.item)) and int((p.get("data", {}) as Dictionary).get("left", 1)) > 0 \
			and (item == "" or str(p.item) == item))
	if food.is_empty():
		return {}
	food.sort_custom(func(a, b): return int(dish(str(a.item)).get("uses", 1)) < int(dish(str(b.item)).get("uses", 1)))
	var p: Dictionary = food[0]
	var d := dish(str(p.item))
	var data: Dictionary = p.get("data", {})
	data.left = int(data.get("left", 1)) - 1
	p.data = data
	if int(data.left) <= 0 and int(d.get("uses", 1)) <= 1:
		bag.remove(p)
	var bars := _give(save, bars_for(save, d))
	save.play.backpack = bag.to_dict()
	return {"name": str(d.name), "bars": bars}


## An empty (or part-eaten) pack he carries that `place` can refill, or {}.
static func refillable(bag: Backpack, place: String) -> Dictionary:
	for p in bag.pieces:
		var d := dish(str(p.item))
		if str(p.item).begins_with(PREFIX) and int(d.get("refill", 0)) > 0 and (d.get("places", []) as Array).has(place) \
				and int((p.get("data", {}) as Dictionary).get("left", 0)) < int(d.get("uses", 1)):
			return p
	return {}


## Refills `piece` (a pack) for its refill price. Returns true when paid.
static func refill(save: Dictionary, bag: Backpack, piece: Dictionary) -> bool:
	var d := dish(str(piece.item))
	var price := int(d.get("refill", 0))
	if price <= 0 or int(save.get("pearls", 0)) < price:
		return false
	save.pearls = int(save.pearls) - price
	var data: Dictionary = piece.get("data", {})
	data.left = int(d.get("uses", 1))
	piece.data = data
	save.play.backpack = bag.to_dict()
	return true
