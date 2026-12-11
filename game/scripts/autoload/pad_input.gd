extends Node
## Controllers and keyboards (issue #520; Deovandski, 2026-12-11: "we will aim
## for full compatibility"), on top of touch, which stays first. Autoloaded
## as "PadInput". It does three things:
##
## 1. Knows what the player last used: "touch", "mouse", "pad" or "keys"
##    (`kind`, and `kind_changed`). A mouse click reaches Godot as a touch
##    from device -1 (InputEvent.DEVICE_ID_EMULATION); a finger's is device 0.
## 2. Gives the fight box its two virtual fingers (FightStage reads them):
##      finger 1: the left stick or the d-pad (or the arrow keys) moves it,
##                A, LB or LT (or Space) puts it down;
##      finger 2: the right stick moves it, RB or RT puts it down.
##    In a one-finger game both sticks move the one finger and any of those
##    buttons puts it down.
## 3. Menus with the buttons: as soon as a controller or keyboard is used,
##    every button on screen can take focus (touch players never see a focus
##    outline: buttons start with FOCUS_NONE), the first one gets it, the
##    d-pad or stick moves it, A presses, and B (or Esc) is back, through
##    BackNav (#108). Touch again and the focus lets go.
##
## 4. A pointer for the screens made for a finger (the world map, the
##    backpack's drag and drop, the zone map): outside a fight the right stick
##    moves it and RB (or RT) clicks, holding it drags. It's finger 2's stick
##    and button, so it feels the same in and out of a fight. A on a screen
##    with nothing to focus (a story page) taps its middle.
##
## The bindings are here, in one table, so a Steam Input layout (#518) can
## follow them.

signal kind_changed(kind: String)

## Buttons that put a finger down. Triggers count past half-way.
const FINGER_BUTTONS := {
	"finger_1": [JOY_BUTTON_A, JOY_BUTTON_LEFT_SHOULDER],
	"finger_2": [JOY_BUTTON_RIGHT_SHOULDER],
}
const FINGER_TRIGGERS := {"finger_1": JOY_AXIS_TRIGGER_LEFT, "finger_2": JOY_AXIS_TRIGGER_RIGHT}
const FINGER_KEYS := {"finger_1": [KEY_SPACE], "finger_2": []}
## Godot's ui_accept and ui_cancel have no controller buttons of their own.
const MENU_BUTTONS := {"ui_accept": JOY_BUTTON_A, "ui_cancel": JOY_BUTTON_B}
## Below this a stick counts as resting.
const DEAD_ZONE := 0.2
## A node with this meta never takes focus from a controller.
const NO_FOCUS := "no_pad_focus"
## A control made for a tap (not a Button) sets this meta to take focus from a
## controller; A then taps its middle.
const PAD_FOCUS := "pad_focus"

var kind := "touch"
## Seconds the pointer takes to cross the screen with the stick all the way.
const POINTER_TIME := 1.2
var pointer_at := Vector2(-1.0, -1.0)   # the pointer, in the root canvas; (-1, -1) while hidden
var _pointer_down := false
var _synthetic := false                  # true while it sends its own mouse events
var _layer: CanvasLayer
var _pointer: Control
## Pretend input, for the tests (no controller is connected there):
## {"stick1": Vector2, "stick2": Vector2, "down1": bool, "down2": bool}.
var fake := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action in FINGER_BUTTONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.5)
		for b in FINGER_BUTTONS[action]:
			var e := InputEventJoypadButton.new()
			e.button_index = b
			InputMap.action_add_event(action, e)
		var t := InputEventJoypadMotion.new()
		t.axis = FINGER_TRIGGERS[action]
		t.axis_value = 1.0
		InputMap.action_add_event(action, t)
		for k in FINGER_KEYS[action]:
			var ke := InputEventKey.new()
			ke.physical_keycode = k
			InputMap.action_add_event(action, ke)
	for action in MENU_BUTTONS:
		var e := InputEventJoypadButton.new()
		e.button_index = MENU_BUTTONS[action]
		InputMap.action_add_event(action, e)
	get_tree().node_added.connect(_on_node_added)
	_layer = CanvasLayer.new()
	_layer.layer = 128
	add_child(_layer)
	_pointer = Control.new()
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pointer.draw.connect(_draw_pointer)
	_layer.add_child(_pointer)


