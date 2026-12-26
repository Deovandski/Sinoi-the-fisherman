class_name MarketMenu
extends Control
## The Market's menu in a town (Deovandski, 2026-12-13), a wheel around its pin
## since 2026-12-25 (RadialMenu: "it's going to pop up a radio style menu around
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

signal closed

## The market screen sets it when Back leaves a section: the map opens the
## menu again.
static var reopen := false

const SECTIONS := ["market", "fishing_store", "camping", "steen", "eguas"]

## The shop he left it by, where the wheel starts when it opens again.
static var left_by := ""

const BAR := Color("1b1a24")
const SIGN_LEAST := 64.0   # the call's sign is beside the wheel if there's this much room

var place := ""
var around := Callable()   # where the market's pin is on the screen, if it shows
var wheel: RadialMenu
var _acts := {}            # a shop's id -> what choosing it does
var _purse := Money.new(0, 8, Color("ffd166"))
var _sign: PanelContainer
var _call: Label


static func open(from: Node, at: String, pin := Callable()) -> MarketMenu:
	var menu := MarketMenu.new()
	menu.place = at
	menu.around = pin
	var host: Node = from.get_tree().current_scene if from.get_tree().current_scene != null else from.get_tree().root
	host.add_child(menu)
	return menu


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
static func title(id: String, at: String) -> String:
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


func _ready() -> void:
	add_to_group("closes_on_back")   # back closes it (BackNav, issue #108)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.build()
	var dim := ColorRect.new()   # the town still shows behind the wheel
	dim.color = Color(0.03, 0.05, 0.09, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var stack := VBoxContainer.new()
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.add_theme_constant_override("separation", 0)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stack)
	stack.add_child(_bar())
	wheel = RadialMenu.new()
	wheel.options = _shops()
	wheel.around = around
	wheel.middle = SheetArt.new(Styles.fishmonger_sheet(place), "call", 1.0)
	wheel.start = left_by
	left_by = ""
	wheel.chosen.connect(func(id: String): _acts[id].call())
	wheel.dismissed.connect(close)
	stack.add_child(wheel)
	_add_sign()
	wheel.laid_out.connect(_place_sign)
	_place_sign()
	move_to_front()


## The way out, the title and the purse, over the map's own bar.
func _bar() -> PanelContainer:
	var bar := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = BAR
	style.set_content_margin_all(2)
	bar.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	bar.add_child(row)
	row.add_child(UiParts.back_button(tr("< Back"), close))
	row.add_child(UiParts.line(title("", place), 9, Color("f3e3b3")))
	_purse.amount = int(_save().get("pearls", 0))
	row.add_child(_purse)
	return bar


## The fishmonger's call on a sign (issue #822; Deovandski: "someone behind it
## calling the player in"), beside the wheel or under it.
func _add_sign() -> void:
	_sign = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101d2c")
	style.border_color = Color("feae34")
	style.set_border_width_all(1)
	style.set_content_margin_all(3)
	_sign.add_theme_stylebox_override("panel", style)
	_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_call = UiParts.paragraph(call_line(place, int((_save().get("play", {}) as Dictionary).get("day", 1))), 8, Color("feae34"))
	_call.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sign.add_child(_call)
	wheel.add_child(_sign)
	_sign.minimum_size_changed.connect(func(): _place_sign.call_deferred())   # its words wrapped


## Under the wheel (or over it) on an upright screen; on a wide one on the side
## with more room, or not at all.
func _place_sign() -> void:
	var out := wheel.rim + RadialMenu.MARGIN + 3.0
	var c := wheel.centre
	if ScreenFit.landscape(wheel.size):
		var before := c.x - out
		var after := wheel.size.x - c.x - out
		var room := maxf(before, after) - 3.0
		_sign.visible = room >= SIGN_LEAST
		var w := _fit_sign(room, 2)
		_sign.position = Vector2(c.x + out if after > before else c.x - out - w, c.y - _sign.size.y / 2.0).round()
	else:
		_sign.visible = true
		_fit_sign(wheel.size.x - 8.0, 1)
		var under := c.y + out + 2.0
		_sign.position = Vector2((wheel.size.x - _sign.size.x) / 2.0, under if under + _sign.size.y <= wheel.size.y else c.y - out - 2.0 - _sign.size.y).round()


## As wide as his words need on so many lines, up to `most`. Returns the width.
func _fit_sign(most: float, lines: int) -> float:
	var w := minf(most, RadialMenu.wrapped(_call.text, _call.get_theme_font("font"), _call.get_theme_font_size("font_size"), lines) + 10.0)
	_sign.custom_minimum_size.x = w
	_sign.size = Vector2(w, _sign.get_combined_minimum_size().y)
	return w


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


func close() -> void:
	closed.emit()
	queue_free()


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
	if Market.hash_badge(_save(), place):
		out[0].badge = FishCatalog.art("hash_sanbi", 12)   # while he carries a Hash fish (#880)
	# The first step "Sell a fish" (#880): the Fishmonger glows, like Go
	# fishing in a new game.
	out[0].glow = IntroQuests.glows(_save(), "fishmonger")
	# The tailor shop (issues #576, #581) and the restaurant (issue #712),
	# moved here from the city pop-up.
	if Styles.has_shop(place):
		_add(out, "tailor", HudIcons.icon("styles"), tr("Tailor"), func() -> Dictionary: return Explainers.place("styles"),
			func():
				reopen = true   # and back to the wheel, as from the others
				left_by = "tailor"
				get_tree().change_scene_to_file("res://scenes/style_shop.tscn"))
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
func _add(out: Array, id: String, icon: Texture2D, words: String, about: Variant, act: Callable) -> void:
	out.append({"id": id, "icon": icon, "name": words, "about": about if about is Callable else func() -> Dictionary: return about})
	_acts[id] = act


## A shop that opens over the wheel: when it closes, the map shows his energy
## and purse as it left them, and so does the bar.
func _over(panel: Node) -> void:
	panel.closed.connect(func():
		closed.emit()
		_purse.amount = int(_save().get("pearls", 0)))


func prompts() -> Array:
	return [["move", tr("Move")], ["ui_accept", str(wheel.options[wheel.at].name) if wheel.at >= 0 else tr("Select")], ["ui_explain", tr("What's this?")], ["ui_cancel", tr("Back")]]


## The save, looked up (the SaveManager autoload), so this script also
## compiles in a test run without the autoloads.
func _save() -> Dictionary:
	var keeper := get_node_or_null("/root/SaveManager")
	return keeper.data if keeper != null else {}


func _open_section(id: String) -> void:
	Market.after_trip = false
	Market.section = id
	left_by = id
	get_tree().change_scene_to_file("res://scenes/market.tscn")
