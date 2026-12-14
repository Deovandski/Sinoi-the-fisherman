class_name NoticeChips
extends HFlowContainer
## A row of notice chips (issue #305; Deovandski, 2026-12-05: "let's have it
## be the same chip style and below the season", picked B, grouped rows):
## a group icon (the place's pin, Sinoi's face, the road's chevrons, the
## senses' eye), then small tiles like the fish chips (#284). A tile is a
## 9 px icon with a corner mark (▲ ▼ ✕ ✓ or a dot) or a short number beside
## it ("12", "3d", "120"). A tone colours its frame and number: gold for good
## news, orange and red for a call-out (what Sinoi owes, Deo: "chips too but
## have it orange/red call-out"). A stat is an icon and a plain number, no
## tile, for the trip's main numbers. Tap or hold a tile or stat for the
## sentence it stands for (one source: the same words the screen had), or
## give it its own tap (the White Roundie opens its screen).
##
##   var row := NoticeChips.new(HudIcons.icon("pin"))
##   row.chip(HudIcons.icon("market"), {"mark": "up", "tone": "gold"},
##       {"title": tr("Market"), "text": tr("Its market buys Hash fish, and pays extra.")})
##   row.chip(HudIcons.icon("shark"), {"text": "50", "tone": "red"}, explain)
##   row.stat(HudIcons.icon("circle"), "12", Color.WHITE, explain)
##   if row.has_chips(): box.add_child(row) else: row.free()

const TONES := {
	"": Color("3d5596"),
	"gold": Color("ffd166"),
	"orange": Color("f77622"),
	"red": Color("e43b44"),
	"green": Color("63c74d"),
}
const UP := Color("4fd06b")
const DOWN := Color("ff5a5a")
const NONE := Color("8b9bb4")

## 3 x 5 digits and a few letters, drawn pixel by pixel so they stay crisp.
const GLYPHS := {
	"0": ["###", "#.#", "#.#", "#.#", "###"],
	"1": [".#.", "##.", ".#.", ".#.", "###"],
	"2": ["###", "..#", "###", "#..", "###"],
	"3": ["###", "..#", ".##", "..#", "###"],
	"4": ["#.#", "#.#", "###", "..#", "..#"],
	"5": ["###", "#..", "###", "..#", "###"],
	"6": ["###", "#..", "###", "#.#", "###"],
	"7": ["###", "..#", ".#.", ".#.", ".#."],
	"8": ["###", "#.#", "###", "#.#", "###"],
	"9": ["###", "#.#", "###", "..#", "###"],
	"d": ["..#", "..#", "###", "#.#", "###"],
	"k": ["#..", "#.#", "##.", "#.#", "#.#"],
	"+": ["...", ".#.", "###", ".#.", "..."],
	"-": ["...", "...", "###", "...", "..."],
	"!": [".#.", ".#.", ".#.", "...", ".#."],
	"A": [".#.", "#.#", "###", "#.#", "#.#"],
}

var _count := 0


func _init(group_icon: Texture2D = null) -> void:
	add_theme_constant_override("h_separation", 1)
	add_theme_constant_override("v_separation", 1)
	if group_icon != null:
		var pic := TextureRect.new()
		pic.texture = group_icon
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.custom_minimum_size = Vector2(10, 14)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pic)


## Adds a tile. `look`: "mark" (up, down, none, check, dot), "text" (digits,
## d, k, + - !), "tone" ("", gold, orange, red, green). `explain` is what a
## tap or hold says ({"title", "text", "icon", ...} as ExplainDialog takes,
## or a Callable returning it); `on_tap`, when given, replaces the tap.
func chip(icon: Texture2D, look: Dictionary, explain: Variant, on_tap := Callable()) -> Chip:
	var c := Chip.new(icon, str(look.get("mark", "")), str(look.get("text", "")), str(look.get("tone", "")))
	_wire(c, explain, on_tap, icon)
	add_child(c)
	_count += 1
	return c


