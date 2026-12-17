class_name PointerTip
extends Control
## A pop-up that points at something on the screen and says what it is, to
## bring in a mechanic when it first matters (issue #849; Deovandski: "once
## the player leaves Sanbi for the first time, there's going to be a pop-up
## saying "Take care of Itanema on the go!" And it shows it pointing to the
## Tamagotchi. This way we introduce mechanics over time rather than
## everything at once"). The screen dims, a yellow frame rings the thing, and
## a card beside it holds the words, an arrow from the card to the thing and
## an OK. OK, a tap anywhere, A or back closes it.
##
##   var tip := PointerTip.open(self, _itanema, tr("Take care of Itanema on the go!"))
##   tip.closed.connect(func(): ...)
##
## The arrow bobs gently, and holds still with Reduce flashing and motion.
## The card sits above the thing when there's room, otherwise below, and
## stays on the screen at 180 wide.

signal closed

const WIDTH := 150.0     # at most; narrower on a narrow screen
const GAP := 12.0        # between the card and the thing, room for the arrow
const EDGE := 3.0
const YELLOW := Color("ffd166")

var target: Control
var text := ""
var _card: PanelContainer
var _time := 0.0
var _above := true
var _done := false


## Opens a tip over the screen `from` is on, pointing at `at`.
static func open(from: Node, at: Control, words: String) -> PointerTip:
	var tip := PointerTip.new()
	tip.target = at
	tip.text = words
	var host: Node = from.get_tree().current_scene if from.get_tree().current_scene != null else from.get_tree().root
	host.add_child(tip)
	return tip


func _ready() -> void:
	add_to_group("closes_on_back")   # back closes it, and a controller stays in it (BackNav, PadInput)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	move_to_front()
	_card = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101d2c")
	style.border_color = YELLOW
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(5)
	_card.add_theme_stylebox_override("panel", style)
	add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	_card.add_child(col)
	var words := UiParts.paragraph(text, 8, Color("ffffff"))
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.custom_minimum_size.x = minf(WIDTH, get_viewport_rect().size.x - EDGE * 2.0) - 12.0
	col.add_child(words)
	var ok := UiParts.button(tr("OK"), close)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.custom_minimum_size.x = 44
	col.add_child(ok)
	_card.minimum_size_changed.connect(func(): _place.call_deferred())
	resized.connect(func(): _place.call_deferred())
	_place.call_deferred()
	set_process(not AccessSettings.calm)
	if PadInput.uses_buttons():
		PadInput.focus_first.call_deferred()


func close() -> void:
	if _done:
		return
	_done = true
	closed.emit()
	queue_free()


## Where the thing is, in this control's coordinates.
func _target_rect() -> Rect2:
	if target == null or not is_instance_valid(target):
		return Rect2(size / 2.0, Vector2.ZERO)
	var r := target.get_global_rect()
	return Rect2(r.position - global_position, r.size)


func _place() -> void:
	if _card == null:
		return
	_card.size = Vector2.ZERO
	_card.reset_size()
	var r := _target_rect()
	var c := _card.size
	_above = r.position.y - GAP - c.y >= EDGE
	var y := r.position.y - GAP - c.y if _above else r.end.y + GAP
	var x := r.get_center().x - c.x / 2.0
	_card.position = Vector2(
		roundf(clampf(x, EDGE, maxf(size.x - c.x - EDGE, EDGE))),
		roundf(clampf(y, EDGE, maxf(size.y - c.y - EDGE, EDGE))))
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	# The screen dims around the thing, which stays bright.
	var r := _target_rect().grow(2.0)
	var dim := Color(0.03, 0.05, 0.09, 0.7)
	draw_rect(Rect2(0, 0, size.x, r.position.y), dim)
	draw_rect(Rect2(0, r.end.y, size.x, size.y - r.end.y), dim)
	draw_rect(Rect2(0, r.position.y, r.position.x, r.size.y), dim)
	draw_rect(Rect2(r.end.x, r.position.y, size.x - r.end.x, r.size.y), dim)
	if _card == null:
		return
	draw_rect(r, YELLOW, false, 1.0)
	# The arrow: from the card's edge to the thing, its head at the thing.
	var bob := 0.0 if AccessSettings.calm else roundf(sin(_time * 5.0) * 1.5)
	var tip := Vector2(r.get_center().x, (r.position.y - 1.0 - bob) if _above else (r.end.y + 1.0 + bob))
	tip.x = clampf(tip.x, _card.position.x + 4.0, _card.position.x + _card.size.x - 4.0)
	var dir := 1.0 if _above else -1.0   # +1: pointing down
	var start := Vector2(tip.x, (_card.position.y + _card.size.y) if _above else _card.position.y)
	draw_line(start, tip - Vector2(0, 3.0 * dir), YELLOW, 1.0)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-3, -3.0 * dir), tip + Vector2(3, -3.0 * dir)]), YELLOW)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed:
		close()
		accept_event()
