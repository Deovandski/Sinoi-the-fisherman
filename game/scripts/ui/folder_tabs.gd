class_name FolderTabs
extends VBoxContainer
## Tabs on top of one panel, like a folder's tabs or a spreadsheet's sheet
## tabs turned to the top (issue #820; Deovandski: "See the panel system I use
## on Deovandski website for 'Links' or the tabbed option on spreadsheets,
## except the tabs are up top"). The picked tab is joined to the panel (its
## colour, no line under it); the others sit behind the panel's top line.
## The caller fills `body` for the picked tab and listens to `changed`.
##
##   var tabs := FolderTabs.new()
##   tabs.set_tabs([{"icon": tex, "text": tr("Loan"), "color": Color("8fd3ff")}, …], 0)
##   tabs.changed.connect(func(i): fill(i, tabs.body))
##
## Controllers: each tab takes focus (left and right move between them), and
## with `shoulders` (on by default) L1 and R1 switch tabs from anywhere on the
## screen, unless a panel is open over it. Hold a tab to explain it: the
## caller attaches an Explain to tab_button(i).

signal changed(index: int)

const BG := Color("142033")       # the panel and the picked tab
const BEHIND := Color("0e1624")   # a tab that isn't picked
const DIM := Color("3d4a66")      # its frame
const FONT := 7

var tabs: Array = []        # [{"icon": Texture2D, "text": String, "color": Color}]
var selected := 0
var shoulders := true
var body := VBoxContainer.new()   # what the picked tab shows; the caller fills it

var _row := HBoxContainer.new()
var _panel := PanelContainer.new()
var _buttons: Array[Button] = []
## Too narrow for a tab's longest word even at size 6 (five tabs on a 180-wide
## phone, a long language): only the picked tab is labelled, and it's twice
## as wide (issue #968). The panel's title names it anyway.
var _compact := false
var _font_size := FONT


func _init() -> void:
	add_theme_constant_override("separation", 0)
	_row.add_theme_constant_override("separation", 0)
	_row.resized.connect(_fit)
	add_child(_row)
	add_child(_panel)
	body.add_theme_constant_override("separation", 3)
	_panel.add_child(body)


## Shows `list` as the tabs, `start` picked (no `changed`: the caller fills
## the first one itself).
func set_tabs(list: Array, start := 0) -> void:
	tabs = list
	for b in _buttons:
		_row.remove_child(b)
		b.queue_free()
	_buttons.clear()
	for i in tabs.size():
		var b := Button.new()
		b.text = str(tabs[i].get("text", ""))
		b.icon = tabs[i].get("icon")
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # a long word wraps, never cut
		b.add_theme_font_size_override("font_size", FONT)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(20, 24)
		b.focus_mode = Control.FOCUS_NONE   # PadInput gives it focus on a controller
		b.pressed.connect(_tapped.bind(i))
		b.draw.connect(_draw_base.bind(i))
		_row.add_child(b)
		_buttons.append(b)
	selected = clampi(start, 0, maxi(tabs.size() - 1, 0))
	_compact = false
	_font_size = FONT
	_fit()
	_style()


## A word never breaks in the middle: a size smaller first (never below 6),
## then labels on the picked tab only. Measured on the row's width. It only
## ever steps that way until the tabs are set again: going back would widen
## the row, which could step it again, round and round (it once filled
## Godot's message queue).
func _fit() -> void:
	if _buttons.is_empty() or _row.size.x <= 0.0:
		return
	var font: Font = _buttons[0].get_theme_font("font")
	var each := _row.size.x / _buttons.size() - 6.0   # its frame and margins
	var size := _font_size
	if _widest(font, size) > each:
		size = FONT - 1
	var compact := _compact or _widest(font, size) > each
	if compact == _compact and size == _font_size:
		return
	_compact = compact
	_font_size = size
	for b in _buttons:
		b.add_theme_font_size_override("font_size", size)
	_style()


## The widest single word of any tab's label at `size`.
func _widest(font: Font, size: int) -> float:
	var widest := 0.0
	for t in tabs:
		for word in str(t.get("text", "")).split(" ", false):
			widest = maxf(widest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	return widest


## The button of tab `i` (for a badge or an Explain).
func tab_button(i: int) -> Button:
	return _buttons[i] if i >= 0 and i < _buttons.size() else null


## Picks tab `i`; `changed` fires when it's new.
func select(i: int, emit := true) -> void:
	i = clampi(i, 0, tabs.size() - 1)
	var was := selected
	selected = i
	_style()
	if emit and i != was:
		changed.emit(i)


func _tapped(i: int) -> void:
	if i != selected:
		Sound.play("tick")
	select(i)


func _colour(i: int) -> Color:
	return tabs[i].get("color", Color("8fd3ff")) if i >= 0 and i < tabs.size() else Color("8fd3ff")


func _style() -> void:
	var line := _colour(selected)
	var panel := StyleBoxFlat.new()
	panel.bg_color = BG
	panel.border_color = line
	panel.border_width_left = 1
	panel.border_width_right = 1
	panel.border_width_bottom = 1
	panel.border_width_top = 0   # the tabs' bottoms make its top line
	panel.corner_radius_bottom_left = 2
	panel.corner_radius_bottom_right = 2
	# Thin sides: on a 180-wide phone every pixel of the body counts.
	panel.content_margin_left = 2
	panel.content_margin_right = 2
	panel.content_margin_top = 3
	panel.content_margin_bottom = 3
	_panel.add_theme_stylebox_override("panel", panel)
	for i in _buttons.size():
		var b := _buttons[i]
		var picked := i == selected
		b.text = str(tabs[i].get("text", "")) if picked or not _compact else ""
		b.size_flags_stretch_ratio = 2.0 if picked and _compact else 1.0
		var box := StyleBoxFlat.new()
		box.bg_color = BG if picked else BEHIND
		box.border_color = line if picked else DIM
		box.border_width_top = 1
		box.border_width_left = 1
		box.border_width_right = 1
		box.corner_radius_top_left = 2
		box.corner_radius_top_right = 2
		box.content_margin_left = 2
		box.content_margin_right = 2
		box.content_margin_top = 2
		box.content_margin_bottom = 2
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			b.add_theme_stylebox_override(state, box)
		var text := line if picked else Color("8b9bb4")
		for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(key, text)
		b.modulate = Color(1, 1, 1, 1.0 if picked else 0.85)
		b.queue_redraw()


## A tab behind the panel: its bottom edge is the panel's top line, in the
## picked tab's colour (the picked one has no line: it opens into the panel).
func _draw_base(i: int) -> void:
	if i == selected or i >= _buttons.size():
		return
	var b := _buttons[i]
	b.draw_rect(Rect2(0, b.size.y - 1, b.size.x, 1), _colour(selected))


## L1 and R1 switch tabs (`shoulders`), unless a panel is open over it.
func _input(event: InputEvent) -> void:
	if not shoulders or tabs.size() < 2 or not is_visible_in_tree():
		return
	if not (event is InputEventJoypadButton and event.pressed):
		return
	if event.button_index != JOY_BUTTON_LEFT_SHOULDER and event.button_index != JOY_BUTTON_RIGHT_SHOULDER:
		return
	var pad := get_node_or_null("/root/PadInput")
	if pad == null or not pad.uses_buttons():
		return
	for p in get_tree().get_nodes_in_group("closes_on_back"):
		if p is CanvasItem and p.is_visible_in_tree() and not p.is_ancestor_of(self):
			return
	var step := -1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else 1
	if is_layout_rtl():
		step = -step
	_tapped(clampi(selected + step, 0, tabs.size() - 1))
	get_viewport().set_input_as_handled()
