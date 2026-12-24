extends Node
## The button prompts for controller and keyboard players (issue #537; white
## paper chapter 15, Deovandski 2026-12-11: the legend "always shown" while a
## controller is in use). Three things, all only while PadInput.uses_buttons():
##
## - **The legend**: a strip on its own line at the bottom of the screen (the
##   controls proposal, 2026-12-22) listing what this screen's buttons do: "✥
##   Move · A Select · B Back". The screen gives up that line (_reserve()), so
##   the strip never covers a button. On a screen with a fight box (the trip)
##   it floats instead, at the start side, so the box never changes size: out
##   of the way of the focused button and of `prompts_avoid()`, and hidden
##   during a fight.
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
## Without prompts(), a screen gets what works there and nothing else
## (_defaults()): the tabs, the carousel, Move with more than one thing to move
## between, Select, its shortcut (PadInput.shortcut()), and Back. Where the
## strip floats, a card keeps it off itself with `func prompts_avoid() -> Rect2`.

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
var _hold: ColorRect
var _select: TextureRect   # the A by the focused button
var _menu_badge: TextureRect   # View on the test screens' picker during a fight (#558)
## What the legend lists now (for the tests).
var shown: Array = []
## The screen that gave up its bottom line for the strip, and how tall it is.
var _lent: Control
var line_height := 0.0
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
	_hold = ColorRect.new()   # a held B filling up on a story (PadInput.held_back)
	_hold.color = Color("ffd166")
	_hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold.visible = false
	_layer.add_child(_hold)
	get_tree().node_added.connect(_on_node_added)
	var pad := _pad()
	if pad != null:
		pad.kind_changed.connect(func(_kind: String) -> void:
			_wait = 0.0   # the strip's line goes or comes at once, never under a moving pointer
			_refresh_buttons())
		pad.glyphs_changed.connect(func() -> void:
			_key = ""
			_refresh_buttons())


func _process(delta: float) -> void:
	_place_select()
	var pad := _pad()
	var share: float = pad.held_back() if pad != null else 0.0
	_hold.visible = share > 0.0 and _bar.visible
	if _hold.visible:
		_hold.position = _bar.position
		_hold.size = Vector2(_bar.size.x * share, 2)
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
		_reserve(0.0)
		return
	var source := _source()
	var list: Array = _entries(source).duplicate()
	if _explainer() != null and not list.any(func(e): return _names(e, "ui_explain")):
		list.append(["ui_explain", tr("What's this?")])
	# Back is always the last one.
	var back := list.filter(func(e): return _names(e, "ui_cancel"))
	list = list.filter(func(e): return not _names(e, "ui_cancel")) + back
	# The keyboard has no triggers: a carousel turns with left and right.
	if str(pad.kind) == "keys":
		list = list.filter(func(e): return not _names(e, "triggers"))
	var line := _on_a_line()
	if not line:
		_reserve(0.0)
	if list.is_empty() and not line:
		_hide()
		return
	shown = list
	var avoid: Variant = source.prompts_avoid() if source != null and source.has_method("prompts_avoid") else null
	var key := "%s|%s|%s|%s|%s" % [str(pad.kind), str(list), get_viewport().get_visible_rect().size, "line" if line else _focus_rect(), avoid]
	if key == _key and _bar.visible:
		if line:
			_reserve(line_height)   # another screen may have come up since
		return
	_key = key
	_fill(list)
	_bar.visible = true
	_place.call_deferred(source, line)


## True when a legend's entry is for `action`. An entry can also hold an input
## itself (["button", JOY_BUTTON_X], the backpack's Turn), which GDScript won't
## compare with a word.
static func _names(entry: Array, action: String) -> bool:
	return entry[0] is String and entry[0] == action


## The strip has its own line, except beside a fight box (it floats there).
func _on_a_line() -> bool:
	return get_tree().current_scene is Control and get_tree().get_first_node_in_group("fight_stage") == null


