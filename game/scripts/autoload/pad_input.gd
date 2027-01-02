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
##                A, L1 or L2 (or Space) puts it down;
##      finger 2: the right stick moves it, R1 or R2 (or Shift) puts it down.
##    Settings › Controls changes these (#528).
##    In a one-finger game both sticks move the one finger and any of those
##    buttons puts it down.
## 3. Menus with the buttons: as soon as a controller or keyboard is used,
##    every button on screen can take focus (touch players never see a focus
##    outline: buttons start with FOCUS_NONE), the first one gets it, the
##    d-pad or stick moves it, A presses, and B (or Esc) is back, through
##    BackNav (#108). Touch again and the focus lets go.
##    **Where it starts** (the controls proposal, 2026-12-22): a screen or a
##    panel that opens while a controller is in use has the focus on its main
##    thing already, so the first press counts. A screen marks it with
##    `control.set_meta(PadInput.START, true)` (the string "pad_start"), or
##    names it with `pad_first() -> Control`; without either it's the first
##    button that doesn't leave. Where a mistake costs something (a loan, a
##    deletion) that's the safe choice. A screen that does its own thing with the d-pad or
##    waits for A (the map's world tab, a bite) says `pad_waits() -> bool`.
##    A screen that builds itself again keeps the focus on the same button.
##
## 4. No pointer (#560): outside a fight the right stick scrolls lists and pans
##    the map, and a drag and drop has its own controller mode (HANDLES). A on
##    a screen with nothing to focus (a story page) taps its middle.
##
## The bindings are here, in one table, so a Steam Input layout (#518) can
## follow them.

signal kind_changed(kind: String)
## The buttons' glyphs may look different now: the button style, a binding or
## the connected controller changed (the prompts redraw, issue #536).
signal glyphs_changed

## The bindings players can change in Settings › Controls (issue #528):
## each action's controller inputs (["button", JOY_BUTTON_*] or ["axis",
## JOY_AXIS_TRIGGER_*], a trigger past half-way) and its keys (physical
## keycodes). These are the defaults; a player's own are kept on the device
## in CONTROLS_PATH, apart from the save, so changing them never touches it.
const DEFAULTS := {
	"finger_1": {"pad": [["button", JOY_BUTTON_A], ["button", JOY_BUTTON_LEFT_SHOULDER], ["axis", JOY_AXIS_TRIGGER_LEFT]], "key": [KEY_SPACE]},
	"finger_2": {"pad": [["button", JOY_BUTTON_RIGHT_SHOULDER], ["axis", JOY_AXIS_TRIGGER_RIGHT]], "key": [KEY_SHIFT]},
	"ui_accept": {"pad": [["button", JOY_BUTTON_A]], "key": [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]},
	"ui_cancel": {"pad": [["button", JOY_BUTTON_B]], "key": [KEY_ESCAPE]},
	# What's this? (issue #538): what holding does for touch, on the focused thing.
	"ui_explain": {"pad": [["button", JOY_BUTTON_Y]], "key": [KEY_I]},
	# The screen's one shortcut (pad_shortcut()): all the fish onto the market's
	# counter; on the map, today's fish at the place picked (issue #789).
	"ui_fish": {"pad": [["button", JOY_BUTTON_X]], "key": [KEY_F]},
	# Zooming the world map by hand (issue #939): the stick clicks, and + and -.
	"zoom_in": {"pad": [["button", JOY_BUTTON_RIGHT_STICK]], "key": [KEY_EQUAL, KEY_KP_ADD]},
	"zoom_out": {"pad": [["button", JOY_BUTTON_LEFT_STICK]], "key": [KEY_MINUS, KEY_KP_SUBTRACT]},
	# Settings from any screen, pausing what's behind it (open_settings()).
	"ui_settings": {"pad": [["button", JOY_BUTTON_START]], "key": [KEY_P]},
}
const ACTIONS := ["finger_1", "finger_2", "ui_accept", "ui_cancel", "ui_explain", "ui_fish", "zoom_in", "zoom_out", "ui_settings"]
const CONTROLS_PATH := "user://controls.json"
## Short names for the controller's buttons, as the Steam Deck labels them.
const PAD_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu", JOY_BUTTON_GUIDE: "Steam",
	JOY_BUTTON_DPAD_UP: "D-pad ↑", JOY_BUTTON_DPAD_DOWN: "D-pad ↓", JOY_BUTTON_DPAD_LEFT: "D-pad ←", JOY_BUTTON_DPAD_RIGHT: "D-pad →",
	JOY_BUTTON_MISC1: "…", JOY_BUTTON_PADDLE1: "R4", JOY_BUTTON_PADDLE2: "L4", JOY_BUTTON_PADDLE3: "R5", JOY_BUTTON_PADDLE4: "L5",
}
const AXIS_NAMES := {JOY_AXIS_TRIGGER_LEFT: "L2", JOY_AXIS_TRIGGER_RIGHT: "R2"}
## Below this a stick counts as resting.
const DEAD_ZONE := 0.2
## A node with this meta never takes focus from a controller.
const NO_FOCUS := "no_pad_focus"
## A control made for a tap (not a Button) sets this meta to take focus from a
## controller; A then taps its middle.
const PAD_FOCUS := "pad_focus"
## A control with this meta reads A, the d-pad, X and the shoulders itself
## while it has the focus (the backpack's cursor, issue #579); B asks its
## `pad_cancel() -> bool` first. Its d-pad steps that it doesn't use (it
## returns them unhandled) move the focus as usual.
const HANDLES := "pad_handles"

