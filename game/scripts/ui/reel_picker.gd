class_name ReelPicker
extends Control
## A flat View-Master reel (issue #282): one card in view with slivers of its
## neighbours; drag or swipe it, or press ‹ ›, and it snaps to a card. Ported
## from Deovandski/Deovandski's ReelPicker (src/components/reusable/
## ReelPicker.astro, orientation="horizontal", as its ThemeGallery uses on the
## Photographer tab), the same cross-repo component, here in Godot.
##
## Self-contained: the caller makes each card's content (any Control) and
## listens to `picked`. Several reels can live on one screen.
##
##   var reel := ReelPicker.new()
##   reel.card_height = 58
##   reel.set_cards([card_a, card_b, card_c], 1)   # start on the second
##   reel.picked.connect(func(i): print("picked ", i))
##
## The reel grows taller than card_height when a card's content needs it
## (a line that wraps, a longer language), so nothing clips (issue #288).
##
## Options (set before set_cards): card_height, sliver (how much of each
## neighbour shows), gap, arrow_width, frame / frame_picked (the cards'
## border colours) and fill. Keyboard: left and right move it when it has
## focus. The cards fade in place instead of sliding with motion off
## (`animate = false`).
##
## Controllers (issue #816): with `triggers = true`, L2 and R2 turn it too
## (wherever focus is, unless a panel is open over it), and their glyphs take
## the place of ‹ ›. Every carousel turns on the triggers since #836
## (Deovandski: "All carousels will now be shifted left/right with LT/RT
## instead of LB/RB"), so the shoulders are free for a screen's tabs. A on the focused reel sends `chosen` (when something
## listens), and the legend's A sits on the card in view. With
## `tap_chooses`, a tap on the card in view sends it too (#818).

signal picked(index: int)
## A on the focused reel (a controller or the keyboard): the card in view is
## the one wanted.
signal chosen(index: int)

var card_height := 56.0
var sliver := 6.0
var gap := 2.0
var arrow_width := 9.0
var frame := Color("3d5596")
var frame_picked := Color("ffd166")
var fill := Color("16203a")
var animate := true
var triggers := false
var _pulled := {}   # the triggers held past half-way: a pull turns it once
var tap_chooses := false   # a tap on the card in view sends `chosen` (the snacks, #818)

var index := 0
var _asked_height := 0.0   # card_height as set; the reel never goes shorter
var _cards: Array[Control] = []
var _panels: Array[PanelContainer] = []
var _window := Control.new()
var _strip := Control.new()
var _prev := Button.new()
var _next := Button.new()
var _dots := HBoxContainer.new()
var _offset := 0.0
var _pressed := false
var _dragged := false
var _press_x := 0.0
var _press_offset := 0.0
var _tween: Tween
var _fit_frame := -1   # the frame of the last fits, and how many (a loop guard)
var _fits := 0


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	_window.clip_contents = true
	_window.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_window)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.add_child(_strip)
	for b in [_prev, _next]:
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 9)
		# Thin side margins, so the arrow is really arrow_width wide: with the
		# theme's margins it came out 16 wide and ran past the reel's edge
		# (issue #401). Done once the button has the game's theme.
		b.tree_entered.connect(_slim.bind(b), CONNECT_ONE_SHOT)
		add_child(b)
	_prev.text = "‹"
	_next.text = "›"
	_prev.tooltip_text = TranslationServer.translate("Previous")
	_next.tooltip_text = TranslationServer.translate("Next")
	_prev.pressed.connect(func(): go_to(index - 1))
	_next.pressed.connect(func(): go_to(index + 1))
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots.add_theme_constant_override("separation", 2)
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dots)
	resized.connect(_layout)


func _ready() -> void:
	var pad := get_node_or_null("/root/PadInput")
	if pad != null:
		pad.kind_changed.connect(func(_kind: String) -> void: _relayout())
		pad.glyphs_changed.connect(_relayout)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	_relayout()


## Focused by a controller: the frame a focused button has (the theme's).
func _draw() -> void:
	if not has_focus():
		return
	var pad := get_node_or_null("/root/PadInput")
	if pad != null and pad.uses_buttons():
		draw_rect(Rect2(Vector2(-1, -1), Vector2(size.x + 2, card_height + 2)), Color("f3e3b3"), false, 1.0)


