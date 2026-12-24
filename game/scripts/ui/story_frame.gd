class_name StoryFrame
extends Control
## One shape for the scenes that tell something (white paper chapter 16,
## "Story"): the picture, and nothing in its way, with the words and the way
## on. Upright, the words stand under the picture, in the middle of the
## screen, and scroll together when they're long. On a wide screen the picture
## has the left half and the words the right. The endings, the collapse and
## the True Sanbi King use it; the Winga mails and the opening draw their own.
##
##   var story := StoryFrame.new(Color("0b0d18"))
##   add_child(story)
##   story.show_image(tex)              # or story.picture(control)
##   story.words.add_child(UiParts.paragraph(tr("…")))

const SIDE := 6.0
const GAP := 6

var words := VBoxContainer.new()   # the caller fills it: the lines, then the buttons

var _picture: Control
var _image: TextureRect            # show_image()'s, when it's art to be fitted
var _stack := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _laid := Vector2.ZERO


func _init(ground := Color("0b0d18")) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := ColorRect.new()
	bg.color = ground
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	add_child(_scroll)
	_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL   # in the middle; it scrolls when it's too tall
	_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	_stack.add_theme_constant_override("separation", GAP)
	_scroll.add_child(_stack)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", int(SIDE))
	pad.add_theme_constant_override("margin_right", int(SIDE))
	pad.add_theme_constant_override("margin_bottom", 2)
	words.add_theme_constant_override("separation", GAP)
	pad.add_child(words)
	_stack.add_child(pad)
	resized.connect(_lay_out)


## The picture: anything with a size of its own.
func picture(art: Control) -> void:
	if _picture != null:
		_picture.get_parent().remove_child(_picture)
		_picture.queue_free()
	_picture = art
	_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_stack.add_child(_picture)
	_stack.move_child(_picture, 0)
	_laid = Vector2.ZERO
	_lay_out()


## A drawing. Pixel art shows at its own size; `smooth` art (the series'
## illustrations) is fitted to the room there is.
func show_image(tex: Texture2D, smooth := false) -> TextureRect:
	if _image != null:
		_image.texture = tex
		return _image
	var rect := TextureRect.new()
	rect.texture = tex
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if smooth:
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	else:
		rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture(rect)
	_image = rect
	_laid = Vector2.ZERO
	_lay_out()
	return rect


func _lay_out() -> void:
	if size == _laid or size.x <= 0.0:
		return
	_laid = size
	var wide := ScreenFit.landscape(size) and _picture != null
	var half := floorf(size.x / 2.0)
	_scroll.offset_left = half if wide else 0.0
	_scroll.offset_top = 4.0
	if _picture == null:
		return
	var home: Node = self if wide else _stack
	if _picture.get_parent() != home:
		_picture.get_parent().remove_child(_picture)
		home.add_child(_picture)
		if not wide:
			home.move_child(_picture, 0)
	var fitted := _image != null and _image.expand_mode == TextureRect.EXPAND_IGNORE_SIZE
	var tall := 0.0
	if fitted and _image.texture != null and _image.texture.get_width() > 0:
		tall = roundf((size.x - (0.0 if not wide else half + SIDE * 2.0)) * _image.texture.get_height() / float(_image.texture.get_width()))
	if fitted:
		_image.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_image.custom_minimum_size = Vector2(0, tall)
	if wide:
		# In the middle of the left half.
		var room := Vector2(half - SIDE * 2.0, size.y)
		var need := Vector2(room.x, minf(tall, room.y)) if fitted else _picture.get_combined_minimum_size()
		_picture.custom_minimum_size = need if fitted else _picture.custom_minimum_size
		_picture.size = need
		_picture.position = Vector2(roundf((half - need.x) / 2.0), roundf((size.y - need.y) / 2.0))
