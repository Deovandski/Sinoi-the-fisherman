class_name SegmentSwitch
extends Control
## A sliding switch (issue #241; Deovandski picked it, 2026-12-04): the
## choices side by side on a pill-shaped track, and a bright thumb under the
## chosen one, so it's plain that one of them is picked. Tap it to flip
## (with two choices; with more, tap the one you want), or drag the thumb
## across and let go. Each choice has a 9 x 9 icon and its word. In a
## right-to-left language the order mirrors, so the first choice is on the
## right.
##
##   var when := SegmentSwitch.new([
##       {"text": tr("Day"), "icon": HudIcons.icon("day")},
##       {"text": tr("Night"), "icon": HudIcons.icon("night")},
##   ], 0)
##   when.changed.connect(func(i): _night = i == 1)
##   box.add_child(when)

signal changed(index: int)

const HEIGHT := 15.0
const TRACK := Color("121a2c")
const EDGE := Color("5a6988")
const THUMB := Color("ffd166")
const ON := Color("262b44")    # the chosen word, on the thumb
const OFF := Color("9fc3d6")   # the other words, on the track
const FONT_SIZE := 8
const DRAG := 4.0              # pixels a press moves before it's a drag
const SPEED := 10.0            # segments a second the thumb slides

## [{"text": String, "icon": Texture2D or null}...]
var options: Array = []
var selected := 0
var _thumb := 0.0      # where the thumb is, in segments (0 = the first choice)
var _press_x := -1.0
var _dragging := false


func _init(p_options: Array = [], p_selected := 0) -> void:
	options = p_options
	selected = clampi(p_selected, 0, maxi(options.size() - 1, 0))
	_thumb = selected
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE
	set_process(false)


func _get_minimum_size() -> Vector2:
	var font := get_theme_default_font()
	var widest := 0.0
	for o in options:
		var w := font.get_string_size(str(o.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x if font != null else 20.0
		if o.get("icon") != null:
			w += 12.0
		widest = maxf(widest, w)
	return Vector2((widest + 10.0) * maxi(options.size(), 1), HEIGHT)


## Picks choice `index` (the thumb slides there); `changed` fires if it's new.
func select(index: int, emit := true) -> void:
	index = clampi(index, 0, options.size() - 1)
	var was := selected
	selected = index
	set_process(true)
	queue_redraw()
	if emit and index != was:
		changed.emit(index)


func _process(delta: float) -> void:
	if _dragging:
		return
	_thumb = move_toward(_thumb, float(selected), delta * SPEED)
	queue_redraw()
	if is_equal_approx(_thumb, float(selected)):
		set_process(false)


# --- Layout -----------------------------------------------------------------------------

func _segment_width() -> float:
	return size.x / maxf(options.size(), 1.0)


## Where choice-position `at` (0..n-1, may be between) sits from the left.
func _x_of(at: float) -> float:
	var n := float(options.size())
	var visual := (n - 1.0 - at) if is_layout_rtl() else at
	return visual * _segment_width()


## The choice-position under `x` (from the left), between 0 and n-1.
func _at_of(x: float) -> float:
	var n := float(options.size())
	var visual := clampf(x / _segment_width() - 0.5, 0.0, n - 1.0)
	return (n - 1.0 - visual) if is_layout_rtl() else visual


# --- Drawing ----------------------------------------------------------------------------

func _draw() -> void:
	if options.is_empty():
		return
	var r := size.y / 2.0
	var track := StyleBoxFlat.new()
	track.bg_color = TRACK
	track.border_color = EDGE
	track.set_border_width_all(1)
	track.set_corner_radius_all(int(r))
	draw_style_box(track, Rect2(Vector2.ZERO, size))
	var thumb := StyleBoxFlat.new()
	thumb.bg_color = THUMB
	thumb.set_corner_radius_all(int(r - 2.0))
	var w := _segment_width()
	draw_style_box(thumb, Rect2(Vector2(_x_of(_thumb) + 2.0, 2.0), Vector2(w - 4.0, size.y - 4.0)))
	var font := get_theme_default_font()
	for i in options.size():
		var o: Dictionary = options[i]
		var on := absf(_thumb - i) < 0.5
		var colour := ON if on else OFF
		var text := str(o.get("text", ""))
		var icon: Texture2D = o.get("icon")
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		var iw := 12.0 if icon != null else 0.0
		var left := _x_of(i) + (w - tw - iw) / 2.0
		if icon != null:
			draw_texture(icon, Vector2(roundf(left), roundf((size.y - icon.get_height()) / 2.0)), Color.WHITE if on else Color(1, 1, 1, 0.75))
		var base := (size.y + font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) / 2.0
		draw_string(font, Vector2(roundf(left + iw), roundf(base)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, colour)


# --- Touch (phones send mouse events for taps too) --------------------------------------

func _gui_input(event: InputEvent) -> void:
	if options.size() < 2:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_x = event.position.x
			_dragging = false
			accept_event()
		elif _press_x >= 0.0:
			if _dragging:
				_dragging = false
				_tapped(roundi(_thumb))
			elif options.size() == 2:
				_tapped(1 - selected)    # two choices: a tap anywhere flips it
			else:
				_tapped(roundi(_at_of(event.position.x)))
			_press_x = -1.0
			accept_event()
	elif event is InputEventMouseMotion and _press_x >= 0.0 and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		if not _dragging and absf(event.position.x - _press_x) > DRAG:
			_dragging = true
		if _dragging:
			_thumb = _at_of(event.position.x)
			queue_redraw()
			accept_event()


func _tapped(index: int) -> void:
	if index != selected:
		Sound.play("ui_tap")
	select(index)
