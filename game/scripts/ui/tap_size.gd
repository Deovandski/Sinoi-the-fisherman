class_name TapSize
extends RefCounted
## How big a button is for a finger (white paper chapter 16, step 5;
## Deovandski, 2026-12-22: "I agree with it all. Go for it"): on an upright
## screen every button with words is at least LEAST game pixels tall (about
## 49 dp on a Pixel 8 Pro; Google asks for 48). A small icon (an X, ‹, +, a
## gear) keeps its look and answers a press in a LEAST x LEAST area around it.
##
## Nothing to do for a new button: the TapSizer autoload gives every one its
## height, and a button without a script of its own its larger area
## (TapButton). A button class of its own says
##
##   func _has_point(point: Vector2) -> bool:
##       return TapSize.has_point(self, point)
##
## A wide window (a computer, the Steam Deck) has little height to spare and
## is played with a mouse or a controller first: its buttons keep their own
## height there, and small ones still answer the larger area.
## `tests/tap_size.tscn` opens every screen and fails on a smaller button.

const LEAST := 22.0
## Every button on the screen, so a small one's larger area never takes a
## press that belongs to its neighbour.
const GROUP := "tap_targets"


## What sits under a screen's top bar (under_bar()).
const UNDER := "under_top_bar"
## How much taller the top bar is on an upright screen: Back was 16.
const BAR_MORE := LEAST - 16.0
## A meta on a control: it and everything in it keep their own heights (the
## Debug test screens' rows of tools over the fight box).
const OWN_HEIGHT := "tap_own_height"


## The least height of a button with words on this screen.
static func least() -> float:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or ScreenFit.landscape(tree.root.get_visible_rect().size):
		return 0.0
	return LEAST


## `c` was laid out (its offsets, from the top) under a 16 px top bar: on an
## upright screen it moves down by what the bar grew, `rows` times when other
## rows between them grew too. Call it once `c`'s offsets are set.
static func under_bar(c: Control, rows := 1) -> void:
	c.set_meta(UNDER, [c.offset_top, c.offset_bottom, rows])
	c.add_to_group(UNDER)
	lower(c)


static func lower(c: Control) -> void:
	var was: Array = c.get_meta(UNDER)
	var more := BAR_MORE * int(was[2]) if least() > 0.0 else 0.0
	c.offset_top = float(was[0]) + more
	if is_zero_approx(c.anchor_bottom):
		c.offset_bottom = float(was[1]) + more


static func keeps_own_height(c: Node) -> bool:
	while c != null:
		if c.has_meta(OWN_HEIGHT):
			return true
		c = c.get_parent()
	return false


## Does `b` say something, rather than show an icon or a single sign?
static func has_words(b: BaseButton) -> bool:
	return b.has_meta("money_row") or (b is Button and (b as Button).text.strip_edges().length() > 1)


## `size` grown around its middle to LEAST each way.
static func area(size: Vector2) -> Rect2:
	var more := (Vector2(LEAST, LEAST) - size).max(Vector2.ZERO) / 2.0
	return Rect2(-more, size + more * 2.0)


## Does a press at `point` (in `b`'s own coordinates) belong to `b`? On it,
## always; in the larger area around a small one, unless another button is
## there or nearer. Only what shows of the other one counts: one scrolled out
## of its list takes no press.
static func has_point(b: Control, point: Vector2) -> bool:
	if Rect2(Vector2.ZERO, b.size).has_point(point):
		return true
	if not area(b.size).has_point(point) or not b.is_inside_tree():
		return false
	var at := b.get_global_transform() * point
	var mine := _away(b.get_global_rect(), at)
	for n in b.get_tree().get_nodes_in_group(GROUP):
		var other := n as Control
		if other == b or not other.is_visible_in_tree() or TopPanel.covers(other):
			continue
		if _away(other.get_global_rect(), at) >= mine:
			continue
		var shows := _shows(other)
		if shows.has_area() and _away(shows, at) < mine and not _behind(other, b, at):
			return false
	return true


## Is `other` behind the panel or card `b` is on, where `at` is (the map's
## + and - under a place's pop-up)?
static func _behind(other: Control, b: Control, at: Vector2) -> bool:
	if other.is_greater_than(b):
		return false
	var p := b.get_parent()
	while p != null and not p.is_ancestor_of(other):
		if (p is PanelContainer or p is Panel) and (p as Control).get_global_rect().has_point(at):
			return true
		p = p.get_parent()
	return false


## What shows of `c` on the screen: a list, or anything else that clips, cuts
## off the rest.
static func _shows(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p != null:
		if p is Control and (p as Control).clip_contents:
			r = r.intersection((p as Control).get_global_rect())
		p = p.get_parent()
	return r


## How far `at` (on the screen) is from `r`: 0 when it's on it.
static func _away(r: Rect2, at: Vector2) -> float:
	return at.distance_to(at.clamp(r.position, r.end))
