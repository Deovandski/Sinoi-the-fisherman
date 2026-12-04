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

var bag: Backpack:
	set(value):
		bag = value
		selected = {}
		_drag = {}
		queue_redraw()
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
## Pieces drawn dimmed (the old rod left on the counter).
var dimmed: Callable = func(_p: Dictionary) -> bool: return false

var _ghost: Dictionary = {}       # a piece from another view hovering here: {"cells", "top_left"}

var _press_at := Vector2.ZERO
var _pressing: Dictionary = {}    # piece under the press, before it becomes a drag
var _drag: Dictionary = {}        # the piece being dragged
var _drag_from := Vector2i(-1, -1)
var _grab := Vector2.ZERO          # finger - the piece's drawn top-left, at the press
var _finger := Vector2.ZERO
var _hover := Vector2i(-1, -1)    # the last spot the dragged piece showed green
var _hover_ms := 0
var _press_ms := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


# --- Layout --------------------------------------------------------------------------

func cell_px() -> int:
	if bag == null:
		return max_cell
	return maxi(4, mini(max_cell, floori((size.x - 4.0) / bag.size.x)))


func grid_rect() -> Rect2:
	var c := cell_px()
	var w := float(c * bag.size.x)
	return Rect2(Vector2(floorf((size.x - w) / 2.0), 0.0), Vector2(w, c * bag.size.y))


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
	return Vector2i(floori((at.x - g.position.x) / c), floori((at.y - g.position.y) / c))


## Where a piece's box is drawn: in the grid, or centred in the hand.
func piece_origin(piece: Dictionary) -> Vector2:
	var c := cell_px()
	if bag.in_grid(piece):
		return grid_rect().position + Vector2(piece.cell) * c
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
	if Gear.is_gear(str(piece.item)):   # rods, reels and tackle stay (issue #45)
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
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position)
		else:
			_release(event.position)
		accept_event()
	elif event is InputEventMouseMotion and (not _pressing.is_empty() or not _drag.is_empty()):
		_move(event.position)
		accept_event()


## A second finger tapping while a piece is dragged turns it.
func _input(event: InputEvent) -> void:
	if _drag.is_empty() or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch and event.pressed and event.index > 0:
		_drag.rot = posmod(int(_drag.rot) + 1, 4)
		_hover = Vector2i(-1, -1)  # turned, the last green spot no longer holds
		queue_redraw()
		get_viewport().set_input_as_handled()


func _press(at: Vector2) -> void:
	_press_at = at
	_finger = at
	_press_ms = Time.get_ticks_msec()
	_pressing = piece_under(at)
	if not _pressing.is_empty():
		_grab = at - piece_origin(_pressing)
		if trades:
			touched.emit(_pressing)


func _move(at: Vector2) -> void:
	_finger = at
	if _drag.is_empty() and not _pressing.is_empty() and at.distance_to(_press_at) > TAP_SLOP:
		_drag = _pressing
		_drag_from = _drag.cell
		bag.lift(_drag)
		selected = {}
		_hover = Vector2i(-1, -1)
		z_index = 1   # draw the floating piece over the other view
	if not _drag.is_empty():
		if trades:
			dragging.emit(_drag, get_global_transform() * (at + LIFT - _grab))
		var spot := landing(at)
		if spot.x >= 0:
			_hover = spot
			_hover_ms = Time.get_ticks_msec()
	queue_redraw()


func _release(at: Vector2) -> void:
	_finger = at
	if not _drag.is_empty():
		var piece := _drag
		var cell := landing(at)
		var to_hand := over_hand(at)
		_drag = {}
		z_index = 0
		if trades and cell.x < 0 and not _over_grid(piece, at):
			if _drag_from.x < 0 or not bag.place(piece, _drag_from):
				bag.place(piece, bag.first_fit(piece))
			changed.emit()
			dropped_away.emit(piece, get_global_transform() * (at + LIFT - _grab))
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


## True if the dragged piece's middle is over this grid (or just around it).
func _over_grid(piece: Dictionary, at: Vector2) -> bool:
	var b := Vector2(Backpack.box(bag.cells_of(piece)) * cell_px())
	return grid_rect().grow(cell_px() * 0.5).has_point(at + LIFT - _grab + b / 2.0)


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
	if centre.x < -0.5 or centre.y < -0.5 or centre.x > bag.size.x + 0.5 or centre.y > bag.size.y + 0.5:
		return Vector2i(-1, -1)
	var best := Vector2i(-1, -1)
	var best_d := SNAP + 0.5
	var mid := Vector2i(o.round())
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var cand := mid + Vector2i(dx, dy)
			var d := Vector2(cand).distance_to(o)
			if d <= best_d and bag.fits(probe, cand):
				best = cand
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
	var origin := at + LIFT - _grab
	var g := grid_rect()
	var c := float(cell_px())
	return Vector2i(roundi((origin.x - g.position.x) / c), roundi((origin.y - g.position.y) / c))


