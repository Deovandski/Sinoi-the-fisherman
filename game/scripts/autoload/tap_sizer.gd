extends Node
## Buttons big enough for a finger, on every screen (TapSize has the rules).
## Autoloaded as "TapSizer". Whenever a button joins the tree it gets the
## least height when it has words, and a plain one its larger tap area
## (TapButton). Turning the phone or resizing the window sets them again.

## The height the button's own code asked for, and the one set here.
const ASKED := "tap_asked"
const RAISED := "tap_raised"
const HEARD := "tap_heard"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	get_viewport().size_changed.connect(_again)


func _on_node_added(node: Node) -> void:
	if not node is BaseButton:
		return
	if node.get_script() == null:
		node.set_script(TapButton)
	node.add_to_group(TapSize.GROUP)
	fit(node)
	# Its words or its own least size changed later: measured again.
	if not node.has_meta(HEARD):   # once, also when it moves to another parent
		node.set_meta(HEARD, true)
		node.minimum_size_changed.connect(fit.bind(node))


func _again() -> void:
	for b in get_tree().get_nodes_in_group(TapSize.GROUP):
		fit(b)
	for c in get_tree().get_nodes_in_group(TapSize.UNDER):
		TapSize.lower(c)


## Raises `b` to the least height, or gives it back its own.
static func fit(b: BaseButton) -> void:
	if b.has_meta("money_row"):
		Money.fit(b)   # sized around its words, never under the least height
		return
	var now := b.custom_minimum_size.y
	if not b.has_meta(RAISED) or not is_equal_approx(now, float(b.get_meta(RAISED))):
		b.set_meta(ASKED, now)
	var want := maxf(float(b.get_meta(ASKED)), _least(b))
	b.set_meta(RAISED, want)
	if not is_equal_approx(now, want):
		b.custom_minimum_size.y = want


static func _least(b: BaseButton) -> float:
	return TapSize.least() if TapSize.has_words(b) and not TapSize.keeps_own_height(b) else 0.0
