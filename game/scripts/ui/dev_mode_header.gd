class_name DevModeHeader
extends Control
## Dev Mode's top (#620; Deovandski: "pull in the sprite of Deovandski on a
## hammock from Deovandski website traveler minigame and have him say 'Howdy
## there partner!'"): the home screen's sunset cut to a strip, with Deo's
## hammock (PixelHammock) on two poles and his words in a bubble. Since #622
## ("remove sinoi from the render. Also the boat too. Have me on a hammock by
## the pier") the sunset is menu/dev_pier (tools/mock_art.py: no boat, no
## Sinoi, a pier out from the left), the poles stand on the pier, and his
## line drops into the sea past the pier's end.
##
##   var head := DevModeHeader.new()
##   head.custom_minimum_size = Vector2(0, DevModeHeader.HEIGHT)
##   parent.add_child(head)

const HEIGHT := 112.0
const SHEET := "res://assets/placeholder/menu/dev_pier"
## Where the hammock's middle goes across the art, and the pier's deck (its
## top row), from the art's top-left (tools/mock_art.py: DEV_PIER_*).
const HAMMOCK_MID := 108.0
const DECK := 290.0

var _scene: MenuScene
var _deo: PixelHammock
var _bubble: Control


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene = MenuScene.new()
	_scene.sheet_path = SHEET
	_scene.tag = "idle"
	add_child(_scene)
	_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_deo = PixelHammock.new()
	# The rod over his middle, its tip past the pier's end, the line into the sea.
	_deo.rod_tip = Vector2(80, 2)
	_deo.line_to = Vector2(86, 54)
	add_child(_deo)
	_bubble = Control.new()
	_bubble.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.draw.connect(_draw_bubble)
	add_child(_bubble)
	resized.connect(_place)
	_place.call_deferred()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_bubble.queue_redraw()


## The boat near the strip's bottom; the hammock over it.
func _place() -> void:
	# The deck sits 22 px above the strip's bottom, the posts under it.
	_scene.horizon_at = size.y - 22.0 - (DECK - MenuScene.HORIZON)
	var art := _scene.origin()
	_deo.position = (art + Vector2(HAMMOCK_MID - PixelHammock.GW / 2.0, DECK - PixelHammock.GH)).round()


## "Howdy there partner!" in a bubble over his head, its tail pointing at him.
func _draw_bubble() -> void:
	var words := tr("Howdy there partner!")
	var font := ThemeDB.fallback_font
	var fs := AccessSettings.text_size(7)
	var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 8.0
	var h := fs + 6.0
	var head := _deo.position + Vector2(16, 6)
	var box := Rect2(Vector2(head.x - 6.0, head.y - h - 14.0), Vector2(w, h))
	box.position.x = clampf(box.position.x, 2.0, maxf(2.0, size.x - w - 2.0))
	box.position.y = maxf(box.position.y, 2.0)
	var ink := Color("262b44")
	_bubble.draw_rect(box.grow(1.0), ink)
	_bubble.draw_rect(box, Color("f4f4f4"))
	var tail := PackedVector2Array([Vector2(head.x - 1.0, box.end.y), Vector2(head.x + 4.0, box.end.y), Vector2(head.x + 1.0, box.end.y + 6.0)])
	_bubble.draw_colored_polygon(tail, Color("f4f4f4"))
	_bubble.draw_string(font, (box.position + Vector2(4.0, h / 2.0 + fs / 2.0 - 1.0)).round(), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
