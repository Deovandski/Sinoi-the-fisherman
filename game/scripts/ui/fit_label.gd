class_name FitLabel
extends Label
## A Line of text (issue #346): a title, a header, a status line. When it
## doesn't fit, it shrinks one font size at a time (never below MIN_SIZE);
## if it still doesn't fit, it wraps to a second line. Never cut, never "...".
## Make one with UiParts.line(); see UiParts for the three kinds of text.
##
##   var title := UiParts.line(tr("Sanbi Embassy"), 10, Color("ffd166"))
##   row.add_child(title)      # fills the row's spare width (EXPAND_FILL)
##
## Its narrowest is its widest word at MIN_SIZE, so a word is never broken and
## the row around it never runs off the screen.

const MIN_SIZE := 6

## The size it's drawn at when there's room.
var full_size := 8:
	set(value):
		full_size = value
		_refit()
var min_size := MIN_SIZE
## A short name in a box that grows with it (the Time Keeper's half timehunk):
## its narrowest is the whole line at full size, so it never wraps or shrinks,
## not even in Chinese, Japanese or Thai, which could wrap between any letters.
var one_line := false

var _applied := -1    # the font size this label set itself
var _own_min := 0.0   # the least width this label set itself (a caller's own wins)


func _init(p_text := "", p_size := 8, p_color := Color("eef6fa")) -> void:
	text = p_text
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	clip_text = false
	text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_color_override("font_color", p_color)
	full_size = p_size


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_RESIZED, NOTIFICATION_DRAW, NOTIFICATION_THEME_CHANGED, NOTIFICATION_TRANSLATION_CHANGED, NOTIFICATION_ENTER_TREE:
			_refit()


## Picks the biggest size that fits on one line in today's width. Runs when
## the text, the width or the language changes (a redraw follows each).
func _refit() -> void:
	# A caller that sets the font size itself (add_theme_font_size_override)
	# sets the size it starts from.
	if _applied != -1 and has_theme_font_size_override("font_size") and get_theme_font_size("font_size") != _applied:
		var asked := get_theme_font_size("font_size")
		_applied = -1
		full_size = asked
		return
	var shown := atr(text) if auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED else text
	# Measured every time (a few string widths): the font itself can change
	# under it (the language's fallback fonts) without a notification.
	var font := get_theme_font("font")
	if font == null:
		return
	var floor_size := mini(min_size, full_size)
	var pick := floor_size
	for s in range(full_size, floor_size - 1, -1):
		if size.x <= 1.0 or widest_line(shown, font, s) <= size.x + 0.5:
			pick = s
			break
	_applied = pick
	if get_theme_font_size("font_size") != pick:
		add_theme_font_size_override("font_size", pick)
		# A size picked while the label is being drawn asks for a redraw that
		# Godot drops, and the last word stayed hidden ("Settings › About").
		update_minimum_size.call_deferred()
		queue_redraw.call_deferred()
	var narrowest := ceilf(widest_line(shown, font, full_size) if one_line else widest_word(shown, font, floor_size))
	var asked := custom_minimum_size.x
	if not is_equal_approx(asked, _own_min) and asked >= narrowest:
		return   # the caller set a width of its own, and the words fit in it
	if not is_equal_approx(asked, narrowest):
		_own_min = narrowest
		set_deferred("custom_minimum_size", Vector2(narrowest, custom_minimum_size.y))


static func widest_line(t: String, font: Font, font_size: int) -> float:
	var w := 0.0
	for one in t.split("\n"):
		w = maxf(w, font.get_string_size(one, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	return w


## The widest word (split at spaces). Scripts written without spaces (Chinese,
## Japanese, Thai) wrap between letters, so their words count two letters.
static func widest_word(t: String, font: Font, font_size: int) -> float:
	var w := 0.0
	for one in t.replace("\n", " ").split(" ", false):
		var word_w := font.get_string_size(one, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if _no_spaces_script(one):
			word_w = minf(word_w, font.get_string_size(one.left(2), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
		w = maxf(w, word_w)
	return w


static func _no_spaces_script(word: String) -> bool:
	for i in word.length():
		var c := word.unicode_at(i)
		if (c >= 0x0E00 and c <= 0x0E7F) or (c >= 0x3000 and c <= 0x9FFF) or (c >= 0xFF00 and c <= 0xFFEF):
			return true
	return false