var kind := "touch"
## The bindings in use (DEFAULTS, then the player's own), and whether the
## sticks are swapped (finger 1 on the right stick).
var bindings := {}
var swap_sticks := false
## The button style the prompts are drawn in (issue #536): "auto" (from the
## controller) or one of ButtonGlyph.STYLES, chosen in Settings › Controls.
var button_style := "auto"
## Hold to play (issue #541): a finger held down plays the tiring part of
## some games (HoldToPlay). Kept here, with the controls, so the save needs
## no new version.
var hold_to_play := false
## Aim assist (issue #590; Deovandski: "the left thumbstick is not as accurate
## as mouse/touch"): in the Follow and Slide games a controller's cursor near
## where the game wants it is drawn onto it. On by default; Settings › Controls.
var aim_assist := true
## Rumble (white paper chapter 16, step 7): a controller shakes for a bite, a
## snapped line and a catch. On by default; Settings › Controls.
var rumble := true
## The new fishing fight's reel at a computer (Deovandski, 2027-01-02: "we need
## to take into account trackpads which is like mouse but worse so scrolling
## does not work"; white paper chapter 18): "auto", "mouse" or "trackpad", and
## "auto", "left" or "right". Settings › Controls.
var pointer := "auto"
var reel_side := "auto"
## What Automatic has found so far, from the scrolling (PointerGuess): "mouse",
## "trackpad", or "" before the first scroll. Kept for the next time.
var pointer_seen := ""
var _pointer_guess := PointerGuess.new()
## Every buzz played, newest last, for the tests (no controller is there).
var buzzed: Array = []
var _last_device := 0         # the controller used last: the one that shakes
var _pulses: Array = []       # what's left of the buzz playing now
var _pulse_left := 0.0
## The face buttons a fight can read as notes (Beat Notes, #590, Project Diva
## style), and their keys on a keyboard: K, L, J, I.
const FACE := [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]
const FACE_KEYS := {JOY_BUTTON_A: KEY_K, JOY_BUTTON_B: KEY_L, JOY_BUTTON_X: KEY_J, JOY_BUTTON_Y: KEY_I}
var _capture := Callable()   # waiting for the next button or key (Settings › Controls)
var _capture_device := ""
var _synthetic := false                  # true while it sends its own mouse events
## Pretend input, for the tests (no controller is connected there):
## {"stick1": Vector2, "stick2": Vector2, "down1": bool, "down2": bool}.
var fake := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_controls()
	get_tree().node_added.connect(_on_node_added)
	add_child(HoverCard.new())   # what a mouse points at explains itself
	Input.joy_connection_changed.connect(func(_device: int, connected: bool) -> void:
		glyphs_changed.emit()
		if connected and kind == "touch":
			use("pad"))   # plugged in, and nothing else in use yet: the screens are ready for it


## The screen's menus during a fight (issue #558): open while true and
## something has focus.
var menu_open := false


func _input(event: InputEvent) -> void:
	if _synthetic:
		return
	if _capture.is_valid() and _captured(event):
		get_viewport().set_input_as_handled()
		return
	_see_pointer(event)
	var now := kind
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		now = "mouse" if event.device == InputEvent.DEVICE_ID_EMULATION else "touch"
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		now = "mouse"
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and _mouse_moved(event):
		now = "mouse"
	elif event is InputEventJoypadButton and event.pressed:
		now = "pad"
		_last_device = event.device
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		now = "pad"
		_last_device = event.device
	elif event is InputEventKey and event.pressed and not event.echo:
		now = "mouse" if kind == "mouse" and _turns_reel(event) else "keys"
	if now != kind:
		_set_kind(now)
	if event is InputEventKey and typing() and not event.is_action("ui_cancel"):
		return   # letters are for the words, not shortcuts
	if event.is_action_pressed("ui_settings") and not event.is_echo():
		if open_settings():
			get_viewport().set_input_as_handled()
			return
	if _fight_menu(event):
		get_viewport().set_input_as_handled()
		return
	# The mouse's side button is Back too. In a browser it already is, and
	# BackNav hears that one.
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_XBUTTON1 and not OS.has_feature("web"):
		var nav := get_node_or_null("/root/BackNav")
		if nav != null and nav.go_back_in_game() != "none":
			get_viewport().set_input_as_handled()
		return
	# B or Esc: back, the same as Android's back (BackNav, #108). Nothing on
	# the home screen, so a controller never quits the game by accident.
	if event.is_action_pressed("ui_cancel") and not event.is_echo() and _face_fight():
		return   # B is a note in Beat Notes (#590): View opens the menus
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		# A control with a step of its own to undo first (the backpack putting
		# a carried piece back, issue #579).
		var undo := _focus_owner()
		if undo != null and undo.has_method("pad_cancel") and undo.pad_cancel():
			get_viewport().set_input_as_handled()
			return
		# A story asks for a held button, so nobody skips it by accident
		# (white paper chapter 16, "Story").
		var story := _scope()
		if story != null and story.has_method("holds_back") and story.holds_back():
			_held_back = 0.001
			get_viewport().set_input_as_handled()
			return
		var back := get_node_or_null("/root/BackNav")
		if back != null and back.go_back_in_game() != "none":
			get_viewport().set_input_as_handled()
			return
	if _box_has_buttons() and _is_menu_move(event):
		# Not for the button that still has the focus from the wait: A opened the
		# backpack in the middle of a fight.
		get_viewport().set_input_as_handled()
		return
	if not uses_buttons() or _fighting():
		return
	_keep_in_panel()   # a card that opened since the last frame
	if event.is_action_pressed("ui_fish") and not event.is_echo():
		var short := shortcut()
		if not short.is_empty():
			(short[1] as Callable).call()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		var owner := _focus_owner()
		var on_top := _scope()
		if on_top != null and on_top.is_in_group(TopPanel.KEEPS) and (_guard > 0.0 or on_top.get_instance_id() != _guarded):
			get_viewport().set_input_as_handled()
			return   # the card has only just come up
		if owner != null and owner.has_meta(HANDLES):
			return   # it reads A itself (the backpack, issue #579)
		if owner != null and owner.has_method("pad_accept") and owner.pad_accept():
			get_viewport().set_input_as_handled()   # it chose (the reel's card in view, #816)
			return
		if owner != null and not (owner is BaseButton) and not (owner is Range):
			# A on a control made for a tap (a calendar day, the reel): tap it.
			click(owner.get_global_rect().get_center())
			get_viewport().set_input_as_handled()
			return
		if owner == null and _waits(_scope()):
			return   # nothing to press yet, and A must not land on a button by chance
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
		return
	# A direction goes to the button that way (issue #556): worked out here,
	# just before Godot moves the focus, as the focused control's neighbour.
	for dir in DIRECTIONS:
		if event.is_action_pressed(dir, true):   # a held key repeats: each step is aimed too
			aim(_focus_owner(), dir, event.is_echo() or _repeating)
			break


## B or Esc held on a story: once it's been down HOLD_BACK seconds, the story
## skips. Let go sooner, nothing happens.
func _hold_back(delta: float) -> void:
	if _held_back <= 0.0:
		return
	if not Input.is_action_pressed("ui_cancel"):
		_held_back = 0.0
		return
	_held_back += delta
	if _held_back >= HOLD_BACK:
		_held_back = 0.0
		var back := get_node_or_null("/root/BackNav")
		if back != null:
			back.go_back_in_game()


