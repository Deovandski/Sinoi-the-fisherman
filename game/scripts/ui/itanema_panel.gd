class_name ItanemaPanel
extends Control
## Itanema's panel (issue #839): her handheld, how she is, her keep and her
## last gift; and where there's a toy store (every market but Bahyum has its own stock,
## Deovandski: "Market will have a new 'toy store' button on all cities"),
## its gifts, bought and sent home by Winga. Back closes it.
##
##   var panel := ItanemaPanel.open(self, "Forway")
##   panel.closed.connect(func(): ...)

signal closed

var place := ""
var _save: Dictionary
var _box: VBoxContainer
var _note := ""


static func open(from: Node, at: String) -> ItanemaPanel:
	var panel := ItanemaPanel.new()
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
	top.add_child(UiParts.line(tr("Itanema"), 9, Color("f3e3b3")))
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
	# Her handheld, twice the map's size, and how happy she is.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var pet := ItanemaHandheld.new()
	pet.px = 2
	pet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pet.show_for(_save)
	head.add_child(pet)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var mood := ItanemaCare.mood(_save)
	var tone := str(mood.get("tone", ""))
	col.add_child(UiParts.line(tr(str(mood.get("name", ""))), 9, Color("f6757a") if tone == "red" else (Color("feae34") if tone == "orange" else Color("63c74d"))))
	col.add_child(LedBar.new(ItanemaCare.happy(_save), 100, 16))
	head.add_child(col)
	_box.add_child(head)
	_box.add_child(UiParts.paragraph(ItanemaCare.about(_save), 7, Color("c0cbdc")))
	if _note != "":
		_box.add_child(UiParts.paragraph(_note, 8, Color("ffd166")))
	var gifts := ItanemaCare.gifts_at(place)
	if gifts.is_empty():
		_box.add_child(UiParts.paragraph(tr("There's no toy store here."), 7, Color("9fc3d6")))
		return
	_box.add_child(UiParts.line(tr("Toy store"), 9, Color("f3e3b3")))
	_box.add_child(Money.text(tr("Purse: %s"), [int(_save.get("pearls", 0))], 7, Color("ffd166")))
	if not Winga.has_embassy(place):
		_box.add_child(UiParts.paragraph(tr("There's no Forway embassy here to send a gift from. Carry it to her."), 7, Color("9fc3d6")))
	elif ItanemaCare.post(place) > 0:
		_box.add_child(UiParts.paragraph(Winga.storm_text(), 7, Color("9fc3d6")))
	for g in gifts:
		_box.add_child(_card(g))


func _card(g: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("262435")
	style.border_color = Color("8b6d9c")
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	card.add_theme_stylebox_override("panel", style)
	card.set_meta("gift", str(g.id))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	card.add_child(col)
	col.add_child(UiParts.line(tr(str(g.name)), 9, Color("f3e3b3")))
	col.add_child(UiParts.paragraph(tr(str(g.about)), 7, Color("9fc3d6")))
	col.add_child(UiParts.paragraph(tr("Makes her happier: +%d.") % int(g.happy), 7, Color("63c74d")))
	var cost := ItanemaWish.price(_save, str(g.id), place)   # her wish's price here (issue #962)
	var wish := ItanemaWish.at(int(_save.play.get("day", 1)))
	if not wish.is_empty() and str(wish.gift) == str(g.id) and ItanemaWish.unread(_save).is_empty():
		col.add_child(UiParts.paragraph(tr("Itanema wished for this one!"), 7, Color("f6757a")))
	col.add_child(Money.text(tr("Costs %s"), [cost], 7, Color("ffd166")))
	# One under the other: side by side, two long German labels wrapped and
	# unwrapped each other forever (a flow row's resize loop).
	var buy := VBoxContainer.new()
	buy.add_theme_constant_override("separation", 2)
	if Winga.has_embassy(place):   # Winga mail leaves only from an embassy (issue #1148)
		var send := UiParts.button(tr("Buy and send home"), func(): _send(g), 8)
		var post := ItanemaCare.post(place)
		send.disabled = int(_save.get("pearls", 0)) < cost + post
		send.set_meta("send", str(g.id))
		buy.add_child(send)
		if post > 0 and int(_save.get("pearls", 0)) == cost:
			buy.add_child(UiParts.paragraph(Winga.no_pearl_text(), 7, Color("f6757a")))
		elif post > 0:
			buy.add_child(Money.text(tr("The Winga costs %s more."), [post], 7, Color("9fc3d6")))
	# Or carry it, to give her at Home in person (issue #729).
	var carry := UiParts.button(tr("Buy and carry"), func(): _carry(g), 8)
	carry.disabled = int(_save.get("pearls", 0)) < cost
	carry.set_meta("carry", str(g.id))
	buy.add_child(carry)
	col.add_child(buy)
	return card


func _carry(g: Dictionary) -> void:
	var r := ItanemaCare.carry(_save, Bags.backpack(_save.play), str(g.id))
	match str(r.reason):
		"room":
			_note = tr("There's no room in the backpack.")
		"pearls":
			_note = tr("Not enough balls.")
		_:
			_note = tr("In your backpack, to give her at home in Sanbi.")
			Sound.play("coins")
			get_node("/root/SaveManager").save_local()
	_build()


func _send(g: Dictionary) -> void:
	var lands := ItanemaCare.send(_save, str(g.id), place)
	if lands < 0:
		return
	var days := lands - int(_save.play.get("day", 1))
	_note = tr("She has it now.") if days <= 0 else tr_n("Sent by Winga: it reaches her in %d day.", "Sent by Winga: it reaches her in %d days.", days) % days
	Sound.play("coins")
	get_node("/root/SaveManager").save_local()
	_build()
