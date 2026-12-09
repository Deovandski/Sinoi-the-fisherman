class_name MapView
extends Control
## The world map (issue #47): the map art at 1x, dragged to look around, the
## places on it (drawn by the game, so their names can be translated), where
## Sinoi is, and the route to the place the player tapped.
##
##   var map := MapView.new()
##   map.here = "Sanbi"
##   map.picked.connect(func(id: String) -> void: ...)   # "" = tapped nothing
##   map.trip = Travel.find("Sanbi", "Deltacross")       # highlights the legs
##
## The art is the Vraki West March travel map for now
## (assets/placeholder/map/world_map.png, from tools/world_map.py); places
## sit at their positions in data/places.json, as fractions of the map, so the
## illustrator's map can be any size.

signal picked(id: String)

const ART := "res://assets/placeholder/map/world_map.png"
const TAP_SLOP := 4.0
const HIT := 12.0
const HERE := Color("ffd166")
const PLACE := Color("eef6fa")
const PICKED := Color("2ce8f5")
const INK := Color("181425")
const LABEL_BOX := Color(0, 0, 0, 0.72)   # behind every place name (issue #202)
## The route (issue #251): a dark lane over the circles of each leg, drawn
## out from where Sinoi is to where he's going when a place is picked
## (REVEAL_TIME), with white chevrons riding it like a conveyor: they appear
## at the start, move towards the destination and fade out there. One every
## circle's spacing on the Vraki map (112 of its 5000 px), never closer than
## CHEVRON_MIN on screen.
const CIRCLE_STEP := 112.0 / 5000.0
const CHEVRON_MIN := 8.0
const CHEVRON_SPEED := 0.8     # steps a second
const REVEAL_TIME := 0.7       # seconds for the lane to reach the destination
const LANE := Color(0.03, 0.04, 0.07, 0.72)
const CHEVRON := Color("ffffff")

var texture: Texture2D
var here := ""
var selected := ""
var trip := {}:
	set(value):
		if value != trip:
			_trip_ms = Time.get_ticks_msec()   # the lane draws itself out again
		trip = value
		queue_redraw()
var _trip_ms := 0
## Sinoi on the road (the journey screen, issue #253): where he is, as a
## fraction of the map, or (-1, -1) when he's in a town.
var traveller := Vector2(-1, -1):
	set(value):
		traveller = value
		queue_redraw()
## Where the map's top-left corner is drawn (0 or less: the map is bigger
## than the view).
var offset := Vector2.ZERO
## Map pixels per screen pixel: 1 is the art's own size; less shows more of
## the world (the Play map zooms in from the whole world to Sinoi).
var zoom := 1.0:
	set(value):
		zoom = maxf(value, 0.05)
		_clamp()
## Where the map sits when it's shorter than the view: 0 at the top, 0.5 in
## the middle (the Play map keeps it at the top, issue #186, and uses the
## space under it).
var align := 0.5

var _press_at := Vector2.ZERO
var _press_offset := Vector2.ZERO
var _pressed := false
var _dragging := false
## When the player last dragged the map (Time.get_ticks_msec()), so a back
## gesture right after panning can be told from a real back (issue #196).
var last_drag_ms := -100000


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	texture = Art.tex(ART)
	resized.connect(_clamp)


func map_size() -> Vector2:
	return texture.get_size() if texture != null else Vector2(720, 360)


## Where a place is on the map, in map pixels.
func map_pos(id: String) -> Vector2:
	var p := Travel.place(id)
	return (Vector2(float(p.get("x", 0.5)), float(p.get("y", 0.5))) * map_size()).round()


func center_on(id: String) -> void:
	offset = (size / 2.0 - map_pos(id) * zoom).round()
	_clamp()


## Where a place is in this control.
func screen_pos(id: String) -> Vector2:
	return offset + map_pos(id) * zoom


## How far down the view the map's art reaches (the view's height when the
## map fills it).
func map_bottom() -> float:
	return minf(offset.y + map_size().y * zoom, size.y)


## The zoom that shows the whole map's width.
func fit_zoom() -> float:
	return size.x / map_size().x if map_size().x > 0.0 else 1.0


## The place nearest `at` (in this control) within reach of a finger, or "".
func place_at(at: Vector2) -> String:
	var best := ""
	var best_d := HIT
	for p in Travel.places():
		var d := screen_pos(str(p.id)).distance_to(at)
		if d <= best_d:
			best = str(p.id)
			best_d = d
	return best


## True while the player is panning the map, or just was: a swipe in from the
## screen's edge then is the phone's back gesture caught mid-pan, not a back.
func panning(within_ms := 900) -> bool:
	return _pressed or Time.get_ticks_msec() - last_drag_ms <= within_ms


func _clamp() -> void:
	var m := map_size() * zoom
	offset.x = (size.x - m.x) / 2.0 if m.x <= size.x else clampf(offset.x, size.x - m.x, 0.0)
	offset.y = (size.y - m.y) * align if m.y <= size.y else clampf(offset.y, size.y - m.y, 0.0)
	offset = offset.round()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressed = true
			_dragging = false
			_press_at = event.position
			_press_offset = offset
		elif _pressed:
			_pressed = false
			if _dragging:
				last_drag_ms = Time.get_ticks_msec()
			if not _dragging:
				selected = place_at(event.position)
				picked.emit(selected)
				queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and _pressed:
		if _dragging or event.position.distance_to(_press_at) > TAP_SLOP:
			_dragging = true
			last_drag_ms = Time.get_ticks_msec()
			offset = _press_offset + (event.position - _press_at)
			_clamp()
		accept_event()


