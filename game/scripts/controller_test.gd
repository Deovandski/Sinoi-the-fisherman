extends Control
## Debug › Controller test (issue #560; Deovandski: "Can you add a controller
## test buttons on the debug screen?", after A did nothing in the browser on
## Windows). Shows what the game hears from every controller:
##
## - each connected controller: its number, its name and its ID;
## - a drawn pad whose buttons light up while pressed, its sticks' dots and
##   its triggers' bars;
## - the game's actions (Select, Back, Finger 1, Finger 2, What's this?) lit
##   while they're held, so a button that lights the pad but not its action is
##   a binding problem;
## - the last few raw presses: controller, button or axis number, its name,
##   and the actions it fires.
##
## B is a button under test here, so tapping it does nothing; hold it (or
## press "< Back") to leave.

const HOLD_TO_LEAVE := 1.0
const DIM := Color(1, 1, 1, 0.3)
const LIT := Color("feae34")
const LOG_LINES := 6
## Where each button's glyph goes on the drawn pad (1x pixels).
const PAD_SIZE := Vector2(168, 74)
const SPOTS := {
	JOY_BUTTON_LEFT_SHOULDER: Vector2(10, 14), JOY_BUTTON_RIGHT_SHOULDER: Vector2(148, 14),
	JOY_BUTTON_DPAD_UP: Vector2(30, 28), JOY_BUTTON_DPAD_DOWN: Vector2(30, 48),
	JOY_BUTTON_DPAD_LEFT: Vector2(20, 38), JOY_BUTTON_DPAD_RIGHT: Vector2(40, 38),
	JOY_BUTTON_Y: Vector2(138, 26), JOY_BUTTON_A: Vector2(138, 48),
	JOY_BUTTON_X: Vector2(127, 37), JOY_BUTTON_B: Vector2(149, 37),
	JOY_BUTTON_BACK: Vector2(66, 22), JOY_BUTTON_GUIDE: Vector2(80, 22), JOY_BUTTON_START: Vector2(94, 22),
	JOY_BUTTON_LEFT_STICK: Vector2(58, 62), JOY_BUTTON_RIGHT_STICK: Vector2(110, 62),
}
const TRIGGERS := {JOY_AXIS_TRIGGER_LEFT: Vector2(10, 2), JOY_AXIS_TRIGGER_RIGHT: Vector2(148, 2)}
const STICKS := [[JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, Vector2(70, 44)], [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, Vector2(98, 44)]]
const ACTIONS := ["ui_accept", "ui_cancel", "finger_1", "finger_2", "ui_explain"]

var _devices: Label
var _pad_view: Control
var _actions: HFlowContainer
var _log: Label
var _lines: Array[String] = []
var _b_held := 0.0
var _axes_logged := {}


