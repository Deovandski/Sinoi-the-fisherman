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
## The fish its picture is (issue #940): a tap on it opens the fish pop-up,
## with no Journal button (leaving would end the trip). Set it after open();
## open() clears it, so junk and a lost line have none.
var fish_id := "":
	set(value):
		fish_id = FishTap.species(value)
		if _art != null:
			_art.mouse_filter = Control.MOUSE_FILTER_STOP if fish_id != "" else Control.MOUSE_FILTER_IGNORE
			_art.focus_mode = Control.FOCUS_ALL if fish_id != "" else Control.FOCUS_NONE
			_art.set_meta("pad_focus", fish_id != "")
var _art_press := Vector2(-100, -100)
var _lines: VBoxContainer
var _facts: ScrollContainer   # around _lines
var _buttons: HFlowContainer
var _tiles: HBoxContainer   # buttons with an icon, like the city menu's (#802)
var _centre := Vector2(-1, -1)
var _extra: VBoxContainer   # the caller's own part, between the buttons and `below` (#802's snacks)
var _below: HBoxContainer   # a row of its own under them ("Back to Sanbi", #802)
var _x: Button              # the top right X, when the caller gives one (closable(), #818)
var _on_x := Callable()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group(TopPanel.KEEPS)   # a controller stays in it; B is the caller's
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
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.gui_input.connect(_on_art_input)
	col.add_child(_art)
	_lines = VBoxContainer.new()
	_lines.add_theme_constant_override("separation", 0)
	# Facts too long for the screen scroll, so the buttons stay in reach.
	_facts = ScrollContainer.new()
	_facts.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_facts.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_facts.add_child(_lines)
	col.add_child(_facts)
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
	# The X at the top right, as on the map's place pop-up (#818). A child of
	# the dialog, put on the panel's corner by _place().
	_x = Button.new()
	_x.text = "X"
	_x.tooltip_text = tr("Close")
	_x.add_theme_font_size_override("font_size", 7)
	_x.custom_minimum_size = Vector2(12, 11)
	_x.focus_mode = Control.FOCUS_NONE
	_x.visible = false
	_x.pressed.connect(close_x)
	_x.add_to_group("close_button")   # B in place of the X for controllers (#537)
	add_child(_x)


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
	fish_id = ""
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
	_x.visible = false   # each open() starts without one: closable() adds it
	_on_x = Callable()
	visible = true
	move_to_front()
	_centre = centre
	_place.call_deferred(centre)


## After open(): an X at the top right that hides the dialog and calls
## `on_close` (the out-of-energy card, #818). It isn't one of `chosen`'s.
func closable(on_close: Callable) -> void:
	_on_x = on_close
	_x.visible = true
	_place.call_deferred(_centre)


## The X (or B, through the caller's go_back): hides the card, then on_close.
func close_x() -> void:
	if not _x.visible:
		return
	visible = false
	if _on_x.is_valid():
		_on_x.call()


## True while the dialog shows its X.
func has_x() -> bool:
	return visible and _x.visible


## Where a controller starts: the first button, not the picture over it.
func pad_first() -> Control:
	for row in [_buttons, _tiles, _extra, _below]:
		for b in row.find_children("*", "BaseButton", true, false):
			if b.is_visible_in_tree() and not b.disabled and not b.has_meta("no_pad_focus"):
				return b
	return null


## The legend (issue #537): B only where there's an X.
func prompts() -> Array:
	var out := [["move", tr("Move")], ["ui_accept", tr("Select")]]
	if has_x():
		out.append(["ui_cancel", tr("Close")])
	return out


## The legend stays off the card.
func prompts_avoid() -> Rect2:
	return _panel.get_global_rect()


## The tiles open() made (buttons given as {"icon", "text"}), in order.
func tiles() -> Array:
	return _tiles.get_children()


## Where the caller adds a part of its own after open(): under the buttons,
## over `below` (the out-of-energy card's snacks, #802). Emptied by open().
func extra() -> VBoxContainer:
	return _extra


func _place(centre: Vector2) -> void:
	_facts.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_facts.custom_minimum_size.y = 0.0
	_panel.size = Vector2.ZERO   # shrink to what it holds now
	_panel.reset_size()
	var over := _panel.size.y - (size.y - 4.0)
	if over > 0.0:
		_facts.custom_minimum_size.y = maxf(_lines.get_combined_minimum_size().y - over, 24.0)
		_facts.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		_panel.size = Vector2.ZERO
		_panel.reset_size()
	var at := centre if centre.x >= 0.0 else size / 2.0
	var half := _panel.size / 2.0
	_panel.position = Vector2(
		clampf(roundf(at.x - half.x), 2.0, size.x - _panel.size.x - 2.0),
		clampf(roundf(at.y - half.y), 2.0, size.y - _panel.size.y - 2.0))
	if _x.visible:
		_x.reset_size()
		var right := _panel.position.x + _panel.size.x - _x.size.x - 3.0
		_x.position = Vector2(_panel.position.x + 3.0 if is_layout_rtl() else right, _panel.position.y + 3.0).round()
		_x.move_to_front()


func _choose(index: int) -> void:
	visible = false
	chosen.emit(index)


## A tap on the fish's picture: its pop-up (issue #940).
func _on_art_input(event: InputEvent) -> void:
	if fish_id == "" or not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		_art_press = event.position
	elif _art_press.distance_to(event.position) <= FishTap.SLOP:
		FishTap.open(self, fish_id, "", false)
		_art.accept_event()
