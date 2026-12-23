class_name CounterArt
extends Control
## A counter with what's for sale on it, for the shops with nobody drawn
## behind them yet (issue #1070): the goods stall, the restaurant and the
## craft bench. The first few things at twice the size on the counter, the
## rest on a shelf behind. The things are the game's own 16 px pictures, so
## the illustrator's show here too.
##
##   var counter := CounterArt.new()
##   counter.show_things([tex, tex])   # when the open tab changes

const WIDTH := 144.0
const HEIGHT := 72.0
const TOP := 50.0        # the counter's top edge
const ON_IT := 4
const ON_SHELF := 7

var _things: Array = []


func _init() -> void:
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func show_things(list: Array) -> void:
	var seen := []
	for t in list:
		if t != null and not seen.has(t):
			seen.append(t)
	_things = seen
	queue_redraw()


func _draw() -> void:
	# The wall, a shelf and the counter, in the driftwood's browns.
	draw_rect(Rect2(0, 0, WIDTH, HEIGHT), Color("262b44"))
	draw_rect(Rect2(4, 20, WIDTH - 8, 2), Color("733e39"))
	draw_rect(Rect2(4, 22, WIDTH - 8, 1), Color("3e2731"))
	var behind := _things.slice(ON_IT, ON_IT + ON_SHELF)
	for i in behind.size():
		var gap := (WIDTH - 8.0) / ON_SHELF
		draw_texture(behind[i], Vector2(floorf(4 + gap * i + (gap - 16.0) / 2.0), 4))
	draw_rect(Rect2(0, TOP, WIDTH, HEIGHT - TOP), Color("733e39"))
	draw_rect(Rect2(0, TOP, WIDTH, 3), Color("b86f50"))
	draw_rect(Rect2(0, TOP + 3, WIDTH, 1), Color("3e2731"))
	for x in range(0, int(WIDTH), 24):
		draw_rect(Rect2(x, TOP + 4, 1, HEIGHT - TOP - 4), Color("3e2731"))
	var front := _things.slice(0, ON_IT)
	for i in front.size():
		var gap := WIDTH / front.size()
		draw_texture_rect(front[i], Rect2(floorf(gap * i + (gap - 32.0) / 2.0), TOP - 30.0, 32, 32), false)
