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
## - **A by the focused button** (issue #556; Deovandski: "standardize that",
##   as Back buttons show B): the select button's glyph next to the focused
##   button's words, on the reading-start side (after them when an icon sits
##   there); an icon-only button gets it on its corner.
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

const LAYER := 120          # over the screens and FpsGraph (110)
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
var _select: TextureRect   # the A by the focused button
var _menu_badge: TextureRect   # View on the test screens' picker during a fight (#558)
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
	_select = TextureRect.new()
	_select.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_select.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_select.visible = false
	_layer.add_child(_select)
	_menu_badge = TextureRect.new()
	_menu_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_menu_badge.visible = false
	_layer.add_child(_menu_badge)
	get_tree().node_added.connect(_on_node_added)
	var pad := _pad()
	if pad != null:
		pad.kind_changed.connect(func(_kind: String) -> void: _refresh_buttons())
		pad.glyphs_changed.connect(func() -> void:
			_key = ""
			_refresh_buttons())


func _process(delta: float) -> void:
	_place_select()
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
	var list: Array = _entries(source).duplicate()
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
	return _entries(_source())


## What the legend lists: the focused control's own, when it reads the
## buttons itself (the backpack's cursor, issue #579), else what `source` (the
## screen or its topmost panel, which still places the legend) says.
func _entries(source: Node) -> Array:
	var owner := get_viewport().gui_get_focus_owner()
	if owner != null and owner.has_meta("pad_handles") and owner.has_method("prompts") and owner.is_visible_in_tree():
		return owner.prompts()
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
	if TopPanel.covers(owner):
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
	var top := TopPanel.find(tree)
	if top != null and top.has_method("prompts"):
		return top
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


## The glyphs for one entry (ButtonGlyph.named(), or any input).
func _glyphs(what: Variant) -> Array:
	if what is String:
		return ButtonGlyph.named(str(what))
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


# --- A by the focused button ---------------------------------------------------------

## Every frame (a list scrolls, a button moves): the select glyph by the
## focused button, or hidden.
func _place_select() -> void:
	_place_menu_badge()
	var pad := _pad()
	var owner := get_viewport().gui_get_focus_owner()
	var at: Variant = null
	if pad != null and pad.uses_buttons() and not pad._fighting() and owner != null and owner.is_visible_in_tree():
		var tex := ButtonGlyph.for_action("ui_accept")
		if tex != null:
			if _select.texture != tex:
				_select.texture = tex
			at = select_spot(owner, tex.get_size())
	_select.visible = at != null
	if at != null:
		_select.position = at
		_select.size = _select.texture.get_size()


## During a fight on a screen whose menus View opens (#558): the View glyph
## on what it would focus (the test screens' picker), just before its arrow.
func _place_menu_badge() -> void:
	var pad := _pad()
	var target: Control = null
	if pad != null and pad.uses_buttons() and pad.fight_running() and not pad.in_menu():
		target = pad.menu_target()
	if target == null or not target.is_visible_in_tree():
		_menu_badge.visible = false
		return
	var tex: Texture2D = ButtonGlyph.tex(KEY_TAB) if str(pad.kind) == "keys" else ButtonGlyph.tex(["button", JOY_BUTTON_BACK])
	if _menu_badge.texture != tex:
		_menu_badge.texture = tex
	var r := target.get_global_rect()
	var g := tex.get_size()
	var x := r.position.x + 14.0 if target.is_layout_rtl() else r.end.x - g.x - 14.0
	_menu_badge.position = Vector2(x, r.get_center().y - g.y / 2.0).round()
	_menu_badge.size = g
	_menu_badge.visible = true


## Where the select glyph (`glyph` big) goes for `c`, in screen pixels, or null
## for none: Back and close buttons show B already.
static func select_spot(c: Control, glyph: Vector2) -> Variant:
	if c.is_in_group("back_button") or c.is_in_group("close_button") or c.has_meta("pad_handles"):
		return null   # B is on them already; a control with its own cursor shows it there
	if c.has_method("select_spot"):
		return c.select_spot(glyph)   # its own spot (the reel's card in view, #816)
	var r := c.get_global_rect()
	var mid_y := roundf(r.get_center().y - glyph.y / 2.0)
	if not (c is Button) or (c as Button).text.strip_edges() == "":
		# No words (the gear, a calendar day): on its top end corner.
		var cx := r.position.x - 1.0 if c.is_layout_rtl() else r.end.x - glyph.x + 1.0
		return Vector2(cx, r.position.y - 1.0).round()
	var b := c as Button
	var font := b.get_theme_font("font")
	var font_size := b.get_theme_font_size("font_size")
	var box := b.get_theme_stylebox("normal")
	var inner_l := r.position.x + box.get_margin(SIDE_LEFT)
	var inner_r := r.end.x - box.get_margin(SIDE_RIGHT)
	var icon_w := 0.0
	if b.icon != null and not b.expand_icon:
		icon_w = b.icon.get_width() + float(b.get_theme_constant("h_separation"))
	var text_w := minf(font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, inner_r - inner_l - icon_w)
	var rtl := b.is_layout_rtl()
	# The icon's side: the start side unless it's set to the end.
	var icon_end := b.icon_alignment == HORIZONTAL_ALIGNMENT_RIGHT
	if rtl:
		icon_end = not icon_end
	var left := inner_l + (0.0 if icon_end else icon_w)
	var right := inner_r - (icon_w if icon_end else 0.0)
	var start := left
	match b.alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			start = left + floorf((right - left - text_w) / 2.0)
		HORIZONTAL_ALIGNMENT_RIGHT:
			start = right - text_w
	var before := start - glyph.x - 2.0   # left of the words
	var after := start + text_w + 2.0     # right of them
	var x := before
	# Arabic reads from the right: the glyph goes on the words' right. A side
	# taken by an icon, or out of the button, sends it to the other side.
	var want_after := rtl
	if not want_after and (before < left - 1.0 or (icon_w > 0.0 and not icon_end and before < left)):
		want_after = true
	elif want_after and after + glyph.x > right + 1.0:
		want_after = false
	if want_after:
		x = after
	return Vector2(clampf(x, r.position.x + 1.0, r.end.x - glyph.x - 1.0), mid_y).round()


# --- Back and close buttons ---------------------------------------------------------

## The node is held weakly: one freed before the deferred call is skipped
## quietly (as in PadInput).
func _on_node_added(node: Node) -> void:
	if node is Button:
		var ref: WeakRef = weakref(node)
		(func():
			var b := ref.get_ref() as Node
			if b != null:
				_decorate(b)).call_deferred()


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
