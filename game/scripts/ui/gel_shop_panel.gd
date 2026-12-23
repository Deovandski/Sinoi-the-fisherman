class_name GelShopPanel
extends Control
## A Nari Gel shop (issue #755; data/gel_shop.json, GelShop): each gel at
## full price, or for less when Sinoi brings its ingredient (Deovandski: "he
## can bring these items for a Nari Gel Shop to get them to craft it for him
## at a cheaper price than just buying the gel"). What he buys goes in his
## backpack and goes on by itself on a trip, like Cut Bait. Back closes it.
##
##   var panel := GelShopPanel.open(self, "Sanbi")
##   panel.closed.connect(func(): ...)

signal closed

var place := ""
var _save: Dictionary
var _bag: Backpack
var _box: VBoxContainer
var _note := ""
var _vendor: GelVendorArt


static func open(from: Node, at: String) -> GelShopPanel:
	var panel := GelShopPanel.new()
	panel.place = at
	var host: Node = from.get_tree().current_scene if from.get_tree().current_scene != null else from.get_tree().root
	host.add_child(panel)
	return panel


func _ready() -> void:
	add_to_group("closes_on_back")   # back closes it (BackNav, issue #108)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	_bag = Bags.backpack(_save.play)
	var bg := ColorRect.new()
	bg.color = Color("16202a")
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
	top.add_child(UiParts.line(tr("Nari Gel shop"), 9, Color("f3e3b3")))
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
	_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_box)
	move_to_front()
	_build()


func close() -> void:
	get_node("/root/SaveManager").save_local()
	closed.emit()
	queue_free()


func _build() -> void:
	if _vendor == null:   # who's behind the counter (#1071); kept when the list is built again, so the loop runs on
		_vendor = GelVendorArt.new(place)
		_box.add_child(_vendor)
	for c in _box.get_children():
		if c == _vendor:
			continue
		_box.remove_child(c)
		c.queue_free()
	_box.add_child(UiParts.paragraph(tr("Nari gels, made here. Bring the ingredient and the shop makes it for less."), 7, Color("c0cbdc")))
	if _note != "":
		_box.add_child(UiParts.paragraph(_note, 8, Color("ffd166")))
	_box.add_child(Money.text(tr("Purse: %s"), [int(_save.get("pearls", 0))], 7, Color("ffd166")))
	for g in GelShop.gels():
		_box.add_child(_card(g))


func _card(g: Dictionary) -> PanelContainer:
	var item := str(g.item)
	var e := Junk.entry(item)
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1f2c38")
	style.border_color = Color("5a8a9c")
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	card.add_theme_stylebox_override("panel", style)
	card.set_meta("gel", str(g.id))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	var pic := TextureRect.new()
	pic.texture = FishCatalog.art(item, 16)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.custom_minimum_size = Vector2(16, 16)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(pic)
	var name := UiParts.line(tr(str(e.get("name", item))), 9, Color("f3e3b3"))
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name)
	col.add_child(head)
	col.add_child(UiParts.paragraph(tr(str(e.get("lore", ""))), 7, Color("9fc3d6")))
	col.add_child(UiParts.paragraph(Pocket.when(item), 7, Color("63c74d")))
	var purse := int(_save.get("pearls", 0))
	var full := Money.button(tr("Buy: %s"), [GelShop.price(g, false)], func(): _buy(g, false), 8)
	full.disabled = purse < GelShop.price(g, false)
	full.set_meta("buy", str(g.id))
	col.add_child(full)
	var has := not GelShop.ingredient(_bag, g).is_empty()
	var bring := Money.button(tr("Bring %s: %s") % [GelShop.ingredient_name(g), "%s"], [GelShop.price(g, true)], func(): _buy(g, true), 8)
	bring.disabled = not has or purse < GelShop.price(g, true)
	bring.set_meta("bring", str(g.id))
	col.add_child(bring)
	if not has:
		col.add_child(UiParts.paragraph(tr("You have no %s in your backpack.") % GelShop.ingredient_name(g), 7, Color("8b9bb4")))
	return card


func _buy(g: Dictionary, bring: bool) -> void:
	var r := GelShop.buy(_save, _bag, str(g.id), bring)
	match str(r.reason):
		"room":
			_note = tr("There's no room in the backpack.")
		"pearls":
			_note = tr("Not enough balls.")
		"ingredient":
			_note = tr("You have no %s in your backpack.") % GelShop.ingredient_name(g)
		_:
			_note = tr("In your backpack: %s.") % tr(str(Junk.entry(str(r.item)).get("name", "")))
			Sound.play("coins")
			get_node("/root/SaveManager").save_local()
	_build()
