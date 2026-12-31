class_name MarketMenu
extends WheelMenu
## Related shops that stand together in a town of Sanbi's or Gandew's culture
## (TownMarkets), as a wheel around the one button between them (Deovandski,
## 2026-12-31, #1181: "the buildings that are related are so close to one another
## that makes sense to just make a single button interface that sits between
## these buildings and have a wheel selector"). Until that day every shop of a
## town was on one wheel; a shop that stands by itself has its own door.
##
##   MarketMenu.open(self, "Sanbi", pin, func() -> Vector2: return spot, open_service)
##
## Back from a shop is this wheel again, on that shop: over the town by itself,
## and from the market's screen through `reopen`.

## The pin's id the market's screen was opened from, and the shop: the map opens
## the wheel again (PlayMap).
static var reopen := {}

var _pin: Dictionary
var _enter: Callable       # opens a shop by its id


static func open(from: Node, at: String, town_pin: Dictionary, spot: Callable, enter: Callable, on := "") -> MarketMenu:
	var menu := MarketMenu.new()
	menu.place = at
	menu._pin = town_pin
	menu._enter = enter
	menu.sign_lines = 2
	menu._starts[""] = on
	return put(menu, from, spot) as MarketMenu


func title() -> String:
	return str(_pin.title)


func options() -> Array:
	var out := []
	for s in TownServices.at(_save, place):
		var id := str(s.id)
		if (_pin.shops as Array).has(id):
			out.append({"id": id, "icon": s.icon, "name": str(s.caption), "about": func() -> Dictionary: return TownShops.about(id)})
			if id == "fishmonger":
				out.back().glow = FirstCatch.market_glows(_save, place)
				if Market.hash_badge(_save, place):
					out.back().badge = FishCatalog.art("hash_sanbi", 12)   # while he carries a Hash fish (#880)
	return out


## The fishmonger calling from his stall, where he's one of them; else what the
## picked shop sells.
func middle(id: String) -> Control:
	if (_pin.shops as Array).has("fishmonger"):
		return SheetArt.new(Styles.fishmonger_sheet(place), "call", 1.0) if id == "" else null
	if id == "":
		return null
	var art := TextureRect.new()
	art.texture = TownShops.icon(id, place)
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.custom_minimum_size = art.texture.get_size() * 2.0
	return art


func words(_id: String) -> Array:
	return [UiParts.paragraph(str(_pin.line), 8, Color("feae34"))]


func take(id: String) -> void:
	if TownShops.on_square(id):   # the market has a screen of its own
		reopen = {"pin": str(_pin.id), "shop": id}
		_enter.call(id)
		return
	_enter.call(id)
	var shop := TopPanel.find(get_tree())
	if shop != null and shop != self and shop.has_signal("closed"):
		shop.closed.connect(refresh)   # what he paid there shows on the purse
