class_name Bags
extends RefCounted
## The play backpacks (issue #192, docs/white-paper/08-backpack.md): Sinoi
## starts with the first in game/data/backpack.json "bags" (one 7 x 4 tab, room
## for 4 Sanbi and the starter rod), and every market sells the better ones.
## Which one he has is play.bag in the save. A bag is a number of tabs (issue
## #307), each always the same size ("tab"); the play backpack is the tabs
## stacked (7 x 4 per tab), and a piece always sits inside one tab.
##
##   var bag := Bags.backpack(SaveManager.data.play)   # the Backpack, sized to his bag
##   Bags.buy(SaveManager.data, "canvas")          # pays and swaps, keeping every fish

static var _bags: Array = []
static var _tab := Vector2i(7, 4)


static func all() -> Array:
	if _bags.is_empty():
		var f := FileAccess.open("res://data/backpack.json", FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				_bags = parsed.get("bags", [])
				var t: Variant = parsed.get("tab", [7, 4])
				if typeof(t) == TYPE_ARRAY and (t as Array).size() == 2:
					_tab = Vector2i(int(t[0]), int(t[1]))
		if _bags.is_empty():
			_bags = [{"id": "woven", "name": "Woven backpack", "about": "", "tabs": 1, "pearls": 0}]
	return _bags


## One tab's size (columns x rows), the same for every bag (issue #307).
static func tab_size() -> Vector2i:
	all()
	return _tab


## How many tabs a bag has.
static func tabs_of(bag: Dictionary) -> int:
	return maxi(1, int(bag.get("tabs", 1)))


## How many tabs Sinoi's backpack has: his bag's, plus his Egua's saddlebags.
static func tabs(play: Dictionary) -> int:
	return tabs_of(current(play)) + Egua.tabs(play)


static func entry(id: String) -> Dictionary:
	for b in all():
		if str(b.id) == id:
			return b
	return {}


## The bag Sinoi has (the first one when the save names none, or one that's gone).
static func current(play: Dictionary) -> Dictionary:
	var b := entry(str(play.get("bag", "")))
	return b if not b.is_empty() else all()[0]


## A bag's size as one grid: its tabs stacked (issue #307).
static func size_of(bag: Dictionary) -> Vector2i:
	var t := tab_size()
	return Vector2i(t.x, t.y * tabs_of(bag))


## His backpack's size: the bag's tabs plus his Egua's saddlebag tabs
## (issues #279, #307).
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
	d["page"] = tab_size().y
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
	d["page"] = tab_size().y
	play.backpack = Backpack.from_dict(d, s).to_dict()
	return true
