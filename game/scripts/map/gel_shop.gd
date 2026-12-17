class_name GelShop
extends RefCounted
## The Nari Gel shops (issue #755; data/gel_shop.json): every kingdom and
## Forway sells nari gels at full price, and makes one for less when Sinoi
## brings its ingredient. He never makes a gel himself (Deovandski: "he cannot
## craft Nari gels, but he can bring these items for a Nari Gel Shop to get
## them to craft it for him at a cheaper price than just buying the gel").
##
##   GelShop.has_shop("Sanbi")                    # true
##   GelShop.price(gel, true)                     # 40% of the full price, with the ingredient
##   GelShop.buy(save, bag, "night_sight_gel", true)   # {"ok", "reason", "item", "paid"}
##
## The shop keeps nothing in the save: the gel goes in the backpack, and
## what it does on a trip is the item's "use" (junk.json, Crafting.use_carried).

static var _config: Dictionary


static func config() -> Dictionary:
	if _config.is_empty():
		var f := FileAccess.open("res://data/gel_shop.json", FileAccess.READ)
		if f != null:
			var d: Variant = JSON.parse_string(f.get_as_text())
			_config = d if d is Dictionary else {}
	return _config


static func has_shop(place: String) -> bool:
	return Market.has_market(place) and place in config().get("places", [])


static func gels() -> Array:
	return config().get("gels", [])


static func gel(id: String) -> Dictionary:
	for g in gels():
		if str(g.id) == id:
			return g
	return {}


## The full price, or with the ingredient brought, its share of it.
static func price(g: Dictionary, bring: bool) -> int:
	var full := int(g.get("pearls", 0))
	if not bring:
		return full
	return maxi(roundi(full * float(config().get("bring_share", 0.4))), 1)


## The piece in `bag` that would be handed over for `g`, the least worth
## first, or {} when he has none. A fish counts at any size, never a Hash one.
static func ingredient(bag: Backpack, g: Dictionary) -> Dictionary:
	var want: Dictionary = g.get("bring", {})
	var fits := bag.fish().filter(func(p):
		if want.has("fish"):
			return str(p.get("data", {}).get("fish", "")) == str(want.fish)
		return str(p.item) == str(want.get("item", "")))
	if fits.is_empty():
		return {}
	fits.sort_custom(func(a, b): return int(a.get("data", {}).get("value", 0)) < int(b.get("data", {}).get("value", 0)))
	return fits[0]


## What he hands over, in words: the ingredient's name.
static func ingredient_name(g: Dictionary) -> String:
	var want: Dictionary = g.get("bring", {})
	if want.has("fish"):
		return TranslationServer.translate(str(FishCatalog.entry(str(want.fish)).get("name", want.fish)))
	return TranslationServer.translate(str(Junk.entry(str(want.get("item", ""))).get("name", "")))


## Buys gel `id`, bringing its ingredient or not. It goes in the backpack, so
## there has to be room. Returns {"ok", "reason" ("pearls", "ingredient",
## "room" or ""), "item", "paid"}.
static func buy(save: Dictionary, bag: Backpack, id: String, bring: bool) -> Dictionary:
	var out := {"ok": false, "reason": "", "item": "", "paid": 0}
	var g := gel(id)
	if g.is_empty():
		return out
	var cost := price(g, bring)
	if int(save.get("pearls", 0)) < cost:
		out.reason = "pearls"
		return out
	var given := ingredient(bag, g) if bring else {}
	if bring and given.is_empty():
		out.reason = "ingredient"
		return out
	if not given.is_empty():
		bag.remove(given)
	var item := str(g.item)
	var data := Junk.catch_data(Junk.entry(item), Crafting.worth(item, 0), str(save.get("location", "")))
	var piece := bag.add_to_hand(item, 0, data)
	var cell := bag.first_fit(piece)
	if cell.x < 0:
		# No room: undo, the ingredient back where it was.
		bag.remove(piece)
		if not given.is_empty():
			bag.pieces.append(given)
		out.reason = "room"
		return out
	bag.place(piece, cell)
	save.pearls = int(save.get("pearls", 0)) - cost
	save.play.backpack = bag.to_dict()
	out.ok = true
	out.item = item
	out.paid = cost
	return out
