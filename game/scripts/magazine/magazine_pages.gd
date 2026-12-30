class_name MagazinePages
extends RefCounted
## Draws the blocks of a page of Tight Lines (issue #1167) as controls, small
## enough each to be moved whole from one leaf to the next: magazine_screen.gd
## measures them and fills its leaves. Text is dark on the magazine's paper.
##
##   MagazinePages.blocks(page, save, width, go)   # -> Array[Control], in order
##
## `go` is called with a page's place in Magazine.pages() (the contents page).
## A block with the meta "keep_with_next" (a heading) never ends a leaf.

const PAPER := Color("fffaf0")
const INK := Color("1a1c2c")
const PRO := Color("7d1c28")
const COLOURS := {   # a page's colour, and its dark: site/magazine.css has the same
	"sea": [Color("0099db"), Color("124e89")],
	"coral": [Color("e43b44"), Color("7d1c28")],
	"gold": [Color("f77622"), Color("8a3a16")],
	"kelp": [Color("3e8948"), Color("193c3e")],
	"hash": [Color("68386c"), Color("2c1836")],
}
const YELLOW := Color("fee761")
const SHOT := 56.0          # a mini-game's picture
const POSTER_COLUMN := 52.0   # the narrowest a fish on the poster gets


static func colour(page: Dictionary, dark := false) -> Color:
	return COLOURS.get(str(page.get("colour", "sea")), COLOURS.sea)[1 if dark else 0]


static func blocks(page: Dictionary, save: Dictionary, width: float, go: Callable) -> Array[Control]:
	var out: Array[Control] = []
	for b in page.get("blocks", []):
		match str(b.kind):
			"p":
				out.append(words(str(b.text)))
			"h":
				out.append(heading(str(b.text), colour(page)))
			"tip", "secret", "warn":
				out.append(_box(str(b.kind), str(b.text)))
			"steps", "list":
				for i in (b.items as Array).size():
					out.append(_item(str(b.items[i]), str(i + 1) if b.kind == "steps" else "", colour(page)))
			"table":
				for i in (b.rows as Array).size():
					out.append(_row(b.rows[i], i % 2 == 0, page))
			"pic":
				out.append(_pic(str(b.pic), str(b.caption), width))
			"letters":
				out.append(_kept(heading_text(Magazine.word("letters"), colour(page))))
				for l in b.letters:
					out.append(_letter(l))
			"contents":
				# Rows without a gap, a few together: a leaf holds more of them.
				var some: VBoxContainer
				for i in Magazine.pages().size():
					if i % 3 == 0:
						some = _column(0)
						out.append(some)
					some.add_child(_entry(i, go))
			"cards":
				if str(b.look) == "fish":
					out.append_array(_poster(b.cards, page, width))
				else:
					for c in b.cards:
						out.append(_card(c, str(b.look), save, page, width))
	return out


# ------------------------------------------------------------------ small pieces

static func words(english: String, size := 7, tint := INK) -> Label:
	return plain(Magazine.text(english), size, tint)


## The same for text that's already in the player's language.
static func plain(text: String, size := 7, tint := INK) -> Label:
	var l := UiParts.paragraph(text, size, tint)
	l.add_theme_constant_override("line_spacing", -1)
	return l


static func heading(english: String, tint: Color) -> Control:
	return _kept(heading_text(Magazine.text(english), tint))


static func heading_text(text: String, tint: Color) -> Label:
	var l := plain(text, 9, tint)
	return l


static func _kept(c: Control) -> Control:
	c.set_meta("keep_with_next", true)
	return c


static func panel(ground: Color, edge := Color.TRANSPARENT, pad := 3) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = ground
	style.set_content_margin_all(pad)
	if edge.a > 0.0:
		style.border_color = edge
		style.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", style)
	return p


static func image(tex: Texture2D, box: Vector2, smooth := false) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.custom_minimum_size = box
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if smooth else CanvasItem.TEXTURE_FILTER_NEAREST
	t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return t


static func _column(gap := 1) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", gap)
	return v


