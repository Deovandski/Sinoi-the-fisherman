class_name ControlsPanel
extends OverlayPanel
## Settings › Controls (issue #528; Deovandski, 2026-12-11: "on settings allow
## for remapping of controls"): each action with its controller buttons and
## its key. Press one, then the new button or key; it's saved on the device
## (PadInput.CONTROLS_PATH). Swap the sticks; reset to the defaults. The
## main menu's "Better on" note opens it too. The buttons show the glyphs the
## prompts use, in the Button style picked here (issue #536): Automatic (from
## the controller) or one of ButtonGlyph.STYLES.
##
##   ControlsPanel.show_for(some_control)

## Seconds to wait for the new button or key before giving up.
const WAIT := 6.0

var _rows := {}           # "action/device" -> its button
var _waiting := ""        # the "action/device" waiting for a press
var _wait_left := 0.0
var _swap: Button
var _assist: Button
var _rumble: Button
var _styles := {}         # style -> its button
var _pointers := {}       # "auto", "mouse", "trackpad" -> its button
var _sides := {}          # "auto", "left", "right" -> its button


static func show_for(from: Node) -> ControlsPanel:
	return OverlayPanel.open(ControlsPanel.new(), from) as ControlsPanel


static func titles() -> Dictionary:
	return {
		"finger_1": TranslationServer.translate("Finger 1"),
		"finger_2": TranslationServer.translate("Finger 2"),
		"ui_accept": TranslationServer.translate("Select"),
		"ui_cancel": TranslationServer.translate("Back"),
		"ui_explain": TranslationServer.translate("What's this?"),
		"ui_fish": TranslationServer.translate("Shortcut"),
		"zoom_in": TranslationServer.translate("Zoom in"),
		"zoom_out": TranslationServer.translate("Zoom out"),
		"ui_settings": TranslationServer.translate("Settings"),
	}


func build() -> void:
	super.build()
	box.add_child(label(tr("Controls"), 10, Color("f3e3b3")))
	var pads := Input.get_connected_joypads()
	box.add_child(label(tr("Controller: %s") % Input.get_joy_name(pads[0]) if not pads.is_empty() else tr("No controller connected."), 7, Color("9fc3d6"), true))
	# The sticks drawn as glyphs (issue #539), and swapped with Swap the sticks.
	box.add_child(ButtonText.new(tr("In a fight, finger 1 moves with {btn:stick1} and finger 2 with {btn:stick2}. Out of one, {btn:stick2} scrolls lists and moves the map. Press a button below, then the new one."), 7, Color("9fc3d6")))
	var names := titles()
	for action in PadInput.ACTIONS:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 1)
		col.add_child(label(str(names[action]), 8, Color("eef6fa")))
		var row := UiParts.flow_row()
		for device in ["pad", "key"]:
			var b := UiParts.small_button("", _on_pick.bind(action, device))
			b.icon = HudIcons.icon("gamepad" if device == "pad" else "keyboard")
			_rows["%s/%s" % [action, device]] = b
			row.add_child(b)
		col.add_child(row)
		box.add_child(col)
	# Button style (Deo, 2026-12-11: "we should have let the user override
	# the controller type on the settings").
	var style_col := VBoxContainer.new()
	style_col.add_theme_constant_override("separation", 1)
	style_col.add_child(label(tr("Button style"), 8, Color("eef6fa")))
	var style_row := UiParts.flow_row()
	for style in ["auto"] + ButtonGlyph.STYLES:
		var b := UiParts.small_button(style_name(style), func():
			_pad().set_button_style(style)
			Sound.play("ui_tap")
			_refresh())
		b.toggle_mode = true
		if style != "auto":
			b.icon = ButtonGlyph.tex(["button", JOY_BUTTON_A], style)
		_styles[style] = b
		style_row.add_child(b)
	style_col.add_child(style_row)
	box.add_child(style_col)
	_swap = UiParts.small_button("", func():
		_pad().set_swap_sticks(not _pad().swap_sticks)
		_refresh())
	box.add_child(_swap)
	# Aim assist (issue #590): a cursor near where a Follow or Slide game
	# wants it is drawn onto it.
	_assist = UiParts.small_button("", func():
		_pad().set_aim_assist(not _pad().aim_assist)
		Sound.play("ui_tap")
		_refresh())
	box.add_child(_assist)
	box.add_child(label(tr("Aim assist draws your cursor onto the target in games where you follow or slide, like Slide Guide and Twin Drift."), 7, Color("9fc3d6"), true))
	# Rumble: a shake says what it feels like as it's turned on.
	_rumble = UiParts.small_button("", func():
		_pad().set_rumble(not _pad().rumble)
		Sound.play("ui_tap")
		_pad().buzz("bite")
		_refresh())
	box.add_child(_rumble)
	box.add_child(label(tr("Rumble shakes your controller for a bite, a snapped line and a catch."), 7, Color("9fc3d6"), true))
	# The new fishing fight's reel at a computer (Deovandski, 2027-01-02: "build a
	# preference setting for the user to always override").
	var saves := get_node_or_null("/root/SaveManager")
	if saves != null and LineRules.offered(saves.data):
		_choices(tr("Mouse or trackpad"), _pointers, ["auto", "mouse", "trackpad"], func(id): _pad().set_pointer(id))
		box.add_child(label(tr("On a trackpad, W and S turn the reel in the new fishing fight. Automatic guesses which one you have from the way you scroll."), 7, Color("9fc3d6"), true))
		_choices(tr("Side of the reel"), _sides, ["auto", "left", "right"], func(id): _pad().set_reel_side(id))
		box.add_child(label(tr("The hand that turns the reel. Automatic: the left for a mouse, a trackpad and a keyboard, the right for touch and a controller, whose stick on that side turns it."), 7, Color("9fc3d6"), true))
	box.add_child(UiParts.small_button(tr("Reset to default"), func():
		_pad().reset_controls()
		_refresh()))
	var done := Button.new()
	done.text = tr("Done")
	done.pressed.connect(close)
	box.add_child(done)
	_refresh()


