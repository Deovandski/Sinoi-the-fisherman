extends Node
## Flick to scroll everywhere (issue #156; Deovandski, 2026-12-03: "I can't
## scroll on the achievements screen with my finger flicking up/down").
## Autoloaded as "TouchScroll".
##
## A ScrollContainer scrolls when a finger drag reaches it. Plain pieces
## inside it that stop the touch (a card's PanelContainer, a ProgressBar, a
## drawn Control, a ColorRect: Control's default is "stop") swallow the
## drag, so the list never moves. Whenever a Control joins the tree inside a
## ScrollContainer and isn't something you press or type in, its mouse
## filter goes from STOP to PASS: it still gets the touch, and the drag
## carries on to the list. Every screen gets this without doing anything.
##
## A finger doesn't hover (issue #325): Godot keeps the last tap's spot as
## where the mouse rests, so whatever is under it on the next screen counts as
## hovered and shows its tooltip (Back on Achievements sits right where the
## home screen's trophy is). When a finger lifts, the resting mouse is moved
## off the screen. A real mouse (and the mouse's own pretend finger, for
## testing on a PC) keeps its hover.

## Where the resting mouse goes when a finger lifts: off the screen.
const NOWHERE := Vector2(-4096, -4096)

## What keeps STOP: things you press, drag or type in themselves.
const INTERACTIVE := ["BaseButton", "LineEdit", "TextEdit", "Range", "ScrollBar", "ItemList", "Tree", "TabBar", "GraphEdit", "SpinBox"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
		lift.call_deferred()


## Moves the resting mouse off the screen: nothing stays hovered after a tap.
## Only when something under the finger shows a hover (a button, a tooltip):
## a tap on the scenery (Sinoi in his boat) sends no extra event (#585).
func lift() -> void:
	if not shows_hover(get_viewport().gui_get_hovered_control()):
		return
	var away := InputEventMouseMotion.new()
	away.position = NOWHERE
	away.global_position = NOWHERE
	Input.parse_input_event(away)


## Would `c`, hovered, show something: a button's hover look or a tooltip?
static func shows_hover(c: Control) -> bool:
	while c != null:
		if c is BaseButton or c.tooltip_text != "":
			return true
		c = c.get_parent() as Control
	return false


func _on_node_added(node: Node) -> void:
	if node is Control:
		passes_touch(node)


## Sets `c` to PASS if it's a plain piece inside a ScrollContainer. Returns
## whether it changed it.
static func passes_touch(c: Control) -> bool:
	if not blocks_scroll(c):
		return false
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	return true


## Would `c` swallow a drag meant for the list it's in?
static func blocks_scroll(c: Control) -> bool:
	if c.mouse_filter != Control.MOUSE_FILTER_STOP or c is ScrollContainer or is_interactive(c):
		return false
	if c.is_inside_tree() and c.get_window() != c.get_tree().root:
		return false   # inside a pop-up menu: Godot's own, leave it alone
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


static func is_interactive(c: Control) -> bool:
	if c is ProgressBar:
		return false   # a Range, but only shows a value
	for cls in INTERACTIVE:
		if c.is_class(cls):
			return true
	return false
