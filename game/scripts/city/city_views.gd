class_name CityViews
extends RefCounted
## The city views' data (white paper chapter 9, "The city view"): each town as
## a picture with the spots he can go to. Vraki Atlas draws them, the World
## Lore keeps them, tools/city_views.py copies them to data/city_views.json
## and assets/placeholder/city/<type>/.
##
##   CityViews.has("Sanbi")
##   CityViews.of("Sanbi").points        # [{"id", "kind", "at", "tall", "name"}, …]
##   CityViews.picture("Sanbi")          # {"texture", "filter", "windows"}
##
## A place can have more views than its main one ("Inside a town"): Gandew's
## mountain cut open, Sundeath from outside, the floors of an embassy. A door
## on one leads to another. Every function here takes a view's name: a place's
## for its main view ("Gandew"), else the view's own ("gandew-inside").
##
##   CityViews.entry("Sundeath")         # "sundeath-outside": what he sees first
##   CityViews.all("Gandew")             # ["Gandew", "gandew-inside", …], every one he can get to
##
## A type is a kind of background ("pixel"; another could be an oil painting).
## Which one the game shows is data/city_points.json 'background'; a town
## without a picture of that type is shown in the default one.

const VIEWS := "res://data/city_views.json"
const POINTS := "res://data/city_points.json"
const PICTURES := "res://assets/placeholder/city/"
const CELL := 4   # a walk cell, in the view's units

## Off: every town opens as its pop-up of buttons, as a town without a view
## does (the tests of that pop-up).
static var off := false
## The type of background, when something sets another than the data's.
static var background := ""

static var _data := {}
static var _points := {}
static var _walks := {}   # place -> its AStarGrid2D


