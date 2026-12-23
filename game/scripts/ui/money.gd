class_name Money
extends HBoxContainer
## Every amount of money in the game, shown the one way (issue #73): the
## balls of #HusbandOutWorld's currency as pictures, biggest first, with how
## many of each: "2 [amethyst] 30 [pearl]". No ball names in the UI; tap an
## amount to see the names and the exchange rates (MoneyInfo).
##
##   var m := Money.new(130)                       # 2 amethyst, 30 pearl
##   row.add_child(m)
##   row.add_child(Money.text(tr("Travel: %s"), [25]))          # words + money (MoneyText)
##   box.add_child(Money.button(tr("Go fishing: %s"), [5], _go))  # a button
##
## Amounts are in pearls (the save counts pearls); data/balls.json says what
## each ball is worth. Icons: game/assets/ui/ball_<name>_<px>.png (the
## illustrator's) or game/assets/placeholder/ui/ (tools/ball_icons.py, from
## the series art).

const ICON := 9

static var _textures := {}

var amount := 0:
	set(value):
		amount = maxi(value, 0)
		_build()
var font_size := 8:
	set(value):
		font_size = value
		_build()
var color := Color("eef6fa"):
	set(value):
		color = value
		_build()
## Tapping opens the money panel; off inside buttons (the button wins).
var interactive := true:
	set(value):
		interactive = value
		mouse_filter = Control.MOUSE_FILTER_STOP if value else Control.MOUSE_FILTER_IGNORE
		# A controller can focus it and press A to tap it (PadInput, #520).
		if value:
			set_meta("pad_focus", true)
		elif has_meta("pad_focus"):
			remove_meta("pad_focus")

var _press_at := Vector2.INF


func _init(p_amount := 0, p_font_size := 8, p_color := Color("eef6fa")) -> void:
	add_theme_constant_override("separation", 1)
	alignment = BoxContainer.ALIGNMENT_CENTER
	amount = p_amount
	font_size = p_font_size
	color = p_color
	interactive = true


## [[count, ball name], ...] for an amount, biggest ball first ([[0, "pearl"]] for 0).
static func split(pearls: int) -> Array:
	var out := []
	var left := maxi(pearls, 0)
	for ball in Balls.denominations():
		var worth := int(ball.pearls)
		var count := left / worth if worth > 1 else left
		if count > 0:
			out.append([count, str(ball.name)])
			left -= count * worth
	if out.is_empty():
		out.append([0, "pearl"])
	return out


static func icon(ball: String, px := ICON) -> Texture2D:
	var key := "%s_%d" % [ball, px]
	if not _textures.has(key):
		var tex: Texture2D = null
		for folder in ["res://assets/illustrations/ui/", "res://assets/ui/", "res://assets/placeholder/ui/"]:
			var path := "%sball_%s_%d.png" % [folder, ball, px]
			if ResourceLoader.exists(path):
				tex = load(path)
				break
		_textures[key] = tex
	return _textures[key]


## The ball's name, for the money panel ("Amethyst").
static func ball_name(ball: String) -> String:
	match ball:
		"pearl":
			return TranslationServer.translate("Pearl")
		"amethyst":
			return TranslationServer.translate("Amethyst")
		"aquamarine":
			return TranslationServer.translate("Aquamarine")
		"sapphire":
			return TranslationServer.translate("Sapphire")
	return ball.capitalize()


## Words with money in them: each "%s" in `format` becomes the next amount.
## Format any other numbers first (tr("%s, catches: %d") % ["%s", n]).
## One rich text label that wraps between words (MoneyText, issue #346).
static func text(format: String, amounts: Array, p_font_size := 8, p_color := Color("eef6fa"), p_interactive := true) -> MoneyText:
	return MoneyText.new(format, amounts, p_font_size, p_color, p_interactive)


## A button whose label has money in it ("Travel: %s"). It fades when
## disabled. Like every button it's one line when there's room, and wraps
## and grows taller when there isn't (issue #346).
static func button(format: String, amounts: Array, on_press: Callable, p_font_size := 8) -> Button:
	var b := FitButton.new("", p_font_size)
	b.custom_minimum_size = Vector2(0, 16)
	b.pressed.connect(on_press)
	b.set_meta("money_font", p_font_size)
	relabel(b, format, amounts)
	return b


