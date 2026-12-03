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

## What keeps STOP: things you press, drag or type in themselves.
const INTERACTIVE := ["BaseButton", "LineEdit", "TextEdit", "Range", "ScrollBar", "ItemList", "Tree", "TabBar", "GraphEdit", "SpinBox"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)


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
