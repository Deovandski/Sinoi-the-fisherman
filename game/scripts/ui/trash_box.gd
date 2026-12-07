class_name TrashBox
extends Control
## A red square with a trash can (issue #374): drag a fish onto it to throw
## it away. The can's lid opens while something it takes is over it; a
## piece it doesn't take leaves the lid shut. Drawn in code at 1x, like the
## touch helper's finger, so there's no art to keep in step.
##
##   var trash := TrashBox.new()
##   add_child(trash)
##   trash.hovering = TrashBox.OPEN     # SHUT, OPEN, or NO (something it won't take)
##   if trash.takes_point(at): ...

enum { SHUT, OPEN, NO }

const SIDE := 18.0
const RED := Color("e43b44")
const DARK := Color("3e1418")
const CAN := Color("f3e3b3")

var hovering := SHUT:
	set(value):
		if value != hovering:
			hovering = value
			queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(SIDE, SIDE)
	size = Vector2(SIDE, SIDE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## True if `global_point` is on the square, with a little slack for a finger.
func takes_point(global_point: Vector2) -> bool:
	return visible and get_global_rect().grow(4.0).has_point(global_point)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, RED if hovering == OPEN else DARK)
	draw_rect(r.grow(-0.5), RED, false, 1.0)
	var c := (size / 2.0).floor()
	var can := CAN if hovering != OPEN else Color.WHITE
	# The can: a body with three ribs, and its lid with a handle.
	var body := Rect2(c.x - 4.0, c.y - 2.0, 8.0, 8.0)
	draw_rect(body, can, false, 1.0)
	for x in [-2.0, 0.0, 2.0]:
		draw_line(Vector2(c.x + x + 0.5, c.y), Vector2(c.x + x + 0.5, c.y + 5.0), can, 1.0)
	if hovering == OPEN:
		# The lid swings up and back, hinged at the can's right edge.
		draw_line(Vector2(c.x + 5.0, c.y - 3.0), Vector2(c.x - 1.0, c.y - 8.0), can, 1.0)
		draw_line(Vector2(c.x + 1.0, c.y - 7.0), Vector2(c.x, c.y - 8.0), can, 1.0)
	else:
		draw_line(Vector2(c.x - 5.0, c.y - 3.5), Vector2(c.x + 5.0, c.y - 3.5), can, 1.0)
		draw_rect(Rect2(c.x - 1.5, c.y - 5.5, 3.0, 1.0), can)
	if hovering == NO:
		draw_line(Vector2(2, 2), size - Vector2(2, 2), RED, 1.0)
