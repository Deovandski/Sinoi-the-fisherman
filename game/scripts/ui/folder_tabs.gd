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
const CROWD := 7                  # this many tabs or more: thinner sides, so their icons fit a phone
const SLACK := 2.0                # px a tab must gain before its name grows back

var tabs: Array = []        # [{"icon": Texture2D, "text": String, "color": Color}]
var selected := 0
var shoulders := true
var loops := false               # L1 on the first tab goes to the last one, and R1 back (the market's stalls)
var by_shoulder := false          # while `changed` is out: L1 or R1 turned it, not a press on the tab
var body := VBoxContainer.new()   # what the picked tab shows; the caller fills it

var _row := HBoxContainer.new()
var _panel := PanelContainer.new()
var _buttons: Array[Button] = []
## Too narrow for a tab's longest word even at size 6 (five tabs on a 180-wide
## phone, a long language): only the picked tab is labelled, and it's twice
## as wide (issue #968). The panel's title names it anyway.
var _compact := false
var _level := 0   # how far _fit() has stepped down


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
		b.custom_minimum_size = Vector2(20 if tabs.size() < CROWD else 18, 24)
		b.focus_mode = Control.FOCUS_NONE   # PadInput gives it focus on a controller
		b.pressed.connect(_tapped.bind(i))
		b.draw.connect(_draw_base.bind(i))
		_row.add_child(b)
		_buttons.append(b)
	selected = clampi(start, 0, maxi(tabs.size() - 1, 0))
	_compact = false
	_level = 0
	if shoulders and tabs.size() > 1:   # the button strip lists L1 and R1 (Prompts)
		add_to_group(PadTabs.GROUP)
	elif is_in_group(PadTabs.GROUP):
		remove_from_group(PadTabs.GROUP)
	_fit()
	_style()


## Every tab shows its name whenever the names fit (issue #1060). A word never
## breaks in the middle: a size smaller first (never below 6), then names on
## the picked tab only, then none (the market's nine stalls on a phone). Measured afresh each time the row's width changes, so a
## window that grows gets its names back; going back up takes a few pixels more
## than going down did, so it can't flip round and round (it once filled
## Godot's message queue).
func _fit() -> void:
	if _buttons.is_empty() or _row.size.x <= 0.0:
		return
	var font: Font = _buttons[0].get_theme_font("font")
	var each := _row.size.x / _buttons.size() - 6.0   # its frame and margins
	var level := 2   # 0: size 7, 1: size 6, 2: size 6 and only the picked tab's name, 3: no names
	for l in [0, 1]:
		var room := each - (SLACK if l < _level else 0.0)
		if _widest(font, FONT - l) <= room:
			level = l
			break
	if level == 2 and _buttons.size() >= CROWD and _widest(font, FONT - 1) > _row.size.x * 2.0 / (_buttons.size() + 1) - 6.0:
		level = 3
	if level == _level:
		return
	_level = level
	_compact = level >= 2
	for b in _buttons:
		b.add_theme_font_size_override("font_size", FONT - mini(level, 1))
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


## A little round badge in tab `i`'s top corner, on the reading end (left in
## Arabic): something waits there. "" takes it off.
func set_badge(i: int, text: String, colour := Color("63c74d")) -> void:
	var tile := tab_button(i)
	if tile == null:
		return
	var old := tile.get_node_or_null("Badge")
	if old != null:
		tile.remove_child(old)
		old.queue_free()
	if text == "":
		return
	var tag := Label.new()
	tag.name = "Badge"
	tag.text = text
	tag.add_theme_font_size_override("font_size", 7)
	tag.add_theme_color_override("font_color", Color("181425"))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.custom_minimum_size = Vector2(10, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = colour
	style.set_corner_radius_all(5)
	style.content_margin_left = 2
	style.content_margin_right = 2
	tag.add_theme_stylebox_override("normal", style)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(tag)
	var place := func() -> void:
		if is_instance_valid(tag) and is_instance_valid(tile):
			tag.size = tag.get_combined_minimum_size()
			tag.position = Vector2(2.0 if tile.is_layout_rtl() else tile.size.x - tag.size.x - 2.0, 2.0)
	tile.resized.connect(place)
	tag.tree_exiting.connect(func(): tile.resized.disconnect(place), CONNECT_ONE_SHOT)
	place.call_deferred()


## Which tab `c` is the button of (-1: none).
func index_of(c: Node) -> int:
	return _buttons.find(c)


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
		b.text = str(tabs[i].get("text", "")) if (picked or not _compact) and _level < 3 else ""
		b.size_flags_stretch_ratio = 2.0 if picked and _level == 2 else 1.0
		var box := StyleBoxFlat.new()
		box.bg_color = BG if picked else BEHIND
		box.border_color = line if picked else DIM
		box.border_width_top = 1
		box.border_width_left = 1
		box.border_width_right = 1
		box.corner_radius_top_left = 2
		box.corner_radius_top_right = 2
		box.content_margin_left = 2 if tabs.size() < CROWD else 1
		box.content_margin_right = box.content_margin_left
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
	var step := PadTabs.step(event)
	if step == 0:
		return
	var pad := get_node_or_null("/root/PadInput")
	if pad == null or not pad.uses_buttons():
		return
	if TopPanel.covers(self):
		return
	if is_layout_rtl():
		step = -step
	by_shoulder = true
	_tapped(posmod(selected + step, tabs.size()) if loops else clampi(selected + step, 0, tabs.size() - 1))
	by_shoulder = false
	get_viewport().set_input_as_handled()
