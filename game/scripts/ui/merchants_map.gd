class_name MerchantsMap
extends Control
## The merchants on the world map (issue #462; Deovandski, 2026-12-09: "a
## world map view of them, more zoom out and nothing is clickable. The current
## city Sinoi, or travel circle, he is in is highlighted"; he picked A, the
## whole world): the map across the width, every market town with its hearts
## on a small badge, and a gold ring where Sinoi is, his town or, on the road,
## his circle. Nothing on it can be pressed. Its height follows its width.
##
##   var map := MerchantsMap.new(save)   # in a VBoxContainer

const RING := Color("ffd166")
const INK := Color("181425")

var _save: Dictionary
var _texture: Texture2D
var _ring := Vector2(-1, -1)   # where Sinoi is, as fractions of the map


func _init(save: Dictionary) -> void:
	_save = save
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	_ring = where_sinoi_is(save)


func _ready() -> void:
	_texture = Art.tex(MapView.ART)
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	var tall := floorf(size.x / 2.0)
	if not is_equal_approx(custom_minimum_size.y, tall):
		custom_minimum_size.y = tall
	queue_redraw()


## Where Sinoi is, as fractions of the map: on the road, the circle he's at
## (or the town he set out from, before the first circle); otherwise his town.
static func where_sinoi_is(save: Dictionary) -> Vector2:
	var play: Dictionary = save.get("play", {})
	var j: Dictionary = play.get("journey", {})
	if not j.is_empty():
		var trip := Travel.trip_for(str(j.get("from", "")), str(j.get("to", "")), str(j.get("way", Travel.DEFAULT_WAY)), int(j.get("set_out", 0)))
		var at := int(j.get("at", 0))
		if not trip.is_empty() and at >= 1:
			var i := at - 1
			for leg in trip.get("legs", []):
				var n := int(leg.circles)
				if i < n:
					var dots := Travel.circles(str(leg.from), str(leg.to), str(leg.get("via", "")))
					if dots.size() == n:
						return dots[i].at
					break
				i -= n
		return Travel.point(str(j.get("from", save.get("location", ""))))
	return Travel.point(str(save.get("location", "")))


func _draw() -> void:
	if _texture == null:
		return
	var scale := size.x / _texture.get_width()
	var drawn := _texture.get_size() * scale
	draw_texture_rect(_texture, Rect2(Vector2.ZERO, drawn), false)
	# The ring under the badges, so a badge never hides behind it.
	if _ring.x >= 0.0:
		var c := (_ring * drawn).round()
		draw_circle(c, 6.0, Color(INK, 0.6))
		draw_arc(c, 6.0, 0.0, TAU, 24, RING, 2.0)
		draw_circle(c, 2.5, RING)
	var font := ThemeDB.fallback_font
	for b in badges():
		var p := (Travel.point(str(b.place)) * drawn).round()
		draw_circle(p, 2.5, INK)
		draw_circle(p, 1.5, Color("eef6fa"))
		# A badge is an icon, then one or more pieces of text, each its own colour.
		var parts: Array = b.parts
		var w := 0.0
		for part in parts:
			w += font.get_string_size(str(part[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
		# The icon at its own size (the fish map's "?" is 7 x 7, #832), centred in the box's height.
		var icon := Vector2(b.icon.get_size())
		var box := Rect2((p + Vector2(-(w + icon.x + 2.0) / 2.0, 3.0)).round(), Vector2(w + icon.x + 2.0, 10.0))
		draw_rect(box, Color(0, 0, 0, 0.72))
		draw_texture_rect(b.icon, Rect2(box.position + Vector2(1, round((10.0 - icon.y) / 2.0)), icon), false)
		var x := box.position.x + icon.x + 1.0
		for part in parts:
			draw_string(font, Vector2(x, box.position.y + 8), str(part[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, part[1])
			x += font.get_string_size(str(part[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x


## The badges, one per place: {place, icon, parts: [[text, colour], …]}. The
## merchants' hearts here; FishPlacesMap gives the fish found and to find.
func badges() -> Array:
	var out := []
	for id in Merchants.places():
		var h := Merchants.hearts(_save, id)
		out.append({"place": id, "icon": HudIcons.icon("heart"),
			"parts": [[str(h), Color("ff8fa3") if h > 0 else Color("8b9bb4")]]})
	return out