## A title and one button for each of `ids`, kept in `into`.
func _choices(title: String, into: Dictionary, ids: Array, choose: Callable) -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.add_child(label(title, 8, Color("eef6fa")))
	var row := UiParts.flow_row()
	for id: String in ids:
		var b := UiParts.small_button("", func():
			choose.call(id)
			Sound.play("ui_tap")
			_refresh())
		b.toggle_mode = true
		into[id] = b
		row.add_child(b)
	col.add_child(row)
	box.add_child(col)


static func choice_name(id: String) -> String:
	match id:
		"mouse":
			return TranslationServer.translate("Mouse")
		"trackpad":
			return TranslationServer.translate("Trackpad")
		"left":
			return TranslationServer.translate("Left")
		"right":
			return TranslationServer.translate("Right", "the side")
	return TranslationServer.translate("Automatic")


## A button style's name: Automatic, or the controller's own name.
static func style_name(style: String) -> String:
	match style:
		"xbox":
			return TranslationServer.translate("Xbox")
		"ps":
			return TranslationServer.translate("PlayStation")
		"switch":
			return TranslationServer.translate("Switch")
		"deck":
			return TranslationServer.translate("Steam Deck")
	return TranslationServer.translate("Automatic")


func _pad() -> Node:
	return get_node("/root/PadInput")


func _process(delta: float) -> void:
	if _waiting == "":
		return
	_wait_left -= delta
	if _wait_left <= 0.0:
		_pad().cancel_capture()
		_waiting = ""
		_refresh()


## A binding pressed: wait for the new button (or key).
func _on_pick(action: String, device: String) -> void:
	var key := "%s/%s" % [action, device]
	if _waiting == key:   # pressed again: never mind
		_pad().cancel_capture()
		_waiting = ""
		_refresh()
		return
	_waiting = key
	_wait_left = WAIT
	_refresh()
	_pad().capture(device, func(input: Variant):
		_pad().remap(action, device, input)
		_waiting = ""
		Sound.play("ui_tap")
		_refresh())


func _refresh() -> void:
	for key in _rows:
		var parts: PackedStringArray = (key as String).split("/")
		var b: Button = _rows[key]
		var now: String = _pad().names(parts[0], parts[1])
		b.tooltip_text = now
		if key == _waiting:
			b.icon = null
			b.text = tr("Press a button…") if parts[1] == "pad" else tr("Press a key…")
		else:
			# The glyphs, as the prompts draw them; "None" when nothing's bound.
			b.icon = ButtonGlyph.row_for(parts[0], parts[1])
			b.text = "" if b.icon != null else tr("None")
	_swap.text = tr("Swap the sticks: %s") % (tr("On") if _pad().swap_sticks else tr("Off"))
	_assist.text = tr("Aim assist: %s") % (tr("On") if _pad().aim_assist else tr("Off"))
	_rumble.text = tr("Rumble: %s") % (tr("On") if _pad().rumble else tr("Off"))
	for style in _styles:
		_styles[style].set_pressed_no_signal(str(_pad().button_style) == style)
	for id in _pointers:
		_pointers[id].text = choice_name(id)
		_pointers[id].set_pressed_no_signal(str(_pad().pointer) == id)
	if not _pointers.is_empty() and _pad().pointer_seen != "":
		_pointers["auto"].text = tr("Automatic (%s)") % choice_name(_pad().pointer_seen)
	for id in _sides:
		_sides[id].text = choice_name(id)
		_sides[id].set_pressed_no_signal(str(_pad().reel_side) == id)
	# Automatic says what it found: "Automatic (Xbox)".
	_styles["auto"].text = tr("Automatic (%s)") % style_name(ButtonGlyph.detected())


func close() -> void:
	_pad().cancel_capture()
	super.close()
