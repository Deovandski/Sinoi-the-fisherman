class_name TownShops
extends RefCounted
## The shops of a town, each in a building of its own (white paper chapter 9,
## "The shops"; Deovandski, 2026-12-31: "move away from the radial selection on
## shops and instead have physical shops on each map"). Until then they were
## slices of a wheel around the market's pin.
##
## Where each stands is the lore's: Vraki Atlas puts a spot of the shop's kind
## in every town that has one, and data/city_points.json 'kinds' says which
## shop it is here. The market square is still there and sells what all of its
## SECTIONS do, at one counter, so a town with no building for one of them
## (Waterfall's Steen seller, the Eguas where there's no stable) sells it there.
##
##   TownShops.at("Sanbi")                    # ["fishmonger", "fishing_store", …]
##   TownShops.on_square("camping")           # true: the market sells it too
##   TownShops.section("fishmonger")          # "market", for Market.section
##   TownShops.called("camping")              # "Camping"

## The shops that are stalls of the market: a shop's id -> its section of
## markets.json, which the market screen opens on.
const SECTIONS := {"fishmonger": "market", "fishing_store": "fishing_store", "camping": "camping", "steen": "steen", "eguas": "eguas"}

## The shop the map opens on, once (his first fish, then Market).
static var go_to := ""


## Every shop a town has, the market's first. Closed ones aren't there.
static func at(place: String) -> Array:
	var out := []
	if Market.has_market(place):
		out.append_array(SECTIONS.keys())
	if Styles.has_shop(place):
		out.append("styles")
	if ItanemaCare.has_store(place):
		out.append("toys")
	if GelShop.has_shop(place):
		out.append("gels")
	if not Junk.shop_at(place).is_empty():
		out.append("goods")
	if Food.has_restaurant(place):
		out.append("eat")
	return out


static func on_square(id: String) -> bool:
	return SECTIONS.has(id)


static func section(id: String) -> String:
	return str(SECTIONS.get(id, ""))


## A shop's name ("Fishing Store ♥": the merchants' hearts).
static func called(id: String) -> String:
	match id:
		"fishing_store":
			return TranslationServer.translate("Fishing Store") + " ♥"
		"camping":
			return TranslationServer.translate("Camping")
		"steen":
			return TranslationServer.translate("Steen Sellers")
		"eguas":
			return TranslationServer.translate("Eguas")
		"styles":
			return TranslationServer.translate("Tailor shop")
		"toys":
			return TranslationServer.translate("Toy store")
		"gels":
			return TranslationServer.translate("Nari Gel shop")
		"goods":
			return TranslationServer.translate("Goods")
		"eat":
			return TranslationServer.translate("Restaurant")
	return TranslationServer.translate("Fishmonger")   # the fish section (#787)


static func icon(id: String, place := "") -> Texture2D:
	match id:
		"fishing_store":
			return Gear.icon("rod_light_pearl")
		"camping":
			return Gear.icon("camp_patched_tent")
		"eguas":
			return Egua.icon("child")
		"toys":
			return HudIcons.icon("heart")
		"gels":
			return HudIcons.icon("gel_shop")
		"goods":
			var sold := Junk.shop_at(place)
			return FishCatalog.art(str(sold[0].item), 16) if not sold.is_empty() else HudIcons.icon("market")
	return HudIcons.icon(id)


## What holding it (or Y, or the right button) says.
static func about(id: String) -> Dictionary:
	var text := ""
	match id:
		"toys":
			text = TranslationServer.translate("Gifts for Itanema, sent home to Sanbi by Winga. A gift now and then keeps her happy.")
		"gels":
			text = TranslationServer.translate("Nari gels at full price, or made for less when you bring the ingredient. They go in the backpack and go on by themselves on a trip.")
		"goods":
			text = TranslationServer.translate("Things to carry for the craft bench, like Sanbi's salt for salting fish and roe.")
		_:
			return Explainers.market_section(id) if on_square(id) else Explainers.place(id)
	return {"title": called(id), "text": text}


## The market screen's title for a section ("Sanbi market" for all of it).
static func title(of_section: String, place: String) -> String:
	var town := TranslationServer.translate(str(Travel.place(place).get("name", place)))
	match of_section:
		"fishing_store":
			return TranslationServer.translate("%s fishing store") % town
		"camping":
			return TranslationServer.translate("%s camping") % town
		"steen":
			return TranslationServer.translate("%s Steen sellers") % town
		"eguas":
			return TranslationServer.translate("%s Eguas") % town
		"market":
			return TranslationServer.translate("%s fishmonger") % town
	return TranslationServer.translate("%s market") % town


## What the fishmonger calls out today (issue #822; Deovandski: "someone behind
## it calling the player in"): one of a few, the day's (the same in every game,
## #636).
static func call_line(place: String, day: int) -> String:
	var town := TranslationServer.translate(str(Travel.place(place).get("name", place)))
	var lines := [
		TranslationServer.translate("Fresh fish! Come and have a look!"),
		TranslationServer.translate("Fresh fish, fair prices in %s!") % town,
		TranslationServer.translate("Bring me your catch, I pay fair!"),
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("fishmonger|%d|%s" % [day, place])
	return lines[rng.randi_range(0, lines.size() - 1)]


## The little Hash Sanbi in `button`'s top right corner, at a market that buys
## Hash fish while Sinoi carries one (issue #880), where a town has no picture.
static func add_hash_badge(button: Control, place: String, save: Dictionary) -> void:
	if not Market.hash_badge(save, place):
		return
	var badge := TextureRect.new()
	badge.texture = FishCatalog.art("hash_sanbi", 12)
	badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	badge.offset_left = -13
	badge.offset_top = 1
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.set_meta("hash_badge", true)
	button.add_child(badge)
	button.tooltip_text = TranslationServer.translate("Market: buys Hash fish, and pays extra")