static func _read(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = _read(VIEWS)
	return _data


## The game's own side: which spot opens what (data/city_points.json).
static func points_data() -> Dictionary:
	if _points.is_empty():
		_points = _read(POINTS)
	return _points


## The light of a town's streets by night (#1173): white Fost stone, or fire
## where they burn torches.
static func lamp_colour(place: String) -> Color:
	var lamps: Dictionary = points_data().get("lamps", {})
	return Color(str(lamps.get("fire_colour" if (lamps.get("fire", []) as Array).has(place) else "colour", "f4fbff")))


static func of(view: String) -> Dictionary:
	return data().get("places", {}).get(view, data().get("views", {}).get(view, {}))


## The view a place opens on: its main one, unless the lore says another.
static func entry(place: String) -> String:
	var first := str(of(place).get("enter", place))
	return first if not of(first).is_empty() else place


## Every view of a place he can get to through its doors, the one it opens on
## first.
static func all(place: String) -> Array:
	var out := [entry(place)]
	for view in out:   # grows while it's read
		for d in doors(view):
			var to := str(d.get("to", "back"))
			if to != "back" and not out.has(to):
				out.append(to)
	return out


## The way from where a place opens to its view of kind `side` ("embassy"), door
## by door: {"trail": [{"view", "pin"}, …], "to", "arrive"}. When no door he may
## use leads there, 'trail' is empty and 'to' is the one every town shares;
## {} when the lore draws none.
static func way_to(place: String, side: String) -> Dictionary:
	var came := {entry(place): []}
	var line := [entry(place)]
	for view in line:   # grows while it's read
		for d in doors(view):
			var to := str(d.to)
			if to == "back" or came.has(to):
				continue
			came[to] = came[view] + [{"view": view, "pin": str(d.get("point", d.id))}]
			if str(of(to).get("side", "")) == side:
				return {"trail": came[to], "to": to, "arrive": str(d.get("arrive", ""))}
			line.append(to)
	for id in data().get("views", {}):
		var v := of(id)
		if str(v.get("side", "")) == side and not v.has("of"):
			var out: Array = v.get("doors", []).filter(func(d): return str(d.get("to", "")) == "back")
			return {"trail": [], "to": id, "arrive": str(out[0].id) if not out.is_empty() else ""}
	return {}


## A view's doors that lead somewhere he may go.
static func doors(view: String) -> Array:
	return (of(view).get("doors", []) as Array).filter(func(d): return d.has("to") and (str(d.to) == "back" or not of(str(d.to)).is_empty()) and keeps_out(d) == "")


## Why Sinoi doesn't go there (a door, a spot, a floor or a way), in the words
## its card says; "" where he does. The lore says who may (city_views.json
## 'access'), the game what that means for him (city_points.json 'access').
static func keeps_out(what: Dictionary) -> String:
	var words: Dictionary = points_data().get("access", {})
	var why := str(words.get(str(what.get("access", "public")), words.get("closed", "")))
	return TranslationServer.translate(why) if why != "" else ""


static func has(place: String) -> bool:
	return not off and not of(place).is_empty()


static func size(place: String) -> Vector2:
	return vec(of(place).get("size", [640, 400]))


static func vec(at: Array) -> Vector2:
	return Vector2(float(at[0]), float(at[1]))


## The town's picture in the type the game shows, else in the default one:
## {"texture", "filter" ("nearest" or "linear"), "windows" (a Color, or null)}.
static func picture(place: String) -> Dictionary:
	var pics: Dictionary = of(place).get("pictures", {})
	var first := background if background != "" else str(points_data().get("background", ""))
	for want in [first, str(data().get("default", ""))]:
		if not pics.has(want):
			continue
		var t := _type(want)
		var tex := Art.tex(PICTURES + str(pics[want]))
		if tex != null:
			var windows: Variant = t.get("windows")
			return {"texture": tex, "filter": str(t.get("filter", "nearest")), "windows": Color(str(windows)) if windows is String else null}
	return {}


static var _small := {}   # place -> its picture to be shown smaller (the last few)


## The town's picture (the one it opens on), to be drawn smaller than it is
## (the world map's strip and card): with mipmaps, so it doesn't sparkle. Null
## for a place with no view.
static func small(town: String) -> Texture2D:
	var place := entry(town)
	if not of(place).is_empty() and not _small.has(place):
		var tex: Texture2D = picture(place).get("texture")
		var img := tex.get_image() if tex != null else null
		if img == null:
			return tex
		if img.is_compressed():
			img.decompress()
		if not img.has_mipmaps():
			img.generate_mipmaps()
		if _small.size() >= 6:
			_small.erase(_small.keys()[0])
		_small[place] = ImageTexture.create_from_image(img)
	return _small.get(place)


static func _type(id: String) -> Dictionary:
	for t in data().get("types", []):
		if str(t.id) == id:
			return t
	return {}


# --- Where he can walk --------------------------------------------------------------

## What a step costs on each kind of ground: he keeps to the streets, and
## swims only when there's no other way. Nothing is closed but 'x'.
const COST := {"s": 1.0, "f": 1.6, "o": 3.0, "p": 1.0, "w": 30.0}
const OFF_WAY := 12.0   # times that, off the ways he keeps to


static func walk(place: String) -> AStarGrid2D:
	if _walks.has(place):
		return _walks[place]
	var grid := lay(place, COST)
	if not _own_ways(place).is_empty():
		for y in grid.region.size.y:
			for i in grid.region.size.x:
				var cell := Vector2i(i, y)
				var cost := grid.get_point_weight_scale(cell)
				if not grid.is_point_solid(cell) and cost < float(COST.w) and not on_way(place, spot(cell)):
					grid.set_point_weight_scale(cell, minf(cost * OFF_WAY, float(COST.w) - 1.0))   # still ground, not water
	_walks = {place: grid}   # one town at a time
	return grid


## A view's ground as a grid to find ways on: `cost` says what a step costs on
## each kind of it, and a kind it leaves out can't be crossed.
static func lay(view: String, cost: Dictionary) -> AStarGrid2D:
	var rows := _packed_rows(view)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, int(size(view).x) / CELL, rows.size())
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(CELL, CELL) / 2.0
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in rows.size():
		var x := 0
		for run in _runs(rows[y]):
			var span := Rect2i(x, y, run[1], 1)
			if cost.has(run[0]):
				grid.fill_weight_scale_region(span, float(cost[run[0]]))
			else:
				grid.fill_solid_region(span)
			x += span.size.x
	return grid


## A view's ground, a letter a cell: "s" street, "p" pier, "f" field, "o" open
## ground, "w" water, "x" where nobody goes.
static func rows(view: String) -> PackedStringArray:
	var out := PackedStringArray()
	for row in _packed_rows(view):
		out.append("".join(_runs(row).map(func(run): return str(run[0]).repeat(run[1]))))
	return out


static func _packed_rows(view: String) -> PackedStringArray:
	return str(of(view).get("walk", "")).split(" ", false)


## "12x3s" as [["x", 12], ["s", 3]].
static func _runs(row: String) -> Array:
	var out := []
	var count := 0
	for c in row:
		if c.is_valid_int():
			count = count * 10 + int(c)
		else:
			out.append([c, maxi(count, 1)])
			count = 0
	return out