## Adds a stat: an icon and a plain number in `color`, no tile.
func stat(icon: Texture2D, text: String, color: Color, explain: Variant) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 1)
	var pic := TextureRect.new()
	pic.texture = icon
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.custom_minimum_size = Vector2(10, 14)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var l := UiParts.small_label(color)
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_meta("stat_label", true)
	row.add_child(l)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(3, 0)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	_wire(row, explain, Callable(), icon)
	add_child(row)
	_count += 1
	return row


## Changes a stat's number and colour (a stat from stat()).
static func set_stat(row: HBoxContainer, text: String, color: Color) -> void:
	for c in row.get_children():
		if c is Label and c.has_meta("stat_label"):
			c.text = text
			c.add_theme_color_override("font_color", color)


## True once a tile or stat is in the row (show the row only then).
func has_chips() -> bool:
	return _count > 0


func _wire(target: Control, explain: Variant, on_tap: Callable, icon: Texture2D) -> void:
	var what: Callable
	if explain is Callable:
		what = explain
	else:
		var info: Dictionary = (explain as Dictionary).duplicate()
		if not info.has("icon"):
			info["icon"] = icon
		what = func() -> Dictionary: return info
	Explain.attach(target, what)
	var tap := on_tap if on_tap.is_valid() else func(): ExplainDialog.show_for(target, what.call())
	watch_taps(target, tap)


## Calls `tap` on a quick press of `target` (shorter than a hold, without
## sliding), leaving holds to Explain. Any control can use it (the map's
## battery card, #836).
static func watch_taps(target: Control, tap: Callable) -> void:
	target.gui_input.connect(func(event: InputEvent): _tap_watch(event, target, tap))


## A quick press (shorter than a hold, without sliding) is a tap; a hold is
## Explain's.
static func _tap_watch(event: InputEvent, target: Control, tap: Callable) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			target.set_meta("down_ms", Time.get_ticks_msec())
			target.set_meta("down_at", event.position)
		elif target.has_meta("down_ms"):
			var quick: bool = Time.get_ticks_msec() - int(target.get_meta("down_ms")) < int(Explain.HOLD * 1000.0)
			target.remove_meta("down_ms")
			if quick:
				tap.call()
	elif event is InputEventMouseMotion and target.has_meta("down_ms") and event.position.distance_to(target.get_meta("down_at")) > Explain.SLOP:
		target.remove_meta("down_ms")


## Taps a tile or stat as a finger would (tests).
static func tap(target: Control) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = Vector2(2, 2)
		target.gui_input.emit(e)


## Width of `text` in the 3 x 5 glyphs.
static func text_width(text: String) -> int:
	return maxi(0, text.length() * 4 - 1)


## Draws `t` in the 3 x 5 glyphs on `canvas` (the cards' numbers, issue #476).
static func draw_glyphs(canvas: CanvasItem, t: String, at: Vector2, color: Color) -> void:
	var x := at.x
	for ch in t:
		var rows: Array = GLYPHS.get(ch, [])
		for y in rows.size():
			var row: String = rows[y]
			for i in row.length():
				if row[i] == "#":
					canvas.draw_rect(Rect2(x + i, at.y + y, 1, 1), color)
		x += 4.0


