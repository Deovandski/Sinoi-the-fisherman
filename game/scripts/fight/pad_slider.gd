class_name PadSlider
extends RefCounted
## A slider strip inside the fight box (issue #177): a mode that's steered
## side to side draws one, so players know where to put their finger, and
## only touches that start on it count. Two ways to read it:
## - `value` (0..1): where the finger is along it, for steering to a spot
##   (Deep Drop's lure);
## - `moved`: how far the finger slid this frame, for turning something
##   round (Coral Spiral's rings), with `turn` scrolling its marks to match.
##
##   var slider := PadSlider.new(Rect2(4, side - 16, side - 8, 12))
##   slider.touch(index, at, pressed)        # from the mode's touch()
##   if slider.step(fingers): lure_x = slider.x()   # in _step()
##   slider.draw(canvas, GOLD)                # in _draw_pad()
##
## Use it with "gap": 0 in fight_modes.json, so the finger is on the strip.

var rect: Rect2
var value := 0.5
var moved := 0.0
var turn := 0.0           # set by the mode for a wheel-like strip (its marks scroll)
var grabbed := -1         # the finger holding it, or -1
var _last_x := 0.0


func _init(p_rect: Rect2) -> void:
	rect = p_rect


func touch(index: int, at: Vector2, pressed: bool) -> void:
	if pressed and grabbed < 0 and rect.grow(4.0).has_point(at):
		grabbed = index
		_last_x = at.x
		value = clampf((at.x - rect.position.x) / rect.size.x, 0.0, 1.0)
	elif not pressed and index == grabbed:
		grabbed = -1


## Reads the holding finger. True while it's on the slider.
func step(fingers: Dictionary) -> bool:
	moved = 0.0
	if grabbed < 0 or not fingers.has(grabbed):
		grabbed = -1
		return false
	var x: float = (fingers[grabbed] as Vector2).x
	moved = x - _last_x
	_last_x = x
	value = clampf((x - rect.position.x) / rect.size.x, 0.0, 1.0)
	return true


## The finger's x on the slider, in pad coordinates.
func x() -> float:
	return rect.position.x + value * rect.size.x


## Where a finger would go for `x` (for autoplay).
func point(at_x: float) -> Vector2:
	return Vector2(clampf(at_x, rect.position.x, rect.end.x), rect.get_center().y)


## `knob`: draw a knob at `value` (steering); otherwise scrolling marks (turning).
func draw(canvas: CanvasItem, colour: Color, knob := true) -> void:
	canvas.draw_rect(rect, Color(0, 0, 0, 0.35))
	canvas.draw_rect(rect, Color(colour, 0.6 if grabbed >= 0 else 0.35), false, 1.0)
	var mid := rect.get_center().y
	if knob:
		canvas.draw_line(Vector2(rect.position.x + 3.0, mid), Vector2(rect.end.x - 3.0, mid), Color(1, 1, 1, 0.2), 1.0)
		var kx := x()
		canvas.draw_rect(Rect2(kx - 4.0, rect.position.y + 1.0, 8.0, rect.size.y - 2.0), colour if grabbed >= 0 else Color(colour, 0.7))
		# Arrows each side of the knob: slide me.
		for s in [-1.0, 1.0]:
			var tip := Vector2(kx + s * 9.0, mid)
			canvas.draw_line(tip, tip - Vector2(s * 3.0, 2.0), Color(colour, 0.6), 1.0)
			canvas.draw_line(tip, tip - Vector2(s * 3.0, -2.0), Color(colour, 0.6), 1.0)
	else:
		var step := 8.0
		var shift := fposmod(turn, step)
		var x0 := rect.position.x + shift
		while x0 < rect.end.x:
			canvas.draw_line(Vector2(x0, rect.position.y + 2.0), Vector2(x0, rect.end.y - 2.0), Color(colour, 0.5), 1.0)
			x0 += step
		for s in [-1.0, 1.0]:
			var tip := Vector2(rect.get_center().x + s * (rect.size.x / 2.0 - 4.0), mid)
			canvas.draw_line(tip, tip - Vector2(s * 3.0, 2.0), colour, 1.0)
			canvas.draw_line(tip, tip - Vector2(s * 3.0, -2.0), colour, 1.0)
