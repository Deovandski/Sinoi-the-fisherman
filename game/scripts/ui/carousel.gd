class_name Carousel
extends VBoxContainer
## Pages shown one at a time (issue #572; Deovandski: "a carousel style on the
## support us page instead of the current scroll"). Reusable:
##
##   var c := Carousel.new()
##   c.add_page(some_control)          # as many as you like, in order
##   c.add_page(another)
##   add_child(c)                       # give it a size (anchors or a container)
##
## - ‹ and › at the sides of the page, and a dot per page under it (a dot
##   is a button: it goes to its page). The ends loop: on from the last page
##   is the first, back from the first is the last (Deovandski, 2026-12-22).
## - Swipe left or right on the page.
## - A controller: L2/R2 (every carousel's, #836) anywhere on the screen (unless a panel is open over
##   it), with their glyphs on ‹ and ›; the d-pad reaches ‹, › and the page's
##   own buttons. Arabic turns the arrows round with the reading direction.
## - A page taller than its room scrolls inside it.
## - `changed(index)` after a turn; `index` is the page showing.

signal changed(index: int)

const SWIPE := 24.0          # pixels a finger must travel sideways to turn the page
const DOT := Color("2c4a66")
const DOT_ON := Color("ffd166")

var index := 0
var _pages: Array[Control] = []
var _holder: Control           # where the page shows, between the arrows
var _prev: Button
var _next: Button
var _dots: HBoxContainer
var _press_at := Vector2(-1, -1)
var _pulled := {}              # trigger -> pulled past halfway


func _init() -> void:
	add_theme_constant_override("separation", 3)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 2)
	add_child(row)
	_prev = _arrow("‹", -1)
	row.add_child(_prev)
	_holder = Control.new()
	_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_holder.clip_contents = true
	_holder.mouse_filter = Control.MOUSE_FILTER_PASS
	_holder.gui_input.connect(_swipe)
	row.add_child(_holder)
	_next = _arrow("›", 1)
	row.add_child(_next)
	_dots = HBoxContainer.new()
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots.add_theme_constant_override("separation", 9)   # a finger's width from one dot to the next (TapSize)
	add_child(_dots)


## Adds a page at the end. It fills the carousel's width; a tall one scrolls.
func add_page(page: Control) -> void:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(page)
	scroll.visible = _pages.is_empty()
	_holder.add_child(scroll)
	_pages.append(scroll)
	var dot := Button.new()
	dot.custom_minimum_size = Vector2(9, 9)
	dot.focus_mode = Control.FOCUS_NONE
	dot.tooltip_text = str(_pages.size())
	var n := _pages.size() - 1
	dot.pressed.connect(func(): go(n))
	_dots.add_child(dot)
	_refresh()


## The page showing.
func page() -> Control:
	return _pages[index]


func page_count() -> int:
	return _pages.size()


## Shows page `n` (kept inside the first and last).
func go(n: int) -> void:
	n = clampi(n, 0, _pages.size() - 1)
	if n == index:
		return
	_pages[index].visible = false
	index = n
	_pages[index].visible = true
	_pages[index].scroll_vertical = 0
	_refresh()
	Sound.play("ui_tap")
	changed.emit(index)


## One page on, -1 or 1, the way the reader reads. Loops at the ends.
func turn(step: int) -> void:
	if not _pages.is_empty():
		go(posmod(index + step, _pages.size()))


func _arrow(text: String, step: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(14, 28)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 12)
	b.text_direction = Control.TEXT_DIRECTION_LTR   # the arrow is drawn as written, never mirrored
	# The row mirrors itself in Arabic (back a page then sits on the right), so
	# this button is always "back a page" or "on a page" (its arrow: _shoulder_glyphs).
	b.pressed.connect(func(): turn(step))
	return b


## A step on screen (left -1, right 1: L2/R2, a swipe) as a step through the
## pages: in Arabic the next page is to the left.
func _visual(step: int) -> int:
	return -step if is_layout_rtl() else step


func _refresh() -> void:
	if _prev == null:
		return
	# With a single page there's nowhere to turn: the arrows fade and can't be pressed.
	_prev.disabled = _pages.size() < 2
	_next.disabled = _pages.size() < 2
	for i in _dots.get_child_count():
		var dot := _dots.get_child(i) as Button
		var style := StyleBoxFlat.new()
		style.bg_color = DOT_ON if i == index else DOT
		style.set_corner_radius_all(4)
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			dot.add_theme_stylebox_override(state, style)
	_shoulder_glyphs()


## With a controller, the left arrow carries L2 and the right one R2 (in
## Arabic the left one is ›).
func _shoulder_glyphs() -> void:
	var pad := get_node_or_null("/root/PadInput")
	var on: bool = pad != null and pad.uses_buttons()
	var left := _next if is_layout_rtl() else _prev
	var right := _prev if is_layout_rtl() else _next
	left.icon = ButtonGlyph.tex(["axis", JOY_AXIS_TRIGGER_LEFT]) if on else null
	right.icon = ButtonGlyph.tex(["axis", JOY_AXIS_TRIGGER_RIGHT]) if on else null
	left.text = "" if on else "‹"
	right.text = "" if on else "›"


func _ready() -> void:
	var pad := get_node_or_null("/root/PadInput")
	if pad != null:
		pad.kind_changed.connect(func(_k: String) -> void: _shoulder_glyphs())
		pad.glyphs_changed.connect(_shoulder_glyphs)


## L2 and R2 turn the page, one a pull, wherever the focus is, unless a panel
## is over it.
func _input(event: InputEvent) -> void:
	if not (event is InputEventJoypadMotion) or not event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		return
	var axis: int = event.axis
	var was := bool(_pulled.get(axis, false))
	_pulled[axis] = event.axis_value > 0.5 if not was else event.axis_value > 0.3
	if was or not _pulled[axis] or not is_visible_in_tree() or TopPanel.covers(self):
		return
	turn(_visual(-1 if axis == JOY_AXIS_TRIGGER_LEFT else 1))
	get_viewport().set_input_as_handled()


## A finger (or the mouse) dragged sideways across the page turns it.
func _swipe(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_at = event.position
		elif _press_at.x >= 0.0:
			var dx: float = event.position.x - _press_at.x
			var dy: float = event.position.y - _press_at.y
			_press_at = Vector2(-1, -1)
			if absf(dx) >= SWIPE and absf(dx) > absf(dy):
				# Dragging left shows what's on the right.
				turn(_visual(1 if dx < 0.0 else -1))
				accept_event()