## The arrows turn into L1 / R1 (or back) when the input changes.
func _relayout() -> void:
	_style()
	_layout()


func _glyphs_shown() -> bool:
	if not triggers or not is_inside_tree():
		return false
	var pad := get_node_or_null("/root/PadInput")
	return pad != null and pad.uses_buttons()


## The arrows' width: arrow_width, or wide enough for the triggers' glyphs.
func _arrow_w() -> float:
	if _glyphs_shown():
		return maxf(arrow_width, ButtonGlyph.tex(["axis", JOY_AXIS_TRIGGER_LEFT]).get_width() + 1.0)
	return arrow_width


## A (PadInput, issue #816): the card in view is chosen, if anyone listens.
func pad_accept() -> bool:
	if chosen.get_connections().is_empty() or _cards.is_empty():
		return false
	chosen.emit(index)
	return true


## Where the legend's A goes (Prompts.select_spot): the top end corner of the
## card in view.
func select_spot(glyph: Vector2) -> Vector2:
	var r := _window.get_global_rect()
	var w := _card_width()
	var left := r.position.x + sliver + gap
	# The reading end's corner, as Prompts puts it on a control with no words.
	var x := left - 1.0 if is_layout_rtl() else left + w - glyph.x + 1.0
	return Vector2(x, r.position.y - 1.0).round()


## L2 and R2 turn the reel (`triggers`), a card a pull, unless a panel is
## open over it.
func _input(event: InputEvent) -> void:
	if not (event is InputEventJoypadMotion) or not event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		return
	var axis: int = event.axis
	var was := bool(_pulled.get(axis, false))
	_pulled[axis] = event.axis_value > 0.5 if not was else event.axis_value > 0.3
	if was or not _pulled[axis]:
		return
	if not _glyphs_shown() or not is_visible_in_tree() or _cards.size() < 2:
		return
	for panel in get_tree().get_nodes_in_group("closes_on_back"):
		if panel is CanvasItem and panel.is_visible_in_tree() and not panel.is_ancestor_of(self):
			return
	go_to(index + (-1 if axis == JOY_AXIS_TRIGGER_LEFT else 1))
	get_viewport().set_input_as_handled()


## Fills the reel with `controls` (one per card) and shows card `start`.
func set_cards(controls: Array, start := 0) -> void:
	for p in _panels:
		p.queue_free()
	_panels.clear()
	_cards.clear()
	for c in controls:
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(c)
		_ignore_mouse(c)   # the reel takes every press and drag
		_strip.add_child(panel)
		_panels.append(panel)
		_cards.append(c)
	for d in _dots.get_children():
		d.queue_free()
	for i in controls.size():
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(2, 2)
		_dots.add_child(dot)
	index = clampi(start, 0, maxi(controls.size() - 1, 0))
	_asked_height = card_height
	custom_minimum_size.y = card_height + 5
	_layout()
	_style()


func _ignore_mouse(c: Node) -> void:
	if c is Control:
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in c.get_children():
		_ignore_mouse(k)


func card_count() -> int:
	return _cards.size()


## Turns to card `i` (clamped), sliding there, and says so.
func go_to(i: int, slide := true) -> void:
	var to := clampi(i, 0, maxi(_cards.size() - 1, 0))
	var changed := to != index
	index = to
	_snap(slide)
	_style()
	if changed:
		picked.emit(index)


func _slim(b: Button) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := b.get_theme_stylebox(state)
		if box != null:
			box = box.duplicate()
			box.content_margin_left = 0
			box.content_margin_right = 0
			b.add_theme_stylebox_override(state, box)
	_layout()


func _card_width() -> float:
	return maxf(size.x - 2.0 * _arrow_w() - 2.0 * sliver - 2.0 * gap, 20.0)


## Where the strip sits for card `i`: its left neighbour peeks in by `sliver`.
func _offset_for(i: int) -> float:
	return sliver + gap - i * (_card_width() + gap)


func _layout() -> void:
	var aw := _arrow_w()
	_window.position = Vector2(aw, 0)
	_window.size = Vector2(maxf(size.x - 2.0 * aw, 0.0), card_height)
	_prev.position = Vector2(0, 0)
	_prev.size = Vector2(aw, card_height)
	_next.position = Vector2(size.x - aw, 0)
	_next.size = Vector2(aw, card_height)
	_dots.position = Vector2(0, card_height + 2)
	_dots.size = Vector2(size.x, 2)
	var w := _card_width()
	for i in _panels.size():
		_panels[i].position = Vector2(i * (w + gap), 0)
		_panels[i].custom_minimum_size = Vector2(w, 0)
		_panels[i].size = Vector2(w, card_height)
	_snap(false)
	_fit_height.call_deferred()


