class_name Bags
extends RefCounted
## The play backpacks (issue #192, docs/white-paper/08-backpack.md): Sinoi
## starts with the first in game/data/backpack.json "bags" (7 x 4, room for 4
## Sanbi and the starter rod), and every market sells the better ones. Which one he has is
## play.bag in the save; its size is the play backpack's size.
##
##   var bag := Bags.backpack(SaveManager.data.play)   # the Backpack, sized to his bag
##   Bags.buy(SaveManager.data, "canvas")          # pays and swaps, keeping every fish

static var _bags: Array = []


static func all() -> Array:
	if _bags.is_empty():
		var f := FileAccess.open("res://data/backpack.json", FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				_bags = parsed.get("bags", [])
		if _bags.is_empty():
			_bags = [{"id": "woven", "name": "Woven backpack", "about": "", "size": [7, 4], "pearls": 0}]
	return _bags


static func entry(id: String) -> Dictionary:
	for b in all():
		if str(b.id) == id:
			return b
	return {}


## The bag Sinoi has (the first one when the save names none, or one that's gone).
static func current(play: Dictionary) -> Dictionary:
	var b := entry(str(play.get("bag", "")))
	return b if not b.is_empty() else all()[0]


static func size_of(bag: Dictionary) -> Vector2i:
	var s: Array = bag.get("size", [7, 4])
	return Vector2i(int(s[0]), int(s[1]))


## His backpack's size: the bag, plus his Egua's saddlebag rows (issue #279).
static func size(play: Dictionary) -> Vector2i:
	return size_of(current(play)) + Vector2i(0, Egua.rows(play))


## The bags bigger than Sinoi's, cheapest first (what a market offers).
static func better(play: Dictionary) -> Array:
	var have := size_of(current(play))
	var out := []
	for b in all():
		var s := size_of(b)
		if s.x * s.y > have.x * have.y:
			out.append(b)
	return out


## The play backpack, at the size of Sinoi's bag. Fish that don't fit (an
## older save's bigger backpack) wait in the hand.
static func backpack(play: Dictionary) -> Backpack:
	var saved: Variant = play.get("backpack", {})
	var d: Dictionary = (saved as Dictionary).duplicate(true) if typeof(saved) == TYPE_DICTIONARY else {}
	var s := size(play)
	d["size"] = [s.x, s.y]
	return Backpack.from_dict(d, s)


## Buys `id` with pearls: the fish move over to the same cells (a bigger bag
## holds them all). Returns false if it isn't for sale to him or he can't pay.
static func buy(save: Dictionary, id: String) -> bool:
	var play: Dictionary = save.play
	var b := entry(id)
	if b.is_empty() or not better(play).has(b):
		return false
	var price := int(b.get("pearls", 0))
	if int(save.get("pearls", 0)) < price:
		return false
	var bag := backpack(play)
	save.pearls = int(save.get("pearls", 0)) - price
	play.bag = id
	var d := bag.to_dict()
	var s := size_of(b) + Vector2i(0, Egua.rows(play))
	d["size"] = [s.x, s.y]
	play.backpack = Backpack.from_dict(d, s).to_dict()
	return true
