class_name TownPicture
extends Button
## A town as a framed picture (white paper chapter 9, "Choosing a town"): its
## city view made small, under today's weather. A land with no view shows
## Sinoi and what he thinks of it. The strip has a small one and the card a
## big one; pressing it is up to whoever made it.
##
##   var pic := TownPicture.new("Forway", Vector2(150, 94))
##   pic.pressed.connect(…)

const FRAME := Color("f3e3b3")

var place := ""
var weather: WeatherOverlay
var _view: Control   # what's inside the frame


func _init(p_place: String, p_size: Vector2, day := 0) -> void:
	place = p_place
	custom_minimum_size = p_size
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	focus_mode = Control.FOCUS_NONE
	set_meta("no_pad_focus", true)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("16203a")
		box.border_color = Color.WHITE if state in ["hover", "hover_pressed"] else FRAME
		box.set_border_width_all(1)
		add_theme_stylebox_override(state, box)
	_view = Control.new()
	_view.clip_contents = true
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:
		_view.set_offset(side, 1.0)
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		_view.set_offset(side, -1.0)
	add_child(_view)
	var tex := CityViews.small(place)
	if tex == null:
		var me := SinoiReaction.for_place(place)
		me.fit = Vector2(48, 48)
		# All of him, or his head and shoulders in the strip's small one.
		me.position = Vector2(floorf((p_size.x - 48.0) / 2.0) - 1.0, p_size.y - 50.0 if p_size.y >= 48.0 else -14.0)
		_view.add_child(me)
		return
	var pic := TextureRect.new()
	pic.texture = tex
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.add_child(pic)
	if day > 0:
		weather = WeatherOverlay.new()
		weather.kind = Weather.at(day, place)
		weather.still = AccessSettings.calm
		weather.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_view.add_child(weather)


## A small picture or sign in one of its corners.
func badge(c: Control, corner: int) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.set_anchors_and_offsets_preset(corner, Control.PRESET_MODE_MINSIZE, 2)


## As a FitButton: a small one answers a press a little around it too.
func _has_point(point: Vector2) -> bool:
	return TapSize.has_point(self, point)