## Once the cards are laid out at their width (so wrapped lines know how
## many lines they take), the reel grows to the tallest card.
func _fit_height() -> void:
	if not is_inside_tree():
		return
	var need := _asked_height if _asked_height > 0.0 else card_height
	for p in _panels:
		need = maxf(need, ceilf(p.get_combined_minimum_size().y))
	if absf(need - card_height) < 0.5:
		return
	# A guard against a loop: if growing makes the reel narrower (a scroll
	# bar appears) and shrinking makes it wider again, it would refit forever
	# in one frame and freeze the game. After a few fits in a frame it only
	# grows, which settles.
	var now := Engine.get_process_frames()
	if now != _fit_frame:
		_fit_frame = now
		_fits = 0
	_fits += 1
	if _fits > 3 and need < card_height:
		return
	card_height = need
	custom_minimum_size.y = card_height + 5
	_layout()


func _snap(slide: bool) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var target := _offset_for(index)
	if slide and animate and is_inside_tree():
		_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_method(_set_offset, _offset, target, 0.18)
	else:
		_set_offset(target)


func _set_offset(x: float) -> void:
	_offset = x
	_strip.position.x = roundf(x)   # whole pixels


func _style() -> void:
	for i in _panels.size():
		var box := StyleBoxFlat.new()
		box.bg_color = fill
		box.border_color = frame_picked if i == index else frame
		box.set_border_width_all(1)
		box.set_content_margin_all(2)
		_panels[i].add_theme_stylebox_override("panel", box)
		_panels[i].modulate = Color(1, 1, 1, 1.0 if i == index else 0.55)
	var dots := _dots.get_children()
	for i in dots.size():
		(dots[i] as ColorRect).color = frame_picked if i == index else frame
	_prev.disabled = index <= 0
	_next.disabled = index >= _cards.size() - 1
	_prev.modulate.a = 0.35 if _prev.disabled else 1.0
	_next.modulate.a = 0.35 if _next.disabled else 1.0
	# L2 / R2 in place of ‹ › while a controller is in use (issues #816, #836).
	# The reel isn't mirrored in Arabic (‹ is always on the left), so neither are they.
	var glyphs := _glyphs_shown()
	for b in [_prev, _next]:
		var left: bool = b == _prev
		b.icon = ButtonGlyph.tex(["axis", JOY_AXIS_TRIGGER_LEFT if left else JOY_AXIS_TRIGGER_RIGHT]) if glyphs else null
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.text = "" if glyphs else ("‹" if b == _prev else "›")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressed = true
			_dragged = false
			_press_x = event.position.x
			_press_offset = _offset
			if _tween != null and _tween.is_valid():
				_tween.kill()
		elif _pressed:
			_pressed = false
			var moved: float = event.position.x - _press_x
			if _dragged:
				# A flick of a sixth of a card turns it one card; further
				# snaps to the nearest.
				var w := _card_width() + gap
				var nearest := roundi((sliver + gap - _offset) / w)
				if nearest == index and absf(moved) > w / 6.0:
					nearest = index - signi(int(moved))
				go_to(nearest)
			else:
				# A tap on a neighbour's sliver turns to it.
				var x: float = event.position.x - _arrow_w()
				if x < sliver + gap:
					go_to(index - 1)
				elif x > _window.size.x - sliver - gap:
					go_to(index + 1)
				elif tap_chooses and x >= 0.0 and x <= _window.size.x and not _cards.is_empty():
					chosen.emit(index)
		accept_event()
	elif event is InputEventMouseMotion and _pressed:
		var dx: float = event.position.x - _press_x
		if absf(dx) > 3.0:
			_dragged = true
		if _dragged:
			var lo := _offset_for(_cards.size() - 1) - sliver
			var hi := _offset_for(0) + sliver
			_set_offset(clampf(_press_offset + dx, lo, hi))
			accept_event()
	elif event.is_action_pressed("ui_left"):
		go_to(index - 1)
		accept_event()
	elif event.is_action_pressed("ui_right"):
		go_to(index + 1)
		accept_event()