## Changes a money button's label (or turns any button into one).
static func relabel(b: Button, format: String, amounts: Array) -> void:
	b.text = ""
	if b.has_meta("money_row"):
		var old: Node = b.get_meta("money_row")
		if is_instance_valid(old):
			b.remove_child(old)
			old.queue_free()
	var words := text(format, amounts, int(b.get_meta("money_font", 8)), Color("eef6fa"), false)
	words.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	words.offset_left = 4
	words.offset_right = -4
	b.add_child(words)
	b.set_meta("money_row", words)
	b.set_meta("money_format", [format, amounts])
	words.minimum_size_changed.connect(_fit.bind(b))
	words.resized.connect(_fit.bind(b))
	_fit.call_deferred(b)
	if not b.has_meta("money_fades"):
		b.resized.connect(_fit.bind(b))
		b.set_meta("money_fades", true)
		b.draw.connect(_fade.bind(b))


## Back to plain words on a button that showed money.
static func plain(b: Button, words: String) -> void:
	if b.has_meta("money_row"):
		var old: Node = b.get_meta("money_row")
		if is_instance_valid(old):
			b.remove_child(old)
			old.queue_free()
		b.remove_meta("money_row")
	b.custom_minimum_size.x = 0
	b.text = words


## Sizes a money button around its words: one line when the screen has room,
## never wider than the screen, taller when the words wrap. Untyped on
## purpose: a deferred call can arrive after the button is freed (a screen
## rebuilt in the same frame), and a typed argument errors then.
static func _fit(target: Variant) -> void:
	if not is_instance_valid(target) or not target is Button:
		return
	var b := target as Button
	# has_meta first: Godot reads get_meta(name, null) as "no default" and
	# prints an error when it's missing (issue #309).
	var words: Variant = b.get_meta("money_row") if b.has_meta("money_row") else null
	if not (words is MoneyText) or not is_instance_valid(words) or not (words as Control).is_inside_tree():
		return
	var rt := words as MoneyText
	var room := b.get_viewport_rect().size.x - FitButton.MARGIN
	var one_line := _one_line_width(rt) + 10.0
	var want_w := minf(one_line, room)
	if not is_equal_approx(b.custom_minimum_size.x, want_w):
		b.custom_minimum_size.x = want_w
	var h := maxf(16.0, rt.get_content_height() + 6.0)
	if not is_equal_approx(b.custom_minimum_size.y, h):
		b.custom_minimum_size.y = h
	rt.offset_top = -rt.get_content_height() / 2.0
	rt.offset_bottom = rt.get_content_height() / 2.0
	rt.anchor_top = 0.5
	rt.anchor_bottom = 0.5


## How wide a MoneyText is on one line.
static func _one_line_width(rt: MoneyText) -> float:
	var font := rt.get_theme_font("normal_font")
	var w := 0.0
	var parts := rt.format.split("%s")
	for i in parts.size():
		w += font.get_string_size(parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, rt.font_size).x
		if i < parts.size() - 1:
			var pieces := split(int(rt.amounts[i]) if i < rt.amounts.size() else 0)
			for p in pieces.size():
				if p > 0:
					w += font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, rt.font_size).x
				w += font.get_string_size(str(pieces[p][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, rt.font_size).x + ICON
	return ceilf(w)


static func _fade(b: Button) -> void:
	var row: Variant = b.get_meta("money_row") if b.has_meta("money_row") else null
	if row is Control and is_instance_valid(row):
		(row as Control).modulate.a = 0.45 if b.disabled else 1.0


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for part in split(amount):
		var label := Label.new()
		label.text = str(part[0])
		label.add_theme_font_size_override("font_size", font_size)
		label.add_theme_color_override("font_color", color)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
		var pic := TextureRect.new()
		pic.texture = icon(str(part[1]))
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.custom_minimum_size = Vector2(ICON, ICON)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.tooltip_text = ball_name(str(part[1]))
		add_child(pic)


## A tap (press and release in place) opens the money panel.
func _gui_input(event: InputEvent) -> void:
	if not interactive or not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		_press_at = event.position
	elif _press_at != Vector2.INF and event.position.distance_to(_press_at) < 6.0:
		_press_at = Vector2.INF
		MoneyInfo.show_for(self, amount)
		accept_event()
