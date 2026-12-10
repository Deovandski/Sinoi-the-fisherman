class_name ZoneMap
extends Control
## The sea around a city on the boat chart (issue #432; Deovandski picked the
## boat chart, 2026-12-10): the world map cropped to the city's ocean zones,
## each tinted in its World Lore colour and named, the picked one in gold, and
## the city's dot. Tap a zone to pick it. Its height follows its width.
##
##   var map := ZoneMap.new("Triangle", ["S11", "S3", "S12", "S6"], 0)
##   map.picked.connect(func(i: int): ...)

signal picked(index: int)

const GOLD := Color("ffd166")
const INK := Color("181425")
const TALL := 0.62       # height / width
const REACH := 0.16      # how far from the city (fractions of the map's width) a zone's points count for the view
const PAD := 0.015

var place := ""
var zones: Array = []    # water ids
var selected := 0

var _texture: Texture2D
var _view := Rect2(0, 0, 1, 1)   # the part of the map shown, in fractions
var _down := Vector2(-1, -1)


func _init(p_place := "", p_zones: Array = [], p_selected := 0) -> void:
	place = p_place
	zones = p_zones
	selected = p_selected
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_texture = Art.tex(MapView.ART)
	resized.connect(_fit)
	_fit()


func select(index: int) -> void:
	selected = index
	queue_redraw()


func _fit() -> void:
	var tall := floorf(size.x * TALL)
	if not is_equal_approx(custom_minimum_size.y, tall):
		custom_minimum_size.y = tall
	_view = view_for(place, zones, Vector2(maxf(size.x, 1.0), maxf(tall, 1.0)))
	queue_redraw()


## The part of the map to show (fractions): the zones' points near the city,
## and the city, padded and widened to the control's shape.
static func view_for(p_place: String, ids: Array, px: Vector2) -> Rect2:
	var c := Travel.point(p_place)
	var box := Rect2(c, Vector2.ZERO)
	for id in ids:
		for s in Waters.zone_map(str(id)).get("shapes", []):
			for p in s:
				var v := Vector2(float(p[0]), float(p[1]))
				# Distances in map-width units: the map is twice as wide as tall.
				if Vector2(v.x - c.x, (v.y - c.y) / 2.0).length() <= REACH:
					box = box.expand(v)
	box = box.grow(PAD)
	# The same shape as the control: the map is 2:1, so a fraction of its
	# height is half the pixels of the same fraction of its width.
	var want := px.y / px.x * 2.0   # view height / view width, in fractions
	if box.size.y < box.size.x * want:
		var h := box.size.x * want
		box = Rect2(box.position.x, box.get_center().y - h / 2.0, box.size.x, h)
	else:
		var w := box.size.y / want
		box = Rect2(box.get_center().x - w / 2.0, box.position.y, w, box.size.y)
	# Inside the map where it can be.
	box.position.x = clampf(box.position.x, 0.0, maxf(1.0 - box.size.x, 0.0))
	box.position.y = clampf(box.position.y, 0.0, maxf(1.0 - box.size.y, 0.0))
	return box


func _to(p: Vector2) -> Vector2:
	return (p - _view.position) / _view.size * size


func _from(at: Vector2) -> Vector2:
	return _view.position + at / size * _view.size


func _draw() -> void:
	if _texture == null or size.x <= 0.0:
		return
	var ts := _texture.get_size()
	draw_texture_rect_region(_texture, Rect2(Vector2.ZERO, size), Rect2(_view.position * ts, _view.size * ts))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.25))
	# The picked zone last, so its gold edge sits on top.
	var order := range(zones.size())
	order.erase(selected)
	order.append(selected)
	for i in order:
		var z := Waters.zone_map(str(zones[i]))
		var colour := Color(str(z.get("color", "577590")))
		colour.a = 0.4 if i == selected else 0.12
		for s in z.get("shapes", []):
			var pts := PackedVector2Array()
			for p in s:
				pts.append(_to(Vector2(float(p[0]), float(p[1]))))
			if pts.size() < 3:
				continue
			if not Geometry2D.triangulate_polygon(pts).is_empty():
				draw_colored_polygon(pts, colour)
			pts.append(pts[0])
			draw_polyline(pts, GOLD if i == selected else Color(1, 1, 1, 0.35), 1.5 if i == selected else 0.6)
	# Names, each over the middle of what shows of its zone.
	var font := get_theme_font("font", "Label")
	for i in zones.size():
		var name := tr(Waters.name_of(str(zones[i])))
		var at := _label_at(str(zones[i]))
		var w := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
		var pos := Vector2(clampf(at.x - w / 2.0, 2.0, size.x - w - 2.0), clampf(at.y, 9.0, size.y - 3.0)).round()
		draw_rect(Rect2(pos + Vector2(-2, -8), Vector2(w + 4, 10)), Color(0, 0, 0, 0.7))
		draw_string(font, pos, name, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, GOLD if i == selected else Color("eef6fa"))
	var c := _to(Travel.point(place)).round()
	draw_circle(c, 3.0, INK)
	draw_circle(c, 2.0, Color("eef6fa"))


## Where a zone's name goes: the lore's label point when it shows, else the
## middle of the zone's points that show.
func _label_at(id: String) -> Vector2:
	var z := Waters.zone_map(id)
	var label: Array = z.get("label", [0.5, 0.5])
	var spot := Vector2(float(label[0]), float(label[1]))
	if _view.grow(-0.01).has_point(spot):
		return _to(spot)
	var sum := Vector2.ZERO
	var n := 0
	for s in z.get("shapes", []):
		for p in s:
			var v := Vector2(float(p[0]), float(p[1]))
			if _view.has_point(v):
				sum += v
				n += 1
	return _to(sum / n) if n > 0 else _to(spot)


## The zone under `at` (pixels), or -1.
func zone_at(at: Vector2) -> int:
	var f := _from(at)
	# The picked one first, then the rest (zones can overlap at their edges).
	var order := range(zones.size())
	order.erase(selected)
	order.push_front(selected)
	for i in order:
		for s in Waters.zone_map(str(zones[i])).get("shapes", []):
			var pts := PackedVector2Array()
			for p in s:
				pts.append(Vector2(float(p[0]), float(p[1])))
			if Geometry2D.is_point_in_polygon(f, pts):
				return i
	return -1


## A tap (not a drag) picks the zone under it.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down = event.position
		elif _down.x >= 0.0:
			if event.position.distance_to(_down) <= Explain.SLOP:
				var i := zone_at(event.position)
				if i >= 0 and i != selected:
					select(i)
					picked.emit(i)
			_down = Vector2(-1, -1)
