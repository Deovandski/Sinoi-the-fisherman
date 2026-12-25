class_name SinoiReaction
extends Control
## Sinoi reacting to a place he won't go to (issue #200): "cold" (freezing:
## Fuhrair, Old Fuhrair, Whiteland), "hot" (sweating: Sunland) or "scared"
## (Hifuna, Bahyum, Woodland, Newland). Loops the tag from characters/sinoi_react (48 x 48 frames, the
## same feet as sinoi.png), drawn at 1x so it stays crisp.
##
##   box.add_child(SinoiReaction.for_place("Fuhrair"))
##
## `sheet` picks another sheet with the same frames, such as the fishing
## sprite's idle loop for the fish pop-up (issue #290):
##
##   var s := SinoiReaction.new(); s.sheet = SinoiReaction.FISHING; s.tag = "idle"

const SHEET := "res://assets/placeholder/characters/sinoi_react"
const FISHING := "res://assets/placeholder/characters/sinoi"

var sheet := SHEET
var tag := "scared"
## When set, the control is this size and the frame stands on its bottom
## edge (the frames have empty space above his head).
var fit := Vector2.ZERO
var _sheet: Sheet
var _time := 0.0


## The reaction to Travel's reason for staying away from `id`.
static func for_place(id: String) -> SinoiReaction:
	var r := SinoiReaction.new()
	match Travel.off_limits_why(id):
		"cold":
			r.tag = "cold"
		"hot":
			r.tag = "hot"
		_:
			r.tag = "scared"
	return r


func _ready() -> void:
	_sheet = Sheet.open(sheet)
	custom_minimum_size = fit if fit != Vector2.ZERO else (_sheet.size if _sheet != null else Vector2(48, 48))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if _sheet == null or not _sheet.has_tag(tag):
		return
	var at := ((size - _sheet.size) / 2.0).floor()
	if fit != Vector2.ZERO:
		at.y = size.y - _sheet.size.y
	_sheet.draw(self, _sheet.frame_at(tag, _time), at)
