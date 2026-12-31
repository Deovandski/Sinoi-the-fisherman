class_name ShopFrame
extends Control
## One shape for the places where someone or something is on one side and the
## choices are on the other (white paper chapter 16, "Counter"; issue #1070,
## Deovandski: "look closer to how the four-way tabbed screen does"): the
## embassy, the Nari Gel shop, the goods stall, the tavern, a Cruro's barter and
## a White Roundie; and, in a panel over the town, the restaurant, the tailor
## and the loan shark (ShopCounter). Home, the bench and the beds are a
## WheelMenu instead.
##
## - the bar: the way out, the title and the purse;
## - the picture (`picture`), with a line or two under it (`side`);
## - the choices as folder tabs (`tabs`, FolderTabs), the open one's in `body`.
##
## Upright, they stand one under the other and scroll together. On a wide
## screen the picture stays on the left and the tabs scroll on the right.
##
##   _frame = ShopFrame.new(tr("Goods"), tr("< Back"), close)
##   add_child(_frame)
##   _frame.picture(CounterArt.new())
##   _frame.fill = func(id: String, body: VBoxContainer): …   # the open tab's
##   _frame.show_tabs([{"id": "eat", "icon": tex, "text": tr("Eat here"), "badge": "2"}, …])
##
## The caller fills `side`, then calls show_tabs() again after every deal: the
## open tab stays open. A screen passes on `pad_first()`, so a controller
## starts on the first thing to buy or do; so does a tab turned with L1 or R1,
## while pressing a tab keeps the selection on it. The tabs in `careful` start
## on the tab itself, where A could sign something (the embassy's loan),
## unless a button has the meta "pad_start".
##
## A place with one list and nothing to turn (the boat chart) fills `rows()` instead of tabs: the same two sides, no folder. A mini-game
## over the frame hides everything but the bar with `bare(true)`.

const SIDE := 0.36   # the picture's share of a wide screen

var fill := Callable()
var careful: Array = []
var side := VBoxContainer.new()   # under the picture; the caller fills it
var tabs := FolderTabs.new()
var tab := ""                     # the open tab's id
var purse := Money.new(0, 8, Color("ffd166"))

var _rows: VBoxContainer          # rows(): a plain list instead of the tabs
var _bg := ColorRect.new()
var _back: Button
var _ids: Array = []
var _shown: Array = []            # the tabs as they were last shown
var _picture: Control
var _left := VBoxContainer.new()  # the picture and `side`
var _stack := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _laid := Vector2.ZERO


func _init(title := "", back := "", leave := Callable(), colour := Color("f3e3b3"), ground := Color("1b1a24")) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.color = ground
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 4)
	add_child(top)
	_back = UiParts.back_button(back, leave)
	top.add_child(_back)
	top.add_child(UiParts.line(title, 9, colour))
	top.add_child(purse)
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_left = 4
	_scroll.offset_right = -4
	_scroll.offset_top = 18
	_scroll.offset_bottom = -2
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stack.add_theme_constant_override("separation", 4)
	_scroll.add_child(_stack)
	_left.add_theme_constant_override("separation", 3)
	_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_theme_constant_override("separation", 2)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(side)
	_stack.add_child(_left)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.changed.connect(_turned)
	_stack.add_child(tabs)
	resized.connect(_lay_out)


func _ready() -> void:
	TapSize.under_bar(_scroll)
	purse.amount = _pearls()
	_lay_out()


## What's at the counter: anything with a size of its own, or, with `wide`,
## something that fills the width it gets (a shore, a chart).
func picture(art: Control, wide := false) -> void:
	_picture = art
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_SHRINK_CENTER
	_left.add_child(art)
	_left.move_child(art, 0)
	_laid = Vector2.ZERO
	_lay_out()


func _lay_out() -> void:
	if size == _laid or size.x <= 0.0:
		return
	_laid = size
	var wide := ScreenFit.landscape(size)
	var home: Node = self if wide else _stack
	if _left.get_parent() != home:
		_left.get_parent().remove_child(_left)
		home.add_child(_left)
		if not wide:
			home.move_child(_left, 0)
	_scroll.offset_left = 4.0
	if wide:
		var w := maxf(size.x * SIDE, _picture.get_combined_minimum_size().x if _picture != null else 0.0)
		_left.alignment = BoxContainer.ALIGNMENT_CENTER
		_left.anchor_bottom = 1.0
		_left.offset_left = 4.0
		_left.offset_right = 4.0 + w
		_left.offset_top = _scroll.offset_top
		_left.offset_bottom = _scroll.offset_bottom
		_scroll.offset_left = w + 10.0
	else:
		_left.alignment = BoxContainer.ALIGNMENT_BEGIN


