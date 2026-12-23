class_name MarketMenu
extends Control
## The Market's menu in a town (Deovandski, 2026-12-13): the city pop-up's
## Market button opens it over the map, a second menu of buttons. The
## Fishmonger (fish and trinkets; it was "Market" until #787), the Fishing
## Store with a heart (the merchants' hearts), Camping (camps and backpacks),
## the Steen sellers and the Eguas each open the market screen with only their
## stalls (Market.section); the Tailor and Eat moved here from the pop-up.
## Back closes it; leaving a section's market comes back to it.
##
##   var menu := MarketMenu.open(self, "Sanbi")
##   menu.closed.connect(func(): ...)

signal closed

## The market screen sets it when Back leaves a section: the map opens the
## menu again.
static var reopen := false

const SECTIONS := ["market", "fishing_store", "camping", "steen", "eguas"]

var place := ""
var _box: VBoxContainer
var _stall: Sheet      # the fishmonger at his stall, in the town's colours (#822)
var _stall_art: Control
var _t := 0.0


static func open(from: Node, at: String) -> MarketMenu:
	var menu := MarketMenu.new()
	menu.place = at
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
	var bg := ColorRect.new()
	bg.color = Color("1b1a24")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 4)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Back"), close))
	top.add_child(UiParts.line(title("", place), 9, Color("f3e3b3")))
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 4
	scroll.offset_right = -4
	scroll.offset_top = 18
	scroll.offset_bottom = -2
	TapSize.under_bar(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 3)
	scroll.add_child(_box)
	move_to_front()
	_build()


func _process(delta: float) -> void:
	_t += delta
	if _stall_art != null and _stall_art.is_visible_in_tree() and not AccessSettings.calm:
		_stall_art.queue_redraw()


## The town's market at a glance (issue #822; Deovandski: "a market stall
## with fishes and someone behind it calling the player in. It will be colored
## according to the kingdoms colors"): the fishmonger at his stall at twice
## the size, and his call on a sign under it, like the tailor's.
func _add_stall() -> void:
	_stall = Sheet.open(Styles.fishmonger_sheet(place))
	if _stall == null:
		return
	_stall_art = Control.new()
	_stall_art.custom_minimum_size = _stall.size * 2.0
	_stall_art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_stall_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stall_art.draw.connect(func():
		_stall_art.draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
		# Reduce flashing and motion: he stands still, mid-call.
		_stall.draw(_stall_art, 2 if AccessSettings.calm else _stall.frame_at("call", _t), Vector2.ZERO))
	_box.add_child(_stall_art)
	var sign := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101d2c")
	style.border_color = Color("feae34")
	style.set_border_width_all(1)
	style.set_content_margin_all(3)
	sign.add_theme_stylebox_override("panel", style)
	sign.size_flags_horizontal = Control.SIZE_FILL   # a width to wrap in, if the call is long
	var keeper := get_node_or_null("/root/SaveManager")
	var day: int = int(keeper.data.play.get("day", 1)) if keeper != null else 1
	var words := UiParts.line(call_line(place, day), 8, Color("feae34"))
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign.add_child(words)
	_box.add_child(sign)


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


## The buttons, two to a row (three on a wide screen would crowd the words).
func _build() -> void:
	_add_stall()
	var tiles: Array[Button] = []
	for id in SECTIONS:
		var tile := UiParts.icon_tile(section_icon(id), section_name(id), section_name(id), _open_section.bind(id))
		tile.set_meta("section", id)
		if id == "market":
			add_hash_badge(tile, place, _save())
		Explain.attach(tile, func() -> Dictionary: return Explainers.market_section(id))
		tiles.append(tile)
	# The tailor shop (issues #576, #581) and the restaurant (issue #712),
	# moved here from the city pop-up.
	if Styles.has_shop(place):
		var tailor := UiParts.icon_tile(HudIcons.icon("styles"), tr("Tailor"), tr("Tailor shop"), func(): get_tree().change_scene_to_file("res://scenes/style_shop.tscn"))
		tailor.set_meta("section", "tailor")
		Explain.attach(tailor, func() -> Dictionary: return Explainers.place("styles"))
		tiles.append(tailor)
	# The toy store (issue #839): gifts for Itanema, sent home by Winga.
	if ItanemaCare.has_store(place):
		var toys := UiParts.icon_tile(HudIcons.icon("heart"), tr("Toy store"), tr("Toy store"), func():
			var panel := ItanemaPanel.open(self, place)
			panel.closed.connect(func(): closed.emit()))
		toys.set_meta("section", "toys")
		Explain.attach(toys, func() -> Dictionary: return {"title": tr("Toy store"), "text": tr("Gifts for Itanema, sent home to Sanbi by Winga. A gift now and then keeps her happy.")})
		tiles.append(toys)
	# The Nari Gel shop (issue #755): every kingdom and Forway.
	if GelShop.has_shop(place):
		var gels := UiParts.icon_tile(HudIcons.icon("gel_shop"), tr("Nari gels"), tr("Nari Gel shop"), func():
			var panel := GelShopPanel.open(self, place)
			panel.closed.connect(func(): closed.emit()))
		gels.set_meta("section", "gels")
		Explain.attach(gels, func() -> Dictionary: return {"title": tr("Nari Gel shop"), "text": tr("Nari gels at full price, or made for less when you bring the ingredient. They go in the backpack and go on by themselves on a trip.")})
		tiles.append(gels)
	# Goods to carry (issue #753): Sanbi Salt at Sanbi.
	if not Junk.shop_at(place).is_empty():
		var goods := UiParts.icon_tile(FishCatalog.art(str(Junk.shop_at(place)[0].item), 16), tr("Goods"), tr("Goods"), func():
			var panel := GoodsShopPanel.open(self, place)
			panel.closed.connect(func(): closed.emit()))
		goods.set_meta("section", "goods")
		Explain.attach(goods, func() -> Dictionary: return {"title": tr("Goods"), "text": tr("Things to carry for the craft bench, like Sanbi's salt for salting fish and roe.")})
		tiles.append(goods)
	if Food.has_restaurant(place):
		var eat := UiParts.icon_tile(HudIcons.icon("eat"), tr("Eat"), tr("Restaurant"), _open_restaurant)
		eat.set_meta("section", "eat")
		Explain.attach(eat, func() -> Dictionary: return Explainers.place("eat"))
		tiles.append(eat)
	var row: HBoxContainer
	for i in tiles.size():
		if i % 2 == 0:
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 3)
			_box.add_child(row)
		tiles[i].custom_minimum_size.y = maxf(tiles[i].custom_minimum_size.y, 30)
		row.add_child(tiles[i])
	# An odd one out keeps a tile's width, not the whole row.
	if tiles.size() % 2 == 1:
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(spacer)
	# The first step "Sell a fish" (#880): the Fishmonger glows, like Go
	# fishing in a new game.
	if IntroQuests.glows(_save(), "fishmonger"):
		Glow.on(tiles.filter(func(t): return str(t.get_meta("section", "")) == "market"))


## The save, looked up (the SaveManager autoload), so this script also
## compiles in a test run without the autoloads.
func _save() -> Dictionary:
	var keeper := get_node_or_null("/root/SaveManager")
	return keeper.data if keeper != null else {}


func _open_section(id: String) -> void:
	Market.after_trip = false
	Market.section = id
	get_tree().change_scene_to_file("res://scenes/market.tscn")


func _open_restaurant() -> void:
	var r := RestaurantPanel.open(self, place)
	r.closed.connect(func(): closed.emit())   # the map shows his energy and purse as the meal left them
