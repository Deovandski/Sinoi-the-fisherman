class_name TriBatch
extends RefCounted
## Many flat shapes drawn in one call (issue #588; River Run did the same in
## #586): each add_* puts triangles on a list, and draw() sends the whole list
## to the canvas at once. Hundreds of separate draw_circle / draw_line calls a
## frame are what made a phone stutter; one triangle list costs about as much
## as one shape.
##
##   var b := TriBatch.new()
##   b.add_rect(Rect2(0, 0, 8, 8), Color.WHITE)
##   b.add_disc(Vector2(20, 20), 4.0, Color.GOLD)
##   b.draw(canvas)        # draws and empties the list

var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


## A convex shape, as a fan from its first point.
func add_poly(points: PackedVector2Array, color: Color) -> void:
	var base := _pts.size()
	for p in points:
		_pts.append(p)
		_cols.append(color)
	for t in range(1, points.size() - 1):
		_idx.append(base)
		_idx.append(base + t)
		_idx.append(base + t + 1)


func add_rect(r: Rect2, color: Color) -> void:
	add_poly(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), color)


## A disc with `sides` sides (enough to look round at pixel sizes).
func add_disc(at: Vector2, r: float, color: Color, sides := 12) -> void:
	var points := PackedVector2Array()
	for i in sides:
		points.append(at + Vector2.from_angle(TAU * i / sides) * r)
	add_poly(points, color)


func is_empty() -> bool:
	return _idx.is_empty()


## Draws everything added since the last draw, in one call, and empties the list.
func draw(canvas: CanvasItem) -> void:
	if _idx.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _idx, _pts, _cols)
	_idx = PackedInt32Array()
	_pts = PackedVector2Array()
	_cols = PackedColorArray()
