class_name MarketMenu
extends WheelMenu
## The Market's menu in a town (Deovandski, 2026-12-13), a wheel around its pin
## since 2026-12-25 (WheelMenu, RadialMenu: "it's going to pop up a radio style menu around
## that for the user to select What they want to do … see ark Survival
## Evolved"). The fishmonger calls from his stall in the middle, and the shops
## are around him: the Fishmonger (fish and trinkets; it was "Market" until
## #787), the Fishing Store with a heart (the merchants' hearts), Camping (camps
## and backpacks), the Steen sellers and the Eguas each open the market screen
## with only their stalls (Market.section); then what else the town has.
## Back closes it; leaving a section's market comes back to it, on that shop.
##
##   var menu := MarketMenu.open(self, "Sanbi", func() -> Vector2: return pin)
##   menu.closed.connect(func(): ...)

## The market screen sets it when Back leaves a section: the map opens the
## menu again.
static var reopen := false

const SECTIONS := ["market", "fishing_store", "camping", "steen", "eguas"]

## The shop he left it by, where the wheel starts when it opens again.
static var left_by := ""

var _acts := {}            # a shop's id -> what choosing it does


static func open(from: Node, at: String, pin := Callable()) -> MarketMenu:
	var menu := MarketMenu.new()
	menu.place = at
	menu.spare = Vector2.ZERO   # it stays right around its pin
	menu.sign_lines = 2
	menu._starts[""] = left_by
	left_by = ""
	return put(menu, from, pin) as MarketMenu


## A section's name on its button ("Fishing Store ♥": the merchants' hearts).
static func section_name(id: String) -> String:
	match id:
		"fishing_store":
			return TranslationServer.translate("Fishing Store") + " ♥"
		"camping":
			return TranslationServer.translate("Camping")
		"steen":
			return TranslationServer.translate("Steen Sellers")
		"eguas":
			return TranslationServer.translate("Eguas")
	return TranslationServer.translate("Fishmonger")   # the fish section (#787)


## The market screen's title for a section ("Sanbi market" for all of it).
static func section_title(id: String, at: String) -> String:
	var town := TranslationServer.translate(str(Travel.place(at).get("name", at)))
	match id:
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


static func section_icon(id: String) -> Texture2D:
	match id:
		"fishing_store":
			return Gear.icon("rod_light_pearl")
		"camping":
			return Gear.icon("camp_patched_tent")
		"steen":
			return HudIcons.icon("steen")
		"eguas":
			return Egua.icon("child")
	return HudIcons.icon("fishmonger")


func title() -> String:
	return section_title("", place)


func options() -> Array:
	return _shops()


## The fishmonger calling from his stall.
func middle(id: String) -> Control:
	return SheetArt.new(Styles.fishmonger_sheet(place), "call", 1.0) if id == "" else null


## His call on a sign (issue #822; Deovandski: "someone behind it calling the
## player in").
func words(_id: String) -> Array:
	return [UiParts.paragraph(call_line(place, int((_save.get("play", {}) as Dictionary).get("day", 1))), 8, Color("feae34"))]


func take(id: String) -> void:
	_acts[id].call()


## What the fishmonger calls out today: one of a few, the day's (the same in
## every game, #636).
static func call_line(at: String, day: int) -> String:
	var town := TranslationServer.translate(str(Travel.place(at).get("name", at)))
	var lines := [
		TranslationServer.translate("Fresh fish! Come and have a look!"),
		TranslationServer.translate("Fresh fish, fair prices in %s!") % town,
		TranslationServer.translate("Bring me your catch, I pay fair!"),
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("fishmonger|%d|%s" % [day, at])
	return lines[rng.randi_range(0, lines.size() - 1)]


## The little Hash Sanbi in `button`'s top right corner, at a market that buys
## Hash fish while Sinoi carries one (issue #880): the place card's Market
## button and the Fishmonger tile.
static func add_hash_badge(button: Control, at: String, save: Dictionary) -> void:
	if not Market.hash_badge(save, at):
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


## The shops of this town, for the wheel, the Fishmonger on top.
func _shops() -> Array:
	var out := []
	for id in SECTIONS:
		_add(out, id, section_icon(id), section_name(id), func() -> Dictionary: return Explainers.market_section(id), _open_section.bind(id))
	if Market.hash_badge(_save, place):
		out[0].badge = FishCatalog.art("hash_sanbi", 12)   # while he carries a Hash fish (#880)
	# The first step "Sell a fish" (#880): the Fishmonger glows, like Go
	# fishing in a new game.
	out[0].glow = IntroQuests.glows(_save, "fishmonger")
	# The tailor shop (issues #576, #581) and the restaurant (issue #712),
	# moved here from the city pop-up.
	if Styles.has_shop(place):
		_add(out, "tailor", HudIcons.icon("styles"), tr("Tailor"), func() -> Dictionary: return Explainers.place("styles"),
			func(): _over(TailorMenu.open(self, place)))
	# The toy store (issue #839): gifts for Itanema, sent home by Winga.
	if ItanemaCare.has_store(place):
		_add(out, "toys", HudIcons.icon("heart"), tr("Toy store"), {"title": tr("Toy store"), "text": tr("Gifts for Itanema, sent home to Sanbi by Winga. A gift now and then keeps her happy.")},
			func(): _over(ItanemaPanel.open(self, place)))
	# The Nari Gel shop (issue #755): every kingdom and Forway.
	if GelShop.has_shop(place):
		_add(out, "gels", HudIcons.icon("gel_shop"), tr("Nari gels"), {"title": tr("Nari Gel shop"), "text": tr("Nari gels at full price, or made for less when you bring the ingredient. They go in the backpack and go on by themselves on a trip.")},
			func(): _over(GelShopPanel.open(self, place)))
	# Goods to carry (issue #753): Sanbi Salt at Sanbi.
	if not Junk.shop_at(place).is_empty():
		_add(out, "goods", FishCatalog.art(str(Junk.shop_at(place)[0].item), 16), tr("Goods"), {"title": tr("Goods"), "text": tr("Things to carry for the craft bench, like Sanbi's salt for salting fish and roe.")},
			func(): _over(GoodsShopPanel.open(self, place)))
	if Food.has_restaurant(place):
		_add(out, "eat", HudIcons.icon("eat"), tr("Eat"), func() -> Dictionary: return Explainers.place("eat"),
			func(): _over(RestaurantPanel.open(self, place)))
	return out


## `about` is what its What's this? says: a dictionary, or what gives one.
func _add(out: Array, id: String, icon: Texture2D, called: String, about: Variant, act: Callable) -> void:
	out.append({"id": id, "icon": icon, "name": called, "about": about if about is Callable else func() -> Dictionary: return about})
	_acts[id] = act


## A shop that opens over the wheel: when it closes, the map shows his energy
## and purse as it left them, and so does the bar.
func _over(panel: Node) -> void:
	panel.closed.connect(func():
		_read_save()
		changed.emit())


func _open_section(id: String) -> void:
	Market.after_trip = false
	Market.section = id
	left_by = id
	get_tree().change_scene_to_file("res://scenes/market.tscn")