## How far a held B has come, 0 to 1 (the button strip shows it filling).
func held_back() -> float:
	return clampf(_held_back / HOLD_BACK, 0.0, 1.0)


## The right stick outside a fight (issue #560; Deovandski: "the controller
## right stick is acting like a mouse … No. It should only serve for in game
## fight box, or in the menus as the up/down scroll in list and to help pan in
## the world map"): it scrolls the list the focus is in, else pans a map on
## screen, else scrolls the screen's biggest list. No pointer.
func _process(delta: float) -> void:
	_play_pulses(delta)
	_mouse_far = maxf(_mouse_far - delta * MOUSE_FORGET, 0.0)
	if _settings_paused and not _settings_open():
		_settings_paused = false
		get_tree().paused = false
	_hold_back(delta)
	if not uses_buttons() or _fighting():
		return
	_keep_in_panel()
	_guard = maxf(_guard - delta, 0.0)
	_arrive()
	_repeat(delta)
	var move := stick(2)
	if move == Vector2.ZERO:
		return
	var step := move * SCROLL_SPEED * delta
	var target := _scroll_target()
	if target is ScrollContainer:
		var sc := target as ScrollContainer
		_scroll_left += step
		var whole := Vector2(roundf(_scroll_left.x), roundf(_scroll_left.y))
		_scroll_left -= whole
		sc.scroll_vertical += int(whole.y)
		if sc.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			sc.scroll_horizontal += int(whole.x)
	elif target != null and target.has_method("pan_by"):
		target.pan_by(-step * MAP_SPEED)


## Holding a direction on a controller goes on moving, as a held key does by
## itself: after a moment, then this often.
const REPEAT_AFTER := 0.4
const REPEAT_EVERY := 0.09
var _held_dir := ""
var _held_left := 0.0
var _repeating := false


func _repeat(delta: float) -> void:
	var dir := ""
	for d in DIRECTIONS:
		if kind == "pad" and Input.is_action_pressed(d):
			dir = d
			break
	var owner := _focus_owner()
	# A slider repeats left and right by itself.
	if dir == "" or owner == null or (owner is Range and dir in ["ui_left", "ui_right"]):
		_held_dir = ""
		return
	if dir != _held_dir:
		_held_dir = dir
		_held_left = REPEAT_AFTER
		return
	_held_left -= delta
	if _held_left > 0.0:
		return
	_held_left = REPEAT_EVERY
	var e := InputEventAction.new()
	e.action = dir
	e.pressed = true
	_repeating = true
	get_viewport().push_input(e)
	_repeating = false


## A real mouse that travels this far (game pixels, forgotten again at
## MOUSE_FORGET a second) is in use: a nudge of the desk isn't.
const MOUSE_FAR := 12.0
const MOUSE_FORGET := 40.0
var _mouse_far := 0.0


func _mouse_moved(event: InputEventMouseMotion) -> bool:
	if kind == "mouse":
		return false
	_mouse_far += event.relative.length()
	if _mouse_far < MOUSE_FAR:
		return false
	_mouse_far = 0.0
	return true


## The one shortcut the screen (or the panel on top) has now, on X or F:
## [words, what it does], or [] for none. A screen says so with
## `pad_shortcut() -> Array`.
func shortcut() -> Array:
	var scope := _scope()
	return scope.pad_shortcut() if scope != null and scope.has_method("pad_shortcut") else []


# --- Settings from anywhere --------------------------------------------------------

var _settings_paused := false


## Writing in a text field (Report issue).
func typing() -> bool:
	var owner := get_viewport().gui_get_focus_owner()
	return owner is LineEdit or owner is TextEdit


## Menu (or P): Settings over whatever is on, a fight included, which waits
## until it closes. Pressed again on Settings, it closes. Returns true when it
## did something.
func open_settings() -> bool:
	var tree := get_tree()
	var scene := tree.current_scene
	if scene == null:
		return false
	var top := TopPanel.find(tree)
	if top is SettingsPanel:
		(top as SettingsPanel).close()
		return true
	if _settings_open() or not scene is Control:
		return false   # something opened from Settings is on top: B closes that first
	tree.paused = true
	_settings_paused = true
	SettingsPanel.show_for(scene)
	return true


## Something that goes on while the game waits is open (Settings, or a panel
## opened from it).
func _settings_open() -> bool:
	for n in get_tree().get_nodes_in_group(TopPanel.CLOSES):
		if n.process_mode == Node.PROCESS_MODE_ALWAYS and not n.is_queued_for_deletion() and n.is_inside_tree():
			return true
	return false


## Game pixels a second the right stick scrolls at full tilt, and how much
## faster it pans a map.
const SCROLL_SPEED := 220.0
const MAP_SPEED := 1.4
var _scroll_left := Vector2.ZERO   # the part of a pixel not scrolled yet


## What the right stick moves: the scroll list holding the focus, else a map
## (anything with pan_by()), else the tallest list that can scroll, in the
## newest open panel or else the screen.
func _scroll_target() -> Control:
	var owner := _focus_owner()
	# In a list with two sides the d-pad moves the rows, so the stick scrolls
	# what they explain when it's long (ListPair).
	for side in get_tree().get_nodes_in_group(ListPair.DETAIL):
		if side is ScrollContainer and _can_scroll(side) and not TopPanel.covers(side):
			return side
	var n: Node = owner
	while n != null:
		if n is ScrollContainer and _can_scroll(n as ScrollContainer):
			return n as Control
		n = n.get_parent()
	var scope := _scope()
	var map := _find(scope, func(c: Control) -> bool: return c.has_method("pan_by"))
	if map != null:
		return map
	var best: Control = null
	for c in _all_controls(scope):
		if c is ScrollContainer and _can_scroll(c as ScrollContainer):
			if best == null or c.size.y > best.size.y:
				best = c
	return best


func _can_scroll(sc: ScrollContainer) -> bool:
	if not sc.is_visible_in_tree() or sc.get_child_count() == 0:
		return false
	var inner := sc.get_child(0) as Control
	return inner != null and (inner.size.y > sc.size.y + 1.0 or (sc.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED and inner.size.x > sc.size.x + 1.0))


func _find(node: Node, test: Callable) -> Control:
	for c in _all_controls(node):
		if test.call(c):
			return c
	return null


