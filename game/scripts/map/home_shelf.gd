class_name HomeShelf
extends RefCounted
## The treasure shelf at home in Sanbi (issue #960; Deovandski: treasures to
## "put at home"; data/home.json "shelf"), beside the tank (HomeTank, #951).
## Treasures from the backpack go on it (rings, jewelry, pearls, nuggets…,
## and the pretty things home.json lists: white coral, river glass, a fost
## stone) and come back off. Looking at them only; Itanema likes a full one
## (ItanemaCare.morning).
##
##   HomeShelf.put(save, bag, piece)
##   HomeShelf.take(save, bag, 0)
##   HomeShelf.mood_bonus(save)
##
## In the save, play.home.shelf: [{"item", "data"}] (HomeTank keeps the rest
## of play.home).


static func rules() -> Dictionary:
	return HomeTank.config().get("shelf", {})


static func items(save: Dictionary) -> Array:
	var home := HomeTank.state(save)
	if typeof(home.get("shelf")) != TYPE_ARRAY:
		home["shelf"] = []
	return home.shelf


static func slots() -> int:
	return int(rules().get("slots", 8))


static func is_full(save: Dictionary) -> bool:
	return items(save).size() >= slots()


## Whether `item` can go on the shelf: a treasure (not a purse) or one of the
## pretty things home.json lists.
static func takes(item: String) -> bool:
	if (rules().get("items", []) as Array).has(item):
		return true
	return Junk.is_treasure(item) and not bool(Junk.entry(item).get("purse", false))


## What in the backpack could go on it.
static func candidates(bag: Backpack) -> Array:
	return bag.fish().filter(func(p): return takes(str(p.item)))


static func put(save: Dictionary, bag: Backpack, piece: Dictionary) -> bool:
	if not takes(str(piece.get("item", ""))) or is_full(save):
		return false
	bag.remove(piece)
	items(save).append({"item": str(piece.item), "data": (piece.get("data", {}) as Dictionary).duplicate(true)})
	save.play.backpack = bag.to_dict()
	return true


## Takes thing `i` off the shelf into the backpack, if there's room.
static func take(save: Dictionary, bag: Backpack, i: int) -> bool:
	var list := items(save)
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


## Itanema's happiness from the shelf each morning.
static func mood_bonus(save: Dictionary) -> int:
	return mini(items(save).size() / maxi(int(rules().get("per_point", 4)), 1), int(rules().get("max_day", 1)))
