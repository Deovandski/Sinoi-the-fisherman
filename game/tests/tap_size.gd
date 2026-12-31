extends "res://tests/text_fit.gd"
## Every button is big enough for a finger (white paper chapter 16, step 5).
## Opens every screen and its pop-ups at the narrowest phone width, as
## text_fit does, and fails on:
## - SHORT: a button with words less than TapSize.LEAST tall;
## - TIGHT: a small icon button whose presses, neighbours counted, land in
##   less than ICON x ICON;
## - OFF: a button past the top or bottom of the screen, not in a list.
## The Debug test screens keep their packed tool rows (TapSize.OWN_HEIGHT).
##   godot --headless --path game res://tests/tap_size.tscn
## Prints TAP SIZE OK and exits 0, or lists the problems and exits 1.

## A small icon next to another shares the room between them.
const ICON := 18


func _init() -> void:
	title = "TAP SIZE"


func _ready() -> void:
	await _press_beside()
	await _scrolled_away()
	await super._ready()


## A real press three pixels beside a small X presses it; one that's on (or
## nearer) its neighbour is the neighbour's; a turned phone sets the heights.
func _press_beside() -> void:
	var pressed: Array[String] = []
	var page := Control.new()
	page.size = Vector2(180, 320)
	add_child(page)
	for at in [["X", 40, 12], ["?", 55, 12], ["Sell all", 40, 60]]:
		var b := Button.new()
		if str(at[0]).length() > 1:
			b.text = at[0]   # the small ones stay bare: this page has no theme to keep a letter small
		b.add_theme_font_size_override("font_size", 7)
		b.position = Vector2(at[1], 40)
		b.size = Vector2(at[2], 11)
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		if at[0] == "Sell all":
			b.position.y = 80
		b.pressed.connect(func(): pressed.append(str(at[0])))
		page.add_child(b)
	await _frames()
	for at in [Vector2(37, 45), Vector2(46, 37), Vector2(53.8, 45), Vector2(46, 25)]:
		for down in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = down
			e.position = at
			e.global_position = at
			get_viewport().push_input(e, true)
		await get_tree().process_frame
	if pressed != (["X", "X", "?"] as Array[String]):
		_report("en", "a small X", "PRESS", "Button", str(pressed), "wanted X, X, ?")
	var tall: Button = page.get_child(2)
	if tall.size.y < TapSize.LEAST:
		_report("en", "a button with words", "SHORT", "Button", tall.text, str(tall.size))
	page.free()


## A button scrolled out of its list takes no press from a small one below the
## list; while it shows, its presses are its own.
func _scrolled_away() -> void:
	var page := Control.new()
	page.size = Vector2(180, 320)
	add_child(page)
	var list := ScrollContainer.new()
	list.position = Vector2(20, 40)
	list.size = Vector2(80, 40)
	page.add_child(list)
	var rows := Control.new()
	rows.custom_minimum_size = Vector2(60, 200)
	list.add_child(rows)
	var row := Button.new()
	row.position = Vector2(0, 41)   # just past the list's end
	row.size = Vector2(60, 22)
	rows.add_child(row)
	var small := Button.new()
	small.position = Vector2(40, 82)
	small.size = Vector2(12, 11)
	page.add_child(small)
	for b in [row, small]:
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	await _frames()
	var above := Vector2(6, -1.5)   # in the small one's own pixels: between the two
	if not small._has_point(above):
		_report("en", "a button scrolled away", "PRESS", "Button", "", "took the press beside a small one")
	list.scroll_vertical = 24   # its last row now ends at the list's edge
	await _frames()
	if small._has_point(Vector2(6, -4.0)):
		_report("en", "a button in its list", "PRESS", "Button", "", "lost the press on itself")
	page.free()


func _check(code: String, screen: String, root: Node) -> void:
	var view := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	# A screen the test left behind this one has no say in its presses.
	for n in get_tree().get_nodes_in_group(TapSize.GROUP):
		if not root.is_ancestor_of(n):
			n.remove_from_group(TapSize.GROUP)
	var panels := root.find_children("*", "PanelContainer", true, false).filter(func(p): return p.is_visible_in_tree())
	for n in root.find_children("*", "BaseButton", true, false):
		var b := n as BaseButton
		if b.is_visible_in_tree() and not TapSize.keeps_own_height(b) and _off(b, view):
			_report(code, screen, "OFF", b.get_class(), str(b.get("text")) + b.tooltip_text, "%s, screen %d tall" % [b.get_global_rect(), view.size.y])
		if not b.is_visible_in_tree() or TapSize.keeps_own_height(b) or TopPanel.covers(b) or not _seen_rect(b, view).encloses(b.get_global_rect()):
			continue
		var where := "%dx%d at %d,%d in %s" % [b.size.x, b.size.y, b.global_position.x, b.global_position.y, b.get_parent().get_class()]
		var words := str(b.get("text"))
		if TapSize.has_words(b):
			if b.size.y < TapSize.LEAST:
				_report(code, screen, "SHORT", b.get_class(), words, where)
		elif not _half_hidden(b, panels):
			var area := _answers(b)
			if area.x < ICON or area.y < ICON:
				_report(code, screen, "TIGHT", b.get_class(), words + b.tooltip_text, "answers %dx%d, %s" % [area.x, area.y, where])


## Past the top or bottom of the screen, with no list to scroll it back.
static func _off(b: BaseButton, view: Rect2) -> bool:
	var r := b.get_global_rect()
	if r.position.y >= view.position.y - 1.0 and r.end.y <= view.end.y + 1.0:
		return false
	var p := b.get_parent()
	while p != null:
		if p is ScrollContainer:
			return false
		p = p.get_parent()
	return true


## Under the edge of a pop-up (the map's + and -): it answers what shows.
static func _half_hidden(b: BaseButton, panels: Array) -> bool:
	var area := TapSize.area(b.size)
	area.position += b.global_position
	for p in panels:
		if not p.is_ancestor_of(b) and p.is_greater_than(b) and p.get_global_rect().intersects(area):
			return true
	return false


## How wide and tall the area is that answers a press, through its middle.
static func _answers(b: BaseButton) -> Vector2i:
	var out := Vector2i.ZERO
	var mid := b.size / 2.0
	for i in range(-60, 60):
		if b._has_point(mid + Vector2(i + 0.5, 0)):
			out.x += 1
		if b._has_point(mid + Vector2(0, i + 0.5)):
			out.y += 1
	return out
