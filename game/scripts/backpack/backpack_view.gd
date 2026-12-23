class_name BackpackView
extends Control
## Shows a Backpack and lets the player pack it by touch (issue #44,
## docs/white-paper/08-backpack.md):
## - the grid on top, and the hand under it (the next piece waiting, with how
##   many more);
## - drag a piece (from the hand or the grid) to move it: it floats a little
##   above the finger, like the fight box's touch, so the finger never hides
##   where it's going; the cells under it light green where it fits, red where
##   it doesn't; let go to drop it. A bad drop puts it back where it was;
##   dropping it on the hand puts it back in the hand;
## - drops guess what the player meant (issue #190): a piece let go a little
##   off the grid or half over another fish snaps to the nearest spot it fits
##   (the green cells show where), and a quick flick that ends somewhere
##   wrong lands where it was last hovering green;
## - tap a piece to select it; then turn it (turn()) or throw it back
##   (throw_back());
## - while dragging, a tap with a second finger turns the piece.
##
##   var view := BackpackView.new()
##   view.bag = Backpack.new(Vector2i(9, 9))
##   view.changed.connect(_save)
##
## One cell is 16 px (the size of a fish icon), smaller if the backpack is too
## wide for the screen (or than `max_cell`).
##
## Two views can trade pieces (the market's counter, issue #245): set
## `trades = true` on both. Then a tap on a piece emits `tapped` instead of
## selecting it, a drag let go away from this grid emits `dropped_away` (the
## piece goes back first, and the screen moves it if it can), `dragging`
## follows the drag so the other view can show where it would land
## (`show_ghost`), and `show_hand = false` hides the hand.
##
## A backpack in tabs (issue #307: Backpack.page_rows) shows one tab at a
## time under a tab bar: tap a tab to open it, tap the open one to paint it
## (`tab_colors`, the save's array: `painted` says it changed), hold one for
## what's in it. Drag a piece onto a tab to drop it in that tab's first free
## spot; hold it over the tab a moment and the tab opens to place it exactly.

## The backpack changed (something moved, turned, arrived or was thrown back).
signal changed
## Something the player tried didn't work (a turn that doesn't fit).
signal refused(reason: String)
## A finger went down on a piece (trading views: show what it is).
signal touched(piece: Dictionary)
## A piece was tapped (trading views only).
signal tapped(piece: Dictionary)
## A piece is being dragged; `top_left` is where its box is drawn, in global
## coordinates (trading views only).
signal dragging(piece: Dictionary, top_left: Vector2)
## A dragged piece was let go away from this grid (trading views only); it's
## back where it was.
signal dropped_away(piece: Dictionary, top_left: Vector2)
## A piece was held still for a moment (`explains` views: say what it is, issue #247).
signal held(piece: Dictionary)
## A tab was painted (save `tab_colors`), or another tab opened (issue #307).
signal painted
signal page_changed(page: int)

const CELL := 16
const LIFT := Vector2(0, -20)     # the dragged piece floats this far above the finger
const TAP_SLOP := 4.0
const SNAP := 1.25                # how far (in cells) a drop may snap to the nearest fit
const HOVER_MS := 250             # a drop with no fit uses the last green spot from this recently
const GRID_BG := Color("16324a")
const GRID_LINE := Color("23415a")
const PIECE := Color("3a4466")
const PIECE_EDGE := Color("8b9bb4")
const PICKED := Color("ffd166")
const GOOD := Color(0.02, 0.84, 0.63, 0.55)
const BAD := Color(0.94, 0.28, 0.44, 0.55)
## The tab bar (issue #307): its height over the grid, a tab's widest, and
## how long a dragged piece hovers over a tab before it opens.
const TAB_H := 13
const TAB_W := 18
const TAB_HOVER_MS := 450
## The colours a tab can be painted (the game's palette), and the plain one.
const TAB_COLOURS := [Color("e43b44"), Color("f77622"), Color("fee761"), Color("63c74d"), Color("2ce8f5"), Color("0099db"), Color("b55088"), Color("c0cbdc")]
const TAB_PLAIN := Color("3a4466")

## The "used by himself" tag (issue #510).
const AUTO_TAG := Color("ffd166")
const AUTO_INK := Color("412402")
const WORN_TAG := Color("e63946")   # worn gear (issue #950)

var bag: Backpack:
	set(value):
		bag = value
		selected = {}
		_drag = {}
		if bag != null:
			page = clampi(page, 0, bag.pages() - 1)
		queue_redraw()
## The tab shown (issue #307).
var page := 0:
	set(value):
		var to := clampi(value, 0, bag.pages() - 1) if bag != null else 0
		if to != page:
			page = to
			selected = {}
			page_changed.emit(page)
		queue_redraw()
## Each tab's colour, an index into TAB_COLOURS or -1 (the save's own
## array: painting writes into it).
var tab_colors: Array = []
## The piece the player tapped ({} if none).
var selected: Dictionary = {}
## The biggest a cell may be (the market fits two grids on one screen).
var max_cell := CELL
## Show the hand under the grid.
var show_hand := true
## Trade pieces with another view (see the top of this file).
var trades := false
## A hold on a piece emits `held` instead of picking it up (issue #247).
var explains := false
## What a mouse pointing at a piece reads (HoverCard): func(piece) -> {"title", "text"}.
var hover: Callable
## The pieces a controller goes to first (trading views).
var wanted: Callable = func(_p: Dictionary) -> bool: return true
## Pieces drawn dimmed (the old rod left on the counter).
var dimmed: Callable = func(_p: Dictionary) -> bool: return false