## True if the dragged piece, with the finger at `at`, is over the hand
## (judged by the piece, not the finger, which is LIFT below it).
func over_hand(at: Vector2) -> bool:
	if _drag.is_empty():
		return hand_rect().has_point(at)
	var b := Vector2(Backpack.box(bag.cells_of(_drag)) * cell_px())
	return hand_rect().has_point(at + LIFT - _grab + b / 2.0)


## Where the dragged piece lands if let go with the finger at `at`: the cell
## under it if it fits there, otherwise the nearest cell it fits within SNAP
## cells (pulled inside the grid when it hangs over an edge), or (-1, -1).
## Only pieces mostly over the grid snap, so dragging well off it still
## means "put it back".
func landing(at: Vector2) -> Vector2i:
	if _drag.is_empty() or over_hand(at):
		return Vector2i(-1, -1)
	var exact := drop_cell(at)
	if bag.fits(_drag, exact):
		return exact
	var c := float(cell_px())
	var box := Backpack.box(bag.cells_of(_drag))
	var o := (at + LIFT - _grab - grid_rect().position) / c   # the piece's top-left, in cells
	var centre := o + Vector2(box) / 2.0
	if centre.x < -1.0 or centre.y < -1.0 or centre.x > bag.size.x + 1.0 or centre.y > bag.size.y + 1.0:
		return Vector2i(-1, -1)
	o = Vector2(clampf(o.x, 0.0, maxf(0.0, bag.size.x - box.x)), clampf(o.y, 0.0, maxf(0.0, bag.size.y - box.y)))
	var best := Vector2i(-1, -1)
	var best_d := SNAP
	var mid := Vector2i(o.round())
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var cand := mid + Vector2i(dx, dy)
			var d := Vector2(cand).distance_to(o)
			if d <= best_d and bag.fits(_drag, cand):
				best = cand
				best_d = d
	return best


# --- Drawing -------------------------------------------------------------------------

func _process(_delta: float) -> void:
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
	draw_rect(g.grow(2.0), Color("0d1b2a"))
	for y in bag.size.y:
		for x in bag.size.x:
			var r := Rect2(g.position + Vector2(x, y) * c, Vector2(c, c))
			draw_rect(r, GRID_BG)
			draw_rect(r, GRID_LINE, false, 1.0)
	draw_rect(g.grow(2.0), PIECE_EDGE, false, 1.0)
	for p in bag.placed():
		_draw_piece(p, piece_origin(p), p == selected, dimmed.call(p))
	if not _ghost.is_empty():
		var probe := {"id": -1, "item": _ghost.item, "rot": _ghost.rot, "cell": Vector2i(-1, -1)}
		var spot := landing_for(str(_ghost.item), int(_ghost.rot), _ghost.top_left)
		var ok := spot.x >= 0
		var o := (get_global_transform().affine_inverse() * Vector2(_ghost.top_left) - g.position) / float(c)
		var cell := spot if ok else Vector2i(o.round())
		var over := Rect2(Vector2(-0.5, -0.5), Vector2(bag.size) + Vector2.ONE).has_point(o + Vector2(Backpack.box(bag.cells_of(probe))) / 2.0)
		if ok or over:
			for off in bag.cells_of(probe):
				var at: Vector2i = cell + off
				if at.x >= 0 and at.y >= 0 and at.x < bag.size.x and at.y < bag.size.y:
					draw_rect(Rect2(g.position + Vector2(at) * c, Vector2(c, c)), GOOD if ok else BAD)
	if not show_hand:
		if not _drag.is_empty():
			var spot := landing(_finger)
			if spot.x >= 0:
				for off in bag.cells_of(_drag):
					draw_rect(Rect2(g.position + Vector2(spot + off) * c, Vector2(c, c)), GOOD)
			_draw_piece(_drag, (_finger + LIFT - _grab).round(), true)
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
		var cell := spot if ok else drop_cell(_finger)
		for off in bag.cells_of(_drag) if not over_hand(_finger) else []:
			var at: Vector2i = cell + off
			if at.x >= 0 and at.y >= 0 and at.x < bag.size.x and at.y < bag.size.y:
				draw_rect(Rect2(g.position + Vector2(at) * c, Vector2(c, c)), GOOD if ok else BAD)
		_draw_piece(_drag, (_finger + LIFT - _grab).round(), true)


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