## The streets he keeps to in a view (Sundeath's two pathways): the lore's
## 'ways' he may use. Most views have none, and he walks anywhere.
static func _own_ways(view: String) -> Array:
	return (of(view).get("ways", []) as Array).filter(func(w): return keeps_out(w) == "")


## Whether a spot is on one of them; always true in a view without any.
static func on_way(view: String, at: Vector2) -> bool:
	var ways := _own_ways(view)
	for w in ways:
		var points: Array = w.points
		for i in range(1, points.size()):
			if Geometry2D.get_closest_point_to_segment(at, vec(points[i - 1]), vec(points[i])).distance_to(at) <= float(w.get("width", 8)) / 2.0 + 2.0:
				return true
	return ways.is_empty()


## The kind of ground on a cell: "x" where he can't go, "w" on the water, else
## "" for ground.
static func ground(place: String, cell: Vector2i) -> String:
	var grid := walk(place)
	if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell):
		return "x"
	return "w" if grid.get_point_weight_scale(cell) >= float(COST.w) else ""


## The nearest cell to `at` he can stand on, looking outward in rings;
## `fits(cell) -> bool` can ask for more. (-1, -1) when there's none.
static func near(place: String, at: Vector2, fits := Callable()) -> Vector2i:
	var middle := Vector2i((at / CELL).floor())
	var far := maxi(walk(place).region.size.x, walk(place).region.size.y)
	for ring in far:
		var best := Vector2i(-1, -1)
		var best_d := INF
		for i in range(-ring, ring + 1):
			for cell in [middle + Vector2i(i, -ring), middle + Vector2i(i, ring), middle + Vector2i(-ring, i), middle + Vector2i(ring, i)]:
				var d := Vector2(cell - middle).length_squared()
				if d < best_d and ground(place, cell) == "" and (not fits.is_valid() or fits.call(cell)):
					best_d = d
					best = cell
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


## The middle of a cell, in the view's units.
static func spot(cell: Vector2i) -> Vector2:
	return Vector2(cell) * CELL + Vector2(CELL, CELL) / 2.0


## The way from one spot to another along the town's streets; straight there
## when there's no way.
static func path(place: String, from: Vector2, to: Vector2) -> PackedVector2Array:
	if not (of(place).get("floors", []) as Array).is_empty():
		return _by_floors(place, from, to)
	var a := near(place, from)
	var b := near(place, to)
	var out := PackedVector2Array([from])
	if a.x >= 0 and b.x >= 0:
		var way := walk(place).get_point_path(a, b)
		out.append_array(way.slice(1, maxi(way.size() - 1, 1)))
	out.append(to)
	return out


# --- A view cut open ------------------------------------------------------------------

## The floor a spot is on, in a view cut open from the side: -1 for none.
static func floor_at(view: String, at: Vector2) -> int:
	var floors: Array = of(view).get("floors", [])
	var best := -1
	for i in floors.size():
		var far := absf(float(floors[i].y) - at.y)
		if far <= 16.0 and at.x >= float(floors[i].x[0]) - 8.0 and at.x <= float(floors[i].x[1]) + 8.0:
			if best < 0 or far < absf(float(floors[best].y) - at.y):
				best = i
	return best


## Along the floors, and up or down only by the stairs and elevators that join
## them (a spot with 'floors'); straight there when nothing does.
static func _by_floors(view: String, from: Vector2, to: Vector2) -> PackedVector2Array:
	var floors: Array = of(view).get("floors", [])
	var a := floor_at(view, from)
	var b := floor_at(view, to)
	if a < 0 or b < 0 or a == b:
		return PackedVector2Array([from, to])
	var ids := floors.map(func(f): return str(f.id))
	var came := {a: []}   # floor -> [the floor before it, where he changed]
	var line := [a]
	for i in line:   # grows while it's read
		for p in of(view).get("points", []):
			var joins: Array = p.get("floors", [])
			if not joins.has(ids[i]):
				continue
			for id in joins:
				var next := ids.find(str(id))
				if next >= 0 and not came.has(next):
					came[next] = [i, float(p.at[0])]
					line.append(next)
	if not came.has(b):
		return PackedVector2Array([from, to])
	var back := [to]
	var at: int = b
	while at != a:
		var step: Array = came[at]
		back.append(Vector2(step[1], float(floors[at].y)))
		back.append(Vector2(step[1], float(floors[step[0]].y)))
		at = step[0]
	back.append(from)
	back.reverse()
	return PackedVector2Array(back)