var _ghost: Dictionary = {}       # a piece from another view hovering here: {"cells", "top_left"}

var _press_at := Vector2.ZERO
var _pressing: Dictionary = {}    # piece under the press, before it becomes a drag
var _drag: Dictionary = {}        # the piece being dragged
var _drag_from := Vector2i(-1, -1)
var _drag_rot := 0                 # its turn before the drag, for putting it back
var _grab := Vector2.ZERO          # finger - the piece's drawn top-left, at the press
var _finger := Vector2.ZERO
var _hover := Vector2i(-1, -1)    # the last spot the dragged piece showed green
var _hover_ms := 0
var _press_ms := 0
var _tab_press := -1               # the tab a press went down on
var _tab_done := false             # its hold already explained it
var _tab_hover := -1               # the tab a dragged piece hovers over
var _tab_hover_ms := 0
# A controller or the keyboard (issue #579): a cell cursor drives the same
# press, drag and drop as a finger. Rows -1 (the tab bar) and rows_per_page()
# (the hand) are reachable too.
var _cursor := Vector2i(0, 0)
var _pad_carry := false            # a piece is being carried by the cursor
var _pulled := {}                  # the triggers held past half-way: a pull turns a tab once


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# A controller can focus it, and it handles A, B, X and the d-pad itself.
	set_meta("pad_focus", true)     # PadInput.PAD_FOCUS: focusable only for a controller
	set_meta("pad_handles", true)   # PadInput.HANDLES
	focus_entered.connect(_pad_enter)
	focus_exited.connect(_pad_leave)


# --- Layout --------------------------------------------------------------------------

func cell_px() -> int:
	if bag == null:
		return max_cell
	return maxi(4, mini(max_cell, floori((size.x - 4.0) / bag.size.x)))


## True when the backpack is in more than one tab: the tab bar shows.
func shows_tabs() -> bool:
	return bag != null and bag.page_rows > 0 and bag.pages() > 1


## The first row of the tab shown, in the backpack's grid.
func _top_row() -> int:
	return page * bag.rows_per_page() if bag != null and bag.page_rows > 0 else 0


func grid_rect() -> Rect2:
	var c := cell_px()
	var w := float(c * bag.size.x)
	var top := float(TAB_H) if shows_tabs() else 0.0
	return Rect2(Vector2(floorf((size.x - w) / 2.0), top), Vector2(w, c * bag.rows_per_page()))


## How tall the view needs to be: the tab bar, the grid and the hand.
func content_height() -> float:
	if bag == null:
		return 0.0
	var h := hand_rect()
	return h.end.y if show_hand else grid_rect().end.y + 2.0


## Tab `i`'s rect in the tab bar, starting at the grid's left edge.
func tab_rect(i: int) -> Rect2:
	var g := grid_rect()
	var n := bag.pages()
	var w := floorf(minf(TAB_W, (size.x - 8.0 - 2.0 * (n - 1)) / n))
	var left := minf(g.position.x, floorf((size.x - n * (w + 2.0) + 2.0) / 2.0))
	var tall := float(TAB_H - 1) if i == page else float(TAB_H - 4)
	return Rect2(Vector2(left + i * (w + 2.0), TAB_H - 1 - tall), Vector2(w, tall))


## The tab under `at`, or -1.
func tab_at(at: Vector2) -> int:
	if not shows_tabs() or at.y > TAB_H or at.y < -4.0:
		return -1
	for i in bag.pages():
		var r := tab_rect(i)
		r = Rect2(Vector2(r.position.x - 1.0, -4.0), Vector2(r.size.x + 2.0, TAB_H + 4.0))
		if r.has_point(at):
			return i
	return -1


## Tab `i`'s colour (painted, or plain).
func colour_of(i: int) -> Color:
	var v: Variant = tab_colors[i] if i < tab_colors.size() else -1
	return tab_colour(int(v) if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT else -1)


static func tab_colour(index: int) -> Color:
	return TAB_COLOURS[index] if index >= 0 and index < TAB_COLOURS.size() else TAB_PLAIN


## The hand: under the grid, tall enough for the longest piece standing up.
func hand_rect() -> Rect2:
	if not show_hand:
		return Rect2()
	var g := grid_rect()
	var c := cell_px()
	return Rect2(Vector2(4.0, g.end.y + 6.0), Vector2(size.x - 8.0, c * 4 + 8))


func cell_at(at: Vector2) -> Vector2i:
	var g := grid_rect()
	var c := float(cell_px())
	return Vector2i(floori((at.x - g.position.x) / c), floori((at.y - g.position.y) / c) + _top_row())


## Where a piece's box is drawn: in the grid, or centred in the hand.
func piece_origin(piece: Dictionary) -> Vector2:
	var c := cell_px()
	if bag.in_grid(piece):
		return grid_rect().position + Vector2(piece.cell - Vector2i(0, _top_row())) * c
	var b := Backpack.box(bag.cells_of(piece)) * c
	var h := hand_rect()
	return (h.get_center() - Vector2(b) / 2.0).floor()


func _hand_piece() -> Dictionary:
	var waiting := bag.hand()
	return waiting[0] if not waiting.is_empty() else {}


