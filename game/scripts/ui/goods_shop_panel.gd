class_name GoodsShopPanel
extends Control
## A market's goods to carry (issue #753; junk.json rules "shop"): Sanbi
## Salt at Sanbi, for salting fish and roe at the craft bench. Each with its
## price and a Buy button; it goes in the backpack. Back closes it.
##
##   var panel := GoodsShopPanel.open(self, "Sanbi")
##   panel.closed.connect(func(): ...)

signal closed

var place := ""
var _save: Dictionary
var _bag: Backpack
var _box: VBoxContainer
var _note := ""


static func open(from: Node, at: String) -> GoodsShopPanel:
	var panel := GoodsShopPanel.new()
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
	top.add_child(UiParts.line(tr("Goods"), 9, Color("f3e3b3")))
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
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	if _note != "":
		_box.add_child(UiParts.paragraph(_note, 8, Color("ffd166")))
	_box.add_child(Money.text(tr("Purse: %s"), [int(_save.get("pearls", 0))], 7, Color("ffd166")))
	for s in Junk.shop_at(place):
		_box.add_child(_card(s))


func _card(s: Dictionary) -> PanelContainer:
	var item := str(s.item)
	var e := Junk.entry(item)
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1f2c38")
	style.border_color = Color("5a8a9c")
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	card.add_theme_stylebox_override("panel", style)
	card.set_meta("goods", item)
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
	var held := _bag.fish().filter(func(p): return str(p.item) == item).size()
	col.add_child(UiParts.paragraph(tr("In your backpack: %d") % held, 7, Color("c0cbdc")))
	var b := Money.button(tr("Buy: %s"), [int(s.pearls)], func(): _buy(item), 8)
	b.disabled = int(_save.get("pearls", 0)) < int(s.pearls)
	b.set_meta("buy", item)
	col.add_child(b)
	return card


func _buy(item: String) -> void:
	var r := Junk.buy(_save, _bag, item, place)
	match str(r.reason):
		"room":
			_note = tr("There's no room in the backpack.")
		"pearls":
			_note = tr("Not enough balls.")
		"":
			_note = tr("In your backpack: %s.") % tr(str(Junk.entry(item).get("name", "")))
			Sound.play("coins")
			get_node("/root/SaveManager").save_local()
	_build()