## Hot tip!, Top secret or Careful!: a box in its own colours.
static func _box(kind: String, text: String) -> Control:
	var secret := kind == "secret"
	var warn := kind == "warn"
	var p := panel(Color("2c1836") if secret else Color("ffe3e0") if warn else YELLOW, Color("63c74d") if secret else Color("a22633") if warn else INK, 4)
	var v := _column()
	p.add_child(v)
	v.add_child(plain(Magazine.word(kind), 8, Color("63c74d") if secret else Color("a22633")))
	v.add_child(words(text, 7, Color("d7f7c0") if secret else INK))
	return p


## A line of a list: a star, or its number on a round badge.
static func _item(text: String, number: String, tint: Color) -> Control:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 3)
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(11 if number != "" else 7, 11)
	mark.draw.connect(func() -> void:
		if number == "":
			_star(mark, Vector2(3.5, 5.0), tint)
			return
		mark.draw_circle(Vector2(5.5, 5.5), 5.5, tint)
		var font := mark.get_theme_default_font()
		mark.draw_string(font, Vector2(0, 8), number, HORIZONTAL_ALIGNMENT_CENTER, 11, 7, Color.WHITE))
	row.add_child(mark)
	row.add_child(words(text))
	return row


static func _star(on: Control, at: Vector2, tint: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.UP.rotated(TAU * i / 10.0) * (3.5 if i % 2 == 0 else 1.5))
	on.draw_colored_polygon(points, tint)


## A row of a table: its short cells on one line, the last one under them.
static func _row(cells: Array, shaded: bool, page: Dictionary) -> Control:
	var tint := colour(page)
	var p := panel(PAPER.lerp(tint, 0.14) if shaded else PAPER, Color.TRANSPARENT, 2)
	var v := _column(0)
	p.add_child(v)
	var first := UiParts.flow_row(6)
	for i in cells.size() - 1:
		first.add_child(_parts(cells[i] if cells[i] is Array else [cells[i]], 8 if i == 0 else 7, colour(page, true) if i == 0 else INK))
	v.add_child(first)
	v.add_child(words(str(cells[-1])))
	return p


## Bits of text side by side, each translated on its own: "Asa" "5", or
## "Lake" "Day" "Light" and an amount with its pearl.
static func _parts(parts: Array, size: int, tint: Color, dotted := false) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 3)
	row.add_theme_constant_override("v_separation", 0)
	for i in parts.size():
		var part: Variant = parts[i]
		var text := Magazine.text(str(part)) if part is String else str((part as Dictionary).get("raw", part.get("pearls", "")))
		if dotted and i < parts.size() - 1 and part is String:
			text += " ·"
		var l := Label.new()
		l.text = text
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_color_override("font_color", tint)
		row.add_child(l)
		if part is Dictionary and part.has("pearls"):
			row.add_child(image(Money.icon("pearl"), Vector2(8, 8)))
	return row


## A picture as wide as the page, with its caption under it.
static func _pic(pic: String, caption: String, width: float) -> Control:
	var p := panel(INK, INK, 1)
	var v := _column(1)
	p.add_child(v)
	var tex := Magazine.picture(pic)
	var wide := width - 4.0
	if tex != null:
		# Small art (a stall, a scene at home) at most twice its size.
		var w := minf(wide, tex.get_width() * 2.0)
		v.add_child(image(tex, Vector2(0, roundf(w * tex.get_height() / tex.get_width()))))
	v.add_child(words(caption, 6, Color.WHITE))
	return p


static func _letter(l: Dictionary) -> Control:
	var v := _column(1)
	v.add_child(words(str(l.q), 7, Color("124e89")))
	v.add_child(words(str(l.from), 6, Color("4a5568")))
	v.add_child(words(str(l.a)))
	return v


