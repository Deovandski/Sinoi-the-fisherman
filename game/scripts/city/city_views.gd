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


static func of(place: String) -> Dictionary:
	return data().get("places", {}).get(place, {})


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


## The town's picture, to be drawn smaller than it is (the world map's strip
## and card): with mipmaps, so it doesn't sparkle. Null for a place with no view.
static func small(place: String) -> Texture2D:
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


static func walk(place: String) -> AStarGrid2D:
	if _walks.has(place):
		return _walks[place]
	var rows: PackedStringArray = str(of(place).get("walk", "")).split(" ", false)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, int(size(place).x) / CELL, rows.size())
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(CELL, CELL) / 2.0
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in rows.size():
		var x := 0
		var count := 0
		for c in rows[y]:
			if c.is_valid_int():
				count = count * 10 + int(c)
				continue
			var span := Rect2i(x, y, maxi(count, 1), 1)
			if COST.has(c):
				grid.fill_weight_scale_region(span, float(COST[c]))
			else:
				grid.fill_solid_region(span)
			x += span.size.x
			count = 0
	_walks = {place: grid}   # one town at a time
	return grid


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
	var a := near(place, from)
	var b := near(place, to)
	var out := PackedVector2Array([from])
	if a.x >= 0 and b.x >= 0:
		var way := walk(place).get_point_path(a, b)
		out.append_array(way.slice(1, maxi(way.size() - 1, 1)))
	out.append(to)
	return out
