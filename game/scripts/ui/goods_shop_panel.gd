class_name GoodsShopPanel
extends Control
## A market's goods to carry (issue #753; junk.json rules "shop"): Sanbi
## Salt at Sanbi, for salting fish and roe at the craft bench. Each with its
## price and a Buy button; it goes in the backpack. A tab for each on the
## shops' shared shape (ShopFrame, issue #1070). Back closes it.
##
##   var panel := GoodsShopPanel.open(self, "Sanbi")
##   panel.closed.connect(func(): ...)

signal closed

var place := ""
var _save: Dictionary
var _bag: Backpack
var _frame: ShopFrame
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
	_frame = ShopFrame.new(tr("Goods"), tr("< Back"), close, Color("f3e3b3"), Color("16202a"))
	_frame.fill = _fill
	add_child(_frame)
	var counter := CounterArt.new(Styles.goods_vendor_sheet(place))
	counter.show_things(Junk.shop_at(place).map(func(s): return FishCatalog.art(str(s.item), 16)))
	_frame.picture(counter)
	move_to_front()
	_build()


func close() -> void:
	get_node("/root/SaveManager").save_local()
	closed.emit()
	queue_free()


func pad_first() -> Control:
	return _frame.first()


func _build() -> void:
	_frame.clear_side()
	_frame.say(_note if _note != "" else tr("What are you after?"), Color("ffd166") if _note != "" else Color("d7e6ec"))
	_frame.show_tabs(Junk.shop_at(place).map(func(s): return {"id": str(s.item), "icon": FishCatalog.art(str(s.item), 16), "text": tr(str(Junk.entry(str(s.item)).get("name", s.item)))}))


## One good: what it is, how many he has and Buy.
func _fill(item: String, body: VBoxContainer) -> void:
	var e := Junk.entry(item)
	var held := _bag.fish().filter(func(p): return str(p.item) == item).size()
	body.set_meta("goods", item)
	body.add_child(ShopFrame.heading(FishCatalog.art(item, 16), tr(str(e.get("name", item)))))
	body.add_child(UiParts.paragraph(tr(str(e.get("lore", ""))), 7, Color("9fc3d6")))
	body.add_child(UiParts.paragraph(tr("In your backpack: %d") % held, 7, Color("c0cbdc")))
	var pearls := int(Junk.shop_at(place).filter(func(s): return str(s.item) == item)[0].pearls)
	var b := Money.button(tr("Buy: %s"), [pearls], func(): _buy(item), 8)
	b.disabled = int(_save.get("pearls", 0)) < pearls
	b.set_meta("buy", item)
	body.add_child(b)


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
