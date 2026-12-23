class_name GelShopPanel
extends Control
## A Nari Gel shop (issue #755; data/gel_shop.json, GelShop): each gel at
## full price, or for less when Sinoi brings its ingredient (Deovandski: "he
## can bring these items for a Nari Gel Shop to get them to craft it for him
## at a cheaper price than just buying the gel"). What he buys goes in his
## backpack and goes on by itself on a trip, like Cut Bait. A tab for each
## gel on the shops' shared shape (ShopFrame, issue #1070). Back closes it.
##
##   var panel := GelShopPanel.open(self, "Sanbi")
##   panel.closed.connect(func(): ...)

signal closed

var place := ""
var _save: Dictionary
var _bag: Backpack
var _frame: ShopFrame
var _note := ""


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
	_frame = ShopFrame.new(tr("Nari Gel shop"), tr("< Back"), close, Color("f3e3b3"), Color("16202a"))
	_frame.fill = _fill
	add_child(_frame)
	_frame.picture(GelVendorArt.new(place))   # who's behind the counter (#1071)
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
	if _note != "":
		_frame.say(_note, Color("ffd166"))
	else:
		_frame.say(tr("Nari gels, made here. Bring the ingredient and the shop makes it for less."), Color("c0cbdc"), 7)
	_frame.show_tabs(GelShop.gels().map(func(g): return {"id": str(g.id), "icon": FishCatalog.art(str(g.item), 16), "text": tr(str(Junk.entry(str(g.item)).get("name", g.item)))}))


## One gel: what it does, Buy, and Bring for less with its ingredient.
func _fill(id: String, body: VBoxContainer) -> void:
	var g: Dictionary = GelShop.gels().filter(func(x): return str(x.id) == id)[0]
	var item := str(g.item)
	var e := Junk.entry(item)
	body.set_meta("gel", id)
	body.add_child(ShopFrame.heading(FishCatalog.art(item, 16), tr(str(e.get("name", item)))))
	body.add_child(UiParts.paragraph(tr(str(e.get("lore", ""))), 7, Color("9fc3d6")))
	body.add_child(UiParts.paragraph(Pocket.when(item), 7, Color("63c74d")))
	var purse := int(_save.get("pearls", 0))
	var has := not GelShop.ingredient(_bag, g).is_empty()
	var bring := Money.button(tr("Bring %s: %s") % [GelShop.ingredient_name(g), "%s"], [GelShop.price(g, true)], func(): _buy(g, true), 8)
	bring.disabled = not has or purse < GelShop.price(g, true)
	bring.set_meta("bring", id)
	bring.set_meta("pad_start", true)   # with the ingredient in the backpack, the cheaper way
	var full := Money.button(tr("Buy: %s"), [GelShop.price(g, false)], func(): _buy(g, false), 8)
	full.disabled = purse < GelShop.price(g, false)
	full.set_meta("buy", id)
	body.add_child(full)
	body.add_child(bring)
	if not has:
		body.add_child(UiParts.paragraph(tr("You have no %s in your backpack.") % GelShop.ingredient_name(g), 7, Color("8b9bb4")))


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
