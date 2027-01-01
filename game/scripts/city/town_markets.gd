class_name TownMarkets
extends RefCounted
## How a town trades, by the culture of its region (white paper chapter 9, "The
## markets of each region"; Deovandski, 2026-12-31, #1181: "Cities will follow
## the culture of the region they are in"):
##
## - "square" (Tolerideme): one market square with every stall at one counter;
## - "groups" (Sanbi): related shops stand together and share one button between
##   them, a wheel to pick from (MarketMenu). No counter for all of it;
## - "middle" (Gandew): in between, every shop in the middle of town. A square
##   as in Tolerideme, and neighbours share a button as in Sanbi;
## - "stores" (Freeish, and Forway's mixture): each shop by itself, no square.
##
## A market's stall without a building in a town is sold on its square; without
## a square, at a stand of its own where the lore has the market. Where the lore
## has none either (Freeish's region), it's on a street by itself (CityPoints).
##
## Where the shops stand is Vraki Atlas's. Two of a group share a button only
## when they stand 'near' each other in the picture, so moving them there is all
## it takes. The numbers: data/city_points.json 'markets'.
##
##   TownMarkets.culture("Triangle")      # "groups"
##   TownMarkets.has_square("Freeish")    # false
##   pins = TownMarkets.join("Sanbi", pins)


static func _data() -> Dictionary:
	return CityViews.points_data().get("markets", {})


static func culture(place: String) -> String:
	var region := str(_data().get("places", {}).get(place, ""))
	return str(_data().get("cultures", {}).get(region, "square"))


## One counter for every stall?
static func has_square(place: String) -> bool:
	return culture(place) in ["square", "middle"]


## Do neighbours share a button?
static func joins(place: String) -> bool:
	return culture(place) in ["groups", "middle"]


static func group(id: String) -> Dictionary:
	for g in _data().get("groups", []):
		if str(g.id) == id:
			return g
	return {}


static func group_of(shop: String) -> String:
	for g in _data().get("groups", []):
		if (g.shops as Array).has(shop):
			return str(g.id)
	return ""


## `pins` (CityPoints) with every group of neighbours as one pin in the middle
## of them: {"service": "shops", "shops": ["fishmonger", …]}.
static func join(place: String, pins: Array) -> Array:
	if not joins(place):
		return pins
	var out := pins.duplicate()
	var near := float(_data().get("near", 0))
	for g in _data().get("groups", []):
		var left := pins.filter(func(p): return (g.shops as Array).has(str(p.service)) and str(p.shut) == "")
		var n := 0
		while not left.is_empty():
			var together := [left.pop_front()]
			var k := 0
			while k < together.size():   # and their neighbours' neighbours
				for p in left.duplicate():
					if (p.spot as Vector2).distance_to(together[k].spot) <= near:
						together.append(p)
						left.erase(p)
				k += 1
			if together.size() < 2:
				continue
			for p in together:
				out.erase(p)
			out.append(_joined(place, g, together, n))
			n += 1
	return out


## Shops that stand together at a market the lore names (Sanbi Main Street
## Market) go by that name.
static func name_after(market: Dictionary, pins: Array) -> void:
	if str(market.get("name", "")) == "":
		return
	for pin in pins:
		if str(pin.service) == "shops" and (pin.spot as Vector2).distance_to(CityViews.vec(market.at)) <= float(_data().get("near", 0)):
			pin.title = TranslationServer.translate(str(market.name))
			return


static func _joined(place: String, g: Dictionary, together: Array, n: int) -> Dictionary:
	together.sort_custom(func(a, b): return (g.shops as Array).find(str(a.service)) < (g.shops as Array).find(str(b.service)))
	var middle := Vector2.ZERO
	for p in together:
		middle += p.spot
	middle = (middle / together.size()).round()
	var nearest: Dictionary = together[0]
	for p in together:
		if (p.spot as Vector2).distance_to(middle) < (nearest.spot as Vector2).distance_to(middle):
			nearest = p
	var pin: Dictionary = nearest.duplicate(true)
	pin.id = "shops-%s%s" % [g.id, "" if n == 0 else "-%d" % (n + 1)]
	pin.service = "shops"
	pin.shops = together.map(func(p): return str(p.service))
	pin.title = TranslationServer.translate(str(g.name))
	pin.sub = " · ".join(pin.shops.map(func(id): return TownShops.called(id)))
	pin.line = TranslationServer.translate("Shops side by side. Go in and pick one.")
	pin.go = TranslationServer.translate("Go in")
	pin.icon = together[0].icon
	pin.spot = middle        # between the buildings; he stands at the nearest door
	pin.stand = nearest.stand
	pin.tall = 0.0
	return pin
