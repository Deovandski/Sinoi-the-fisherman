class_name LedBar
extends Control
## A row of round white LEDs that light up as something fills (issue #830,
## Deovandski: "have a spectrum white led bar that fills up. The idea is to
## use small space"). The look is the Deovandski site's LED painting
## (LedMatrix.astro): lit LEDs white with a soft glow, unlit ones grey.
## Drawn at 1x: each LED is 2 x 2 with a 1 px gap.
##
##   var bar := LedBar.new(3, 10)   # 3 of 10: lights a third of the LEDs
##   row.add_child(bar)

const ON := Color("ffffff")
const GLOW := Color(1, 1, 1, 0.28)
const OFF := Color("45484e")
const DOT := 2
const GAP := 1

var leds := 8
var lit := 0


func _init(value := 0, goal := 1, count := 8) -> void:
	leds = count
	set_value(value, goal)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Lights the share of the LEDs that `value` is of `goal`: at least one once
## anything is done, all of them only when it's reached.
func set_value(value: int, goal: int) -> void:
	var share := clampf(float(value) / float(maxi(goal, 1)), 0.0, 1.0)
	lit = int(floor(share * leds))
	if value > 0 and lit == 0:
		lit = 1
	if value < goal and lit == leds:
		lit = leds - 1
	queue_redraw()


func _get_minimum_size() -> Vector2:
	return Vector2(leds * DOT + (leds - 1) * GAP + 2, DOT + 2)


func _draw() -> void:
	for i in leds:
		var x := 1 + i * (DOT + GAP)
		if i < lit:
			draw_rect(Rect2(x - 1, 0, DOT + 2, DOT + 2), GLOW)
			draw_rect(Rect2(x, 1, DOT, DOT), ON)
		else:
			draw_rect(Rect2(x, 1, DOT, DOT), OFF)