func _all_controls(node: Node, into: Array[Control] = []) -> Array[Control]:
	if node == null or (node is CanvasItem and not (node as CanvasItem).is_visible_in_tree()):
		return into
	if node is Control:
		into.append(node as Control)
	for child in node.get_children():
		_all_controls(child, into)
	return into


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


func _send(e: InputEvent) -> void:
	_synthetic = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	_synthetic = false


## Root canvas -> window pixels (what a real mouse event carries).
func _to_window(at: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * at


func _set_kind(now: String) -> void:
	var was_buttons := uses_buttons()
	kind = now
	if uses_buttons() and not was_buttons:
		_allow_focus(get_tree().root, true)
	elif not uses_buttons() and was_buttons:
		_allow_focus(get_tree().root, false)
		get_viewport().gui_release_focus()
		_covered.clear()
	kind_changed.emit(kind)


## True on a device made for touch: a phone or tablet (native or in its
## browser). DisplayServer.is_touchscreen_available() can't tell, because the
## project emulates touch from the mouse, so it says yes everywhere.
func touch_device() -> bool:
	if OS.has_feature("web"):
		var v: Variant = JavaScriptBridge.eval("(navigator.maxTouchPoints > 0 && matchMedia('(pointer: coarse)').matches)", true)
		return bool(v)
	return OS.has_feature("mobile")


## True while a controller or the keyboard is in use (focus outlines on).
func uses_buttons() -> bool:
	return kind == "pad" or kind == "keys"


func uses_mouse() -> bool:
	return kind == "mouse"


# --- The fight box's virtual fingers ---------------------------------------------

## Where stick `n` (1 left, 2 right) points, -1..1 each way, after the dead
## zone. Finger 1 also follows the d-pad and the arrow keys (not with `and_arrows` off).
func stick(n: int, and_arrows := true) -> Vector2:
	if fake.has("stick%d" % n):
		return fake["stick%d" % n]
	var v := Vector2.ZERO
	var left := (n == 1) != swap_sticks
	var axes := [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] if left else [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]
	for device in Input.get_connected_joypads():
		var s := Vector2(Input.get_joy_axis(device, axes[0]), Input.get_joy_axis(device, axes[1]))
		if s.length() > v.length():
			v = s
	if left and and_arrows:
		var d := arrows()
		if d != Vector2.ZERO:
			v = d
	if v.length() < DEAD_ZONE:
		return Vector2.ZERO
	# Fine control near the middle, full speed at the edge.
	var strength := (v.length() - DEAD_ZONE) / (1.0 - DEAD_ZONE)
	return v.normalized() * clampf(strength * strength, 0.0, 1.0)


## Where the d-pad and the arrow keys point, without the stick.
func arrows() -> Vector2:
	if fake.has("arrows"):
		return fake["arrows"]
	var d := Vector2.ZERO
	for device in Input.get_connected_joypads():
		d += Vector2(float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_LEFT)),
			float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_DOWN)) - float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_UP)))
	d += Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP)))
	return d.limit_length(1.0)


## The keys that stand in for the second stick in a game that hears it on its
## own (FightMode.pad_second(): the new fishing fight's reel): W up, S down.
func second_keys() -> Vector2:
	if fake.has("second_keys"):
		return fake["second_keys"]
	return Vector2(0.0, float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))


## The stick that turns the new fishing fight's reel: the one on its side of the
## box. The other one has the hook.
func reel_stick() -> int:
	return 1 if reel_left() != swap_sticks else 2


## How far the triggers are pulled, left and right, 0 to 1.
func triggers() -> Vector2:
	if fake.has("triggers"):
		return fake["triggers"]
	var t := Vector2.ZERO
	for device in Input.get_connected_joypads():
		t = t.max(Vector2(Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT), Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT)))
	return t


## W, S and finger 2's key (fast) turn the reel for a hand that has the hook on
## the mouse or the trackpad: pressing them doesn't make him a keyboard player.
func _turns_reel(event: InputEventKey) -> bool:
	if not (event.physical_keycode in [KEY_W, KEY_S] or event.is_action("finger_2")) or not _fighting():
		return false
	return get_tree().get_nodes_in_group("fight_stage").any(func(s): return (s as FightStage).playing_now() and s.mode != null and s.mode.strip_part() > 0.0)


func _see_pointer(event: InputEvent) -> void:
	var found := _pointer_guess.hear(event, Time.get_ticks_msec() / 1000.0, OS.has_feature("web"))
	if found != "" and found != pointer_seen:
		pointer_seen = found
		save_controls()


## "mouse", "trackpad", or "" when nobody can say yet.
func pointer_now() -> String:
	return pointer if pointer != "auto" else pointer_seen


## Whether the reel is shown on W and S: the keyboard, a trackpad, and a
## pointer that hasn't scrolled yet (the keys work with both).
func reel_on_keys() -> bool:
	return kind == "keys" or kind == "mouse" and pointer_now() != "mouse"


## Which side of the box the reel is on: by the hand that turns it. W and S are
## under the left hand, a thumb and the second stick are the right one's
## (the left with Swap the sticks). Left-handed layout turns that round.
func reel_left() -> bool:
	if reel_side != "auto":
		return reel_side == "left"
	var left := kind in ["mouse", "keys"] or kind == "pad" and swap_sticks
	return left != AccessSettings.left_handed


func set_pointer(chosen: String) -> void:
	pointer = chosen if chosen in ["mouse", "trackpad"] else "auto"
	save_controls()


func set_reel_side(chosen: String) -> void:
	reel_side = chosen if chosen in ["left", "right"] else "auto"
	save_controls()


## True while finger `n`'s button (or trigger, or key) is held.
func finger_down(n: int) -> bool:
	if fake.has("down%d" % n):
		return fake["down%d" % n]
	return Input.is_action_pressed("finger_%d" % n)


## Sets what the player last used (the tests, and Debug).
func use(new_kind: String) -> void:
	if new_kind != kind:
		_set_kind(new_kind)


# --- Remapping (Settings › Controls, issue #528) ------------------------------------

