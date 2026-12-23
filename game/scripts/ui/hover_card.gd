class_name HoverCard
extends CanvasLayer
## What's this? for a mouse (the controls proposal, 2026-12-22: "point at it
## for a moment, or right click"). Resting the pointer on something that
## explains itself (Explain) shows the same title and words a hold gives, on a
## small card beside the pointer that takes no press; moving off hides it, and
## a right click opens the whole dialog. A control with only a tooltip shows
## that, so everything looks the same (Godot's own tooltips are off:
## gui/timers/tooltip_delay_sec in project.godot).
##
## PadInput keeps one. A control that draws several things of its own (the
## backpack's pieces) says what the pointer is on with
## `func hover_info() -> Dictionary` ({"title", "text"}, or {} for nothing).

const WAIT := 0.55
const WIDTH := 140.0
const GAP := 8.0

var _card: PanelContainer
var _title: Label
var _text: Label
var _on := ""        # what the pointer is on, to tell when it changes
var _still := 0.0


func _init() -> void:
	layer = 118   # over the screens and the graph, under the button strip
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_card = PanelContainer.new()
	_card.theme = UiTheme.build()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101d2c")
	style.border_color = Color("ffd166")
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(3)
	_card.add_theme_stylebox_override("panel", style)
	_card.visible = false
	add_child(_card)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 1)
	_card.add_child(box)
	_title = UiParts.line("", 8, Color("ffd166"))
	_text = UiParts.paragraph("", 7, Color("eef6fa"))
	for l in [_title, _text]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(l)


func _process(delta: float) -> void:
	var found := find()
	if found.is_empty():
		_on = ""
		_card.visible = false
		return
	if str(found.key) != _on:
		_on = str(found.key)
		_still = 0.0
		_card.visible = false
		return
	if _card.visible:
		_place()
		return
	_still += delta
	if _still >= WAIT:
		show_info((found.what as Callable).call())


## A moving pointer starts the wait again; a press puts the card away until
## the pointer goes somewhere else. The right button opens the whole dialog.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.relative.length() > 1.0:
		_still = 0.0
	elif event is InputEventMouseButton and event.pressed:
		_card.visible = false
		_still = -INF
		if event.button_index == MOUSE_BUTTON_RIGHT:
			var found := find()
			if found.has("explain"):
				(found.explain as Explain).fire()
				get_viewport().set_input_as_handled()


## What the pointer is on that has something to say: {"key", "what" (a
## Callable giving {"title", "text"}), "explain" (its Explain, if it has one)},
## or {} (nothing, a drag, a finger, a controller, or a fight).
func find() -> Dictionary:
	var pad := get_node_or_null("/root/PadInput")
	if pad == null or str(pad.kind) != "mouse" or pad.fight_running() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return {}
	return of(get_viewport().gui_get_hovered_control())


static func of(c: Node) -> Dictionary:
	while c != null and c is Control:
		if c.has_method("hover_info"):
			var info: Dictionary = c.hover_info()
			if not info.is_empty():
				return {"key": "%d|%s" % [c.get_instance_id(), info.get("title", "")], "what": func() -> Dictionary: return info}
		if c.has_meta(Explain.META) and is_instance_valid(c.get_meta(Explain.META)):
			var e: Explain = c.get_meta(Explain.META)
			return {"key": str(c.get_instance_id()), "what": e.info, "explain": e}
		if (c as Control).tooltip_text != "":
			return {"key": str(c.get_instance_id()), "what": func() -> Dictionary: return {"title": "", "text": (c as Control).tooltip_text}}
		c = c.get_parent()
	return {}


func show_info(info: Dictionary) -> void:
	_title.text = str(info.get("title", ""))
	_title.visible = _title.text != ""
	_text.text = str(info.get("text", ""))
	_text.visible = _text.text != ""
	if not _title.visible and not _text.visible:
		return
	# As wide as its words, up to WIDTH, then they wrap.
	var wide := 0.0
	for l in [_title, _text]:
		if l.visible:
			wide = maxf(wide, l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x)
	_card.custom_minimum_size.x = minf(ceilf(wide) + 10.0, WIDTH)
	_card.visible = true
	_card.reset_size()
	_place()


func showing() -> bool:
	return _card.visible


## Under and after the pointer, or on its other side near an edge.
func _place() -> void:
	_card.reset_size()
	var view := get_viewport().get_visible_rect().size
	var at := get_viewport().get_mouse_position()
	var s := _card.size
	var x := at.x + GAP
	if x + s.x > view.x - 2.0:
		x = at.x - s.x - GAP
	var y := at.y + GAP
	if y + s.y > view.y - 2.0:
		y = at.y - s.y - GAP
	_card.position = Vector2(clampf(x, 2.0, maxf(2.0, view.x - s.x - 2.0)), clampf(y, 2.0, maxf(2.0, view.y - s.y - 2.0))).round()
