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
var _frame: ShopFrame
var _box: VBoxContainer   # the open tab, while it fills
var _note := ""


func _ready() -> void:
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	_place = str(_save.get("location", Travel.start()))
	_frame = ShopFrame.new(tr("Tailor shop"), tr("< Map"), func(): get_tree().change_scene_to_file("res://scenes/play_map.tscn"), Color("ffd166"), Color("1f1a2b"))
	_frame.fill = _fill
	add_child(_frame)
	# The tailor at her table, at twice the size, and her sign (#658).
	var band := HBoxContainer.new()
	band.add_theme_constant_override("separation", 6)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(SheetArt.new(Styles.tailor_sheet(_place), "sew"))
	var sign := PanelContainer.new()
	var sign_style := StyleBoxFlat.new()
	sign_style.bg_color = Color("101d2c")
	sign_style.border_color = Color("feae34")
	sign_style.set_border_width_all(1)
	sign_style.set_content_margin_all(4)
	sign.add_theme_stylebox_override("panel", sign_style)
	sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var word := UiParts.line(tr("Tailor"), 9, Color("feae34"))
	word.custom_minimum_size.x = 32
	sign.add_child(word)
	band.add_child(sign)
	_frame.picture(band)
	_build()


func pad_first() -> Control:
	return _frame.first()


## A tab for each kind of look sold here (issue #1070).
func _build() -> void:
	_frame.clear_side()
	if _note != "":
		_frame.say(_note, Color("e43b44"))
	_frame.say(tr("New looks, paid in balls. They don't take up backpack space, and you can switch back any time."), Color("c9dbe4"), 7)
	var kinds := []
	for style in Styles.shown_at(_place):
		if not kinds.has(str(style.kind)):
			kinds.append(str(style.kind))
	_frame.show_tabs(kinds.map(func(k): return {"id": k, "icon": Styles.kind_icon(k), "text": Styles.kind_name(k), "color": Color("ffd166")}))


func _fill(kind: String, body: VBoxContainer) -> void:
	_box = body
	var first := true
	for style in Styles.shown_at(_place):
		if str(style.kind) != kind:
			continue
		if not first:
			_box.add_child(ShopFrame.rule())
		first = false
		_style(style)


## One style: its name and line, and a button in its own look: Buy, Use or
## In use.
func _style(style: Dictionary) -> void:
	var id := str(style.id)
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
	b.set_meta("pad_id", id)


func _buy(id: String) -> void:
	if not Styles.buy(_save, id):
		_note = tr("Not enough balls.")
		_build()
		return
	_note = ""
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