## The piece drawn under `at` (grid first, then the hand's first piece).
func piece_under(at: Vector2) -> Dictionary:
	var cell := cell_at(at)
	if grid_rect().has_point(at):
		return bag.piece_at(cell)
	var first := _hand_piece()
	if not first.is_empty() and hand_rect().has_point(at):
		return first
	return {}


# --- Actions -------------------------------------------------------------------------

## Turns the selected piece (or the one in the hand) clockwise.
func turn() -> void:
	var piece := selected if not selected.is_empty() else _hand_piece()
	if piece.is_empty():
		return
	if bag.rotate(piece):
		changed.emit()
	else:
		refused.emit(tr("No room to turn it here"))
	queue_redraw()


## Throws the selected piece (or the one in the hand) back: it's gone.
func throw_back() -> void:
	var piece := selected if not selected.is_empty() else _hand_piece()
	if piece.is_empty():
		return
	if Gear.is_gear(str(piece.item)) and Gear.kind_of(str(piece.item)) != "food":   # rods, reels and tackle stay (issue #45); food can go (#712)
		refused.emit(tr("Sinoi keeps his gear"))
		return
	bag.remove(piece)
	selected = {}
	changed.emit()
	queue_redraw()


# --- Touch (mouse events, which phones send for taps too) ----------------------------------