func _input(event: InputEvent) -> void:
	if _synthetic:
		return
	var now := kind
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		now = "mouse" if event.device == InputEvent.DEVICE_ID_EMULATION else "touch"
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		now = "mouse"
	elif event is InputEventJoypadButton and event.pressed:
		now = "pad"
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		now = "pad"
	elif event is InputEventKey and event.pressed and not event.echo:
		now = "keys"
	if now != kind:
		_set_kind(now)
	# B or Esc: back, the same as Android's back (BackNav, #108). Nothing on
	# the home screen, so a controller never quits the game by accident.
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		var back := get_node_or_null("/root/BackNav")
		if back != null and back.go_back_in_game() != "none":
			get_viewport().set_input_as_handled()
			return
	if not uses_buttons() or _fighting():
		return
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		var owner := _focus_owner()
		if owner != null and not (owner is BaseButton) and not (owner is Range):
			# A on a control made for a tap (a calendar day, the reel): tap it.
			click(owner.get_global_rect().get_center())
			get_viewport().set_input_as_handled()
			return
		if owner == null:
			# The first A focuses the first button (and doesn't press it yet);
			# with nothing to focus (a story page) it taps the middle of the screen.
			if not focus_first():
				click(get_viewport().get_visible_rect().get_center())
			get_viewport().set_input_as_handled()
			return
	if _is_menu_move(event) and _focus_owner() == null:
		# The first press of a direction or A finds something to focus.
		if focus_first():
			get_viewport().set_input_as_handled()


## The pointer (outside a fight): the right stick moves it, finger 2's
## button clicks and drags.
func _process(delta: float) -> void:
	if not uses_buttons() or _fighting():
		_hide_pointer()
		return
	var move := stick(2)
	var visible_rect := get_viewport().get_visible_rect()
	if move != Vector2.ZERO:
		if pointer_at.x < 0.0:
			pointer_at = visible_rect.get_center()
		pointer_at += move * (visible_rect.size.x / POINTER_TIME) * delta
		pointer_at = pointer_at.clamp(visible_rect.position, visible_rect.end - Vector2.ONE)
		_send_motion()
		_pointer.queue_redraw()
	if pointer_at.x < 0.0:
		return
	var down := finger_down(2)
	if down != _pointer_down:
		_pointer_down = down
		_send_button(pointer_at, down)
		_pointer.queue_redraw()


func _hide_pointer() -> void:
	if _pointer_down:
		_pointer_down = false
		_send_button(pointer_at, false)
	if pointer_at.x >= 0.0:
		pointer_at = Vector2(-1.0, -1.0)
		_pointer.queue_redraw()


## A tap at `at` (root canvas): a left click down and up, as a mouse would.
func click(at: Vector2) -> void:
	_send_button(at, true)
	_send_button(at, false)


func _send_button(at: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	e.position = _to_window(at)
	e.global_position = e.position
	_send(e)


func _send_motion() -> void:
	var e := InputEventMouseMotion.new()
	e.position = _to_window(pointer_at)
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if _pointer_down else 0
	_send(e)


func _send(e: InputEvent) -> void:
	_synthetic = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	_synthetic = false


## Root canvas -> window pixels (what a real mouse event carries).
func _to_window(at: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * at


func _draw_pointer() -> void:
	if pointer_at.x < 0.0:
		return
	var p := pointer_at
	var tip := PackedVector2Array([p, p + Vector2(0, 9), p + Vector2(2.5, 6.5), p + Vector2(5, 10), p + Vector2(6.5, 9.2), p + Vector2(4, 6), p + Vector2(7, 6)])
	_pointer.draw_colored_polygon(tip, Color("feae34") if _pointer_down else Color("eef6fa"))
	_pointer.draw_polyline(tip + PackedVector2Array([p]), Color("181425"), 1.0)


func _set_kind(now: String) -> void:
	var was_buttons := uses_buttons()
	kind = now
	if uses_buttons() and not was_buttons:
		_allow_focus(get_tree().root, true)
	elif not uses_buttons() and was_buttons:
		_allow_focus(get_tree().root, false)
		get_viewport().gui_release_focus()
	kind_changed.emit(kind)


## True while a controller or the keyboard is in use (focus outlines on).
func uses_buttons() -> bool:
	return kind == "pad" or kind == "keys"


func uses_mouse() -> bool:
	return kind == "mouse"


# --- The fight box's virtual fingers ---------------------------------------------

## Where stick `n` (1 left, 2 right) points, -1..1 each way, after the dead
## zone. Finger 1 also follows the d-pad and the arrow keys.
func stick(n: int) -> Vector2:
	if fake.has("stick%d" % n):
		return fake["stick%d" % n]
	var v := Vector2.ZERO
	var axes := [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] if n == 1 else [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]
	for device in Input.get_connected_joypads():
		var s := Vector2(Input.get_joy_axis(device, axes[0]), Input.get_joy_axis(device, axes[1]))
		if s.length() > v.length():
			v = s
	if n == 1:
		var d := Vector2.ZERO
		for device in Input.get_connected_joypads():
			d += Vector2(float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_LEFT)),
				float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_DOWN)) - float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_UP)))
		d += Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP)))
		if d != Vector2.ZERO:
			v = d.limit_length(1.0)
	if v.length() < DEAD_ZONE:
		return Vector2.ZERO
	# Fine control near the middle, full speed at the edge.
	var strength := (v.length() - DEAD_ZONE) / (1.0 - DEAD_ZONE)
	return v.normalized() * clampf(strength * strength, 0.0, 1.0)


