class_name MoneyInfo
extends Control
## The money panel (issue #73): opens when an amount is tapped. It names
## the balls the amount is made of and gives the exchange rates of the
## #HusbandOutWorld currency (data/balls.json): 1 sapphire = 10 aquamarines,
## 1 aquamarine = 10 amethysts, 1 amethyst = 50 pearls. Tap anywhere to close.
##
##   MoneyInfo.show_for(some_control, 130)

const WIDTH := 150.0


## Opens the panel over the screen that `from` is on.
static func show_for(from: Node, pearls: int) -> MoneyInfo:
	var panel := MoneyInfo.new()
	var host: Node = from.get_tree().current_scene if from.get_tree().current_scene != null else from.get_tree().root
	host.add_child(panel)
	panel.build(pearls)
	return panel


## The exchange rates, biggest ball first: [{"big", "small", "times"}].
static func rate_pairs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var balls := Balls.denominations()
	for i in balls.size() - 1:
		out.append({"big": str(balls[i].name), "small": str(balls[i + 1].name), "times": int(balls[i].pearls) / int(balls[i + 1].pearls)})
	return out


## "1 amethyst = 50 pearls" lines, biggest ball first.
static func rates() -> Array[String]:
	var out: Array[String] = []
	var balls := Balls.denominations()
	for i in balls.size() - 1:
		var big: Dictionary = balls[i]
		var small: Dictionary = balls[i + 1]
		var times := int(big.pearls) / int(small.pearls)
		var right := TranslationServer.translate_plural("%d " + str(small.name), "%d " + str(small.name) + "s", times) % times
		out.append("1 %s = %s" % [Money.ball_name(str(big.name)), right])
	return out


func _ready() -> void:
	add_to_group("closes_on_back")   # back closes it (BackNav, issue #108)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	move_to_front()


func build(pearls: int) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.09, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101d2c")
	style.border_color = Color("feae34")
	style.set_border_width_all(1)
	style.set_content_margin_all(6)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(WIDTH, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)

	var big := Money.new(pearls, 10, Color("ffd166"))
	big.interactive = false
	box.add_child(big)
	# What it's made of, by name.
	for part in Money.split(pearls):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pic := TextureRect.new()
		pic.texture = Money.icon(str(part[1]), 16)
		pic.custom_minimum_size = Vector2(16, 16)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
		var n := int(part[0])
		var ball := str(part[1])
		row.add_child(_label(TranslationServer.translate_plural("%d " + ball, "%d " + ball + "s", n) % n, Color("eef6fa")))
		box.add_child(row)
	if Money.split(pearls).size() > 1:
		box.add_child(_label(TranslationServer.translate_plural("%d pearl in all", "%d pearls in all", pearls) % pearls, Color("9fc3d6")))
	box.add_child(_label(tr("Exchange rates"), Color("feae34")))
	# Each rate with the balls' pictures (issue #92):
	# [sapphire] 1 sapphire = 10 aquamarines [aquamarine]
	for pair in rate_pairs():
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 3)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(_pic(str(pair.big)))
		var times := int(pair.times)
		var small := str(pair.small)
		var right := TranslationServer.translate_plural("%d " + small, "%d " + small + "s", times) % times
		line.add_child(_label("1 %s = %s" % [Money.ball_name(str(pair.big)), right], Color("c0cbdc")))
		line.add_child(_pic(small))
		box.add_child(line)
	box.add_child(_label(tr("Tap to close"), Color("5a6988")))
	_center.call_deferred(panel)


func _pic(ball: String) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = Money.icon(ball)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


func _center(panel: Control) -> void:
	panel.reset_size()
	panel.position = ((size - panel.size) / 2.0).round()


func _label(text: String, c: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 7)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed:
		queue_free()
		accept_event()


func close() -> void:
	queue_free()
