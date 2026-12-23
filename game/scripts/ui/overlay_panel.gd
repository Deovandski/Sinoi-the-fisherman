class_name OverlayPanel
extends Control
## A panel over the whole screen (issues #91, #96): the screen dims, the
## panel sits in the middle, and a tap outside it (or close()) shuts it.
## Extend it and fill `box` in build():
##
##   class_name MyPanel extends OverlayPanel
##   func build() -> void:
##       super.build()
##       box.add_child(...)
##   ...
##   OverlayPanel.open(MyPanel.new(), some_control)

const WIDTH := 150.0

var box: VBoxContainer
var border := Color("9fc3d6")
var _panel: PanelContainer
var _scroll: ScrollContainer   # never taller than the screen (issue #560)
var _header: Control           # stays put above the scrolling part (pin_header)


## Puts `panel` over the screen that `from` is on and builds it.
static func open(panel: OverlayPanel, from: Node) -> OverlayPanel:
	var host: Node = from.get_tree().current_scene if from.get_tree().current_scene != null else from.get_tree().root
	# Settings opened over a waiting game (PadInput.open_settings()), and what's
	# opened from it, go on while the rest waits.
	if from.get_tree().paused:
		panel.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(panel)
	panel.build()
	panel._center.call_deferred()
	return panel


func _ready() -> void:
	add_to_group("closes_on_back")   # back closes it (BackNav, issue #108)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	move_to_front()


func build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.09, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101d2c")
	style.border_color = border
	style.set_border_width_all(1)
	style.set_content_margin_all(6)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.custom_minimum_size = Vector2(WIDTH, 0)
	add_child(_panel)
	# Taller than the screen (Settings › Controls in a short browser window,
	# issue #560): the panel stops at the screen's edges and scrolls inside,
	# following a controller's focus.
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED   # _center turns it on
	_scroll.follow_focus = true
	_panel.add_child(_scroll)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(box)
	# Fit the panel again whenever what's in it changes size (issue #401): a
	# button that first measures itself narrow wraps its words into a tall
	# column, then settles on one line, and the panel kept the tall height.
	_panel.minimum_size_changed.connect(func(): _center.call_deferred())
	box.minimum_size_changed.connect(func(): _center.call_deferred())
	resized.connect(func(): _center.call_deferred())


## Keeps `row` (a title with an X, say) at the top of the panel while the
## rest scrolls under it (issue #570).
func pin_header(row: Control) -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	_panel.remove_child(_scroll)
	_panel.add_child(column)
	column.add_child(row)
	column.add_child(_scroll)
	_header = row
	row.minimum_size_changed.connect(func(): _center.call_deferred())


func close() -> void:
	queue_free()


## Room left around the panel at the screen's edges.
const EDGE := 4.0

var _bar_on := false


func _center() -> void:
	if _scroll != null and box != null:
		# As tall as what's in it, up to the screen; the scroll bar takes over past that.
		var want := box.get_combined_minimum_size()
		var room := size.y - EDGE * 2.0 - 12.0   # 12: the panel's own margins
		if _header != null:
			room -= _header.get_combined_minimum_size().y + 4.0
		# Room for the scroll bar once it's needed, kept until the content is
		# clearly shorter again (#661): the extra width lets wrapped words go
		# back to one line, which can make the content short enough to drop
		# the bar, which wraps them again: a loop that filled the message
		# queue (German Settings on a landscape screen).
		if want.y > room:
			_bar_on = true
		elif want.y < room - 24.0:
			_bar_on = false
		# No bar at all until it's needed, and its room kept while it is: one that
		# showed itself for a moment, as words wrapped onto a new line, widened the
		# panel, which unwrapped them and hid it again: the same loop, and a crash
		# (the Magatum's card in French with Larger text).
		_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE if _bar_on else ScrollContainer.SCROLL_MODE_DISABLED
		var bar := 0.0
		if _bar_on:
			bar = float(_scroll.get_v_scroll_bar().get_combined_minimum_size().x) + 2.0
		var wide := want.x + bar
		if _header != null:
			wide = maxf(wide, _header.get_combined_minimum_size().x)
		_scroll.custom_minimum_size = Vector2(wide, minf(want.y, maxf(room, 20.0)))
	_panel.reset_size()
	_panel.position = ((size - _panel.size) / 2.0).round()


## A label for the panel (wrapping when `wrap`).
func label(text: String, font_size: int, color: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(WIDTH - 12, 0)
	return l


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed and _panel != null and not _panel.get_global_rect().has_point(event.global_position):
		close()
		accept_event()