## True while finger `n`'s button (or trigger, or key) is held.
func finger_down(n: int) -> bool:
	if fake.has("down%d" % n):
		return fake["down%d" % n]
	return Input.is_action_pressed("finger_%d" % n)


## Sets what the player last used (the tests, and Debug).
func use(new_kind: String) -> void:
	if new_kind != kind:
		_set_kind(new_kind)


# --- Menus --------------------------------------------------------------------

func _is_menu_move(event: InputEvent) -> bool:
	for action in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_accept", "ui_focus_next"]:
		if event.is_action_pressed(action):
			return true
	return false


func _focus_owner() -> Control:
	return get_viewport().gui_get_focus_owner()


## True while a fight box is being played: the sticks and buttons are its fingers.
func _fighting() -> bool:
	for stage in get_tree().get_nodes_in_group("fight_stage"):
		if (stage as FightStage).playing_now():
			return true
	return false


## Focuses the first button the player can reach: in the newest open panel
## if there is one (BackNav's "closes_on_back"), else on the screen.
## Returns true if something took focus.
func focus_first() -> bool:
	var scope: Node = get_tree().current_scene
	var panels := get_tree().get_nodes_in_group("closes_on_back").filter(func(n): return n is CanvasItem and (n as CanvasItem).is_visible_in_tree())
	if not panels.is_empty():
		scope = panels.back()
	if scope == null:
		return false
	var first := _first_focusable(scope)
	if first == null:
		return false
	_allow_focus(get_tree().root, true)
	first.grab_focus()
	return true


func _first_focusable(node: Node) -> Control:
	if node is Control:
		var c := node as Control
		if not c.is_visible_in_tree():
			return null
		if _can_take_focus(c) and not (c is BaseButton and (c as BaseButton).disabled):
			return c
	for child in node.get_children():
		var found := _first_focusable(child)
		if found != null:
			return found
	return null


## Buttons and sliders take focus while a controller or keyboard is in use.
func _can_take_focus(c: Control) -> bool:
	if c.has_meta(NO_FOCUS):
		return false
	if c is ProgressBar:
		return false
	return c is BaseButton or c is Range or c.has_meta(PAD_FOCUS) or c.focus_mode == Control.FOCUS_ALL


func _allow_focus(node: Node, on: bool) -> void:
	if node is Control:
		_set_focusable(node as Control, on)
	for child in node.get_children():
		_allow_focus(child, on)


func _set_focusable(c: Control, on: bool) -> void:
	if not (c is BaseButton or c is Range or c.has_meta(PAD_FOCUS)) or c is ProgressBar or c.has_meta(NO_FOCUS):
		return
	if on:
		if c.focus_mode == Control.FOCUS_NONE:
			c.set_meta("pad_focus_was_none", true)
			c.focus_mode = Control.FOCUS_ALL
	elif c.has_meta("pad_focus_was_none"):
		c.remove_meta("pad_focus_was_none")
		c.focus_mode = Control.FOCUS_NONE


## Buttons made while a controller is in use can take focus too.
func _on_node_added(node: Node) -> void:
	if uses_buttons() and node is Control:
		(func(): if is_instance_valid(node): _set_focusable(node as Control, true)).call_deferred()
