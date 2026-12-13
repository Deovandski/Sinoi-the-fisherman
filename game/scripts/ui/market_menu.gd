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
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 3)
	scroll.add_child(_box)
	move_to_front()
	_build()


func close() -> void:
	closed.emit()
	queue_free()


## The buttons, two to a row (three on a wide screen would crowd the words).
func _build() -> void:
	var tiles: Array[Button] = []
	for id in SECTIONS:
		var tile := UiParts.icon_tile(section_icon(id), section_name(id), section_name(id), _open_section.bind(id))
		tile.set_meta("section", id)
		if id == "market" and Market.wants_hash(place):
			var notice := TextureRect.new()
			notice.texture = HudIcons.icon("notice")
			notice.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			notice.offset_left = -7
			notice.offset_top = 1
			notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.add_child(notice)
		Explain.attach(tile, func() -> Dictionary: return Explainers.market_section(id))
		tiles.append(tile)
	# The tailor shop (issues #576, #581) and the restaurant (issue #712),
	# moved here from the city pop-up.
	if Styles.has_shop(place):
		var tailor := UiParts.icon_tile(HudIcons.icon("styles"), tr("Tailor"), tr("Tailor shop"), func(): get_tree().change_scene_to_file("res://scenes/style_shop.tscn"))
		tailor.set_meta("section", "tailor")
		Explain.attach(tailor, func() -> Dictionary: return Explainers.place("styles"))
		tiles.append(tailor)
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


func _open_section(id: String) -> void:
	Market.after_trip = false
	Market.section = id
	get_tree().change_scene_to_file("res://scenes/market.tscn")


func _open_restaurant() -> void:
	var r := RestaurantPanel.open(self, place)
	r.closed.connect(func(): closed.emit())   # the map shows his energy and purse as the meal left them