## A line of the contents page: a button to its page, printed on the paper,
## its number in the colour of the page it leads to.
static func _entry(i: int, go: Callable) -> Control:
	var page: Dictionary = Magazine.pages()[i]
	var b := UiParts.button(Magazine.text(str(page.tab)), go.bind(i))
	var tint := colour(page)
	var dark := colour(page, true)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color.TRANSPARENT if state == "normal" else Color(tint, 0.25)
		style.border_color = Color(INK, 0.25)
		style.border_width_bottom = 1
		style.content_margin_left = 24
		style.content_margin_right = 24 if b.is_layout_rtl() else 3
		style.content_margin_top = 3
		style.content_margin_bottom = 3
		b.add_theme_stylebox_override(state, style)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, INK)
	b.draw.connect(func() -> void:
		var x := b.size.x - 19.0 if b.is_layout_rtl() else 1.0
		b.draw_rect(Rect2(x, 3, 18, b.size.y - 7.0), dark)
		var font := b.get_theme_font("font")
		b.draw_string(font, Vector2(x, b.size.y / 2.0 + 2.5), str(i + 2), HORIZONTAL_ALIGNMENT_CENTER, 18, 8, Color.WHITE))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.set_meta("magazine_page", i)
	return b


# ------------------------------------------------------------------ cards

## A mini-game, a bait, a recipe, a town or an achievement.
static func _card(c: Dictionary, look: String, save: Dictionary, page: Dictionary, width: float) -> Control:
	var tint := colour(page, true)
	if look == "postcards":
		var p := panel(Color.WHITE, Color("c0cbdc"), 3)
		var under := _column(1)
		p.add_child(under)
		var tex := Magazine.picture(str(c.pic))
		if tex != null:
			under.add_child(image(tex, Vector2(0, roundf((width - 8.0) * tex.get_height() / tex.get_width()))))
		under.add_child(words(str(c.name), 9, tint))
		for t in c.get("text", []):
			under.add_child(words(str(t)))
		return p
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 4)
	var v := _column(1)
	if look == "medals":
		_medal(c, row, v, save)
	else:
		var side := SHOT if look == "games" else 32.0
		row.add_child(image(Magazine.picture(str(c.pic)), Vector2(side, side)))
		v.add_child(words(str(c.name), 8, tint))
		if c.has("facts"):
			v.add_child(_parts(c.facts, 7, INK, true))
		for t in c.get("text", []):
			v.add_child(words(str(t)))
	row.add_child(v)
	if c.has("tip"):
		v.add_child(_item(str(c.tip), "", PRO))
	return row


## An achievement as the player has it: its medal lit once it's earned, and a
## hidden one keeping its secret until then.
static func _medal(c: Dictionary, row: Control, v: Control, save: Dictionary) -> void:
	var a := Achievements.entry(str(c.id))
	var done := Achievements.is_unlocked(save, str(c.id))
	var hidden := bool(a.get("hidden", false)) and not done
	row.add_child(image(AchievementMedals.texture(a, "unlocked" if done else ("hidden" if hidden else "locked")), Vector2(32, 32)))
	v.add_child(plain(Magazine.text(str(c.name) if hidden else str(a.get("name", ""))), 8, Color("124e89")))
	if not hidden:
		v.add_child(words(str(a.get("about", ""))))
	if done:
		v.add_child(plain(TranslationServer.translate("Unlocked %s") % str(Achievements.record(save).unlocked[str(c.id)]), 6, Color("265c42")))


## The fish of Vraki, as many side by side as fit.
static func _poster(cards: Array, page: Dictionary, width: float) -> Array[Control]:
	var across := maxi(int((width + 2.0) / (POSTER_COLUMN + 2.0)), 1)
	var out: Array[Control] = []
	for i in range(0, cards.size(), across):
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 2)
		for k in across:
			if i + k >= cards.size():
				var gap := Control.new()
				gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				gap.custom_minimum_size.x = POSTER_COLUMN
				row.add_child(gap)
				continue
			var c: Dictionary = cards[i + k]
			var p := panel(PAPER.lerp(colour(page), 0.12), Color.TRANSPARENT, 2)
			p.custom_minimum_size.x = POSTER_COLUMN
			row.add_child(p)
			var v := _column(0)
			p.add_child(v)
			v.add_child(image(Magazine.picture(str(c.pic)), Vector2(32, 32)))
			var name := UiParts.line(Magazine.text(str(c.name)), 7, colour(page, true))
			name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(name)
			var facts := _parts(c.get("facts", []), 6, INK, true)
			facts.alignment = FlowContainer.ALIGNMENT_CENTER
			v.add_child(facts)
		out.append(row)
	return out
