class_name CatchDialog
extends Control
## The dialog that pops up when Sinoi lands a fish (issue #43): the fish's
## art (32 px), its name, how good a catch it was, and buttons. The test
## screens show one button, OK; the game will offer Keep (into the backpack)
## and Throw back (docs/white-paper/07-fishing-scene.md).
##
##   var dialog := CatchDialog.new()
##   add_child(dialog)
##   dialog.chosen.connect(func(i: int) -> void: ...)
##   dialog.open(FishCatalog.art("magatum"), tr("Caught Magatum!"), ["Great, 142.0 cm"], [tr("OK")])
##
## It covers the whole screen (dimmed) so nothing behind it takes a touch,
## and sits over the fight box, where the player's eyes already are.

signal chosen(index: int)

const WIDTH := 132.0

var _panel: PanelContainer
var _title: Label
var _art: TextureRect
var _lines: VBoxContainer
var _buttons: HFlowContainer
var _tiles: HBoxContainer   # buttons with an icon, like the city menu's (#802)
var _centre := Vector2(-1, -1)
var _extra: VBoxContainer   # the caller's own part, between the buttons and `below` (#802's snacks)
var _below: HBoxContainer   # a row of its own under them ("Back to Sanbi", #802)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.06, 0.1, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_panel = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("0d1b2a")
	box.border_color = Color("ffd166")
	box.set_border_width_all(1)
	box.set_corner_radius_all(2)
	box.set_content_margin_all(6)
	_panel.add_theme_stylebox_override("panel", box)
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	_panel.add_child(col)
	_title = Label.new()
	_title.add_theme_color_override("font_color", Color("ffd166"))
	_title.add_theme_font_size_override("font_size", 10)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.custom_minimum_size.x = WIDTH - 12.0
	col.add_child(_title)
	_art = TextureRect.new()
	_art.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_art.custom_minimum_size = Vector2(32, 32)
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	col.add_child(_art)
	_lines = VBoxContainer.new()
	_lines.add_theme_constant_override("separation", 0)
	col.add_child(_lines)
	# The buttons wrap onto a second line when they don't fit (#802: three
	# of them in a long language).
	_buttons = HFlowContainer.new()
	_buttons.alignment = FlowContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("h_separation", 6)
	_buttons.add_theme_constant_override("v_separation", 3)
	col.add_child(_buttons)
	_tiles = HBoxContainer.new()
	_tiles.add_theme_constant_override("separation", 3)
	col.add_child(_tiles)
	_extra = VBoxContainer.new()
	_extra.add_theme_constant_override("separation", 2)
	col.add_child(_extra)
	# A part that settles its size later (a reel fitting its cards) refits the card.
	_extra.minimum_size_changed.connect(func():
		if visible:
			_place.call_deferred(_centre))
	_below = HBoxContainer.new()
	_below.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_below)


## Shows the dialog. `art` may be null (no picture); `lines` are short facts
## (strings, or controls such as Money.text() for amounts).
## The panel is centred on `centre` (the fight box's middle, in this
## control's coordinates), or on the screen if it's (-1, -1).
## A button is its words, or {"icon", "text"} for a tile with an icon, like
## the city menu's (UiParts.icon_tile; #802: "The buttons needs to have the
## icons and layout like the city menu ones"), the tiles sharing one row.
## `below` are buttons on a row of their own under the others, as wide as the
## card; their indices follow on from `buttons`'.
func open(art: Texture2D, title: String, lines: Array, buttons: Array, centre := Vector2(-1, -1), below: Array = []) -> void:
	_title.text = title
	_art.texture = art
	_art.visible = art != null
	# Detach the last dialog's lines now (queue_free alone leaves them in
	# place until the frame ends, and the panel would be sized with them).
	for c in _lines.get_children():
		_lines.remove_child(c)
		c.queue_free()
	for text in lines:
		# A line can be a ready-made control (money: Money.text()).
		if text is Control:
			_lines.add_child(text)
			continue
		var l := Label.new()
		l.text = str(text)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = WIDTH - 12.0
		l.add_theme_font_size_override("font_size", 8)
		l.add_theme_color_override("font_color", Color("c9dbe4"))
		_lines.add_child(l)
	for row in [_buttons, _tiles, _extra, _below]:
		for c in row.get_children():
			row.remove_child(c)
			c.queue_free()
	var all := buttons + below
	for i in all.size():
		if all[i] is Dictionary:
			var tile := UiParts.icon_tile(all[i].get("icon"), str(all[i].get("text", "")), str(all[i].get("text", "")), _choose.bind(i))
			tile.focus_mode = Control.FOCUS_NONE
			tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # the row shares its width out evenly
			tile.custom_minimum_size.y = maxf(tile.custom_minimum_size.y, 30)
			_tiles.add_child(tile)
			continue
		var b := Button.new()
		b.text = str(all[i])
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(44, 16)
		b.pressed.connect(_choose.bind(i))
		if i >= buttons.size():
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(_buttons if i < buttons.size() else _below).add_child(b)
	_buttons.visible = _buttons.get_child_count() > 0
	_tiles.visible = _tiles.get_child_count() > 0
	_below.visible = not below.is_empty()
	visible = true
	move_to_front()
	_centre = centre
	_place.call_deferred(centre)


## Where the caller adds a part of its own after open(): under the buttons,
## over `below` (the out-of-energy card's snacks, #802). Emptied by open().
func extra() -> VBoxContainer:
	return _extra


func _place(centre: Vector2) -> void:
	_panel.size = Vector2.ZERO   # shrink to what it holds now
	_panel.reset_size()
	var at := centre if centre.x >= 0.0 else size / 2.0
	var half := _panel.size / 2.0
	_panel.position = Vector2(
		clampf(roundf(at.x - half.x), 2.0, size.x - _panel.size.x - 2.0),
		clampf(roundf(at.y - half.y), 2.0, size.y - _panel.size.y - 2.0))


func _choose(index: int) -> void:
	visible = false
	chosen.emit(index)