func _ready() -> void:
	theme = UiTheme.build()
	var bg := ColorRect.new()
	bg.color = Color("101d2c")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 4)
	scroll.add_child(column)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 3)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(margin)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	margin.add_child(inner)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	top.add_child(UiParts.back_button(tr("< Back"), _leave))
	var title := UiParts.line(tr("Controller test"), 9, Color("ffd166"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	inner.add_child(top)
	inner.add_child(UiParts.paragraph(tr("Press anything: it lights up below. B is tested here too, so hold it to leave.")))

	_devices = UiParts.paragraph("", 7, Color("eef6fa"))
	_devices.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	inner.add_child(_devices)

	_pad_view = Control.new()
	_pad_view.custom_minimum_size = PAD_SIZE
	_pad_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pad_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad_view.draw.connect(_draw_pad)
	inner.add_child(_pad_view)

	inner.add_child(UiParts.line(tr("What the game hears"), 8, Color("ffd166")))
	_actions = UiParts.flow_row(3)
	for action in ACTIONS:
		var chip := UiParts.small_label(Color("eef6fa"))
		chip.text = tr(str(ControlsPanel.titles().get(action, action)))
		chip.set_meta("action", action)
		_actions.add_child(chip)
	inner.add_child(_actions)

	inner.add_child(UiParts.line(tr("The last presses"), 8, Color("ffd166")))
	_log = UiParts.paragraph("", 7, Color("c9dbe4"))
	_log.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	inner.add_child(_log)
	_refresh_devices()
	Input.joy_connection_changed.connect(func(_d: int, _c: bool) -> void: _refresh_devices())


## Every connected controller: number, name and ID (machine words, not translated).
func _refresh_devices() -> void:
	var lines := PackedStringArray()
	for d in Input.get_connected_joypads():
		lines.append("#%d  %s\n    %s" % [d, Input.get_joy_name(d), Input.get_joy_guid(d)])
	_devices.text = "\n".join(lines) if not lines.is_empty() else tr("No controller connected. Plug one in, then press a button.")


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_pad_view.queue_redraw()
	for chip in _actions.get_children():
		var on := Input.is_action_pressed(str(chip.get_meta("action")))
		chip.add_theme_color_override("font_color", Color("181425") if on else Color("eef6fa"))
		chip.add_theme_stylebox_override("normal", _chip_box(on))
	# Holding B leaves.
	if _any_pressed(JOY_BUTTON_B):
		_b_held += delta
		if _b_held >= HOLD_TO_LEAVE:
			_b_held = -999.0
			_leave()
	else:
		_b_held = 0.0


func _chip_box(on: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = LIT if on else Color("2a3a52")
	s.set_content_margin_all(1)
	s.content_margin_left = 3
	s.content_margin_right = 3
	s.set_corner_radius_all(2)
	return s


## True if `button` is held on any controller.
func _any_pressed(button: int) -> bool:
	for d in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(d, button):
			return true
	return false


## The strongest value of `axis` across the controllers.
func _axis(axis: int) -> float:
	var best := 0.0
	for d in Input.get_connected_joypads():
		var v := Input.get_joy_axis(d, axis)
		if absf(v) > absf(best):
			best = v
	return best


func _draw_pad() -> void:
	var c := _pad_view
	var ink := Color("3a4466")
	# The body: two grips and a bridge.
	c.draw_rect(Rect2(Vector2(4, 10), PAD_SIZE - Vector2(8, 10)), Color("1e2b40"))
	c.draw_rect(Rect2(Vector2(4, 10), PAD_SIZE - Vector2(8, 10)), ink, false, 1.0)
	for t in TRIGGERS:
		var at: Vector2 = TRIGGERS[t]
		var v := clampf(_axis(t), 0.0, 1.0)
		var tex := ButtonGlyph.tex(["axis", t])
		var spot := at - tex.get_size() / 2.0 + Vector2(0, 4)
		c.draw_texture(tex, spot.round(), Color.WHITE if v > 0.5 else DIM)
		c.draw_rect(Rect2(spot + Vector2(tex.get_width() + 2, 1), Vector2(3, 7)), ink)
		c.draw_rect(Rect2(spot + Vector2(tex.get_width() + 2, 1 + 7 * (1.0 - v)), Vector2(3, 7 * v)), LIT)
	for s in STICKS:
		var mid: Vector2 = s[2]
		c.draw_arc(mid, 8.0, 0.0, TAU, 20, ink, 1.0)
		var at := Vector2(_axis(s[0]), _axis(s[1]))
		c.draw_circle((mid + at * 7.0).round(), 2.5, LIT if at.length() > 0.2 else Color("9fc3d6"))
	for b in SPOTS:
		var tex := ButtonGlyph.tex(["button", b])
		var spot: Vector2 = SPOTS[b] - tex.get_size() / 2.0
		var on := _any_pressed(b)
		if on:
			c.draw_rect(Rect2(spot - Vector2.ONE, tex.get_size() + Vector2(2, 2)), LIT)
		c.draw_texture(tex, spot.round(), Color.WHITE if on else DIM)


func _input(event: InputEvent) -> void:
	var line := ""
	if event is InputEventJoypadButton and event.pressed:
		line = "#%d  button %d  %s" % [event.device, event.button_index, PadInput.input_name(["button", event.button_index])]
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.6 and _new_axis(event):
		line = "#%d  axis %d  %+.2f  %s" % [event.device, event.axis, event.axis_value, PadInput.input_name(["axis", event.axis])]
	if line == "":
		return
	var fires := PackedStringArray()
	for action in ACTIONS:
		if event.is_action(action):
			fires.append(tr(str(ControlsPanel.titles().get(action, action))))
	line += ("  → " + ", ".join(fires)) if not fires.is_empty() else ""
	_lines.push_front(line)
	if _lines.size() > LOG_LINES:
		_lines.resize(LOG_LINES)
	_log.text = "\n".join(_lines)


## An axis is logged once each time it crosses 0.6, not every frame it's held.
func _new_axis(event: InputEventJoypadMotion) -> bool:
	var key := "%d|%d" % [event.device, event.axis]
	if _axes_logged.get(key, false):
		return false
	_axes_logged[key] = true
	get_tree().create_timer(0.4).timeout.connect(func() -> void: _axes_logged.erase(key))
	return true


## No legend: every button is under test here, and the screen's own line
## says how to leave.
func prompts() -> Array:
	return []


## B on its own is a button under test here (hold it to leave).
func go_back() -> bool:
	return false


func _leave() -> void:
	get_tree().change_scene_to_file("res://scenes/debug.tscn")