## One tile: an icon in a framed box, a corner mark, or a number beside it.
class Chip extends Control:
	var icon: Texture2D
	var mark := ""
	var text := ""
	var tone := ""
	var _area := 15.0   # the icon's part of the tile; a number goes after it
	var _px := 1
	var _size := Vector2.ZERO   # the tile at 1x, unscaled
	## On a card (#836, the inn's buff): how good the inn was, 1 to 3 gold
	## pips under the icon, and what it gives as small icons on the right.
	var pips := 0
	var fx: Array = []

	## Draws the tile as a card `size` (at 1x) big, framed all round with what
	## it holds in the middle, `px` times bigger (#808: Sinoi's warnings and
	## his battery card all one size on the map).
	func as_card(px: int, size_1x: Vector2) -> void:
		_px = px
		_size = size_1x
		custom_minimum_size = size_1x * px
		queue_redraw()

	func _init(p_icon: Texture2D, p_mark: String, p_text: String, p_tone: String) -> void:
		icon = p_icon
		mark = p_mark
		text = p_text
		tone = p_tone
		mouse_filter = Control.MOUSE_FILTER_PASS
		var icon_w := icon.get_width() if icon != null else 9
		_area = maxf(15.0, icon_w + 4.0) if text == "" else maxf(13.0, icon_w + 4.0)
		var w := _area if text == "" else _area + NoticeChips.text_width(text) + 1.0
		custom_minimum_size = Vector2(w + 1.0, 14)

	func _draw() -> void:
		var frame: Color = NoticeChips.TONES.get(tone, NoticeChips.TONES[""])
		if _size != Vector2.ZERO:
			# A card (#808): the whole of it framed, what it holds in the middle.
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(_px, _px))
			var card := Rect2(Vector2.ZERO, _size)
			draw_rect(card, Color("22305a"))
			draw_rect(Rect2(card.position + Vector2(0.5, 0.5), card.size - Vector2.ONE), frame, false, 1.0)
			if pips > 0:
				_draw_tiered()
				return
			var content := _area + (NoticeChips.text_width(text) + 1.0 if text != "" else 0.0)
			draw_set_transform(Vector2(floorf((_size.x - content) / 2.0), floorf((_size.y - 14.0) / 2.0)) * _px, 0.0, Vector2(_px, _px))
		else:
			var box := Rect2(0, 1, custom_minimum_size.x - 1.0, 13)
			draw_rect(box, Color("22305a"))
			draw_rect(box, frame, false, 1.0)
		if icon != null:
			var at := (Vector2(_area, 13) - icon.get_size()) / 2.0 + Vector2(0, 1)
			draw_texture(icon, at.round())
		if text != "":
			var color: Color = frame if tone != "" else Color("eef6fa")
			_draw_text(text, Vector2(_area - 1.0, 5), color)
		if _size != Vector2.ZERO:
			return   # a card has no corner mark: its frame's colour says it
		var x := custom_minimum_size.x - 5.0   # the tile's right edge, less the mark
		match mark:
			"up":
				draw_rect(Rect2(x + 2, 0, 1, 1), UP if tone == "" else frame)
				draw_rect(Rect2(x + 1, 1, 3, 1), UP if tone == "" else frame)
				draw_rect(Rect2(x, 2, 5, 1), UP if tone == "" else frame)
			"down":
				draw_rect(Rect2(x, 0, 5, 1), DOWN)
				draw_rect(Rect2(x + 1, 1, 3, 1), DOWN)
				draw_rect(Rect2(x + 2, 2, 1, 1), DOWN)
			"none":
				for k in 4:
					draw_rect(Rect2(x + k, k, 1, 1), NONE)
					draw_rect(Rect2(x + 3 - k, k, 1, 1), NONE)
			"check":
				var g := Color("63c74d")
				for p in [Vector2(x, 2), Vector2(x + 1, 3), Vector2(x + 2, 2), Vector2(x + 3, 1), Vector2(x + 4, 0)]:
					draw_rect(Rect2(p, Vector2.ONE), g)
			"dot":
				draw_rect(Rect2(x + 1, 0, 3, 3), frame if tone != "" else Color("ffd166"))

	## The inn's buff on a card (Deovandski, #836, option 2 of the proposal):
	## the bowl with three pips under it, lit for the inn's tier, and its
	## effects stacked on the right.
	func _draw_tiered() -> void:
		var left := 4.0
		if icon != null:
			draw_texture(icon, Vector2(left + (8.0 - icon.get_width()) / 2.0, 3).round())
		for i in 3:
			draw_rect(Rect2(left + i * 3, 15, 2, 2), Color("ffd166") if i < pips else Color("46527a"))
		var y := floorf((_size.y - (fx.size() * 6.0 - 1.0)) / 2.0)
		for t in fx:
			var tex: Texture2D = t
			draw_texture(tex, Vector2(18.0 + (5.0 - tex.get_width()) / 2.0, y).round())
			y += 6.0

	func _draw_text(t: String, at: Vector2, color: Color) -> void:
		var x := at.x
		for ch in t:
			var rows: Array = NoticeChips.GLYPHS.get(ch, [])
			for y in rows.size():
				var row: String = rows[y]
				for i in row.length():
					if row[i] == "#":
						draw_rect(Rect2(x + i, at.y + y, 1, 1), color)
			x += 4.0
