class_name HintChip
extends PanelContainer
## A chip with an icon and a word or two (issue #462): a hint where a number
## would be too exact ("Almost", "Rides: often"), in the fish and notice
## chips' colours (a dark tile with a coloured frame). Hold it for the
## sentence it stands for. The words are a Line (UiParts.small_label), so a
## long translation shrinks and wraps instead of running off the screen.
## Put several in a UiParts.flow_row().
##
##   row.add_child(HintChip.new(HudIcons.icon("heart"), tr("Almost"), Color("ff8fa3"), tr("Sanbi"), tr("Almost at the next heart.")))

## Space kept clear at the screen's sides.
const MARGIN := 24.0

var _words: FitLabel


func _init(icon: Texture2D, text: String, color: Color, title := "", sentence := "") -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("22305a")
	style.border_color = color.darkened(0.35)
	style.set_border_width_all(1)
	style.content_margin_left = 2
	style.content_margin_right = 3
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := TextureRect.new()
	pic.texture = icon
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	_words = UiParts.small_label(color)
	_words.text = text
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.size_flags_horizontal = Control.SIZE_FILL
	row.add_child(_words)
	add_child(row)
	mouse_filter = Control.MOUSE_FILTER_STOP if sentence != "" else Control.MOUSE_FILTER_IGNORE
	if sentence != "":
		Explain.attach(self, title, sentence, icon)


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE or what == NOTIFICATION_TRANSLATION_CHANGED or what == NOTIFICATION_RESIZED:
		_one_line()


## The words on one line when the screen has room (a Line's narrowest is its
## widest word, which would break a chip after every word), never wider than
## the screen less a margin, where they shrink and wrap as any Line does.
func _one_line() -> void:
	if _words == null or not is_inside_tree():
		return
	var font := _words.get_theme_font("font")
	if font == null:
		return
	var want := ceilf(font.get_string_size(_words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _words.full_size).x)
	want = minf(want, get_viewport_rect().size.x - MARGIN)
	if not is_equal_approx(_words.custom_minimum_size.x, want):
		_words.custom_minimum_size.x = want
