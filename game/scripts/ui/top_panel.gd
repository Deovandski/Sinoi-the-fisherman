class_name TopPanel
## What's on top of the screen: a controller and the shoulder buttons stay in
## it, and nothing behind it takes a press. Two groups count:
## - "closes_on_back": a panel that B (or Android's back) closes (BackNav);
## - "keeps_focus": a card that has to be answered, so B doesn't close it (an
##   event on the road, a landed fish).
## The one furthest on in the tree is the newest. The one place that looks,
## for PadInput, Prompts, the tabs, the reels and the float.

const CLOSES := "closes_on_back"
const KEEPS := "keeps_focus"


## The panel or card on top, or null when only the screen shows.
static func find(tree: SceneTree) -> CanvasItem:
	var top: CanvasItem = null
	for group in [CLOSES, KEEPS]:
		for n in tree.get_nodes_in_group(group):
			if n is CanvasItem and not n.is_queued_for_deletion() and (n as CanvasItem).is_visible_in_tree() and (top == null or n.is_greater_than(top)):
				top = n
	return top


## True when something open covers `node` (it isn't part of what's on top).
static func covers(node: Node) -> bool:
	if not node.is_inside_tree():
		return false
	var top := find(node.get_tree())
	return top != null and top != node and not top.is_ancestor_of(node)


## True when `node` is in a panel or card (one that's just closing too).
static func holds(node: Node) -> bool:
	while node != null:
		if node.is_in_group(CLOSES) or node.is_in_group(KEEPS):
			return true
		node = node.get_parent()
	return false
