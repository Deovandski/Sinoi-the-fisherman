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
##
## Controllers (issues #520, #537): a controller reaches it like a button
## (focus, then left and right or A to flip). A switch of tabs sets
## `shoulders = true`: while a controller or the keyboard is in use, L1 and R1
## (Q and E) sit at its ends and switch it (the journal's Fish | Merchants). Only one
## switch on a screen should take the shoulders.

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
## L1 and R1 switch it, and their glyphs sit at its ends (see above).
var shoulders := false


func _init(p_options: Array = [], p_selected := 0) -> void:
	options = p_options
	selected = clampi(p_selected, 0, maxi(options.size() - 1, 0))
	_thumb = selected
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE
	set_meta("pad_focus", true)   # PadInput gives it focus once a controller is in use
	set_process(false)


func _ready() -> void:
	if shoulders:
		add_to_group(PadTabs.GROUP)
	var pad := get_node_or_null("/root/PadInput")
	if pad != null:
		pad.kind_changed.connect(func(_kind: String) -> void:
			update_minimum_size()
			queue_redraw())
		pad.glyphs_changed.connect(func() -> void:
			update_minimum_size()
			queue_redraw())


func _get_minimum_size() -> Vector2:
	var font := get_theme_default_font()
	var widest := 0.0
	for o in options:
		var w := font.get_string_size(str(o.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x if font != null else 20.0
		if _glyphs_shown():   # L1 and R1 take room: with little of it, no icons and smaller words (_draw)
			w = font.get_string_size(str(o.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE - 2).x - 8.0 if font != null else 12.0
		elif options.size() > 2:   # the Journal's three pages on the narrowest phone: smaller words, no icons (_draw)
			w = font.get_string_size(str(o.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE - 2).x - 6.0 if font != null else 12.0
		elif o.get("icon") != null:
			w += 12.0
		widest = maxf(widest, w)
	return Vector2((widest + 10.0) * maxi(options.size(), 1) + _inset() * 2.0, maxf(HEIGHT, TapSize.least()))


## Room at each end for the L1 and R1 glyphs (0 when they're not shown).
func _inset() -> float:
	return float(_shoulder_glyph(true).get_width() + 4) if _glyphs_shown() else 0.0


func _glyphs_shown() -> bool:
	# Not in the tree yet (its size asked for before _ready): no glyphs.
	if not shoulders or not is_inside_tree():
		return false
	var pad := get_node_or_null("/root/PadInput")
	return pad != null and pad.uses_buttons()


## L1 (the left end) or R1 (the right end), as this controller draws it.
func _shoulder_glyph(left: bool) -> Texture2D:
	return PadTabs.glyph(left)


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
	return (size.x - _inset() * 2.0) / maxf(options.size(), 1.0)


## Where choice-position `at` (0..n-1, may be between) sits from the left.
func _x_of(at: float) -> float:
	var n := float(options.size())
	var visual := (n - 1.0 - at) if is_layout_rtl() else at
	return _inset() + visual * _segment_width()


## The choice-position under `x` (from the left), between 0 and n-1.
func _at_of(x: float) -> float:
	var n := float(options.size())
	var visual := clampf((x - _inset()) / _segment_width() - 0.5, 0.0, n - 1.0)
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
		var px := FONT_SIZE
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if icon != null and tw + 14.0 > w:
			icon = null
		while px > FONT_SIZE - 2 and tw + 2.0 > w:
			px -= 1
			tw = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var iw := 12.0 if icon != null else 0.0
		var left := _x_of(i) + (w - tw - iw) / 2.0
		if icon != null:
			draw_texture(icon, Vector2(roundf(left), roundf((size.y - icon.get_height()) / 2.0)), Color.WHITE if on else Color(1, 1, 1, 0.75))
		var base := (size.y + font.get_ascent(px) - font.get_descent(px)) / 2.0
		draw_string(font, Vector2(roundf(left + iw), roundf(base)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colour)
	if _glyphs_shown():
		var lg := _shoulder_glyph(true)
		var rg := _shoulder_glyph(false)
		var gy := roundf((size.y - lg.get_height()) / 2.0)
		draw_texture(lg, Vector2(2.0, gy))
		draw_texture(rg, Vector2(size.x - rg.get_width() - 2.0, gy))
	if has_focus():
		var ring := StyleBoxFlat.new()
		ring.draw_center = false
		ring.border_color = THUMB
		ring.set_border_width_all(1)
		ring.set_corner_radius_all(int(r))
		draw_style_box(ring, Rect2(Vector2(-1, -1), size + Vector2(2, 2)))


# --- Touch (phones send mouse events for taps too) --------------------------------------

## L1 and R1 switch a tab switch (`shoulders`), wherever focus is, unless a
## panel is open over it. L1 always goes to the choice on the left.
func _input(event: InputEvent) -> void:
	if not _glyphs_shown() or not is_visible_in_tree() or options.size() < 2:
		return
	var step := PadTabs.step(event)
	if step == 0 or TopPanel.covers(self):
		return
	if is_layout_rtl():
		step = -step
	_tapped(clampi(selected + step, 0, options.size() - 1))
	get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if options.size() < 2:
		return
	# Focused (a controller or the keyboard): left and right pick the next
	# choice that way (A taps its middle, through PadInput: two choices flip).
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var step := -1 if event.is_action_pressed("ui_left") else 1
		if is_layout_rtl():
			step = -step
		var to := clampi(selected + step, 0, options.size() - 1)
		if to != selected:
			_tapped(to)
			accept_event()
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
