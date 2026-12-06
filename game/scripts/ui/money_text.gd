class_name MoneyText
extends RichTextLabel
## Words with money in them (issue #346): one rich text label with the balls
## drawn inside it, so it wraps between words like any other text ("Pegar 1
## [ball] emprestado" never pushes past the screen). Tapping an amount opens
## the money panel (MoneyInfo). Made by Money.text(); Money.button() puts one
## inside a button.
##
##   box.add_child(Money.text(tr("Travel: %s"), [25]))
##   var debt := Money.text(tr("You owe Forway %s"), [owed], 8, Color("ffd166"))
##   debt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
##
## A count and its ball never split across two lines (a word joiner holds
## them together). Its narrowest is its widest word or amount, so it never
## breaks a word.

const JOIN := "⁠"

var format := ""
var amounts: Array = []
var font_size := 8
var color := Color("eef6fa")
var interactive := true

var _key := ""


func _init(p_format := "%s", p_amounts: Array = [], p_font_size := 8, p_color := Color("eef6fa"), p_interactive := true) -> void:
	format = p_format
	amounts = p_amounts
	font_size = p_font_size
	color = p_color
	interactive = p_interactive
	bbcode_enabled = false
	fit_content = true
	scroll_active = false
	selection_enabled = false
	meta_underlined = false
	# Money on its own ("%s") stays on one line; with words, it wraps.
	autowrap_mode = TextServer.AUTOWRAP_OFF if p_format.strip_edges() == "%s" else TextServer.AUTOWRAP_WORD_SMART
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS if p_interactive else Control.MOUSE_FILTER_IGNORE
	add_theme_font_size_override("normal_font_size", p_font_size)
	add_theme_color_override("default_color", p_color)
	meta_clicked.connect(_on_meta)
	_build()


## Shows other amounts in the same words.
func set_amounts(p_amounts: Array) -> void:
	amounts = p_amounts
	_build()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_ENTER_TREE, NOTIFICATION_THEME_CHANGED, NOTIFICATION_TRANSLATION_CHANGED]:
		_fit_width()


func _build() -> void:
	clear()
	var parts := format.split("%s")
	for i in parts.size():
		if parts[i] != "":
			add_text(parts[i])
		if i < parts.size() - 1:
			var amount := int(amounts[i]) if i < amounts.size() else 0
			if interactive:
				push_meta(amount)
			var pieces := Money.split(amount)
			for p in pieces.size():
				if p > 0:
					add_text(" ")
				add_text(str(pieces[p][0]) + JOIN)
				add_image(Money.icon(str(pieces[p][1])), Money.ICON, Money.ICON, Color.WHITE, INLINE_ALIGNMENT_CENTER, Rect2(), null, false, Money.ball_name(str(pieces[p][1])))
			if interactive:
				pop()
	_key = ""
	_fit_width()


## Narrowest it may get: its widest word, or its widest "count + ball".
func _fit_width() -> void:
	var font := get_theme_font("normal_font")
	if font == null:
		return
	var key := "%s|%s|%d" % [format, str(amounts), font_size]
	if key == _key:
		return
	_key = key
	var w := 0.0
	if autowrap_mode == TextServer.AUTOWRAP_OFF:
		w = 0.0   # one line: RichTextLabel measures it itself (fit_content)
	else:
		w = FitLabel.widest_word(format.replace("%s", " "), font, font_size)
		for a in amounts:
			for piece in Money.split(int(a)):
				var piece_w := font.get_string_size(str(piece[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + Money.ICON
				w = maxf(w, piece_w)
	custom_minimum_size.x = ceilf(w)


func _on_meta(meta: Variant) -> void:
	if interactive:
		MoneyInfo.show_for(self, int(meta))