func _process(_delta: float) -> void:
	if not trip.is_empty():
		queue_redraw()   # the chevrons march


## The whole trip as one screen polyline, leg after leg (a leg with no
## traced path is a straight line between its towns).
func _route_points() -> PackedVector2Array:
	var pts := PackedVector2Array()
	for leg in trip.get("legs", []):
		var path := Travel.path(str(leg.from), str(leg.to))
		var leg_pts := PackedVector2Array()
		if path.size() < 2:
			leg_pts = PackedVector2Array([screen_pos(str(leg.from)), screen_pos(str(leg.to))])
		else:
			for f in path:
				leg_pts.append(offset + f * map_size() * zoom)
		if not pts.is_empty() and not leg_pts.is_empty() and pts[pts.size() - 1].distance_to(leg_pts[0]) < 1.0:
			leg_pts.remove_at(0)
		pts.append_array(leg_pts)
	return pts


## The point `at` along `pts` (lengths in `lengths`, cumulative), and the
## direction there: [point, direction].
static func _along(pts: PackedVector2Array, lengths: PackedFloat32Array, at: float) -> Array:
	var i := 1
	while i < pts.size() - 1 and lengths[i] < at:
		i += 1
	var a := pts[i - 1]
	var b := pts[i]
	var dir := (b - a).normalized() if a != b else Vector2.RIGHT
	return [a + dir * (at - lengths[i - 1]), dir]


## The route: the lane drawn out to `reveal` (0..1), then the chevrons on it.
func _route(pts: PackedVector2Array) -> void:
	if pts.size() < 2:
		return
	var lengths := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		lengths.append(lengths[i - 1] + pts[i - 1].distance_to(pts[i]))
	var total := lengths[lengths.size() - 1]
	var step := maxf(CIRCLE_STEP * map_size().x * zoom, CHEVRON_MIN)
	var width := clampf(step * 0.6, 6.0, 10.0)
	var reveal := clampf((Time.get_ticks_msec() - _trip_ms) / 1000.0 / REVEAL_TIME, 0.0, 1.0)
	var shown := total * (1.0 - pow(1.0 - reveal, 2.0))   # eases out
	# The lane, as far as it has got.
	var lane := PackedVector2Array([pts[0]])
	for i in range(1, pts.size()):
		if lengths[i] <= shown:
			lane.append(pts[i])
		else:
			lane.append(_along(pts, lengths, shown)[0])
			break
	if lane.size() >= 2:
		draw_polyline(lane, LANE, width, true)
		for p in [lane[0], lane[lane.size() - 1]]:
			draw_circle(p, width / 2.0, LANE)
	# The chevrons: a conveyor from the start towards the destination.
	var arm := width * 0.46
	var phase := fmod(Time.get_ticks_msec() / 1000.0 * CHEVRON_SPEED, 1.0) * step
	var at := phase
	while at < shown:
		var here_dir: Array = _along(pts, lengths, at)
		var p: Vector2 = here_dir[0]
		var dir: Vector2 = here_dir[1]
		# Fade in at the start, out at the end (and at the lane's tip while it grows).
		var fade := clampf(at / step, 0.0, 1.0) * clampf((shown - at) / step, 0.0, 1.0)
		if fade > 0.02 and Rect2(Vector2(-10, -10), self.size + Vector2(20, 20)).has_point(p):
			var side := Vector2(-dir.y, dir.x)
			var arrow := PackedVector2Array([
				p + dir * arm,
				p - dir * arm * 0.4 + side * arm,
				p - dir * arm * 0.05,
				p - dir * arm * 0.4 - side * arm,
			])
			draw_colored_polygon(arrow, Color(CHEVRON, fade))
		at += step


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("124e89"))
	if texture != null:
		draw_texture_rect(texture, Rect2(offset, map_size() * zoom), false)
	# The route: a dark lane over the circles with white chevrons riding it
	# towards the destination (issue #251).
	if not trip.is_empty():
		_route(_route_points())
	if traveller.x >= 0.0:
		var t := offset + traveller * map_size() * zoom
		draw_circle(t, 5.0, INK)
		draw_circle(t, 4.0, HERE)
		draw_arc(t, 7.0, 0.0, TAU, 20, HERE, 1.0)
	var font := ThemeDB.fallback_font
	for p in Travel.places():
		var id := str(p.id)
		var at := screen_pos(id)
		if not Rect2(Vector2(-40, -20), size + Vector2(80, 40)).has_point(at):
			continue
		var color := HERE if id == here else (PICKED if id == selected else PLACE)
		draw_circle(at, 4.0, INK)
		draw_circle(at, 3.0, color)
		if id == here:
			draw_arc(at, 6.0, 0.0, TAU, 16, HERE, 1.0)
		var label := tr(str(p.get("name", id)))
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
		var pos := (at + Vector2(-w / 2.0, 12.0)).round()
		# A dark box behind the name, so it reads over any part of the map
		# (issue #202), and the four kingdoms in the Forway logo's colours.
		var ascent := font.get_ascent(7)
		draw_rect(Rect2(pos + Vector2(-2, -ascent - 1), Vector2(w + 4, ascent + font.get_descent(7) + 2)).abs(), LABEL_BOX)
		var kingdom := Travel.kingdom_color(id)
		var text_color := kingdom if kingdom.a > 0.0 and id != selected else color
		draw_string_outline(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, 2, INK)
		draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, text_color)
