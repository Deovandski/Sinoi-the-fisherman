extends Node
## The button prompts for controller and keyboard players (issue #537; white
## paper chapter 15, Deovandski 2026-12-11: the legend "always shown" while a
## controller is in use). Three things, all only while PadInput.uses_buttons():
##
## - **The legend**: a strip at the bottom of the screen (the start side: left,
##   right in Arabic) listing what this screen's buttons do: "✥ Move · A Select
##   · B Back". It moves to the top when the focused button sits under it, and
##   hides during a fight (the screen stays clear) and while nothing is listed.
## - **Back buttons** (the "back_button" group): their "<" becomes the Back
##   button's glyph (B, or Esc on the keyboard).
## - **Close buttons** (the "close_button" group, an "X"): the X becomes it too.
## - **What's this?** (issue #538): Y (or I) on the focused thing opens what a
##   touch player gets by holding it (Explain), and the legend lists it there.
##
## A screen (or an open panel, topmost first) says what goes in its legend:
##
##   func prompts() -> Array:
##       return [["move", tr("Move")], ["ui_accept", tr("Open")], ["ui_cancel", tr("Home")]]
##
## Each entry is [what, words]: an action PadInput binds ("ui_accept",
## "ui_cancel", "finger_1", "finger_2"), "move" (the d-pad or the arrow keys),
## "tabs" (L1 and R1), or any input ButtonGlyph draws. `[]` shows no legend.
## Without prompts(), a screen gets Move, Select and (when B does something)
## Back. A screen with a footer keeps the legend above it with
## `func prompts_bottom() -> float` (pixels to keep clear at the bottom), and
## keeps it off a part of the screen with `func prompts_avoid() -> Rect2`.

const LAYER := 120          # under PadInput's pointer (128)
const FONT_SIZE := 7
const CHECK_EVERY := 0.2    # seconds between looks at what's on screen
const MARGIN := 2.0
const STRIP := Color(0.06, 0.09, 0.16, 0.88)
const EDGE := Color("5a6988")
const WORDS := Color("eef6fa")
## The arrows and brackets a Back button's label starts with in any language.
const ARROWS := "<>‹›←→«»〈〉"

var _layer: CanvasLayer
var _bar: PanelContainer
var _items: HFlowContainer
var _key := ""
## What the legend lists now (for the tests).
var shown: Array = []
var _wait := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = LAYER
	add_child(_layer)
	_bar = PanelContainer.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = STRIP
	style.border_color = EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 3
	style.content_margin_right = 3
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	_bar.add_theme_stylebox_override("panel", style)
	_bar.visible = false
	_layer.add_child(_bar)
	_items = HFlowContainer.new()
	_items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_items.add_theme_constant_override("h_separation", 6)
	_items.add_theme_constant_override("v_separation", 1)
	_bar.add_child(_items)
	get_tree().node_added.connect(_on_node_added)
	var pad := _pad()
	if pad != null:
		pad.kind_changed.connect(func(_kind: String) -> void: _refresh_buttons())
		pad.glyphs_changed.connect(func() -> void:
			_key = ""
			_refresh_buttons())


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = CHECK_EVERY
	update()


## Looks at what's on screen and redraws the legend if anything changed.
func update() -> void:
	var pad := _pad()
	if pad == null or not pad.uses_buttons() or pad._fighting():
		_hide()
		return
	var source := _source()
	var list: Array = (source.prompts() if source != null and source.has_method("prompts") else _defaults()).duplicate()
	if _explainer() != null and not list.any(func(e): return e[0] == "ui_explain"):
		list.insert(mini(2, list.size()), ["ui_explain", tr("What's this?")])
	if list.is_empty():
		_hide()
		return
	shown = list
	var avoid: Variant = source.prompts_avoid() if source != null and source.has_method("prompts_avoid") else null
	var key := "%s|%s|%s|%s|%s" % [str(pad.kind), str(list), get_viewport().get_visible_rect().size, _focus_rect(), avoid]
	if key == _key and _bar.visible:
		return
	_key = key
	_fill(list)
	_bar.visible = true
	_place.call_deferred(source)


## The legend's entries: what this screen (or its topmost open panel) says.
func current() -> Array:
	var source := _source()
	return source.prompts() if source != null and source.has_method("prompts") else _defaults()


## Y (or I): explain the focused thing.
func _input(event: InputEvent) -> void:
	var pad := _pad()
	if pad == null or not pad.uses_buttons() or pad._fighting():
		return
	if event.is_action_pressed("ui_explain") and not event.is_echo():
		var e := _explainer()
		if e != null:
			e.fire()
			get_viewport().set_input_as_handled()


## The Explain for the focused control (or one around it), or null.
func _explainer() -> Explain:
	var owner := get_viewport().gui_get_focus_owner()
	if owner == null:
		return null
	# Behind an open panel (the explainer itself, say), the focused thing
	# underneath doesn't count.
	var panels := get_tree().get_nodes_in_group("closes_on_back").filter(func(n): return n is CanvasItem and n.is_visible_in_tree())
	if not panels.is_empty() and not (panels.back() as Node).is_ancestor_of(owner):
		return null
	return Explain.of(owner)


func _hide() -> void:
	shown = []
	if _bar.visible:
		_bar.visible = false
	_key = ""


## The topmost open panel with a legend of its own, else the screen.
func _source() -> Node:
	var tree := get_tree()
	var panels := tree.get_nodes_in_group("closes_on_back").filter(func(n): return n is CanvasItem and n.is_visible_in_tree())
	for i in range(panels.size() - 1, -1, -1):
		if panels[i].has_method("prompts"):
			return panels[i]
	if not panels.is_empty():
		return null   # a panel with no legend of its own: the defaults
	return tree.current_scene