## Reads the player's bindings (if any) over the defaults and puts them in use.
func load_controls() -> void:
	bindings = DEFAULTS.duplicate(true)
	swap_sticks = false
	button_style = "auto"
	hold_to_play = false
	aim_assist = true
	rumble = true
	pointer = "auto"
	reel_side = "auto"
	pointer_seen = ""
	if FileAccess.file_exists(CONTROLS_PATH):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONTROLS_PATH))
		if typeof(data) == TYPE_DICTIONARY:
			for action in ACTIONS:
				var mine: Dictionary = data.get("bindings", {}).get(action, {})
				for device in ["pad", "key"]:
					if mine.get(device) is Array:
						bindings[action][device] = (mine[device] as Array).duplicate(true)
			swap_sticks = bool(data.get("swap_sticks", false))
			var chosen := str(data.get("button_style", "auto"))
			button_style = chosen if chosen in ButtonGlyph.STYLES else "auto"
			hold_to_play = bool(data.get("hold_to_play", false))
			aim_assist = bool(data.get("aim_assist", true))
			rumble = bool(data.get("rumble", true))
			pointer = _one_of(data.get("pointer"), ["mouse", "trackpad"], "auto")
			reel_side = _one_of(data.get("reel_side"), ["left", "right"], "auto")
			pointer_seen = _one_of(data.get("pointer_seen"), ["mouse", "trackpad"], "")
	_apply()
	glyphs_changed.emit()


static func _one_of(value: Variant, of: Array, other: String) -> String:
	return str(value) if str(value) in of else other


func save_controls() -> void:
	SafeFile.write(CONTROLS_PATH, JSON.stringify({"bindings": bindings, "swap_sticks": swap_sticks, "button_style": button_style, "hold_to_play": hold_to_play, "aim_assist": aim_assist, "rumble": rumble, "pointer": pointer, "reel_side": reel_side, "pointer_seen": pointer_seen}, "\t"))


## Gives `action` this one controller input or key ("pad" or "key"), in place
## of what it had, and saves it. One that another action of the same kind (the
## two fingers, or the menus' actions) already uses is swapped: that action
## gets what this one had, so no button does two things at once.
func remap(action: String, device: String, input: Variant) -> void:
	var had: Array = (bindings[action][device] as Array).filter(func(i): return not _same_input(i, input))
	for other in ACTIONS:
		if other == action or str(other).begins_with("finger_") != action.begins_with("finger_"):
			continue
		var theirs: Array = bindings[other][device]
		var left := theirs.filter(func(i): return not _same_input(i, input))
		if left.size() < theirs.size():
			bindings[other][device] = left if not left.is_empty() else had.duplicate(true)
	bindings[action][device] = [input]
	_apply()
	save_controls()
	glyphs_changed.emit()


## The same button, trigger or key (a saved file's numbers come back as floats).
static func _same_input(a: Variant, b: Variant) -> bool:
	if a is Array and b is Array:
		return str(a[0]) == str(b[0]) and int(a[1]) == int(b[1])
	return not (a is Array) and not (b is Array) and int(a) == int(b)


## "auto" or one of ButtonGlyph.STYLES (Settings › Controls › Button style).
func set_button_style(chosen: String) -> void:
	button_style = chosen if chosen in ButtonGlyph.STYLES else "auto"
	save_controls()
	glyphs_changed.emit()


## Settings › Hold to play (issue #541).
func set_hold_to_play(on: bool) -> void:
	hold_to_play = on
	save_controls()


func set_aim_assist(on: bool) -> void:
	aim_assist = on
	save_controls()


func set_rumble(on: bool) -> void:
	rumble = on
	save_controls()


## Shakes the controller in use for `id` (data/rumble.json: "bite", "snap",
## "catch"). Nothing for touch, a mouse or keys, or with Rumble off. A new one
## takes over from the one still playing.
func buzz(id: String) -> void:
	if not rumble or kind != "pad" or Rumble.pulses(id).is_empty():
		return
	buzzed.append(id)
	_pulses = Rumble.pulses(id).duplicate()
	_pulse_left = 0.0


func _play_pulses(delta: float) -> void:
	if _pulses.is_empty():
		return
	_pulse_left -= delta
	if _pulse_left <= 0.0:
		var pulse: Dictionary = _pulses.pop_front()
		_pulse_left = float(pulse.get("seconds", 0.1))
		Rumble.start(_last_device, pulse)


## Whether face button `b` (JOY_BUTTON_A … Y) is held on any controller, or
## its key on the keyboard.
func face_down(b: int) -> bool:
	if fake.has("face%d" % b):
		return fake["face%d" % b]
	for device in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(device, b):
			return true
	return FACE_KEYS.has(b) and Input.is_physical_key_pressed(FACE_KEYS[b])


## Keys for the buttons a game plays on (#592): Q and E for L1 and R1, and
## Space as well as K for A; the other face buttons are FACE_KEYS (L, J, I).
const BUTTON_KEYS := {JOY_BUTTON_LEFT_SHOULDER: [KEY_Q], JOY_BUTTON_RIGHT_SHOULDER: [KEY_E], JOY_BUTTON_A: [KEY_K, KEY_SPACE]}


## Whether a game's own button is down (#592), on any controller or its key.
func button_down(b: int) -> bool:
	if fake.has("button%d" % b):
		return fake["button%d" % b]
	for device in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(device, b):
			return true
	for key in BUTTON_KEYS.get(b, []):
		if Input.is_physical_key_pressed(key):
			return true
	return FACE_KEYS.has(b) and Input.is_physical_key_pressed(FACE_KEYS[b])


## The key for the left (1) or right (2) side of a two-sided game (#1059): Q
## and E, as everywhere L1 and R1 are, until the player sets that finger's key
## themselves (KEY_NONE then).
func side_key(n: int) -> int:
	var action := "finger_%d" % n
	var mine: Array = bindings[action].key
	if mine.size() != 1 or not _same_input(mine[0], DEFAULTS[action].key[0]):
		return KEY_NONE
	var key := KEY_Q if n == 1 else KEY_E
	for other in ["finger_1", "finger_2"]:
		if (bindings[other].key as Array).any(func(k): return _same_input(k, key)):
			return KEY_NONE   # the player gave it to the other side
	return key


## Whether side `n` of a two-sided game is pressed: that finger's own buttons
## and keys, and Q or E.
func side_down(n: int) -> bool:
	var key := side_key(n)
	return finger_down(n) or (key != KEY_NONE and Input.is_physical_key_pressed(key))


## True while a fight reads the face buttons as notes (or B as one of its
## own buttons, #600), so B isn't Back.
func _face_fight() -> bool:
	for stage in get_tree().get_nodes_in_group("fight_stage"):
		var st := stage as FightStage
		if st.playing_now() and st.mode != null and (st.mode.face_buttons() or st.mode.pad_buttons().has(JOY_BUTTON_B)):
			return true
	return false


