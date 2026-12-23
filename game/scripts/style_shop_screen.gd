extends Control
## The tailor shop (issues #576, #581; Deovandski named it after the World
## Lore's Tailor and Artisan Tailors): looks Sinoi buys with balls, not
## backpack space (Deovandski, 2026-12-11: "Different kingdoms have different
## styles. Does not use up backpack. So have it a separated store button like
## Forway, loan."). Each kingdom sells its own (data/styles.json); Forway sells
## the two other button styles from #577's mocks, Sea glass and Rope & brass.
## Driftwood, the default, is always there to pick again.
##
## Each button style's button wears that style, and each mini-game look shows
## a little fight box in it (LookSwatch), so the player sees it before paying.
## Buying one puts it in use at once; every screen's buttons follow.
##
## At the top, the tailor sews at her table (issue #658; Deovandski: "add
## animation of a tailor sewing. Use Kianna as reference"; "Just the image of
## Kianna, but not actually her"; the sign: "Just tailor is fine"), in the
## colour of the town or its region (Styles.tailor_sheet).

var _save: Dictionary
var _place := ""
var _box: VBoxContainer
var _purse: Money
var _note: Label
var _tailor: Sheet
var _art: Control
var _t := 0.0


func _ready() -> void:
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	_place = str(_save.get("location", Travel.start()))
	var bg := ColorRect.new()
	bg.color = Color("1f1a2b")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 4)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Map"), func(): get_tree().change_scene_to_file("res://scenes/play_map.tscn")))
	var title := UiParts.line(tr("Tailor shop"), 9, Color("ffd166"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_purse = Money.new(0, 8, Color("ffd166"))
	top.add_child(_purse)

	# The tailor at her table, at twice the size, and her sign (#658).
	_tailor = Sheet.open(Styles.tailor_sheet(_place))
	var band := HBoxContainer.new()
	band.set_anchors_preset(Control.PRESET_TOP_WIDE)
	band.offset_top = 17
	band.offset_bottom = 113
	band.offset_left = 4
	band.offset_right = -4
	TapSize.under_bar(band)
	band.add_theme_constant_override("separation", 6)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(band)
	_art = Control.new()
	_art.custom_minimum_size = Vector2(96, 96)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(func():
		if _tailor != null:
			_art.draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
			_tailor.draw(_art, _tailor.frame_at("sew", _t), Vector2.ZERO))
	band.add_child(_art)
	var sign := PanelContainer.new()
	var sign_style := StyleBoxFlat.new()
	sign_style.bg_color = Color("101d2c")
	sign_style.border_color = Color("feae34")
	sign_style.set_border_width_all(1)
	sign_style.set_content_margin_all(4)
	sign.add_theme_stylebox_override("panel", sign_style)
	sign.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sign.add_child(UiParts.line(tr("Tailor"), 9, Color("feae34")))
	band.add_child(sign)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 6
	scroll.offset_right = -6
	scroll.offset_top = 114
	scroll.offset_bottom = -4
	TapSize.under_bar(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_box)
	_build()


func _process(delta: float) -> void:
	_t += delta
	if _art.is_visible_in_tree():
		_art.queue_redraw()


func _build() -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	_purse.amount = int(_save.get("pearls", 0))
	_box.add_child(UiParts.paragraph(tr("New looks, paid in balls. They don't take up backpack space, and you can switch back any time."), 7, Color("c9dbe4")))
	_note = UiParts.paragraph("", 7, Color("e43b44"))
	_note.visible = false
	_box.add_child(_note)
	var first: Button = null
	var kind := ""
	for style in Styles.shown_at(_place):
		if str(style.kind) != kind:
			kind = str(style.kind)
			_box.add_child(UiParts.line(Styles.kind_name(kind), 9, Color("ffd166")))
		var b := _style(style)
		if first == null and b != null and not b.disabled:
			first = b
	var pad := get_node_or_null("/root/PadInput")
	if first != null and pad != null and pad.uses_buttons():
		first.grab_focus.call_deferred()


## One style: its name and line, and a button in its own look: Buy, Use or
## In use.
func _style(style: Dictionary) -> Button:
	var id := str(style.id)
	var rule := ColorRect.new()
	rule.color = Color("3a4466")
	rule.custom_minimum_size = Vector2(0, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(rule)
	_box.add_child(UiParts.line(tr(str(style.name)), 9, Color("eef6fa")))
	_box.add_child(UiParts.paragraph(tr(str(style.get("about", ""))), 7, Color("c0cbdc")))
	var b: Button
	if Styles.active(_save, str(style.kind)) == id:
		b = UiParts.button(tr("In use"), func(): pass)
		b.disabled = true
	elif Styles.owns(_save, id):
		b = UiParts.button(tr("Use"), _use.bind(id))
	else:
		b = Money.button(tr("Buy: %s"), [int(style.price)], _buy.bind(id))
		b.disabled = int(_save.get("pearls", 0)) < int(style.price)
	# The button wears the style it sells.
	if str(style.kind) == Styles.BUTTONS:
		b.theme = UiTheme.build(str(style.get("art", Styles.button_art())))
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if str(style.kind) != Styles.BUTTONS:
		# A mini-game look: a little box in it (issue #576); a skin: a little
		# picture of it (#632). By the button.
		var row := UiParts.flow_row(6)
		row.add_child(LookSwatch.new(id) if str(style.kind) == Styles.MINIGAMES else SkinSwatch.new(style))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		_box.add_child(row)
	else:
		_box.add_child(b)
	return b


func _buy(id: String) -> void:
	if not Styles.buy(_save, id):
		_note.text = tr("Not enough balls.")
		_note.visible = true
		return
	Styles.use(_save, id)
	Sound.play("coin")
	_saved()


func _use(id: String) -> void:
	if Styles.use(_save, id):
		Sound.play("ui_tap")
		_saved()


## Saves, and dresses this screen in the style now in use.
func _saved() -> void:
	get_node("/root/SaveManager").save_local()
	theme = UiTheme.build()
	_build()