## The screen gives its bottom `height` pixels to the strip (0: takes them back).
func _reserve(height: float) -> void:
	var scene := get_tree().current_scene as Control
	if is_instance_valid(_lent) and (_lent != scene or height <= 0.0):
		_lent.offset_bottom = 0.0
		_lent = null
	if height > 0.0 and scene != null:
		_lent = scene
		if not is_equal_approx(scene.offset_bottom, -height):
			scene.offset_bottom = -height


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


## What works on a screen (or the panel on top) that doesn't say: never a
## button that does nothing there.
func _defaults() -> Array:
	var pad := _pad()
	var scope: Node = pad._scope() if pad != null else null
	if scope == null:
		return []
	var out := []
	if PadTabs.on(scope):
		out.append(["tabs", tr("Tabs")])
	if _turns(scope):
		out.append(["triggers", tr("Turn")])
	var all: Array = pad._focusables(scope)
	if all.size() > 1:
		out.append(["move", tr("Move")])
	if all.any(func(c): return not pad.leaves(c)):
		out.append(["ui_accept", tr("Select")])
	var short: Array = pad.shortcut()
	if not short.is_empty():
		out.append(["ui_fish", str(short[0])])
	var back := get_node_or_null("/root/BackNav")
	if back != null and back.can_go_back():
		out.append(["ui_cancel", tr("Back")])
	return out


## A carousel or reel on `scope` that L2 and R2 turn.
func _turns(scope: Node) -> bool:
	for c in scope.find_children("*", "Control", true, false):
		if not (c as Control).is_visible_in_tree():
			continue
		if (c is Carousel and (c as Carousel).page_count() > 1) or (c is ReelPicker and (c as ReelPicker).triggers and (c as ReelPicker).card_count() > 1):
			return true
	return false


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


## On its own line: along the bottom, as wide as the screen. Floating (beside a
## fight box): at the bottom on the start side, or over the focused button and
## what the screen asks to keep clear.
func _place(source: Node, line: bool) -> void:
	var view := get_viewport().get_visible_rect().size
	_style_bar(line)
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
	if line:
		_bar.position = Vector2(0, view.y - _bar.size.y)
		line_height = _bar.size.y
		if _bar.visible:
			_reserve(line_height)
		return
	var y := view.y - _bar.size.y - MARGIN
	var rtl := _bar.is_layout_rtl()
	var x := view.x - _bar.size.x - MARGIN if rtl else MARGIN
	var rect := Rect2(Vector2(x, y), _bar.size)
	var lowest := y
	# Out of the way of the focused button, and of what the screen asks
	# (a pop-up over the map): just under it, else just over it, else at the
	# top under the top bar.
	var avoid: Array[Rect2] = [_focus_rect()]
	if is_instance_valid(source) and source.has_method("prompts_avoid"):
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


## The line runs edge to edge with one border along its top; the floating
## strip is a small framed box.
func _style_bar(line: bool) -> void:
	var style: StyleBoxFlat = _bar.get_theme_stylebox("panel")
	style.bg_color = Color(STRIP, 1.0) if line else STRIP
	style.set_border_width_all(0 if line else 1)
	style.border_width_top = 1
	style.set_corner_radius_all(0 if line else 3)
	_items.alignment = FlowContainer.ALIGNMENT_CENTER if line else FlowContainer.ALIGNMENT_BEGIN
	_bar.custom_minimum_size = Vector2(get_viewport().get_visible_rect().size.x, 13) if line else Vector2.ZERO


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
		if tex != null and _in_sight(owner):
			if _select.texture != tex:
				_select.texture = tex
			at = select_spot(owner, tex.get_size())
	_select.visible = at != null
	if at != null:
		_select.position = at
		_select.size = _select.texture.get_size()


## False while a list has `c` scrolled out of it.
static func _in_sight(c: Control) -> bool:
	var at := c.get_global_rect().get_center()
	var n := c.get_parent()
	while n != null:
		if n is ScrollContainer and not (n as ScrollContainer).get_global_rect().has_point(at):
			return false
		n = n.get_parent()
	return true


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
		var words := str(button.get_meta("prompt_text"))
		button.icon = ButtonGlyph.for_action("ui_cancel")
		button.text = strip_arrow(words) if back else ("" if words == "X" else words)   # Cancel keeps its word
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