func set_swap_sticks(on: bool) -> void:
	swap_sticks = on
	save_controls()
	glyphs_changed.emit()   # the sticks' glyphs in text swap too (ButtonText, #539)


## Back to the defaults (and forgets the player's file).
func reset_controls() -> void:
	var keep := hold_to_play   # an accessibility setting, not a control: Reset keeps it
	if FileAccess.file_exists(CONTROLS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CONTROLS_PATH))
	load_controls()
	if keep:
		set_hold_to_play(true)


## The next controller input ("pad") or key ("key") goes to `done` instead of
## the game (as ["button", n], ["axis", n] or a keycode). cancel_capture() stops.
func capture(device: String, done: Callable) -> void:
	_capture_device = device
	_capture = done


func cancel_capture() -> void:
	_capture = Callable()


func capturing() -> bool:
	return _capture.is_valid()


func _captured(event: InputEvent) -> bool:
	var got: Variant = null
	if _capture_device == "pad":
		if event is InputEventJoypadButton and event.pressed:
			got = ["button", event.button_index]
		elif event is InputEventJoypadMotion and event.axis in AXIS_NAMES and event.axis_value > 0.6:
			got = ["axis", event.axis]
	elif event is InputEventKey and event.pressed and not event.echo:
		got = int(event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode)
	if got == null:
		return false
	var done := _capture
	_capture = Callable()
	done.call(got)
	return true


## How an action's inputs read: "A / L1 / L2", "Space".
func names(action: String, device: String) -> String:
	var out: Array[String] = []
	for input in bindings.get(action, {}).get(device, []):
		out.append(input_name(input))
	return " / ".join(out)


static func input_name(input: Variant) -> String:
	if input is Array:
		if str(input[0]) == "axis":
			return AXIS_NAMES.get(int(input[1]), "Axis %d" % int(input[1]))
		return PAD_NAMES.get(int(input[1]), "Button %d" % int(input[1]))
	return OS.get_keycode_string(int(input))


## Puts the bindings into Godot's InputMap: each action's controller buttons,
## triggers and keys are replaced by these (anything else stays).
## A binding made with .new() names device 0, and an action then only answers
## the first controller (issue #560; Deovandski: in the browser on Windows, the
## controller "was detected … but the A was not working at all": it was
## controller 1). -1 is every device, as Godot's own ui_ bindings are.
const ALL_DEVICES := -1


func _apply() -> void:
	for action in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.5)
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion or e is InputEventKey:
				InputMap.action_erase_event(action, e)
		for input in bindings[action].pad:
			if str(input[0]) == "axis":
				var m := InputEventJoypadMotion.new()
				m.device = ALL_DEVICES
				m.axis = int(input[1])
				m.axis_value = 1.0
				InputMap.action_add_event(action, m)
			else:
				var b := InputEventJoypadButton.new()
				b.device = ALL_DEVICES
				b.button_index = int(input[1])
				InputMap.action_add_event(action, b)
		for key in bindings[action].key:
			var k := InputEventKey.new()
			k.device = ALL_DEVICES
			k.physical_keycode = int(key)
			InputMap.action_add_event(action, k)


# --- Menus --------------------------------------------------------------------

func _is_menu_move(event: InputEvent) -> bool:
	for action in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_accept", "ui_focus_next"]:
		if event.is_action_pressed(action):
			return true
	return false


## The four ways the d-pad (or the stick, or the arrow keys) moves the focus.
const DIRECTIONS := {"ui_left": SIDE_LEFT, "ui_right": SIDE_RIGHT, "ui_up": SIDE_TOP, "ui_down": SIDE_BOTTOM}


## Points `from`'s neighbour on that side at the control a player would expect
## (issue #556; Deovandski: right from Achievements "needs to go to the button
## to the right of it", and down to Play): first the nearest one in line with
## it (the same row for left and right, the same column for up and down), else
## the nearest that way, the sideways distance counting less. With nothing that
## way, its own path: the focus stays put. A neighbour a screen set itself (its
## meta "own_neighbours") is left alone.
## In a list, up from the first row goes to the last and down from the last to
## the first, on a fresh press only (`held`: a held direction stops at the end).
func aim(from: Control, dir: String, held := false) -> void:
	if from == null or from.has_meta("own_neighbours"):
		return
	var side: int = DIRECTIONS[dir]
	var to := neighbour(from, side)
	if to == null and not held:
		to = _wrap(from, side)
	# Back from a list's explanation to the row it's about (ListPair).
	if to != null and to.is_in_group(ListPair.PICKED) and not from.is_in_group(ListPair.PICKED):
		to = ListPair.picked_beside(to)
	from.set_focus_neighbor(side, from.get_path_to(to) if to != null else NodePath("."))


## The control `from` should move to on `side`, or null.
func neighbour(from: Control, side: int) -> Control:
	var here := from.get_global_rect()
	var best: Control = null
	var best_score := INF
	for c in _reachable(_scope()):
		if c == from:
			continue
		var r := c.get_global_rect()
		var major := 0.0   # the gap along the way we're going
		var minor := 0.0   # how far off to the side
		var overlap := 0.0 # how much the two share across that way
		match side:
			SIDE_RIGHT:
				if r.get_center().x <= here.get_center().x + 0.5 or r.end.x <= here.end.x:
					continue
				major = maxf(0.0, r.position.x - here.end.x)
				minor = absf(r.get_center().y - here.get_center().y)
				overlap = minf(r.end.y, here.end.y) - maxf(r.position.y, here.position.y)
			SIDE_LEFT:
				if r.get_center().x >= here.get_center().x - 0.5 or r.position.x >= here.position.x:
					continue
				major = maxf(0.0, here.position.x - r.end.x)
				minor = absf(r.get_center().y - here.get_center().y)
				overlap = minf(r.end.y, here.end.y) - maxf(r.position.y, here.position.y)
			SIDE_BOTTOM:
				if r.get_center().y <= here.get_center().y + 0.5 or r.end.y <= here.end.y:
					continue
				major = maxf(0.0, r.position.y - here.end.y)
				minor = absf(r.get_center().x - here.get_center().x)
				overlap = minf(r.end.x, here.end.x) - maxf(r.position.x, here.position.x)
			SIDE_TOP:
				if r.get_center().y >= here.get_center().y - 0.5 or r.position.y >= here.position.y:
					continue
				major = maxf(0.0, here.position.y - r.end.y)
				minor = absf(r.get_center().x - here.get_center().x)
				overlap = minf(r.end.x, here.end.x) - maxf(r.position.x, here.position.x)
		# In line first (a huge head start), then nearest: the gap along the way
		# counts 13 times the sideways one, as Android's focus finder weighs them.
		var score := 13.0 * major * major + minor * minor
		if overlap <= 0.0:
			score += 1.0e9
		if score < best_score:
			best_score = score
			best = c
	return best


