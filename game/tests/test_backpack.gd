extends SceneTree
## Headless tests for the backpack (issue #44): shapes, turning, fitting,
## saving, and packing by touch in the view. Run from the repo root:
##   godot --headless --path game -s res://tests/test_backpack.gd
## Exits with code 1 on failure.

var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_shapes()
	_test_fitting()
	_test_save()
	await _test_view()
	await _test_drop_guess()
	_test_bags()
	await _test_tabs()
	await _test_pad()
	if _failures == 0:
		print("All backpack tests passed.")
	quit(1 if _failures > 0 else 0)


func _test_shapes() -> void:
	var l := Backpack.parse(["XX", "X."])
	_check(l == [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)], "a shape reads from rows of X")
	var once := Backpack.turned(l, 1)
	_check(once == [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)], "turning clockwise moves the cells")
	_check(Backpack.turned(l, 4) == Backpack.turned(l, 0), "four turns come back to the start")
	var long := Backpack.parse(["XXXX", "XXX."])
	_check(Backpack.box(long) == Vector2i(4, 2) and Backpack.box(Backpack.turned(long, 1)) == Vector2i(2, 4), "a turned piece's box swaps width and height")
	for f in FishCatalog.entries():
		var cells := Backpack.shape_of(str(f.id))
		var b := Backpack.box(cells)
		_check(not cells.is_empty() and b.x <= 9 and b.y <= 9, "%s has a shape that fits a 9 x 9 backpack" % f.id)
		_check(_connected(cells), "%s's shape is one piece" % f.id)
	_check(Backpack.shape_of("magatum").size() > Backpack.shape_of("karkoi").size(), "a tuna takes more room than a carp")


func _connected(cells: Array[Vector2i]) -> bool:
	var left := cells.duplicate()
	var queue: Array[Vector2i] = [left.pop_front()]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if left.has(n):
				left.erase(n)
				queue.append(n)
	return left.is_empty()


func _test_fitting() -> void:
	var bag := Backpack.new(Vector2i(9, 9))
	var tuna := bag.add_to_hand("magatum")
	_check(not bag.in_grid(tuna) and bag.hand().size() == 1, "a new fish waits in the hand")
	_check(bag.place(tuna, Vector2i(0, 0)) and bag.in_grid(tuna), "it goes into the grid where it fits")
	_check(bag.used_cells() == 7 and bag.free_cells() == 74, "it takes its 7 cells")
	var carp := bag.add_to_hand("karkoi")
	_check(not bag.fits(carp, Vector2i(2, 0)), "no two pieces on the same cell")
	_check(bag.fits(carp, Vector2i(3, 1)), "but the tuna's empty corner can take part of a carp")
	_check(not bag.fits(carp, Vector2i(8, 0)) and not bag.fits(carp, Vector2i(-1, 0)), "nothing sticks out of the grid")
	_check(bag.place(carp, Vector2i(4, 0)), "a carp beside the tuna")
	_check(bag.piece_at(Vector2i(5, 1)) == carp and bag.piece_at(Vector2i(8, 8)).is_empty(), "which piece is on a cell")
	# Turning: free in the hand, only where it fits in the grid.
	var held := bag.add_to_hand("magatum")
	_check(bag.rotate(held) and int(held.rot) == 1, "a piece in the hand turns freely")
	var blocker := bag.add_to_hand("karkoi")
	bag.place(blocker, Vector2i(0, 2))
	_check(not bag.rotate(tuna) and int(tuna.rot) == 0, "a piece in the grid can't turn into another one")
	bag.remove(blocker)
	var alone := Backpack.new(Vector2i(9, 9))
	var spin := alone.add_to_hand("magatum")
	alone.place(spin, Vector2i(0, 0))
	_check(alone.rotate(spin) and int(spin.rot) == 1, "a piece with room around it turns in place")
	# Lifting and throwing back.
	bag.lift(carp)
	_check(not bag.in_grid(carp) and bag.used_cells() == 7, "lifting a piece frees its cells")
	bag.remove(carp)
	_check(not bag.pieces.has(carp), "throwing a fish back removes it")
	# Packing a 9 x 9 full of carp: 16 of them, no overlaps.
	var full := Backpack.new(Vector2i(9, 9))
	var n := 0
	while true:
		var p := full.add_to_hand("karkoi")
		var at := full.first_fit(p)
		if at.x < 0:
			full.remove(p)
			break
		full.place(p, at)
		n += 1
	_check(n == 16 and full.used_cells() == 64, "16 carp pack into a 9 x 9 (got %d)" % n)


