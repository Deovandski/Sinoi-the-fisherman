class_name FitButton
extends Button
## A Button (issue #346): one line when there's room; when its words are wider
## than the screen, the caption wraps and the button grows taller. It never
## cuts its text. Make one with UiParts.button() (or small_button,
## back_button); put two or more side by side in UiParts.flow_row().
##
##   row.add_child(UiParts.button(tr("Borrow"), _borrow))
##
## Its narrowest is one line of its caption, but never wider than the screen
## less a margin, so a row of these flows onto a second line instead of
## pushing past the edge.

## Space kept clear at the screen's sides.
const MARGIN := 8.0

var narrow := false    # takes the width it's given and wraps in it (ListPair's rows)

var _measured_at := -1.0
var _own_min := 0.0   # the least width this button set itself


func _init(p_text := "", p_size := 7) -> void:
	text = p_text
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	clip_text = false
	text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	focus_mode = Control.FOCUS_NONE
	add_theme_font_size_override("font_size", p_size)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_DRAW:
			_refit()
			# Godot wraps the caption at the width it's drawn at, and measures
			# the button's height from that: drawn wider than last time, it's
			# measured again (two lines become one).
			if not is_equal_approx(size.x, _measured_at):
				_measured_at = size.x
				update_minimum_size.call_deferred()
		NOTIFICATION_RESIZED, NOTIFICATION_THEME_CHANGED, NOTIFICATION_TRANSLATION_CHANGED, NOTIFICATION_ENTER_TREE:
			_refit()


func _refit() -> void:
	if not is_inside_tree() or narrow or has_meta("money_row"):
		return   # a money button is sized by Money, around its words
	var shown := atr(text) if auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED else text
	var room := _room()
	var want := minf(natural_width(self, shown), room)
	var asked := custom_minimum_size.x
	if not is_equal_approx(asked, _own_min) and asked >= want:
		return   # the caller asked for a wider button: that's fine
	if not is_equal_approx(asked, want):
		_own_min = want
		_widen.call_deferred(want)


## The widest it may be: the screen, less a margin and what the cards it sits
## in keep for their own frames, so a long caption in a card wraps inside it
## instead of pushing the card past the screen's edge. A column of a set width
## (the map's town panel) says so in its "column_width" meta.
func _room() -> float:
	var frames := 0.0
	var room := INF
	var node := get_parent()
	while node is Control:
		if node.has_meta("column_width"):
			room = minf(room, float(node.get_meta("column_width")) - frames)
		if node is PanelContainer:
			frames += (node as PanelContainer).get_theme_stylebox("panel").get_minimum_size().x
		elif node is MarginContainer:
			frames += node.get_theme_constant("margin_left") + node.get_theme_constant("margin_right")
		node = node.get_parent()
	return minf(room, get_viewport_rect().size.x - MARGIN - frames)


## Its width only: its height is TapSizer's.
func _widen(want: float) -> void:
	custom_minimum_size.x = want


## A narrow one ("‹", "X") answers a press a little around it too.
func _has_point(point: Vector2) -> bool:
	return TapSize.has_point(self, point)


## How wide `b` is with `shown` on one line: its frame, its icon and its words.
static func natural_width(b: Button, shown: String) -> float:
	var box := b.get_theme_stylebox("normal")
	var w := box.get_minimum_size().x if box != null else 8.0
	var font := b.get_theme_font("font")
	if font != null and shown != "":
		w += FitLabel.widest_line(shown, font, b.get_theme_font_size("font_size"))
	if b.icon != null:
		w += b.icon.get_width() + (b.get_theme_constant("h_separation") if shown != "" else 0)
	return ceilf(w) + 1.0