## Empties `side` for a fresh fill.
func clear_side() -> void:
	_empty(side)


## The plain list in the tabs' place, emptied for a fresh fill.
func rows() -> VBoxContainer:
	purse.amount = _pearls()
	if _rows == null:
		_rows = VBoxContainer.new()
		_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_rows.add_theme_constant_override("separation", 4)
		tabs.visible = false
		_stack.add_child(_rows)
	_empty(_rows)
	return _rows


## The buttons in that list, in order.
func rows_shown() -> Array:
	return _rows.find_children("*", "BaseButton", true, false) if _rows != null else []


## Only the bar stays (its title and purse), over a mini-game played here.
func bare(on: bool) -> void:
	for c in [_bg, _left, _scroll, _back]:
		c.visible = not on
	purse.amount = _pearls()


## A line under the picture, in the middle.
func say(text: String, colour := Color("d7e6ec"), font := 8) -> Label:
	var words := UiParts.paragraph(text, font, colour)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(words)
	return words


## Shows `list`: [{"id", "icon", "text", "color", "badge", "badge_color",
## "about": {"title", "text"}}]. The open tab stays open; `start` is the one
## open the first time ("": the first).
func show_tabs(list: Array, start := "") -> void:
	purse.amount = _pearls()
	tabs.visible = not list.is_empty()
	var names := list.map(func(t): return [t.id, t.text])
	_ids = list.map(func(t): return str(t.id))
	if not _ids.has(tab):
		tab = start if _ids.has(start) else (str(_ids[0]) if not _ids.is_empty() else "")
	if names != _shown:
		_shown = names
		tabs.set_tabs(list, _ids.find(tab))
		for i in list.size():
			var about: Dictionary = list[i].get("about", {})
			if not about.is_empty():
				Explain.attach(tabs.tab_button(i), str(about.title), str(about.text), list[i].get("icon"))
	for i in list.size():
		tabs.set_badge(i, str(list[i].get("badge", "")), list[i].get("badge_color", Color("63c74d")))
	refill()


## Opens tab `id`, as pressing it does.
func open_tab(id: String) -> void:
	if _ids.has(id):
		tabs.select(_ids.find(id))


## Every tab's id, in order (the tests look at each).
func ids() -> Array:
	return _ids


func refill() -> void:
	_empty(tabs.body)
	if fill.is_valid() and tab != "":
		fill.call(tab, tabs.body)


func _turned(i: int) -> void:
	tab = str(_ids[i])
	refill()
	_scroll.scroll_vertical = 0
	var pad := get_node_or_null("/root/PadInput")
	if pad != null and pad.uses_buttons():
		pad.go_to(first() if tabs.by_shoulder else tabs.tab_button(i))


## Where a controller starts: the open tab's marked button, else its first one
## that works, else the tab.
func first() -> Control:
	var buttons := (_rows if _rows != null else tabs.body).find_children("*", "BaseButton", true, false)
	for b in buttons:
		if b.has_meta("pad_start") and not b.disabled:
			return b
	if not careful.has(tab):
		for b in buttons:
			if not b.disabled:
				return b
	return tabs.tab_button(tabs.selected)


func _pearls() -> int:
	var keeper := get_node_or_null("/root/SaveManager")
	return int(keeper.data.get("pearls", 0)) if keeper != null else 0


static func _empty(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


# --- Pieces the shops share ---------------------------------------------------------

## A thing's line: its picture, its name and, at the end, a few words
## (`note`: what it gives, how many he has).
static func heading(icon: Texture2D, name: String, note := "", note_colour := Color("63c74d")) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	if icon != null:
		var pic := TextureRect.new()
		pic.texture = icon
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.custom_minimum_size = Vector2(16, 16)
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pic)
	var words := UiParts.line(name, 9, Color("f3e3b3"))
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_stretch_ratio = 2.0
	row.add_child(words)
	if note != "":
		var tail := UiParts.line(note, 7, note_colour)
		tail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tail.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(tail)
	return row


## A thin line between two things in a tab.
static func rule() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color("3a4466")
	line.custom_minimum_size = Vector2(0, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line