## The other end of the list `from` is in, for up and down, or null.
func _wrap(from: Control, side: int) -> Control:
	if side != SIDE_TOP and side != SIDE_BOTTOM:
		return null
	var list: Node = from.get_parent()
	while list != null and not list is ScrollContainer:
		list = list.get_parent()
	if list == null:
		return null
	var here := from.get_global_rect().get_center()
	var best: Control = null
	var best_score := INF
	for c in _reachable(list):
		if c == from or c is ScrollBar:
			continue
		var at := c.get_global_rect().get_center()
		var along := at.y if side == SIDE_BOTTOM else -at.y   # the far end first
		var score := along * 100.0 + absf(at.x - here.x)
		if score < best_score:
			best_score = score
			best = c
	return best


## Where focus may go: the newest open panel or card, else the screen.
func _scope() -> Node:
	var top := TopPanel.find(get_tree())
	return top if top != null else get_tree().current_scene


var _covered: Array[WeakRef] = []   # what had the focus under each open panel


## Keeps the focus out of what an open panel or card covers: it's let go when
## one opens over it (A pressed the buttons behind a road event), and given back
## when that closes.
func _keep_in_panel() -> void:
	var owner := _focus_owner()
	if owner != null:
		if TopPanel.covers(owner):
			_covered.append(weakref(owner))
			owner.release_focus()
		elif not _covered.is_empty() and not TopPanel.holds(owner):
			_covered.clear()
		return
	while not _covered.is_empty():
		var c := _covered.back().get_ref() as Control
		if c != null and c.is_inside_tree() and TopPanel.covers(c):
			return
		_covered.pop_back()
		if c != null and c.is_inside_tree() and c.is_visible_in_tree() and c.focus_mode != Control.FOCUS_NONE:
			c.grab_focus()
			return


## Every control under `node` a controller can focus now.
func _reachable(node: Node, into: Array[Control] = []) -> Array[Control]:
	if node == null:
		return into
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return into
	if node is Control:
		var c := node as Control
		if _can_take_focus(c) and c.focus_mode != Control.FOCUS_NONE and not (c is BaseButton and (c as BaseButton).disabled):
			into.append(c)
	for child in node.get_children():
		_reachable(child, into)
	return into


func _focus_owner() -> Control:
	return get_viewport().gui_get_focus_owner()


## True while a fight box is being played: the sticks and buttons are its
## fingers (unless the screen's menus are open over it, in_menu()).
func _fighting() -> bool:
	return fight_running() and not in_menu()


func fight_running() -> bool:
	if get_tree().paused:
		return false   # Settings is over it (open_settings())
	for stage in get_tree().get_nodes_in_group("fight_stage"):
		if (stage as FightStage).playing_now():
			return true
	return false


## True while the buttons are only the fight box's: a fight runs (or its card
## waits), nothing is open over it, and it isn't over (`held`).
func _box_has_buttons() -> bool:
	if not uses_buttons() or not _fighting() or TopPanel.find(get_tree()) != null:
		return false
	for stage in get_tree().get_nodes_in_group("fight_stage"):
		if (stage as FightStage).playing_now() and (stage as FightStage).held:
			return false
	return true


## The screen's menus are open over a fight: the fingers rest, and the d-pad,
## A and B work the menus.
func in_menu() -> bool:
	if menu_open and _focus_owner() == null:
		menu_open = false
	return menu_open


## A screen that sets `menus_in_fight = true` (Debug › Fish games and the other
## test screens, issue #558; Deovandski: "I can't select the drop-down for game
## selection at all on steam deck. It's like the game only allows interaction
## with the fight box itself") has its menus a button away during a fight:
## View (or Tab) opens them, and View, B (or Esc) or a stick goes back to the
## box. Returns true when it used `event`.
func _fight_menu(event: InputEvent) -> bool:
	if not uses_buttons() or not fight_running():
		return false
	var scene := get_tree().current_scene
	if scene == null or scene.get("menus_in_fight") != true:
		return false
	var toggle: bool = (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK) \
		or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_TAB)
	if not in_menu():
		if toggle:
			_allow_focus(scene, true)
			menu_open = _first_into_menu(scene)
			return true
		return false
	var leave: bool = toggle or (event.is_action_pressed("ui_cancel") and not event.is_echo())
	if event is InputEventJoypadMotion and absf(event.axis_value) > 0.6 and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
		leave = true
	if leave:
		close_menu()
		return true
	return false


## Focuses the first thing on the screen outside the fight box.
func _first_into_menu(scene: Node) -> bool:
	var c := menu_target()
	if c == null:
		return false
	c.grab_focus()
	return true


## What View focuses on a `menus_in_fight` screen during a fight (the first
## control outside the fight box that isn't the way out), or null on any other
## screen.
func menu_target() -> Control:
	var scene := get_tree().current_scene
	if scene == null or scene.get("menus_in_fight") != true:
		return null
	var out: Control = null
	for c in _reachable(scene):
		var inside := false
		for stage in get_tree().get_nodes_in_group("fight_stage"):
			if (stage as Node).is_ancestor_of(c):
				inside = true
		if inside:
			continue
		if not c.is_in_group("back_button"):
			return c
		if out == null:
			out = c
	return out


## Back to the fight box.
func close_menu() -> void:
	menu_open = false
	var owner := _focus_owner()
	if owner != null:
		owner.release_focus()


## Focuses where the player should start: the button they were on when this
## screen was last in use (it may have built itself again since), else what the
## newest open panel or card (TopPanel), else the screen, names with
## pad_first(), else its first button that doesn't leave.
## Returns true if something took focus.
func focus_first() -> bool:
	var scope := _scope()
	if scope == null:
		return false
	var first := _where_it_was(scope)
	if first == null and scope.has_method("pad_first"):
		first = scope.pad_first()
	if first == null:
		first = _first_focusable(scope)
	if first == null:
		return false
	_allow_focus(get_tree().root, true)
	first.grab_focus()
	return true


