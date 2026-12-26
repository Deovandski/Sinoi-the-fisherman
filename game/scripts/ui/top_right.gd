class_name TopRight
extends RefCounted
## The stack at the top right of the screen, right below the header, on every
## screen size (Deovandski, 2026-12-25: "Both desktop and mobile … should have
## the quest … be on the top Right", "if the performance mode is activated,
## have that show up right below the header on the top right and right below
## that it would be the quests", and the warnings "would now be stacked and
## appear below the quests"). From the top: the performance counter while it's
## on (FpsGraph), the quests he tracks (QuestTracker), then the loan sharks'
## card and Forway's, one above the other (side by side where there's no height).
##
##   var taken := TopRight.place(self, top, [_tracker, [_danger, _forway]], 0.0, bottom)
##   func counter_spot(_size: Vector2) -> Vector2: return TopRight.at(self, top, _size)
##
## It's the screen's right in every language: Sinoi and his own cards are at
## the left of the map and of the fishing scene in Arabic too.

const MARGIN := 2.0   # from the screen's edge
const GAP := 2.0      # between two of them


## Puts `cards` one under another from `top` (where `host`'s header ends),
## under the performance counter; an Array among them goes one under another
## too while it ends above `bottom`, else side by side, its first at the edge.
## Hidden cards take no room. `inset` is what a docked panel takes at the
## right. Returns what the stack covers, in `host`'s own pixels (no
## size when there's nothing).
static func place(host: Control, top: float, cards: Array, inset := 0.0, bottom := 0.0) -> Rect2:
	var right := host.size.x - MARGIN - inset
	var counter := counter_size(host)
	var taken := Rect2(right, top, 0, 0)
	var y := top
	if counter != Vector2.ZERO:
		taken = Rect2(at(host, top, counter, inset), counter)
		y = taken.end.y + GAP
	var todo := cards.duplicate()
	while not todo.is_empty():
		var entry: Variant = todo.pop_front()
		if entry is Array and y + _height(entry) <= bottom:
			todo = entry + todo
			continue
		var row: Array = entry if entry is Array else [entry]
		var x := right
		var tall := 0.0
		for c in row:
			var card := c as Control
			if card == null or not card.visible:
				continue
			var want := _want(card)
			if card.size != want:
				card.size = want
			var spot := Vector2(x - want.x, y).round()
			if card.position != spot:
				card.position = spot
			taken = Rect2(spot, want) if taken.size == Vector2.ZERO else taken.merge(Rect2(spot, want))
			x = spot.x - GAP
			tall = maxf(tall, want.y)
		if tall > 0.0:
			y += tall + GAP
	return taken


static func _want(card: Control) -> Vector2:
	var want := card.get_combined_minimum_size().max(card.custom_minimum_size)
	return card.size if want == Vector2.ZERO else want


## How tall these are one under another.
static func _height(cards: Array) -> float:
	var out := 0.0
	for c in cards:
		if c != null and c.visible:
			out += _want(c).y + (GAP if out > 0.0 else 0.0)
	return out


## Where something `size` big goes at the top of the stack.
static func at(host: Control, top: float, size: Vector2, inset := 0.0) -> Vector2:
	return Vector2(host.size.x - MARGIN - inset - size.x, top).round()


## The performance counter's size on `host`'s screen (zero when it's off).
static func counter_size(host: Node) -> Vector2:
	var graph := host.get_node_or_null("/root/FpsGraph") if host.is_inside_tree() else null
	return graph.taken() if graph != null else Vector2.ZERO


## Where the header of the screen on show ends: the row its Back button is on
## (the one on top, when a panel with a Back of its own covers the screen), or
## `otherwise` when it has none.
static func header_bottom(tree: SceneTree, otherwise: float) -> float:
	var out := otherwise
	for b in tree.get_nodes_in_group("back_button"):   # in tree order: the last is on top
		var back := b as Control
		if back == null or not back.is_visible_in_tree() or back.is_queued_for_deletion():
			continue
		var row := back.get_parent() as Container
		var head: Control = row if row != null and not row is ScrollContainer else back
		out = ceilf(head.get_global_rect().end.y) + 1.0
	return out
