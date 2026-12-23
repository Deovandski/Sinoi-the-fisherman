class_name PadTabs
## The buttons that change tabs, the same on every screen: L1 and R1, or Q and
## E. A switch of tabs, a folder's tabs, the market's stalls and the
## calendar's months all ask here, and join GROUP while those buttons turn
## them, so the button strip lists them (Prompts).

const GROUP := "pad_tabs"


## The step this press takes: -1 for L1 or Q, 1 for R1 or E, else 0.
static func step(event: InputEvent) -> int:
	if event is InputEventJoypadButton and event.pressed:
		return -1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else (1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else 0)
	if event is InputEventKey and event.pressed and not event.echo:
		return -1 if event.physical_keycode == KEY_Q else (1 if event.physical_keycode == KEY_E else 0)
	return 0


## True when tabs on `scope` (the screen, or the panel on top) turn with them.
static func on(scope: Node) -> bool:
	if scope == null:
		return false
	for n in scope.get_tree().get_nodes_in_group(GROUP):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree() and (n == scope or scope.is_ancestor_of(n)) and not TopPanel.covers(n):
			return true
	return false


## Puts the two buttons' glyphs at the ends of `row` (a row of tabs, or a
## title between two arrows) while a controller or the keyboard is in use.
static func ends(row: BoxContainer) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var pad := tree.root.get_node_or_null("PadInput") if tree != null else null
	if pad == null:
		return
	for left in [true, false]:
		var r := TextureRect.new()
		r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(r)
		if left:
			row.move_child(r, 0)
		var fresh := func(_kind := "") -> void:
			r.visible = pad.uses_buttons()
			r.texture = glyph(left)
		fresh.call()
		pad.kind_changed.connect(fresh)
		pad.glyphs_changed.connect(fresh)
		r.tree_exiting.connect(func() -> void:
			pad.kind_changed.disconnect(fresh)
			pad.glyphs_changed.disconnect(fresh), CONNECT_ONE_SHOT)


## The glyph of the left or right one, for what's in use.
static func glyph(left: bool) -> Texture2D:
	var tree := Engine.get_main_loop() as SceneTree
	var pad := tree.root.get_node_or_null("PadInput") if tree != null else null
	if pad != null and str(pad.kind) == "keys":
		return ButtonGlyph.tex(KEY_Q if left else KEY_E)
	return ButtonGlyph.tex(["button", JOY_BUTTON_LEFT_SHOULDER if left else JOY_BUTTON_RIGHT_SHOULDER])