## The first thing under `node` to focus: a button that doesn't leave the
## screen, else something that only explains itself (the date, the purse), else
## the way out.
func _first_focusable(node: Node) -> Control:
	var other: Control = null
	var leave: Control = null
	var all := _focusables(node)
	for c in all:
		if c.has_meta(START):
			return c
	for c in all:
		if leaves(c):
			leave = c if leave == null else leave
		elif c is BaseButton or c is Range or c.has_meta(HANDLES):
			return c
		elif other == null:
			other = c
	return other if other != null else leave


## The first button under `node`, or null (a list's row goes on to it).
func first_in(node: Node) -> Control:
	for c in _focusables(node):
		if c is BaseButton or c is Range:
			_allow_focus(get_tree().root, true)
			return c
	return null


## Every control under `node` that a controller may focus, in the tree's order,
## whether or not it can yet (_allow_focus()).
func _focusables(node: Node) -> Array[Control]:
	return _all_controls(node).filter(func(c: Control) -> bool:
		return _can_take_focus(c) and not (c is ScrollBar) and not (c is BaseButton and (c as BaseButton).disabled))


## True for a screen's Back button and a panel's X.
static func leaves(c: Control) -> bool:
	return c.is_in_group("back_button") or c.is_in_group("close_button")


## Frames a new screen gets to lay itself out before the focus lands on it, and
## how long until the next look when there was nothing to focus.
const SETTLE := 2
const LOOK_AGAIN := 15
## How near the button that was focused another one must be to stand in for it
## when it's gone (a row of a list that was sold).
const NEARBY := 26.0

## The mark of the control a screen starts on.
const START := "pad_start"
## A card that comes up by itself (a road event, a landed fish) doesn't hear A
## for this long, so a press meant for the fight never answers it.
const CARD_GUARD := 0.3

var _look := SETTLE
const HOLD_BACK := 0.6           # seconds B is held to skip a story
var _held_back := 0.0
var _guard := 0.0
var _guarded := 0   # the card the guard was for
var _in_view := ""   # the focused control and its lists' sizes, last scrolled to
var _was := {}   # the control last focused: {"scope", "node", "what", "rect"}


## Every frame with a controller in use: a screen or panel that just opened
## gets its focus, and one that built itself again gets it back.
func _arrive() -> void:
	var owner := _focus_owner()
	var scope := _scope()
	var card := scope.get_instance_id() if scope != null and scope.is_in_group(TopPanel.KEEPS) else 0
	if card != _guarded:
		_guarded = card
		_guard = CARD_GUARD if card != 0 else 0.0
	if owner != null:
		if scope != null and (owner == scope or scope.is_ancestor_of(owner)):
			_remember(scope, owner)
			_keep_in_view(owner)
		_look = SETTLE
		return
	if scope == null or _waits(scope):
		_look = SETTLE
		return
	_look -= 1
	if _look <= 0:
		_look = SETTLE if focus_first() else LOOK_AGAIN


## Puts the focus on `c` (a screen that changed what it shows), for a
## controller or the keyboard only.
func go_to(c: Control) -> void:
	if c == null or not uses_buttons() or not c.is_visible_in_tree():
		return
	_allow_focus(c, true)
	c.grab_focus()


func _waits(scope: Node) -> bool:
	return scope != null and scope.has_method("pad_waits") and scope.pad_waits()


## Scrolls the lists around `c` so all of it shows, when it takes the focus and
## when a list around it changes size (the button strip taking its line).
func _keep_in_view(c: Control) -> void:
	var now := str(c.get_instance_id())
	var lists: Array[ScrollContainer] = []
	var n := c.get_parent()
	while n != null:
		if n is ScrollContainer:
			lists.append(n)
			now += "|%s|%s" % [(n as ScrollContainer).size, (n as ScrollContainer).get_v_scroll_bar().max_value]
		n = n.get_parent()
	if now == _in_view:
		return
	_in_view = now
	if not c.has_meta(HANDLES):   # a whole backpack is taller than its list may be
		for list in lists:
			list.ensure_control_visible(c)


func _remember(scope: Node, c: Control) -> void:
	_was = {"scope": scope.get_instance_id(), "node": c.get_instance_id(), "what": _what(c), "rect": c.get_global_rect()}


## What tells a control from the others when its screen is built again.
static func _what(c: Control) -> String:
	return "%s|%s|%s|%s" % [c.get_class(), c.get("text"), c.tooltip_text, c.get_meta("pad_id", "")]


## The control that had the focus here, or the one now in its place: the same
## words nearest to it, else its nearest neighbour (never the way out).
func _where_it_was(scope: Node) -> Control:
	if int(_was.get("scope", 0)) != scope.get_instance_id():
		return null
	var at: Vector2 = (_was.rect as Rect2).get_center()
	var same: Control = null
	var near: Control = null
	for c in _focusables(scope):
		if c.get_instance_id() == int(_was.node):
			return c
		var gap := c.get_global_rect().get_center().distance_to(at)
		if _what(c) == str(_was.what):
			if same == null or gap < same.get_global_rect().get_center().distance_to(at):
				same = c
		elif gap <= NEARBY and not leaves(c) and (near == null or gap < near.get_global_rect().get_center().distance_to(at)):
			near = c
	return same if same != null else near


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


## Lets `c` take a controller's focus (or not), if it's the kind that should.
func _set_focusable(c: Control, on: bool) -> void:
	if not (c is BaseButton or c is Range or c.has_meta(PAD_FOCUS)) or c is ProgressBar or c.has_meta(NO_FOCUS):
		return
	# Anything short of FOCUS_ALL (FOCUS_NONE, or a label's accessibility-only
	# focus) can't take a controller's focus: switch it, and put it back after.
	if on:
		if c.focus_mode != Control.FOCUS_ALL and c.focus_mode != Control.FOCUS_CLICK:
			c.set_meta("pad_focus_was", c.focus_mode)
			c.focus_mode = Control.FOCUS_ALL
	elif c.has_meta("pad_focus_was"):
		c.focus_mode = int(c.get_meta("pad_focus_was"))
		c.remove_meta("pad_focus_was")


## Buttons made while a controller is in use can take focus too. The node is
## held weakly: one freed before the deferred call is skipped quietly (a lambda
## holding it logged "Lambda capture ... was freed", #636).
func _on_node_added(node: Node) -> void:
	if uses_buttons() and node is Control:
		var ref: WeakRef = weakref(node)
		(func():
			var c: Control = ref.get_ref() as Control
			if c != null:
				_set_focusable(c, true)).call_deferred()
