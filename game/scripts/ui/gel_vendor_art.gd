class_name GelVendorArt
extends Control
## The Nari Gel shop's vendor (issue #1071; Deovandski: "introduce an
## animation cycle of a vendor with several Nari gels behind them"): grinding
## Nari behind the counter, then holding the new gel up while it glows, the
## shelves of gels behind, in the town's colours (Styles.gel_vendor_sheet).
## Twice the size, and it plays by itself; with Reduce flashing and motion
## the vendor stands still, the gel held up.
##
##   box.add_child(GelVendorArt.new("Sanbi"))

const TAG := "mix"
const ZOOM := 2.0
const STILL := 6   # the frame shown with Reduce flashing and motion

var _sheet: Sheet
var _t := 0.0
var _shown := -1


func _init(place := "") -> void:
	_sheet = Sheet.open(Styles.gel_vendor_sheet(place))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if _sheet != null:
		custom_minimum_size = _sheet.size * ZOOM


## The frame to show now.
func frame() -> int:
	if _sheet == null:
		return 0
	return STILL if AccessSettings.calm else _sheet.frame_at(TAG, _t)


func _process(delta: float) -> void:
	_t += delta
	if _sheet != null and is_visible_in_tree() and frame() != _shown:
		queue_redraw()


func _draw() -> void:
	if _sheet == null:
		return
	_shown = frame()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(ZOOM, ZOOM))
	_sheet.draw(self, _shown, Vector2.ZERO)
