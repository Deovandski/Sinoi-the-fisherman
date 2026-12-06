class_name Backpack
extends RefCounted
## Sinoi's backpack: a grid of cells, like Dredge's cargo hold (issue #44;
## docs/white-paper/08-backpack.md). Everything takes a shape of cells: each
## fish (its "shape" in data/fish.json) and, later, rods, reels and tackle
## (issue #45). Pieces can't overlap or stick out; they turn in 90-degree
## steps. A piece that isn't in the grid waits in the hand (the catch you're
## holding, or something you picked up to make room).
##
##   var bag := Backpack.new(Vector2i(9, 9))
##   var piece := bag.add_to_hand("magatum")
##   bag.place(piece, Vector2i(0, 0))           # true if it fits there
##   bag.rotate(piece)                           # clockwise, if it still fits
##
## Pure data, no drawing: scripts/backpack/backpack_view.gd shows it.

## A piece: {"id": int, "item": String (a fish id), "rot": 0..3,
## "cell": Vector2i (top-left of its box) or (-1, -1) in the hand,
## "data": Dictionary (the catch: quality, size, value; saved with it)}.
var size := Vector2i(9, 9)
## Tabs (issue #307): with page_rows > 0 the grid is tabs of that many rows
## stacked, and a piece always sits inside one tab. 0: one plain grid.
var page_rows := 0
var pieces: Array[Dictionary] = []
var _next_id := 1


func _init(p_size := Vector2i(9, 9), p_page_rows := 0) -> void:
	size = p_size
	page_rows = p_page_rows


## How many tabs (1 for a plain grid).
func pages() -> int:
	return maxi(1, ceili(float(size.y) / page_rows)) if page_rows > 0 else 1


## The rows one tab shows (the whole grid when it isn't in tabs).
func rows_per_page() -> int:
	return page_rows if page_rows > 0 else size.y


## The tab a cell is in (0 for a plain grid).
func page_of(cell: Vector2i) -> int:
	return cell.y / page_rows if page_rows > 0 and cell.y >= 0 else 0


## Cells used in one tab, and its size in cells.
func used_in_page(page: int) -> int:
	var n := 0
	for p in placed():
		if page_of(p.cell) == page:
			n += cells_of(p).size()
	return n


func cells_per_page() -> int:
	return size.x * rows_per_page()


## The first spot in tab `page` where `piece` fits, trying each turn from
## the one it has; sets its turn and returns the cell, or (-1, -1).
func first_fit_in(piece: Dictionary, page: int) -> Vector2i:
	var start := int(piece.rot)
	for t in 4:
		var turns := posmod(start + t, 4)
		for y in range(page * rows_per_page(), mini(size.y, (page + 1) * rows_per_page())):
			for x in size.x:
				if fits(piece, Vector2i(x, y), turns):
					piece.rot = turns
					return Vector2i(x, y)
	return Vector2i(-1, -1)