func _gui_input(event: InputEvent) -> void:
	if bag == null:
		return
	if has_focus() and _pad_event(event):
		accept_event()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position)
		else:
			_release(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_right_click(event.position)
		accept_event()
	elif event is InputEventMouseMotion and (not _pressing.is_empty() or not _drag.is_empty()):
		_move(event.position)
		accept_event()


## The piece the mouse points at says what it is (HoverCard).
func hover_info() -> Dictionary:
	if bag == null or not hover.is_valid():
		return {}
	var piece := piece_under(get_local_mouse_position())
	return hover.call(piece) if not piece.is_empty() else {}


## The right button: turns the piece it's on, or says all about it in a view
## that explains its pieces.
func _right_click(at: Vector2) -> void:
	var piece := piece_under(at)
	if piece.is_empty():
		return
	if explains:
		held.emit(piece)
		return
	selected = piece
	turn()


## A second finger tapping while a piece is dragged turns it, and so does the
## mouse's right button or wheel.
func _input(event: InputEvent) -> void:
	if _drag.is_empty() or not is_visible_in_tree():
		return
	var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
	if (event is InputEventScreenTouch and event.pressed and event.index > 0) or clicked:
		_drag.rot = posmod(int(_drag.rot) + 1, 4)
		_hover = Vector2i(-1, -1)  # turned, the last green spot no longer holds
		queue_redraw()
		get_viewport().set_input_as_handled()


func _press(at: Vector2) -> void:
	_press_at = at
	_finger = at
	_press_ms = Time.get_ticks_msec()
	_tab_press = tab_at(at)
	_tab_done = false
	if _tab_press >= 0:
		_pressing = {}
		return
	_pressing = piece_under(at)
	if not _pressing.is_empty():
		_grab = at - piece_origin(_pressing)
		if trades:
			touched.emit(_pressing)


func _move(at: Vector2) -> void:
	_finger = at
	if _drag.is_empty() and not _pressing.is_empty() and at.distance_to(_press_at) > TAP_SLOP:
		_begin_drag()
	if not _drag.is_empty():
		if trades:
			dragging.emit(_drag, get_global_transform() * (at + _lift() - _grab))
		# Over a tab: hold a moment and it opens (issue #307).
		var over := _tab_under_piece(at)
		if over != _tab_hover:
			_tab_hover = over
			_tab_hover_ms = Time.get_ticks_msec()
		var spot := landing(at)
		if spot.x >= 0:
			_hover = spot
			_hover_ms = Time.get_ticks_msec()
	queue_redraw()


## The pressed piece starts moving: lifted out of the grid, floating.
func _begin_drag() -> void:
	_drag = _pressing
	_drag_from = _drag.cell
	_drag_rot = int(_drag.rot)
	bag.lift(_drag)
	selected = {}
	_hover = Vector2i(-1, -1)
	z_index = 1   # draw the floating piece over the other view


## How far above the finger a dragged piece floats: none for a controller's
## cursor, which sits on the piece itself (issue #579).
func _lift() -> Vector2:
	return Vector2.ZERO if _pad_carry else LIFT


func _release(at: Vector2) -> void:
	_finger = at
	if _tab_press >= 0:
		var t := _tab_press
		_tab_press = -1
		if not _tab_done and tab_at(at) == t:
			if t != page:
				page = t
			else:
				paint(t)
		queue_redraw()
		return
	if not _drag.is_empty():
		var piece := _drag
		var cell := landing(at)
		var to_hand := over_hand(at)
		var to_tab := _tab_under_piece(at)
		_tab_hover = -1
		_drag = {}
		z_index = 0
		# Let go over a tab: into that tab's first free spot (issue #307).
		if to_tab >= 0:
			var spot := bag.first_fit_in(piece, to_tab)
			if spot.x >= 0:
				bag.place(piece, spot)
			else:
				if _drag_from.x < 0 or not bag.place(piece, _drag_from):
					bag.lift(piece)
				refused.emit(tr("No room in that tab"))
			changed.emit()
			_pressing = {}
			queue_redraw()
			return
		if trades and cell.x < 0 and not _over_grid(piece, at):
			if _drag_from.x < 0 or not bag.place(piece, _drag_from):
				bag.place(piece, bag.first_fit(piece))
			changed.emit()
			dropped_away.emit(piece, get_global_transform() * (at + _lift() - _grab))
			_pressing = {}
			queue_redraw()
			return
		if cell.x < 0 and not to_hand and _hover.x >= 0 and Time.get_ticks_msec() - _hover_ms <= HOVER_MS:
			cell = _hover  # a quick flick: where it was last hovering green
		if to_hand:
			pass  # back in the hand
		elif cell.x < 0 or not bag.place(piece, cell):
			if _drag_from.x >= 0 and not bag.place(piece, _drag_from):
				bag.lift(piece)  # turned while dragging and no longer fits where it was
			refused.emit(tr("It doesn't fit there"))
		changed.emit()
	elif not _pressing.is_empty() and trades:
		tapped.emit(_pressing)
	elif not _pressing.is_empty():
		selected = {} if selected == _pressing else _pressing
	else:
		selected = {}
	_pressing = {}
	queue_redraw()


## The tab the finger is on while dragging (at `at`), or -1. Judged by the
## finger, not the floating piece: a top-row piece slid sideways floats over
## the tab bar, and used to land in another tab (issue #309). The open tab
## isn't a target: a drop there is a normal drop, with the usual snapping.
func _tab_under_piece(at: Vector2) -> int:
	if _drag.is_empty() or not shows_tabs():
		return -1
	var t := tab_at(at)
	return t if t != page else -1


## Opens the palette for tab `i` (tapping the open tab).
func paint(i: int) -> void:
	TabPalette.show_for(self, i, func(colour: int):
		while tab_colors.size() <= i:
			tab_colors.append(-1)
		tab_colors[i] = colour
		painted.emit()
		queue_redraw())


## Says what's in tab `i` (a hold on it).
func explain_tab(i: int) -> ExplainDialog:
	return ExplainDialog.show_for(self, {
		"title": tr("Tab %d") % (i + 1),
		"text": tr("%d of %d cells used. Pick a tab to open it, and the open one to paint it. Drop something on a tab to move it there.") % [bag.used_in_page(i), bag.cells_per_page()],
	})


## True if the dragged piece's middle is over this grid (or just around it).
func _over_grid(piece: Dictionary, at: Vector2) -> bool:
	var b := Vector2(Backpack.box(bag.cells_of(piece)) * cell_px())
	return grid_rect().grow(cell_px() * 0.5).has_point(at + _lift() - _grab + b / 2.0)


# --- Pieces from another view ------------------------------------------------------------

## Where a piece from another view (`item` turned `rot`), drawn with its box
## at `top_left` (global), would land here: the cell under it, or the nearest
## within SNAP cells it fits, or (-1, -1).
func landing_for(item: String, rot: int, top_left: Vector2) -> Vector2i:
	if bag == null:
		return Vector2i(-1, -1)
	var probe := {"id": -1, "item": item, "rot": rot, "cell": Vector2i(-1, -1)}
	var c := float(cell_px())
	var o := (get_global_transform().affine_inverse() * top_left - grid_rect().position) / c
	var box := Backpack.box(bag.cells_of(probe))
	var centre := o + Vector2(box) / 2.0
	if centre.x < -0.5 or centre.y < -0.5 or centre.x > bag.size.x + 0.5 or centre.y > bag.rows_per_page() + 0.5:
		return Vector2i(-1, -1)
	var best := Vector2i(-1, -1)
	var best_d := SNAP + 0.5
	var mid := Vector2i(o.round())
	var top := Vector2i(0, _top_row())
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var cand := mid + Vector2i(dx, dy)
			var d := Vector2(cand).distance_to(o)
			if d <= best_d and cand.y >= 0 and cand.y < bag.rows_per_page() and bag.fits(probe, cand + top):
				best = cand + top
				best_d = d
	return best


## Shows where a piece dragged in another view would land here (green) or
## that it won't (red); `item` "" clears it.
func show_ghost(item: String, rot: int, top_left: Vector2) -> void:
	_ghost = {} if item == "" else {"item": item, "rot": rot, "top_left": top_left}
	queue_redraw()


## The grid cell the dragged piece's box would start at if dropped with the
## finger at `at` (the piece floats LIFT above the finger).
func drop_cell(at: Vector2) -> Vector2i:
	var origin := at + _lift() - _grab
	var g := grid_rect()
	var c := float(cell_px())
	return Vector2i(roundi((origin.x - g.position.x) / c), roundi((origin.y - g.position.y) / c) + _top_row())


## True if the dragged piece, with the finger at `at`, is over the hand
## (judged by the piece, not the finger, which is LIFT below it).
func over_hand(at: Vector2) -> bool:
	if _drag.is_empty():
		return hand_rect().has_point(at)
	var b := Vector2(Backpack.box(bag.cells_of(_drag)) * cell_px())
	return hand_rect().has_point(at + _lift() - _grab + b / 2.0)


## Where the dragged piece lands if let go with the finger at `at`: the cell
## under it if it fits there, otherwise the nearest cell it fits within SNAP
## cells (pulled inside the grid when it hangs over an edge), or (-1, -1).
## Only pieces mostly over the grid snap, so dragging well off it still
## means "put it back".
func landing(at: Vector2) -> Vector2i:
	if _drag.is_empty() or over_hand(at) or _tab_under_piece(at) >= 0:
		return Vector2i(-1, -1)
	var exact := drop_cell(at)
	var rows := bag.rows_per_page()
	var top := Vector2i(0, _top_row())
	if exact.y >= top.y and exact.y < top.y + rows and bag.fits(_drag, exact):
		return exact
	var c := float(cell_px())
	var box := Backpack.box(bag.cells_of(_drag))
	var o := (at + _lift() - _grab - grid_rect().position) / c   # the piece's top-left, in cells of this tab
	var centre := o + Vector2(box) / 2.0
	if centre.x < -1.0 or centre.y < -1.0 or centre.x > bag.size.x + 1.0 or centre.y > rows + 1.0:
		return Vector2i(-1, -1)
	o = Vector2(clampf(o.x, 0.0, maxf(0.0, bag.size.x - box.x)), clampf(o.y, 0.0, maxf(0.0, rows - box.y)))
	var best := Vector2i(-1, -1)
	var best_d := SNAP
	var mid := Vector2i(o.round())
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var cand := mid + Vector2i(dx, dy)
			var d := Vector2(cand).distance_to(o)
			if d <= best_d and cand.y >= 0 and cand.y < rows and bag.fits(_drag, cand + top):
				best = cand + top
				best_d = d
	return best


# --- Drawing -------------------------------------------------------------------------

# --- A controller or the keyboard (issue #579) ----------------------------------------------

## Whether a controller or the keyboard is driving the game now.
func _pad_on() -> bool:
	var pad := get_node_or_null("/root/PadInput")
	return pad != null and pad.uses_buttons()


## The buttons this view answers while it has the focus. Returns true when
## `event` was one of them.
func _pad_event(event: InputEvent) -> bool:
	if not _pad_on():
		return false
	for dir in [["ui_left", Vector2i.LEFT], ["ui_right", Vector2i.RIGHT], ["ui_up", Vector2i.UP], ["ui_down", Vector2i.DOWN]]:
		if event.is_action_pressed(dir[0], true):
			return pad_move(dir[1])
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		pad_accept()
		return true
	if event.is_action_pressed("ui_explain") and not event.is_echo():
		var piece := _cursor_piece()
		if explains and not piece.is_empty():
			held.emit(piece)
		elif _cursor.y < 0:
			explain_tab(_cursor.x)
		return true
	var turn_key: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R
	var turn_button: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X
	if turn_key or turn_button:
		pad_turn()
		return true
	var step := _tab_step(event) if shows_tabs() else 0
	if step != 0:
		page = clampi(page + step, 0, bag.pages() - 1)
		if _pad_carry:
			_move(cursor_point())
		elif _cursor.y >= 0:
			selected = _cursor_piece()
		elif _cursor.y < 0:
			_cursor.x = page
		queue_redraw()
		return true
	return false


## The tabs turn with L1 and R1 (Q and E). In a trade those are the
## merchant's stalls, so the backpack's tabs take L2 and R2.
func _tab_step(event: InputEvent) -> int:
	if not trades:
		return PadTabs.step(event)
	if not event is InputEventJoypadMotion or not event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		return 0
	var was := bool(_pulled.get(event.axis, false))
	_pulled[event.axis] = event.axis_value > (0.3 if was else 0.5)
	if was or not _pulled[event.axis]:
		return 0
	return -1 if event.axis == JOY_AXIS_TRIGGER_LEFT else 1


## Where the cursor is, in this view's pixels (the middle of its cell, tab or
## the hand).
func cursor_point() -> Vector2:
	var g := grid_rect()
	var c := float(cell_px())
	if _cursor.y < 0:
		return tab_rect(_cursor.x).get_center()
	if _cursor.y >= bag.rows_per_page():
		return hand_rect().get_center()
	return g.position + (Vector2(_cursor) + Vector2(0.5, 0.5)) * c


## The cursor's cell in the whole backpack (rows of the open tab), or (-1, -1)
## off the grid.
func cursor_cell() -> Vector2i:
	if _cursor.y < 0 or _cursor.y >= bag.rows_per_page():
		return Vector2i(-1, -1)
	return _cursor + Vector2i(0, _top_row())


func _cursor_piece() -> Dictionary:
	if _cursor.y < 0:
		return {}
	if _cursor.y >= bag.rows_per_page():
		var waiting := bag.hand()
		return waiting[0] if not waiting.is_empty() else {}   # the hand shows its first
	return piece_under(cursor_point())


## Moves the cursor a step. Off the grid's edge it gives the focus back to
## the screen (unless a piece is being carried: then it stays at the edge).
## Returns true if this view used the step.
func pad_move(step: Vector2i) -> bool:
	if trades and _cursor.y >= 0:
		return _hop(step)
	var to := _cursor + step
	var rows := bag.rows_per_page()
	var top := -1 if shows_tabs() and not _pad_carry else 0   # carrying: L1/R1 change tab
	var bottom := rows if show_hand and (_pad_carry or not bag.hand().is_empty()) else rows - 1
	var width := bag.pages() if to.y < 0 else bag.size.x
	if to.y == rows and bottom == rows:
		to.x = 0   # the hand is one spot
	elif _cursor.y == rows and to.y == rows - 1:
		to.x = clampi(_cursor.x, 0, bag.size.x - 1)
	elif to.y < 0 and _cursor.y >= 0:
		to.x = clampi(page, 0, bag.pages() - 1)   # up onto the open tab
	elif to.y == 0 and _cursor.y < 0:
		to.x = 0
	var outside := to.y < top or to.y > bottom or to.x < 0 or to.x >= (1 if to.y == rows else width)
	if outside:
		return _pad_carry   # carrying: stay; otherwise let the focus leave
	_cursor = to
	if _pad_carry:
		_move(cursor_point())
	else:
		selected = _cursor_piece()
	queue_redraw()
	return true


## In a trade there's nothing to do on an empty cell, so the cursor goes from
## piece to piece: the nearest one that way, else up to the tabs, else the
## focus leaves.
func _hop(step: Vector2i) -> bool:
	var from := cursor_point()
	var here := _cursor_piece()
	if not here.is_empty():
		from = _middle(here)
	var best := {}
	var best_score := INF
	for p in _on_page():
		if p == here:
			continue
		var gap := _middle(p) - from
		var along := gap.dot(Vector2(step))
		if along < cell_px() * 0.5:
			continue
		var score := along + 2.0 * absf(gap.dot(Vector2(step.y, step.x)))
		if score < best_score:
			best_score = score
			best = p
	if best.is_empty():
		if step.y < 0 and shows_tabs():
			_cursor = Vector2i(page, -1)
			selected = {}
			queue_redraw()
			return true
		return false
	_sit_on(best)
	return true


## The pieces of the open tab.
func _on_page() -> Array:
	return bag.placed().filter(func(p): return bag.page_of(p.cell) == page)


func _middle(piece: Dictionary) -> Vector2:
	return piece_origin(piece) + Vector2(Backpack.box(bag.cells_of(piece)) * cell_px()) / 2.0


## The cursor on `piece`: one of its own cells (a box's corner can be empty).
func _sit_on(piece: Dictionary) -> void:
	_cursor = piece.cell + bag.cells_of(piece)[0] - Vector2i(0, _top_row())
	selected = piece
	if trades:
		touched.emit(piece)
	queue_redraw()


## After a piece left (a trade): the cursor goes to the nearest one left,
## those `wanted` first. False when the open tab has none it wants.
func pad_next() -> bool:
	var from := cursor_point()
	var left := _on_page().filter(func(p): return wanted.call(p))
	if left.is_empty():
		selected = {}
		return false
	left.sort_custom(func(a, b): return _middle(a).distance_to(from) < _middle(b).distance_to(from))
	_sit_on(left[0])
	return true


## A: picks up the piece under the cursor, or drops the carried one; on a tab,
## opens it (or paints the open one). In the market (trades) it's a tap: the
## piece goes across.
func pad_accept() -> void:
	var at := cursor_point()
	if _pad_carry:
		if landing(at).x < 0 and not over_hand(at):
			refused.emit(tr("It doesn't fit there"))   # keep carrying it
			return
		var to_hand := over_hand(at)
		_release(at)
		_pad_carry = false
		selected = _cursor_piece()
		if not to_hand:
			_carry_hand()   # a haul: the next one
		queue_redraw()
		return
	_press(at)
	if _tab_press < 0 and _pressing.is_empty():
		_pressing = _cursor_piece()   # the hand: its first piece, wherever the cursor is on it
	if _tab_press >= 0 or trades or _pressing.is_empty():
		_release(at)   # a tap
		return
	_pad_carry = true
	_begin_drag()
	if _drag_from.x < 0:
		# From the hand: the cursor holds its first cell.
		_grab = Vector2.ONE * cell_px() / 2.0
	_move(at)


## A fish waiting in the hand is carried from the start, over the first place it
## fits, so A alone packs it (issue #1056). Nothing fits: it waits in the hand.
func _carry_hand() -> void:
	if trades or not show_hand or _pad_carry or bag == null or bag.hand().is_empty():
		return
	var piece: Dictionary = bag.hand()[0]
	var was := int(piece.rot)
	for i in bag.pages():
		var tab := posmod(page + i, bag.pages())
		var spot := bag.first_fit_in(piece, tab)
		if spot.x < 0:
			continue
		page = tab
		_pressing = piece
		_pad_carry = true
		_begin_drag()
		_drag_rot = was   # B puts it back as it was
		_grab = Vector2.ONE * cell_px() / 2.0
		_cursor = spot - Vector2i(0, _top_row())
		_move(cursor_point())
		return
	_cursor = Vector2i(0, bag.rows_per_page())
	selected = piece


## X (or R): turns the carried piece, or the one under the cursor.
func pad_turn() -> void:
	if _pad_carry:
		_drag.rot = posmod(int(_drag.rot) + 1, 4)
		_hover = Vector2i(-1, -1)
		_move(cursor_point())
		queue_redraw()
		return
	var piece := _cursor_piece()
	if piece.is_empty():
		return
	selected = piece
	turn()


## B: puts a carried piece back where it was, as it was. Returns false when
## nothing was carried (B is Back then). PadInput asks before BackNav.
func pad_cancel() -> bool:
	if not _pad_carry:
		return false
	var piece := _drag
	_drag = {}
	_pad_carry = false
	_pressing = {}
	_tab_hover = -1
	z_index = 0
	piece.rot = _drag_rot
	if _drag_from.x < 0 or not bag.place(piece, _drag_from):
		bag.lift(piece)   # it was in the hand
	queue_redraw()
	return true


func _pad_enter() -> void:
	if not _pad_on():
		return
	# Start on the first piece, else the top-left cell.
	_cursor = Vector2i.ZERO
	selected = {}
	var all := _on_page()
	var good := all.filter(func(p): return wanted.call(p))
	if not all.is_empty():
		_sit_on(good[0] if not good.is_empty() else all[0])
	_carry_hand()
	queue_redraw()


func _pad_leave() -> void:
	pad_cancel()
	queue_redraw()


## The legend while the backpack has the focus (Prompts asks the focused
## control first).
func prompts() -> Array:
	var out: Array = [["move", tr("Move")]]
	if _pad_carry:
		out.append(["ui_accept", tr("Drop")])
		out.append([["button", JOY_BUTTON_X], tr("Turn")])
		out.append(["ui_cancel", tr("Put back")])
	else:
		out.append(["ui_accept", tr("Move across") if trades else tr("Pick up")])
		if not trades:
			out.append([["button", JOY_BUTTON_X], tr("Turn")])
		out.append(["ui_cancel", tr("Back")])
	if explains and not _pad_carry:
		out.append(["ui_explain", tr("What's this?")])
	if shows_tabs():
		out.append(["triggers" if trades else "tabs", tr("Tabs")])
	# What the screen's own buttons do meanwhile (the market's stalls and All fish).
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene != null and scene.has_method("pack_prompts"):
		out = scene.pack_prompts() + out
	return out


func _process(_delta: float) -> void:
	if _tab_press >= 0 and not _tab_done and Time.get_ticks_msec() - _press_ms >= int(Explain.HOLD * 1000.0):
		_tab_done = true
		Input.vibrate_handheld(25)
		explain_tab(_tab_press)
	if not _drag.is_empty() and _tab_hover >= 0 and _tab_hover != page and Time.get_ticks_msec() - _tab_hover_ms >= TAB_HOVER_MS:
		page = _tab_hover   # held over a tab: it opens, to place the piece exactly
		_hover = Vector2i(-1, -1)
	if not _drag.is_empty():
		queue_redraw()
	elif explains and not _pressing.is_empty() and Time.get_ticks_msec() - _press_ms >= int(Explain.HOLD * 1000.0):
		var piece := _pressing
		_pressing = {}   # the release that follows does nothing
		Input.vibrate_handheld(25)
		held.emit(piece)


func _draw() -> void:
	if bag == null:
		return
	var g := grid_rect()
	var c := cell_px()
	var top := Vector2i(0, _top_row())
	if shows_tabs():
		_draw_tabs()
	draw_rect(g.grow(2.0), Color("0d1b2a"))
	for y in bag.rows_per_page():
		for x in bag.size.x:
			var r := Rect2(g.position + Vector2(x, y) * c, Vector2(c, c))
			draw_rect(r, GRID_BG)
			draw_rect(r, GRID_LINE, false, 1.0)
	draw_rect(g.grow(2.0), colour_of(page) if shows_tabs() else PIECE_EDGE, false, 1.0)
	for p in bag.placed():
		if bag.page_of(p.cell) == page:
			_draw_piece(p, piece_origin(p), p == selected, dimmed.call(p))
	if not _ghost.is_empty():
		var probe := {"id": -1, "item": _ghost.item, "rot": _ghost.rot, "cell": Vector2i(-1, -1)}
		var spot := landing_for(str(_ghost.item), int(_ghost.rot), _ghost.top_left)
		var ok := spot.x >= 0
		var o := (get_global_transform().affine_inverse() * Vector2(_ghost.top_left) - g.position) / float(c)
		var cell := (spot - top) if ok else Vector2i(o.round())
		var over := Rect2(Vector2(-0.5, -0.5), Vector2(bag.size.x, bag.rows_per_page()) + Vector2.ONE).has_point(o + Vector2(Backpack.box(bag.cells_of(probe))) / 2.0)
		if ok or over:
			for off in bag.cells_of(probe):
				var at: Vector2i = cell + off
				if at.x >= 0 and at.y >= 0 and at.x < bag.size.x and at.y < bag.rows_per_page():
					draw_rect(Rect2(g.position + Vector2(at) * c, Vector2(c, c)), GOOD if ok else BAD)
	if not show_hand:
		if not _drag.is_empty():
			var spot := landing(_finger)
			if spot.x >= 0:
				for off in bag.cells_of(_drag):
					draw_rect(Rect2(g.position + Vector2(spot - top + off) * c, Vector2(c, c)), GOOD)
			_draw_piece(_drag, (_finger + _lift() - _grab).round(), true)
		_draw_cursor()
		return
	# The hand.
	var h := hand_rect()
	draw_rect(h, Color(0.05, 0.1, 0.16, 0.9))
	draw_rect(h, GRID_LINE, false, 1.0)
	var waiting := bag.hand().filter(func(p: Dictionary) -> bool: return p != _drag)
	if waiting.is_empty():
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(h.position.x, h.get_center().y + 3.0), tr("Nothing in hand"), HORIZONTAL_ALIGNMENT_CENTER, h.size.x, 8, Color(1, 1, 1, 0.4))
	else:
		_draw_piece(waiting[0], piece_origin(waiting[0]), waiting[0] == selected)
		if waiting.size() > 1:
			var font := ThemeDB.fallback_font
			draw_string(font, h.position + Vector2(4, 10), tr("+%d more") % (waiting.size() - 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1, 1, 1, 0.6))
	# The dragged piece: where it would land, then the piece itself above the finger.
	if not _drag.is_empty():
		var spot := landing(_finger)
		var ok := spot.x >= 0
		var cell := (spot if ok else drop_cell(_finger)) - top
		for off in bag.cells_of(_drag) if not (over_hand(_finger) or _tab_under_piece(_finger) >= 0) else []:
			var at: Vector2i = cell + off
			if at.x >= 0 and at.y >= 0 and at.x < bag.size.x and at.y < bag.rows_per_page():
				draw_rect(Rect2(g.position + Vector2(at) * c, Vector2(c, c)), GOOD if ok else BAD)
		_draw_piece(_drag, (_finger + _lift() - _grab).round(), true)
	_draw_cursor()