func _test_save() -> void:
	var bag := Backpack.new(Vector2i(9, 9))
	var a := bag.add_to_hand("magatum", 1)
	bag.place(a, Vector2i(7, 0))
	bag.add_to_hand("karkoi")
	var back := Backpack.from_dict(bag.to_dict())
	_check(back.size == Vector2i(9, 9) and back.placed().size() == 1 and back.hand().size() == 1, "the backpack survives a save")
	_check(int(back.placed()[0].rot) == 1 and back.placed()[0].cell == Vector2i(7, 0), "with each piece where it was, turned the same way")
	var data := bag.to_dict()
	data["size"] = [5, 5]
	var small := Backpack.from_dict(data)
	_check(small.size == Vector2i(5, 5) and small.placed().is_empty() and small.hand().size() == 2, "in a smaller backpack, what no longer fits goes to the hand")
	var junk := Backpack.from_dict({"size": "big", "pieces": [{"item": "not-a-fish"}, 3]})
	_check(junk.size == Vector2i(9, 9) and junk.pieces.is_empty(), "a broken save gives an empty backpack")


func _mouse(view: BackpackView, at: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = at
	view._gui_input(e)


func _motion(view: BackpackView, at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	view._gui_input(e)


## Drags from `from` to `to` in steps, like a finger.
func _drag(view: BackpackView, from: Vector2, to: Vector2) -> void:
	_mouse(view, from, true)
	for i in range(1, 9):
		_motion(view, from.lerp(to, i / 8.0))
	_mouse(view, to, false)


func _test_view() -> void:
	var view := BackpackView.new()
	view.size = Vector2(180, 240)
	root.add_child(view)
	view.bag = Backpack.new(Vector2i(9, 9))
	_check(view.cell_px() == 16 and view.grid_rect().size == Vector2(144, 144), "a 9 x 9 backpack is 144 px across (16 px cells)")
	var carp := view.bag.add_to_hand("karkoi")
	var start := view.piece_origin(carp) + Vector2(8, 8)
	# Drag it so its box lands on cell (2, 3): the piece floats LIFT above the finger.
	var target := view.grid_rect().position + Vector2(2, 3) * 16 + Vector2(8, 8) - BackpackView.LIFT
	_drag(view, start, target)
	_check(view.bag.in_grid(carp) and carp.cell == Vector2i(2, 3), "dragging a fish from the hand packs it where it floats (got %s)" % str(carp.cell))
	# A drop where it doesn't fit puts it back.
	var tuna := view.bag.add_to_hand("magatum")
	var refused := [""]
	view.refused.connect(func(r: String) -> void: refused[0] = r)
	var on_carp := view.grid_rect().position + Vector2(2, 3) * 16 + Vector2(8, 8) - BackpackView.LIFT
	_slow_drag(view, view.piece_origin(tuna) + Vector2(8, 8), on_carp)
	_check(not view.bag.in_grid(tuna) and refused[0] != "", "a drop right on another fish, with no room near, is refused and it stays in the hand")
	# Moving a packed fish, and a bad move puts it back where it was.
	var carp_at := view.piece_origin(carp) + Vector2(8, 8)
	# Picked up, it floats LIFT above the finger: the finger moves down that much.
	_drag(view, carp_at, carp_at + Vector2(16 * 4, 0) - BackpackView.LIFT)
	_check(carp.cell == Vector2i(6, 3), "a packed fish moves cell by cell (got %s)" % str(carp.cell))
	_slow_drag(view, view.piece_origin(carp) + Vector2(8, 8), view.piece_origin(carp) + Vector2(16 * 5 + 8, 8) - BackpackView.LIFT)
	_check(carp.cell == Vector2i(6, 3), "dragged well off the edge (and held there), it goes back where it was")
	# Tap to select; turn and throw back act on it.
	var tap_at := view.piece_origin(carp) + Vector2(8, 8)
	_mouse(view, tap_at, true)
	_mouse(view, tap_at, false)
	_check(view.selected == carp, "tapping a fish selects it")
	view.throw_back()
	_check(not view.bag.pieces.has(carp) and view.selected.is_empty(), "throw back removes the selected fish")
	view.turn()
	_check(int(tuna.rot) == 1, "with nothing selected, turn turns the fish in the hand")
	# A second finger turns the piece while it's dragged.
	var from := view.piece_origin(tuna) + Vector2(8, 8)
	_mouse(view, from, true)
	_motion(view, from + Vector2(0, -30))
	var second := InputEventScreenTouch.new()
	second.index = 1
	second.pressed = true
	view._input(second)
	_check(int(tuna.rot) == 2, "a second finger's tap turns the dragged fish")
	_mouse(view, from + Vector2(0, -30), false)
	view.queue_free()
	await process_frame


## A slow drag: the finger rests at `to` long enough that the last green spot
## is forgotten.
func _slow_drag(view: BackpackView, from: Vector2, to: Vector2) -> void:
	_mouse(view, from, true)
	for i in range(1, 9):
		_motion(view, from.lerp(to, i / 8.0))
	view._hover_ms -= 10000
	_mouse(view, to, false)


## Where to put the finger so a piece grabbed `grab` px from its top-left
## floats with its top-left at `cell` (fractions allowed).
func _finger_for(view: BackpackView, cell: Vector2, grab: Vector2) -> Vector2:
	return view.grid_rect().position + cell * view.cell_px() + grab - BackpackView.LIFT


## Quick drops near edges and corners land where the player meant (issue #190).
func _test_drop_guess() -> void:
	var view := BackpackView.new()
	view.size = Vector2(180, 240)
	root.add_child(view)
	view.bag = Backpack.new(Vector2i(6, 4))
	var grab := Vector2(8, 8)
	# Let go a little past the top-left corner: it snaps into the corner.
	var a := view.bag.add_to_hand("karkoi")
	_slow_drag(view, view.piece_origin(a) + grab, _finger_for(view, Vector2(-0.45, -0.4), grab))
	_check(a.cell == Vector2i(0, 0), "a drop just past the top-left corner snaps into it (got %s)" % str(a.cell))
	# The bottom-right corner: the finger ends below the grid, over the hand,
	# but the fish is over the corner, so that's where it goes.
	var b := view.bag.add_to_hand("sanbi")
	var box := Backpack.box(view.bag.cells_of(b))
	var corner := Vector2(view.bag.size - box) + Vector2(0.3, 0.35)
	var finger := _finger_for(view, corner, Vector2(grab.x, box.y * 16 - 4))
	_check(view.hand_rect().has_point(finger) or finger.y > view.grid_rect().end.y, "(the finger is under the grid)")
	_slow_drag(view, view.piece_origin(b) + Vector2(grab.x, box.y * 16 - 4), finger)
	_check(b.cell == view.bag.size - box, "a drop on the bottom-right corner with the finger under the grid packs it there (got %s)" % str(b.cell))
	# Half over another fish: it goes to the nearest free spot instead.
	var c := view.bag.add_to_hand("karkoi")
	_slow_drag(view, view.piece_origin(c) + grab, _finger_for(view, Vector2(1.3, 0.0), grab))
	_check(view.bag.in_grid(c) and c.cell != Vector2i(1, 0) and Vector2(c.cell).distance_to(Vector2(1.3, 0.0)) <= BackpackView.SNAP, "a drop half on another fish snaps to the nearest free spot (got %s)" % str(c.cell))
	# A quick flick: it showed green over a spot, then the finger flew off the
	# grid as it let go. It lands where it was hovering.
	var d := view.bag.add_to_hand("karkoi")
	var from := view.piece_origin(d) + grab
	var spot := Vector2(0, 2)
	_mouse(view, from, true)
	_motion(view, from.lerp(_finger_for(view, spot, grab), 0.5))
	_motion(view, _finger_for(view, spot, grab))
	_mouse(view, _finger_for(view, spot + Vector2(-4, -1), grab), false)
	_check(d.cell == Vector2i(spot), "a quick flick lands where it was last hovering green (got %s)" % str(d.cell))
	# Right on top of a fish with no room near: refused, back to the hand.
	var refused := [""]
	view.refused.connect(func(r: String) -> void: refused[0] = r)
	_slow_drag(view, view.piece_origin(d) + grab, _finger_for(view, Vector2(0, 2), grab))
	view.bag.lift(d)
	var e := view.bag.add_to_hand("karkoi")
	_slow_drag(view, view.piece_origin(e) + grab, _finger_for(view, Vector2(0, 0), grab))
	_check(not view.bag.in_grid(e) and refused[0] != "", "a drop right on a fish with no room near is refused")
	view.bag.remove(e)
	# Dropped over the hand, it goes back to the hand.
	_slow_drag(view, view.piece_origin(d) + grab, view.hand_rect().get_center() + grab - BackpackView.LIFT)
	_check(not view.bag.in_grid(d), "a fish dropped over the hand goes back to the hand")
	view.queue_free()
	await process_frame


## The play backpacks (issue #192).
func _test_bags() -> void:
	var play := {"bag": "", "backpack": {}}
	var start := Bags.backpack(play)
	_check(start.size == Vector2i(7, 4), "a new game's backpack is 7 x 4 (got %s)" % str(start.size))
	# The starter rod goes in the last column (issue #45), and 4 Sanbi still fit beside it.
	start = Backpack.from_dict(Gear.starting_backpack(start.size), start.size)
	_check(start.pieces.size() == 1 and start.pieces[0].cell == Vector2i(6, 0), "a new game's backpack has the starter rod in the last column")
	for i in 4:
		var p := start.add_to_hand("sanbi")
		_check(start.place(p, start.first_fit(p)), "Sanbi %d fits in the first backpack" % (i + 1))
	var fifth := start.add_to_hand("sanbi")
	var turned := start.add_to_hand("sanbi", 1)
	_check(start.first_fit(fifth).x < 0 and start.first_fit(turned).x < 0, "a fifth Sanbi doesn't fit, either way round")
	var sizes := []
	var prices := []
	for b in Bags.all():
		var s := Bags.size_of(b)
		sizes.append(s.x * s.y)
		prices.append(int(b.pearls))
		_check(s.x <= 9, "%s fits the screen (9 cells wide at most)" % b.id)
	for i in range(1, sizes.size()):
		_check(sizes[i] > sizes[i - 1] and prices[i] > prices[i - 1], "each backpack is bigger and dearer than the last")
	# Each new tab costs more than the last (Deo, issue #307: "A bit more than a flat curve increase").
	for i in range(2, prices.size()):
		_check(prices[i] - prices[i - 1] > prices[i - 1] - prices[i - 2], "tab %d costs more than tab %d did" % [i + 1, i])
	# Buying: the fish keep their cells, the pearls go.
	var packed := Bags.backpack(play)
	var fish := packed.add_to_hand("sanbi", 0, {"value": 20})
	packed.place(fish, Vector2i(3, 2))
	play.backpack = packed.to_dict()
	var save := {"pearls": 50, "play": play}
	_check(not Bags.buy(save, "canvas"), "can't buy a backpack without the pearls")
	save.pearls = 500
	_check(not Bags.buy(save, "woven"), "can't buy the one he has")
	_check(Bags.buy(save, "canvas") and int(save.pearls) == 350 and play.bag == "canvas", "buying the canvas backpack pays 150 and swaps it")
	var bigger := Bags.backpack(play)
	_check(bigger.size == Vector2i(7, 8) and bigger.pages() == 2 and bigger.placed().size() == 1 and bigger.placed()[0].cell == Vector2i(3, 2), "two tabs now, and the fish stay where they were")
	# Tabs (issue #307): every tab 7 x 4, a piece inside one tab.
	_check(bigger.page_rows == 4 and bigger.rows_per_page() == 4 and bigger.cells_per_page() == 28, "a tab is 7 x 4")
	var across := bigger.add_to_hand("sanbi", 1)   # 2 wide, 3 tall standing
	_check(not bigger.fits(across, Vector2i(0, 2)), "a piece can't sit across two tabs")
	_check(bigger.fits(across, Vector2i(0, 4)), "it fits at the top of the second tab")
	var spot := bigger.first_fit_in(across, 1)
	_check(spot.x >= 0 and bigger.page_of(spot) == 1, "first_fit_in finds room in the tab asked")
	bigger.place(across, spot)
	_check(bigger.used_in_page(1) == 6 and bigger.used_in_page(0) == 6 + 0, "cells used per tab")
	var round := Backpack.from_dict(bigger.to_dict())
	_check(round.page_rows == 4 and round.placed().size() == 2, "tabs survive a save")
	var older := Backpack.from_dict({"size": [7, 8], "page": 4, "pieces": [{"item": "sanbi", "rot": 1, "x": 0, "y": 2}]})
	_check(older.hand().size() == 1, "a piece across two tabs (an older save) waits in the hand")
	_check(not Bags.buy(save, "woven") and Bags.better(play).size() == Bags.all().size() - 2, "markets only sell bigger ones than his")
	# An older save's 9 x 9 backpack shrinks to his bag; what doesn't fit waits in the hand.
	var old := Backpack.new(Vector2i(9, 9))
	old.place(old.add_to_hand("karkoi"), Vector2i(7, 7))
	old.place(old.add_to_hand("karkoi"), Vector2i(0, 0))
	var shrunk := Bags.backpack({"backpack": old.to_dict()})
	_check(shrunk.size == Vector2i(7, 4) and shrunk.placed().size() == 1 and shrunk.hand().size() == 1, "an older save's bigger backpack shrinks, and nothing is lost")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)


## Tabs in the view (issue #307): one tab at a time, the tab bar, moving a
## piece onto a tab, painting, and a hold explaining a tab.
func _test_tabs() -> void:
	var view := BackpackView.new()
	view.size = Vector2(190, 260)
	root.add_child(view)
	var colours := []
	view.tab_colors = colours
	view.bag = Backpack.new(Vector2i(7, 12), 4)
	_check(view.shows_tabs() and view.bag.pages() == 3, "three tabs show a tab bar")
	_check(view.grid_rect().size == Vector2(112, 64) and view.grid_rect().position.y == BackpackView.TAB_H, "one 7 x 4 tab shows, under the tab bar")
	var no_tabs := BackpackView.new()
	no_tabs.size = Vector2(190, 260)
	no_tabs.bag = Backpack.new(Vector2i(7, 4), 4)
	_check(not no_tabs.shows_tabs() and no_tabs.grid_rect().position.y == 0.0, "one tab: no tab bar")
	no_tabs.free()
	# Tapping a tab opens it.
	var t2 := view.tab_rect(1).get_center()
	_mouse(view, t2, true)
	_mouse(view, t2, false)
	_check(view.page == 1, "a tap opens tab 2")
	# A piece in tab 2 shows; one in tab 1 doesn't.
	var a := view.bag.add_to_hand("sabala")
	view.bag.place(a, Vector2i(0, 0))
	var b := view.bag.add_to_hand("sabala")
	view.bag.place(b, Vector2i(0, 4))
	_check(view.piece_under(view.grid_rect().position + Vector2(8, 8)) == b, "the open tab's pieces are under the finger")
	# A top-row piece slid sideways stays in its tab, though it floats over
	# the tab bar (issue #309).
	var slide_from := view.piece_origin(b) + Vector2(8, 8)
	_mouse(view, slide_from, true)
	for i in range(1, 9):
		_motion(view, slide_from + Vector2(16.0 * i / 8.0, 0))
	_mouse(view, slide_from + Vector2(16, 0), false)
	_check(view.bag.page_of(b.cell) == 1 and b.cell == Vector2i(1, 4), "a top-row piece slid one cell stays in its tab (got %s)" % str(b.cell))
	# Drag a piece onto tab 3 (the finger on the tab): it goes in that tab's first free spot.
	var from := view.piece_origin(b) + Vector2(8, 8)
	var to := view.tab_rect(2).get_center()
	_mouse(view, from, true)
	for i in range(1, 9):
		_motion(view, from.lerp(to, i / 8.0))
	_mouse(view, to, false)
	_check(view.bag.page_of(b.cell) == 2 and view.bag.in_grid(b), "dropped on tab 3, it lands in tab 3 (got %s)" % str(b.cell))
	# Held over a tab, the tab opens.
	view.page = 0
	var c := view.bag.add_to_hand("sabala")
	from = view.piece_origin(c) + Vector2(8, 8)
	to = view.tab_rect(1).get_center()
	_mouse(view, from, true)
	for i in range(1, 9):
		_motion(view, from.lerp(to, i / 8.0))
	view._tab_hover_ms -= BackpackView.TAB_HOVER_MS + 50
	view._process(0.0)
	_check(view.page == 1, "a piece held over tab 2 opens it")
	_mouse(view, view.grid_rect().get_center() - BackpackView.LIFT, false)
	_check(view.bag.page_of(c.cell) == 1 or not view.bag.in_grid(c), "and lets go in tab 2")
	# Tapping the open tab paints it.
	var painted := [0]
	view.painted.connect(func(): painted[0] += 1)
	var open := view.tab_rect(view.page).get_center()
	_mouse(view, open, true)
	_mouse(view, open, false)
	await process_frame
	var palette: TabPalette = null
	for n in root.get_children():
		if n is TabPalette:
			palette = n
	_check(palette != null and palette.tab == view.page, "tapping the open tab opens the palette")
	if palette != null:
		palette._on_pick.call(3)
		palette.close()
	_check(colours.size() > view.page and int(colours[view.page]) == 3 and painted[0] == 1, "painting writes the save's colours (%s)" % str(colours))
	_check(view.colour_of(view.page) == BackpackView.TAB_COLOURS[3], "and the tab shows it")
	# A hold on a tab explains it.
	_mouse(view, open, true)
	view._press_ms -= int(Explain.HOLD * 1000.0) + 50
	view._process(0.0)
	await process_frame
	var explained := false
	for n in root.get_children():
		if n is ExplainDialog:
			explained = true
			n.close()
	_mouse(view, open, false)
	_check(explained, "holding a tab explains it")
	view.queue_free()
	await process_frame


func _key(action_key: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = action_key
	e.keycode = action_key
	e.pressed = true
	return e


## A controller or the keyboard packs the backpack with a cursor (issue #579):
## the d-pad moves it, A picks up and drops, X turns, B puts a piece back, and
## past the edge the focus leaves for the buttons around it.
func _test_pad() -> void:
	var pad := root.get_node_or_null("PadInput")
	if pad == null:
		pad = load("res://scripts/autoload/pad_input.gd").new()
		pad.name = "PadInput"
		root.add_child(pad)
		await process_frame
	pad.use("pad")
	var view := BackpackView.new()
	view.size = Vector2(180, 240)
	root.add_child(view)
	view.bag = Backpack.new(Vector2i(9, 9))
	view.focus_mode = Control.FOCUS_ALL
	var carp := view.bag.add_to_hand("karkoi")
	view.grab_focus()
	await process_frame
	_check(view._pad_carry and view._drag == carp and view.landing(view.cursor_point()).x >= 0, "a fish in the hand is carried from the start, over a place it fits (issue #1056)")
	_check(view.pad_cancel() and view.bag.hand().has(carp), "B puts it back in the hand")
	_check(view.cursor_cell() == Vector2i(0, 0), "the cursor is on the first place it fits: the top left of an empty backpack")
	_check(pad._focus_owner() == view and view.has_meta("pad_handles"), "the backpack takes a controller's focus and reads its buttons itself")
	# Down to the hand, pick the fish up, carry it to (2, 3), drop it.
	for i in 9:
		view.pad_move(Vector2i.DOWN)
	_check(view.over_hand(view.cursor_point()), "below the last row is the hand (got %s)" % str(view._cursor))
	view.pad_accept()
	_check(view._pad_carry and view._drag == carp, "A on the hand picks its fish up")
	view.pad_move(Vector2i.UP)
	for i in 6:
		view.pad_move(Vector2i.UP)
	view.pad_move(Vector2i.RIGHT)
	view.pad_move(Vector2i.RIGHT)
	_check(view.cursor_cell() == Vector2i(2, 2), "the d-pad carries it cell by cell (got %s)" % str(view.cursor_cell()))
	view.pad_accept()
	_check(not view._pad_carry and view.bag.in_grid(carp) and carp.cell == Vector2i(2, 2), "A drops it where the cursor holds it (got %s)" % str(carp.cell))
	_check(view.selected == carp, "the piece under the cursor is the selected one")
	# Turn it where it lies, then pick it up, turn it, and B puts it back as it was.
	var rot := int(carp.rot)
	view._pad_event(_key(KEY_R))
	_check(int(carp.rot) != rot, "R (X) turns the piece under the cursor")
	rot = int(carp.rot)
	var cell: Vector2i = carp.cell
	view.pad_accept()
	view.pad_move(Vector2i.RIGHT)
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_X
	b.pressed = true
	view._pad_event(b)
	_check(int(view._drag.rot) != rot, "X turns a carried piece")
	var esc := InputEventJoypadButton.new()
	esc.button_index = JOY_BUTTON_B
	esc.pressed = true
	pad._input(esc)
	_check(not view._pad_carry and carp.cell == cell and int(carp.rot) == rot, "B puts a carried piece back where it was, as it was")
	_check(pad._focus_owner() == view, "and doesn't go Back")
	# A spot where it doesn't fit: it's refused and still carried.
	var tuna := view.bag.add_to_hand("magatum")
	view.bag.place(tuna, Vector2i(5, 5))
	var said := [""]
	view.refused.connect(func(r: String) -> void: said[0] = r)
	view._cursor = Vector2i(2, 2)
	view.pad_accept()
	var tuna_cells: Array = view.bag.cells_of(tuna).map(func(o): return tuna.cell + o)
	view._cursor = tuna_cells[0]
	view._move(view.cursor_point())
	view.pad_accept()
	_check(view._pad_carry or view.bag.in_grid(carp) and carp.cell != Vector2i(5, 5), "dropped on another fish it snaps beside it or stays carried")
	if view._pad_carry:
		_check(said[0] != "", "a spot with no room is refused")
		view.pad_cancel()
	# Off the edge with nothing carried, the step is left for the focus.
	view._cursor = Vector2i(0, 0)
	_check(not view.pad_move(Vector2i.LEFT) and not view.pad_move(Vector2i.UP), "past the edge the d-pad moves the focus on")
	_check(view.prompts().any(func(e): return e[0] == "ui_accept"), "the legend says what A does")
	view.queue_free()
	# The market: A is a tap, the piece goes across.
	var stall := BackpackView.new()
	stall.size = Vector2(180, 120)
	stall.trades = true
	root.add_child(stall)
	stall.bag = Backpack.new(Vector2i(6, 3))
	var fish := stall.bag.add_to_hand("karkoi")
	stall.bag.place(fish, Vector2i(0, 0))
	var across := [{}]
	stall.tapped.connect(func(p: Dictionary) -> void: across[0] = p)
	stall.focus_mode = Control.FOCUS_ALL
	stall.grab_focus()
	await process_frame
	stall.pad_accept()
	_check(across[0] == fish and not stall._pad_carry, "in the market, A sends the piece across")
	stall.queue_free()
	pad.use("touch")