## The cells a shape takes, from rows of text ("X" = a cell, anything else
## empty), as offsets from the top-left of its box.
static func parse(rows: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in rows.size():
		var row := str(rows[y])
		for x in row.length():
			if row[x] == "X":
				out.append(Vector2i(x, y))
	return out


## `cells` turned clockwise `turns` times, moved back to start at (0, 0).
static func turned(cells: Array[Vector2i], turns: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = cells.duplicate()
	for t in posmod(turns, 4):
		var next: Array[Vector2i] = []
		for c in out:
			next.append(Vector2i(-c.y, c.x))
		out = next
	var low := Vector2i(1 << 20, 1 << 20)
	for c in out:
		low = Vector2i(mini(low.x, c.x), mini(low.y, c.y))
	var moved: Array[Vector2i] = []
	for c in out:
		moved.append(c - low)
	moved.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	return moved


## The box around some cells (width, height).
static func box(cells: Array[Vector2i]) -> Vector2i:
	var big := Vector2i.ZERO
	for c in cells:
		big = Vector2i(maxi(big.x, c.x + 1), maxi(big.y, c.y + 1))
	return big


## The shape of an item: a fish id, or a rod, reel or tackle (Gear, issue #45).
static func shape_of(item: String) -> Array[Vector2i]:
	if Gear.is_gear(item):
		return parse(Gear.shape(item))
	var fish := FishCatalog.entry(item)
	var rows: Array = fish.get("shape", ["X"])
	return parse(rows)


func cells_of(piece: Dictionary) -> Array[Vector2i]:
	return turned(shape_of(str(piece.item)), int(piece.rot))


## True if `piece` (turned `turns` times) fits with its box's top-left at
## `cell`: inside the grid, inside one tab, and not on any other placed piece.
func fits(piece: Dictionary, cell: Vector2i, turns := -1) -> bool:
	var taken := _taken(int(piece.id))
	var page := page_of(cell)
	for c in turned(shape_of(str(piece.item)), int(piece.rot) if turns < 0 else turns):
		var at: Vector2i = cell + c
		if at.x < 0 or at.y < 0 or at.x >= size.x or at.y >= size.y or taken.has(at):
			return false
		if page_rows > 0 and at.y / page_rows != page:
			return false
	return true


func add_to_hand(item: String, turns := 0, data := {}) -> Dictionary:
	var piece := {"id": _next_id, "item": item, "rot": posmod(turns, 4), "cell": Vector2i(-1, -1), "data": data}
	_next_id += 1
	pieces.append(piece)
	return piece


## Puts `piece` in the grid at `cell` if it fits; returns whether it did.
func place(piece: Dictionary, cell: Vector2i) -> bool:
	if not fits(piece, cell):
		return false
	piece.cell = cell
	return true


## Takes `piece` out of the grid, back into the hand.
func lift(piece: Dictionary) -> void:
	piece.cell = Vector2i(-1, -1)


## Throws `piece` away (throwing a fish back): it's gone.
func remove(piece: Dictionary) -> void:
	pieces.erase(piece)


## Turns `piece` clockwise. In the grid it must still fit where it is;
## returns false (and leaves it) if it doesn't. In the hand it always turns.
func rotate(piece: Dictionary) -> bool:
	var next := posmod(int(piece.rot) + 1, 4)
	if in_grid(piece) and not fits(piece, piece.cell, next):
		return false
	piece.rot = next
	return true


func in_grid(piece: Dictionary) -> bool:
	return piece.cell != Vector2i(-1, -1)


## Placed pieces, and the ones waiting in the hand (oldest first).
func placed() -> Array[Dictionary]:
	return pieces.filter(func(p: Dictionary) -> bool: return in_grid(p))


func hand() -> Array[Dictionary]:
	return pieces.filter(func(p: Dictionary) -> bool: return not in_grid(p))


## The fish in the backpack, placed or in the hand: every piece but the gear
## (issue #45). Selling, bartering, bounties and the White Roundie use these.
func fish() -> Array[Dictionary]:
	return pieces.filter(func(p: Dictionary) -> bool: return not Gear.is_gear(str(p.item)))


## The placed piece covering `cell`, or {}.
func piece_at(cell: Vector2i) -> Dictionary:
	for p in placed():
		for c in cells_of(p):
			if p.cell + c == cell:
				return p
	return {}


func used_cells() -> int:
	var n := 0
	for p in placed():
		n += cells_of(p).size()
	return n


func free_cells() -> int:
	return size.x * size.y - used_cells()


## The first spot (top-left first) where `piece` fits as it's turned now,
## or (-1, -1).
func first_fit(piece: Dictionary) -> Vector2i:
	for y in size.y:
		for x in size.x:
			if fits(piece, Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _taken(except_id: int) -> Dictionary:
	var taken := {}
	for p in placed():
		if int(p.id) == except_id:
			continue
		for c in cells_of(p):
			taken[p.cell + c] = true
	return taken


# --- Save --------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var out := []
	for p in pieces:
		var d := {"item": p.item, "rot": int(p.rot), "x": p.cell.x, "y": p.cell.y}
		if not (p.get("data", {}) as Dictionary).is_empty():
			d["data"] = p.data
		out.append(d)
	var d := {"size": [size.x, size.y], "pieces": out}
	if page_rows > 0:
		d["page"] = page_rows
	return d


## Rebuilds a backpack from to_dict(). Pieces that no longer fit (a smaller
## backpack, a changed shape, a piece across two tabs from before tabs) go
## back to the hand rather than vanish.
static func from_dict(data: Dictionary, fallback_size := Vector2i(9, 9)) -> Backpack:
	var s: Array = data.get("size", [fallback_size.x, fallback_size.y]) if typeof(data.get("size")) == TYPE_ARRAY else [fallback_size.x, fallback_size.y]
	var bag := Backpack.new(Vector2i(clampi(int(s[0]), 1, 30), clampi(int(s[1]), 1, 60)), clampi(int(data.get("page", 0)), 0, 30))
	var list: Variant = data.get("pieces", [])
	if typeof(list) != TYPE_ARRAY:
		return bag
	for d in list:
		if typeof(d) != TYPE_DICTIONARY:
			continue
		var item := str(d.get("item", ""))
		if FishCatalog.entry(item).is_empty() and not Gear.is_gear(item):
			continue
		var extra: Variant = d.get("data", {})
		var p := bag.add_to_hand(str(d.item), int(d.get("rot", 0)), extra if typeof(extra) == TYPE_DICTIONARY else {})
		var cell := Vector2i(int(d.get("x", -1)), int(d.get("y", -1)))
		if cell.x >= 0:
			bag.place(p, cell)
	return bag