## The controller's cursor: a gold frame on its cell, tab or the hand.
func _draw_cursor() -> void:
	if not has_focus() or not _pad_on() or bag == null:
		return
	var r: Rect2
	if _cursor.y < 0:
		r = tab_rect(_cursor.x)
	elif _cursor.y >= bag.rows_per_page():
		r = hand_rect()
	else:
		var c := float(cell_px())
		r = Rect2(grid_rect().position + Vector2(_cursor) * c, Vector2(c, c))
	draw_rect(r.grow(1.0), PICKED, false, 1.0)


## The tab bar: a tab each in its colour, the open one raised and ringed in
## gold, its number, and a dot when it holds a fish; a tab a dragged piece
## hovers over glows.

func _draw_tabs() -> void:
	for i in bag.pages():
		var r := tab_rect(i)
		var colour := colour_of(i)
		draw_rect(r, colour if i == page else colour.darkened(0.25))
		if i == page:
			draw_rect(r.grow(0.5), PICKED, false, 1.0)
		elif i == _tab_hover and not _drag.is_empty():
			draw_rect(r.grow(0.5), Color("eef6fa"), false, 1.0)
		# Its number, in 3 x 5 digits, dark on the colour.
		var ink := Color("181425") if colour.get_luminance() > 0.35 else Color("eef6fa")
		var digit := str(i + 1)
		var rows: Array = NoticeChips.GLYPHS.get(digit, [])
		var at := Vector2(r.position.x + 2.0, r.position.y + 2.0)
		for y in rows.size():
			for x in (rows[y] as String).length():
				if (rows[y] as String)[x] == "#":
					draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), ink)
		var has_fish := false
		for p in bag.placed():
			if bag.page_of(p.cell) == i and not Gear.is_gear(str(p.item)):
				has_fish = true
				break
		if has_fish:
			draw_rect(Rect2(r.end.x - 4.0, r.position.y + 2.0, 2, 2), ink)


