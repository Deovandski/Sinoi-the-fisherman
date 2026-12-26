class_name HeaderMiddle
extends Container
## The world map's header between Sinoi's battery and Settings (Deovandski,
## 2026-12-25: "right in the top middle of the screen where the money appears,
## make sure that text is always centered. Between the two battery status"):
## `middle` (his balls) in the middle of the screen, whatever is beside it,
## `first` (the town's name) at the reading side and `last` (the device's
## battery) at the end. Where the middle of the screen is taken (a long name on
## a small phone), `middle` moves only as far as it must.
##
##   var row := HeaderMiddle.new()
##   row.show_parts(town_name, purse, device_battery)   # any may be null but the middle

const GAP := 4.0

var first: Control
var middle: Control
var last: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func show_parts(a: Control, b: Control, c: Control) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	first = a
	middle = b
	last = c
	for part in [a, b, c]:
		if part != null:
			add_child(part)
	update_minimum_size()
	queue_sort()


func _get_minimum_size() -> Vector2:
	var out := Vector2.ZERO
	for part in [first, middle, last]:
		if part != null and part.visible:
			var m: Vector2 = part.get_combined_minimum_size()
			out = Vector2(out.x + m.x + (GAP if out.x > 0.0 else 0.0), maxf(out.y, m.y))
	return out


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_lay_out()


func _process(_delta: float) -> void:
	# The middle of the screen moves in this row as the button before it changes.
	if middle != null and not is_equal_approx(_middle_at(), middle.position.x):
		queue_sort()


## Where `middle` starts: in the middle of the screen, or as near as the parts
## beside it let it.
func _middle_at() -> float:
	var w := middle.get_combined_minimum_size().x
	var rtl := is_layout_rtl()
	var before := first.get_combined_minimum_size().x + GAP if first != null and first.visible else 0.0
	var after := last.get_combined_minimum_size().x + GAP if last != null and last.visible else 0.0
	var from := after if rtl else before
	var to := size.x - (before if rtl else after) - w
	var want := get_viewport_rect().size.x / 2.0 - global_position.x - w / 2.0
	return roundf(clampf(want, from, maxf(from, to)))


func _lay_out() -> void:
	if middle == null:
		return
	var rtl := is_layout_rtl()
	var x := _middle_at()
	var w := middle.get_combined_minimum_size().x
	_put(middle, x, w)
	if last != null and last.visible:
		var lw := last.get_combined_minimum_size().x
		_put(last, 0.0 if rtl else size.x - lw, lw)
	if first != null and first.visible:   # up to the middle, shrinking to fit
		_put(first, x + w + GAP if rtl else 0.0, (size.x - x - w - GAP) if rtl else (x - GAP))


## In the middle of the row's height, at `x` on the screen (mirrored or not).
func _put(part: Control, x: float, w: float) -> void:
	var h := part.get_combined_minimum_size().y
	part.size = Vector2(w, h)
	part.position = Vector2(x, (size.y - part.size.y) / 2.0).round()