func _defaults() -> Array:
	var out := [["move", tr("Move")], ["ui_accept", tr("Select")]]
	var back := get_node_or_null("/root/BackNav")
	var panels := get_tree().get_nodes_in_group("closes_on_back").filter(func(n): return n is CanvasItem and n.is_visible_in_tree())
	if back == null or not back._at_home() or not panels.is_empty():
		out.append(["ui_cancel", tr("Back")])
	return out


func _fill(list: Array) -> void:
	for child in _items.get_children():
		_items.remove_child(child)
		child.queue_free()
	for entry in list:
		var glyphs := _glyphs(entry[0])
		if glyphs.is_empty():
			continue
		var item := HBoxContainer.new()
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_theme_constant_override("separation", 2)
		for g in glyphs:
			var r := TextureRect.new()
			r.texture = g
			r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			item.add_child(r)
		var words := Label.new()
		words.text = str(entry[1])
		words.add_theme_font_size_override("font_size", FONT_SIZE)
		words.add_theme_color_override("font_color", WORDS)
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		item.add_child(words)
		_items.add_child(item)


## The glyphs for one entry: an action's button, the d-pad, L1 and R1 for
## tabs, or any input.
func _glyphs(what: Variant) -> Array:
	var pad := _pad()
	if what is String:
		match str(what):
			"move":
				return [ButtonGlyph.move()]
			"tabs":
				return [ButtonGlyph.tex(["button", JOY_BUTTON_LEFT_SHOULDER]), ButtonGlyph.tex(["button", JOY_BUTTON_RIGHT_SHOULDER])]
		if pad != null and pad.bindings.has(str(what)):
			var t := ButtonGlyph.for_action(str(what))
			return [t] if t != null else []
	return [ButtonGlyph.tex(what)]


## Bottom of the screen on the start side, above the screen's footer; at the
## top when the focused button sits under it.
func _place(source: Node) -> void:
	var view := get_viewport().get_visible_rect().size
	# One row when it fits; otherwise as wide as the screen, wrapping between
	# entries (a flow container needs its width given).
	var natural := 0.0
	for item in _items.get_children():
		natural += (item as Control).get_combined_minimum_size().x
	natural += 6.0 * maxf(_items.get_child_count() - 1, 0)
	var widest := view.x - MARGIN * 2.0 - 8.0
	_items.custom_minimum_size = Vector2(minf(ceilf(natural), widest), 0)
	_items.size = Vector2(_items.custom_minimum_size.x, 0)
	# The flow works out its height from its width on the next sort: measure
	# the strip after it.
	await get_tree().process_frame
	_bar.size = Vector2.ZERO
	_bar.reset_size()
	var bottom := 0.0
	if source != null and source.has_method("prompts_bottom"):
		bottom = float(source.prompts_bottom())
	var y := view.y - bottom - _bar.size.y - MARGIN
	var rtl := _bar.is_layout_rtl()
	var x := view.x - _bar.size.x - MARGIN if rtl else MARGIN
	var rect := Rect2(Vector2(x, y), _bar.size)
	var lowest := y
	# Out of the way of the focused button, and of what the screen asks
	# (a pop-up over the map): just under it, else just over it, else at the
	# top under the top bar.
	var avoid: Array[Rect2] = [_focus_rect()]
	if source != null and source.has_method("prompts_avoid"):
		avoid.append(source.prompts_avoid())
	for r in avoid:
		if r.size == Vector2.ZERO or not r.intersects(rect):
			continue
		if r.end.y + 2.0 <= lowest:
			rect.position.y = r.end.y + 2.0
		elif r.position.y - rect.size.y - 2.0 >= 18.0:
			rect.position.y = r.position.y - rect.size.y - 2.0
		else:
			rect.position.y = 18.0
	_bar.position = rect.position.round()


func _focus_rect() -> Rect2:
	var owner := get_viewport().gui_get_focus_owner()
	return owner.get_global_rect() if owner != null else Rect2()


# --- Back and close buttons ---------------------------------------------------------

func _on_node_added(node: Node) -> void:
	if node is Button:
		_decorate.call_deferred(node)


func _refresh_buttons() -> void:
	for group in ["back_button", "close_button"]:
		for b in get_tree().get_nodes_in_group(group):
			_decorate(b)
	_key = ""


## A Back button shows the Back glyph in place of its "<"; a close button's X
## becomes the glyph. Put back as it was for touch and mouse.
func _decorate(b: Node) -> void:
	if not is_instance_valid(b) or not (b is Button):
		return
	var back := b.is_in_group("back_button")
	var close := b.is_in_group("close_button")
	if not back and not close:
		return
	var button := b as Button
	var pad := _pad()
	var on: bool = pad != null and pad.uses_buttons()
	if not button.has_meta("prompt_text"):
		button.set_meta("prompt_text", button.text)
		button.set_meta("prompt_icon", button.icon)
	if on:
		button.icon = ButtonGlyph.for_action("ui_cancel")
		button.text = "" if close else strip_arrow(str(button.get_meta("prompt_text")))
	else:
		button.icon = button.get_meta("prompt_icon")
		button.text = str(button.get_meta("prompt_text"))


## "< Home" -> "Home" (and "Home >", "‹ Accueil"…).
static func strip_arrow(text: String) -> String:
	var t := text.strip_edges()
	while t != "" and ARROWS.contains(t[0]):
		t = t.substr(1).strip_edges()
	while t != "" and ARROWS.contains(t[t.length() - 1]):
		t = t.substr(0, t.length() - 1).strip_edges()
	return t


func _pad() -> Node:
	return get_node_or_null("/root/PadInput")
