extends Node
## Accessibility that needs a node (issue #610): Larger text, which turns
## every text a size up as it comes onto the screen, and Sound cues on
## screen, a short line of words at the bottom for sounds that tell the
## player something. The settings themselves are AccessSettings.
##
##   Access.caption("bite")   # shows "Bite!" for a moment, when captions are on

const CAPTION_TIME := 1.4

var _layer: CanvasLayer
var _caption: Label
var _caption_left := 0.0


func _ready() -> void:
	AccessSettings.load_settings()
	get_tree().node_added.connect(_on_node_added)
	_layer = CanvasLayer.new()
	_layer.layer = 120
	add_child(_layer)
	_caption = Label.new()
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caption.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caption.offset_bottom = -24
	_caption.add_theme_font_size_override("font_size", 8)
	_caption.add_theme_color_override("font_color", Color("fee761"))
	_caption.add_theme_color_override("font_outline_color", Color("181425"))
	_caption.add_theme_constant_override("outline_size", 3)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.visible = false
	_layer.add_child(_caption)
	set_process(false)


## Shows the words for sound `name` (Sound cues on screen), if it has some.
func caption(name: String) -> void:
	var words := AccessSettings.caption(name)
	if words == "":
		return
	_caption.text = "♪ " + tr(words)
	_caption.visible = true
	_caption_left = CAPTION_TIME
	set_process(true)


func _process(delta: float) -> void:
	_caption_left -= delta
	if _caption_left <= 0.0:
		_caption.visible = false
		set_process(false)


## Larger text: a control's own font size goes a size up once, as it comes
## onto the screen (FitLabel's full size, so it still shrinks to fit).
func _on_node_added(node: Node) -> void:
	if not AccessSettings.large_text or not node is Control:
		return
	# Held weakly: one freed before the deferred call is skipped quietly.
	var ref: WeakRef = weakref(node)
	(func():
		var c := ref.get_ref() as Node
		if c != null:
			_grow(c)).call_deferred()


func _grow(node: Node) -> void:
	if not is_instance_valid(node) or node.has_meta("access_text"):
		return
	node.set_meta("access_text", true)
	var c := node as Control
	if c is FitLabel:
		(c as FitLabel).full_size = AccessSettings.text_size((c as FitLabel).full_size)
	elif c.has_theme_font_size_override("font_size"):
		c.add_theme_font_size_override("font_size", AccessSettings.text_size(c.get_theme_font_size("font_size")))
