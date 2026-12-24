class_name CounterArt
extends Control
## A counter with what's for sale on it (issue #1070): the goods stall, the
## restaurant and the craft bench. The first few things at twice the size on
## the counter, the rest on shelves behind. The things are the game's own
## 16 px pictures, so the illustrator's show here too.
##
## With a `sheet` someone stands behind it (Deovandski, 2026-12-24): the goods
## vendor scooping salt or the cook tossing a fish, in the town's colours
## (Styles.goods_vendor_sheet, cook_sheet), twice the size and playing by
## itself; with Reduce flashing and motion they stand still. The craft bench
## has nobody: Sinoi works there himself.
##
##   var counter := CounterArt.new(Styles.cook_sheet("Sanbi"))
##   counter.show_things([tex, tex])   # when the open tab changes

const WIDTH := 144.0
const HEIGHT := 72.0
const TOP := 50.0        # the counter's top edge
const ON_IT := 4
const ON_SHELF := 7
## With someone behind it: taller, two shelves beside them, two things in front.
const TALL := 104.0
const TALL_TOP := 82.0
const TALL_ON_IT := 2
const SLOTS := [Vector2(4, 6), Vector2(22, 6), Vector2(40, 6), Vector2(4, 28), Vector2(22, 28), Vector2(40, 28)]
const KEEPER_X := 48.0
const ZOOM := 2.0
const STILL := 0         # the frame shown with Reduce flashing and motion

var _things: Array = []
var _keeper: Sheet
var _tag := ""
var _t := 0.0
var _shown := -1


func _init(sheet := "") -> void:
	if sheet != "":
		_keeper = Sheet.open(sheet)
		_tag = str(_keeper.tags.keys()[0]) if _keeper != null and not _keeper.tags.is_empty() else ""
	custom_minimum_size = Vector2(WIDTH, TALL if _keeper != null else HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func show_things(list: Array) -> void:
	var seen := []
	for t in list:
		if t != null and not seen.has(t):
			seen.append(t)
	_things = seen
	queue_redraw()


## Whoever is behind the counter: the frame to show now.
func frame() -> int:
	if _keeper == null or AccessSettings.calm:
		return STILL
	return _keeper.frame_at(_tag, _t)


func _process(delta: float) -> void:
	_t += delta
	if _keeper != null and is_visible_in_tree() and frame() != _shown:
		queue_redraw()


func _draw() -> void:
	# The wall, the shelves and the counter, in the driftwood's browns.
	var tall := _keeper != null
	var high := TALL if tall else HEIGHT
	var top := TALL_TOP if tall else TOP
	draw_rect(Rect2(0, 0, WIDTH, high), Color("262b44"))
	for y in ([22.0, 44.0] if tall else [20.0]):
		draw_rect(Rect2(4, y, WIDTH - 8, 2), Color("733e39"))
		draw_rect(Rect2(4, y + 2, WIDTH - 8, 1), Color("3e2731"))
	var on_it := TALL_ON_IT if tall else ON_IT
	var behind := _things.slice(on_it, on_it + (SLOTS.size() if tall else ON_SHELF))
	for i in behind.size():
		var gap := (WIDTH - 8.0) / ON_SHELF
		draw_texture(behind[i], SLOTS[i] if tall else Vector2(floorf(4 + gap * i + (gap - 16.0) / 2.0), 4))
	if tall:
		_shown = frame()
		draw_set_transform(Vector2(KEEPER_X, top - _keeper.size.y * ZOOM), 0.0, Vector2(ZOOM, ZOOM))
		_keeper.draw(self, _shown, Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0, top, WIDTH, high - top), Color("733e39"))
	draw_rect(Rect2(0, top, WIDTH, 3), Color("b86f50"))
	draw_rect(Rect2(0, top + 3, WIDTH, 1), Color("3e2731"))
	for x in range(0, int(WIDTH), 24):
		draw_rect(Rect2(x, top + 4, 1, high - top - 4), Color("3e2731"))
	var front := _things.slice(0, on_it)
	for i in front.size():
		var gap := (56.0 if tall else WIDTH) / front.size()
		draw_texture_rect(front[i], Rect2(floorf(gap * i + (gap - 32.0) / 2.0), top - 30.0, 32, 32), false)
