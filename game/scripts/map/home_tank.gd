class_name HomeTank
extends RefCounted
## The tank at home in Sanbi (issue #951; Deovandski picked "Upgradable
## tank", then a water barrel first and a glass tank later; data/home.json).
## Live fish from the backpack go in, any fish he has caught, young ones too,
## never junk, and come back out when he likes. A bigger one is bought at
## Home. A fuller, more varied tank makes Itanema happier each morning
## (ItanemaCare.morning); nothing else comes of it.
##
##   HomeTank.put(save, bag, piece)     # a fish from the backpack into the tank
##   HomeTank.take(save, bag, 0)        # the first fish back into the backpack
##   HomeTank.upgrade(save)             # "" bought, "pearls" short, "top" none bigger
##   HomeTank.mood_bonus(save)          # her happiness from it each morning
##
## In the save, play.home: {"tank": the step in home.json's "tanks",
## "fish": [{"item": the backpack piece's item, "data": its catch data}]}.

const PATH := "res://data/home.json"

static var _data := {}


static func config() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


static func state(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.get("play", {})
	if typeof(play.get("home")) != TYPE_DICTIONARY:
		play["home"] = {"tank": 0, "fish": []}
	var home: Dictionary = play.home
	if not home.has("tank"):
		home["tank"] = 0
	if typeof(home.get("fish")) != TYPE_ARRAY:
		home["fish"] = []
	return home


static func steps() -> Array:
	return config().get("tanks", [])


## The tank he has now (a home.json "tanks" entry).
static func step(save: Dictionary) -> Dictionary:
	var all := steps()
	return all[clampi(int(state(save).tank), 0, all.size() - 1)] if not all.is_empty() else {}


## The next bigger one ({} when he has the biggest).
static func next_step(save: Dictionary) -> Dictionary:
	var i := int(state(save).tank) + 1
	return steps()[i] if i < steps().size() else {}


static func capacity(save: Dictionary) -> int:
	return int(step(save).get("fish", 3))


static func fish(save: Dictionary) -> Array:
	return state(save).fish


static func is_full(save: Dictionary) -> bool:
	return fish(save).size() >= capacity(save)


## Whether a backpack piece is a live fish (not junk, not a toy).
static func is_fish(piece: Dictionary) -> bool:
	var item := str(piece.get("item", ""))
	return item != "" and not item.begins_with(Junk.PREFIX) and (piece.get("data", {}) as Dictionary).has("fish")


## The fish in the backpack that could go in.
static func candidates(bag: Backpack) -> Array:
	return bag.fish().filter(is_fish)


## Puts a fish from the backpack into the tank. Returns whether it went in.
static func put(save: Dictionary, bag: Backpack, piece: Dictionary) -> bool:
	if not is_fish(piece) or is_full(save):
		return false
	bag.remove(piece)
	fish(save).append({"item": str(piece.item), "data": (piece.get("data", {}) as Dictionary).duplicate(true)})
	save.play.backpack = bag.to_dict()
	return true


## Takes fish `i` out of the tank into the backpack. Returns whether there
## was room for it.
static func take(save: Dictionary, bag: Backpack, i: int) -> bool:
	var list := fish(save)
	if i < 0 or i >= list.size():
		return false
	var p := bag.add_to_hand(str(list[i].item), 0, (list[i].data as Dictionary).duplicate(true))
	var at := bag.first_fit(p)
	if at.x < 0 or not bag.place(p, at):
		bag.remove(p)
		return false
	list.remove_at(i)
	save.play.backpack = bag.to_dict()
	return true


## How many kinds of fish are in it (young and adult of a fish count as one).
static func kinds(save: Dictionary) -> int:
	var seen := {}
	for f in fish(save):
		seen[str((f.data as Dictionary).get("fish", f.item))] = true
	return seen.size()


## Buys the next bigger one. Returns "" when bought, "pearls" when he's short,
## "top" when he has the biggest.
static func upgrade(save: Dictionary) -> String:
	var next := next_step(save)
	if next.is_empty():
		return "top"
	var price := int(next.get("pearls", 0))
	if int(save.get("pearls", 0)) < price:
		return "pearls"
	save.pearls = int(save.pearls) - price
	state(save).tank = int(state(save).tank) + 1
	return ""


## Itanema's happiness from the tank each morning: a point for every few fish
## and every few kinds, at most "max_day".
static func mood_bonus(save: Dictionary) -> int:
	var m: Dictionary = config().get("mood", {})
	var n := fish(save).size() / maxi(int(m.get("fish_per_point", 5)), 1)
	n += kinds(save) / maxi(int(m.get("kinds_per_point", 3)), 1)
	return mini(n, int(m.get("max_day", 2)))