func _draw_piece(piece: Dictionary, origin: Vector2, picked: bool, dim := false) -> void:
	var c := cell_px()
	var cells := bag.cells_of(piece)
	var tint := Color(1, 1, 1, 0.4) if dim else Color.WHITE
	for off in cells:
		var r := Rect2(origin + Vector2(off) * c, Vector2(c, c))
		draw_rect(r, PIECE * tint)
		draw_rect(r.grow(-0.5), (PIECE_EDGE if not picked else PICKED) * tint, false, 1.0)
	# The fish's 16 px icon in the middle of its box, turned with the piece
	# (drawn smaller when the cells are).
	var icon := _icon(str(piece.item), int(piece.rot))
	if icon != null:
		var centre := origin + Vector2(Backpack.box(cells) * c) / 2.0
		var px := Vector2(icon.get_size()) * minf(1.0, float(c) / CELL)
		draw_texture_rect(icon, Rect2((centre - px / 2.0).round(), px.round()), false, tint)
	# Used by himself (issue #510): a gold A tag in the box's top-right corner.
	if Pocket.is_auto(str(piece.item)):
		var box := Rect2(origin, Vector2(Backpack.box(cells) * c))
		var tag := Rect2(Vector2(box.end.x - 5.0, box.position.y), Vector2(5, 7))
		draw_rect(tag, AUTO_TAG * tint)
		NoticeChips.draw_glyphs(self, "A", tag.position + Vector2(1, 1), AUTO_INK * tint)
	# Worn gear (issue #950): a red ! tag in the box's bottom-left corner.
	if Gear.is_gear(str(piece.item)) and Wear.is_worn(Wear.live_save(), str(piece.item)):
		var box := Rect2(origin, Vector2(Backpack.box(cells) * c))
		var tag := Rect2(Vector2(box.position.x, box.end.y - 7.0), Vector2(5, 7))
		draw_rect(tag, WORN_TAG * tint)
		NoticeChips.draw_glyphs(self, "!", tag.position + Vector2(1, 1), Color.WHITE * tint)


## The fish's icon turned `turns` quarter turns clockwise, made once and kept
## (whole-pixel turns of the image itself, so pixels stay crisp).
static var _icons := {}


static func _icon(item: String, turns: int) -> Texture2D:
	var key := "%s:%d" % [item, turns]
	if _icons.has(key):
		return _icons[key]
	var base := Gear.icon(item) if Gear.is_gear(item) else FishCatalog.art(item, 16)
	var out: Texture2D = base
	if base != null and turns % 4 != 0:
		var img := base.get_image()
		img.decompress()
		for i in turns % 4:
			img.rotate_90(CLOCKWISE)
		out = ImageTexture.create_from_image(img)
	_icons[key] = out
	return out
