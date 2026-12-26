class_name WheelDialog
extends OverlayPanel
## What one slice of a place's wheel opens (WheelMenu): its name, the purse and
## an X on top, and under them what there is to do, scrolling when it's long.
## The town and the wheel stay behind it (Deovandski, 2026-12-26: "the options
## would be in a dialog instead of taking the whole screen"). WheelMenu fills
## it again after every deal.

const WIDE := 230.0          # on a wide screen, at most
const SHARE := 0.62          # of a wide screen's width
const SIDES := 8.0           # an upright screen's room on each side

var title := ""
var icon: Texture2D
var careful := false         # A could sign something here: a controller starts on the X
var fill := Callable()       # fill.call(box)
var left := Callable()       # it closed

var _x: Button
var _fitted := Vector2.ZERO
var _purse := Money.new(0, 8, Color("ffd166"))


func build() -> void:
	super.build()
	(get_child(0) as ColorRect).color.a = 0.45   # the wheel's own dim is under it
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	if icon != null:
		var pic := TextureRect.new()
		pic.texture = icon
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pic)
	row.add_child(UiParts.line(title, 9, Color("f3e3b3")))
	row.add_child(_purse)
	_x = UiParts.small_button("X", close)
	_x.tooltip_text = tr("Close")
	_x.add_to_group("close_button")
	row.add_child(_x)
	pin_header(row)
	resized.connect(_widen)
	_widen()
	refill()


## Filled again, its words can wrap once more after the panel measured itself.
func _process(_delta: float) -> void:
	var want := box.get_combined_minimum_size()
	if want != _fitted:
		_fitted = want
		_center()


func _widen() -> void:
	box.custom_minimum_size.x = (minf(size.x * SHARE, WIDE) if ScreenFit.landscape(size) else size.x - SIDES * 2.0) - 12.0


func refill() -> void:
	_purse.amount = int(get_node("/root/SaveManager").data.get("pearls", 0))
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	fill.call(box)
	# After a deal the next press mustn't sign something else.
	var pad := get_node_or_null("/root/PadInput")
	if careful and pad != null and is_inside_tree():
		pad.go_to.call_deferred(pad_first())


## Where a controller starts: the marked button, else the first that works; on
## a careful one, or with nothing to do, the X.
func pad_first() -> Control:
	var buttons := box.find_children("*", "BaseButton", true, false).filter(func(b): return not b.disabled)
	for b in buttons:
		if b.has_meta("pad_start"):
			return b
	return _x if careful or buttons.is_empty() else buttons[0]


func close() -> void:
	super.close()
	if left.is_valid():
		left.call()
