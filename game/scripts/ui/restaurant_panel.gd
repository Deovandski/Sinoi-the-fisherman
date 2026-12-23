class_name RestaurantPanel
extends Control
## A town's restaurant (issue #712): the dishes it serves from the World
## Lore (Food.menu), each with its price and the energy it gives back. Eat
## one here, or take a snack away in the backpack for a fishing trip. Back
## closes it.
##
##   var place := RestaurantPanel.open(self, "Sanbi")
##   place.closed.connect(func(): ...)

signal closed

var place := ""
var _save: Dictionary
var _bag: Backpack
var _box: VBoxContainer
var _note := ""
var _note_color := Color("ffd166")


static func open(from: Node, at: String) -> RestaurantPanel:
	var panel := RestaurantPanel.new()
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
	top.add_child(UiParts.line(tr("Restaurant"), 9, Color("f3e3b3")))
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
	var energy := int(_save.play.get("energy", 0))
	_box.add_child(UiParts.paragraph(tr("In %s.") % tr(place) + " " + tr("Eat here for energy now, or take a snack for the next fishing trip."), 7, Color("c0cbdc")))
	_box.add_child(UiParts.paragraph(tr("Energy: %d%%.") % Battery.percent(Battery.fraction_of(_save)), 7, Color("63c74d") if energy > 0 else Color("f6757a")))
	_box.add_child(Money.text(tr("Purse: %s"), [int(_save.get("pearls", 0))], 7, Color("ffd166")))
	if _note != "":
		_box.add_child(UiParts.paragraph(_note, 8, _note_color))
	var pack := Food.refillable(_bag, place)
	if not pack.is_empty():
		_box.add_child(_refill_card(pack))
	for d in Food.menu(place):
		_box.add_child(_card(d))


func _card(d: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("262435")
	style.border_color = Color("8b6d9c")
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	card.add_theme_stylebox_override("panel", style)
	card.set_meta("dish", str(d.id))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 3)
	var art := Food.icon(d)   # every dish has one, eaten here or taken away (#1072)
	if art != null:
		var pic := TextureRect.new()
		pic.texture = art
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(pic)
	head.add_child(UiParts.line(tr(str(d.name)), 9, Color("f3e3b3")))
	col.add_child(head)
	col.add_child(UiParts.paragraph(tr(str(d.about)), 7, Color("9fc3d6")))
	var gives := tr("Fills his energy.") if bool(d.get("full", false)) else tr("+%d%% energy.") % Battery.share(int(d.energy), _save)
	if int(d.get("uses", 1)) > 1:
		gives = tr("Feeds him %d times during a trip, +%d%% energy each.") % [int(d.uses), Battery.share(int(d.energy), _save)]
	col.add_child(UiParts.paragraph(gives, 7, Color("63c74d")))
	col.add_child(Money.text(tr("Costs %s"), [int(d.pearls)], 7, Color("ffd166")))
	var row := UiParts.flow_row(3)
	if int(d.get("uses", 1)) <= 1:
		var eat := UiParts.button(tr("Eat here"), func(): _eat(d), 8)
		eat.disabled = Food.why_not(_save, _bag, d, false) != ""
		eat.set_meta("eat", str(d.id))
		row.add_child(eat)
	if bool(d.get("take", false)):
		var take := UiParts.button(tr("Take away"), func(): _take(d), 8)
		take.disabled = Food.why_not(_save, _bag, d, true) != ""
		take.set_meta("take", str(d.id))
		row.add_child(take)
	col.add_child(row)
	# Why the main button is off: the pack's Take away, any other dish's Eat here.
	var why := Food.why_not(_save, _bag, d, int(d.get("uses", 1)) > 1)
	if why != "":
		col.add_child(UiParts.paragraph(why, 7, Color("f6a66f")))
	return card


func _refill_card(piece: Dictionary) -> PanelContainer:
	var d := Food.dish(str(piece.item))
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("262435")
	style.border_color = Color("ffd166")
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	card.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	card.add_child(col)
	var left := int((piece.get("data", {}) as Dictionary).get("left", 0))
	col.add_child(UiParts.paragraph(tr("His %s has %d of %d left.") % [tr(str(d.name)), left, int(d.get("uses", 1))], 7, Color("f3e3b3")))
	var b := Money.button(tr("Refill it for %s"), [int(d.get("refill", 0))], func(): _refill(piece), 8)
	b.disabled = int(_save.get("pearls", 0)) < int(d.get("refill", 0))
	b.set_meta("refill", str(d.id))
	col.add_child(b)
	return card


func _eat(d: Dictionary) -> void:
	var bars := Food.eat_here(_save, d)
	if bars < 0:
		return
	Sound.play("coins")
	_note = tr("Sinoi eats the %s: +%d%% energy.") % [tr(str(d.name)), Battery.share(bars, _save)]
	_note_color = Color("63c74d")
	get_node("/root/SaveManager").save_local()
	_build()
	# Word of a legend over the meal (#728).
	if RumourCard.from_town(self, _save, place, int(_save.play.get("day", 1)), "meal", tr("A rumour over a meal"), Callable()):
		get_node("/root/SaveManager").save_local()


func _take(d: Dictionary) -> void:
	if not Food.take_away(_save, _bag, d):
		return
	Sound.play("pack")
	_note = tr("The %s goes in his backpack, for the next fishing trip.") % tr(str(d.name))
	_note_color = Color("ffd166")
	get_node("/root/SaveManager").save_local()
	_build()


func _refill(piece: Dictionary) -> void:
	if not Food.refill(_save, _bag, piece):
		return
	Sound.play("coins")
	_note = tr("Refilled.")
	_note_color = Color("ffd166")
	get_node("/root/SaveManager").save_local()
	_build()
