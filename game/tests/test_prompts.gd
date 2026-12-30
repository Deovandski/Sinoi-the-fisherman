extends SceneTree
## The button prompts (issue #537; white paper chapter 15): the legend shows
## only for a controller or the keyboard, Back and close buttons take the Back
## glyph, a tab switch takes L1 and R1, and the legend fits the narrowest
## phone in every language.
##   godot --headless --path game -s res://tests/test_prompts.gd
## Exits with code 1 on failure.

var _failures := 0
var _pad: Node
var _prompts: Node


func _initialize() -> void:
	await process_frame
	_pad = root.get_node("PadInput")
	_prompts = root.get_node("Prompts")
	var save := root.get_node("SaveManager")
	save.save_path = "user://test_prompts_save.json"   # never touch a real save
	save.data = save.default_data()
	save.data.play.intro_seen = true
	save.data.location = "Sanbi"
	_pad.reset_controls()
	_strip()
	await _legend()
	await _backpack_turn()
	await _back_buttons()
	await _tabs()
	await _explain()
	await _fits()
	await _select_glyph()
	await _directions()
	await _dev_mode()
	await _menu_in_fight()
	await _carousel()
	_pad.use("touch")
	_pad.reset_controls()
	if _failures == 0:
		print("All prompt tests passed.")
	quit(1 if _failures > 0 else 0)


func _strip() -> void:
	for pair in [["< Home", "Home"], ["< Back", "Back"], ["‹ Retour", "Retour"], ["العودة >", "العودة"], ["Map", "Map"]]:
		_check(_prompts.strip_arrow(pair[0]) == pair[1], "\"%s\" loses its arrow" % pair[0])


## The legend: none for touch or a mouse, the screen's own for a controller.
func _legend() -> void:
	await _open("res://scenes/play_map.tscn")
	current_scene.finish_zoom()
	_pad.use("touch")
	_prompts.update()
	await process_frame
	_check(not _prompts._bar.visible, "no legend for touch")
	_pad.use("mouse")
	_prompts.update()
	_check(not _prompts._bar.visible, "nor for a mouse")
	_pad.use("pad")
	_prompts.update()
	await process_frame
	_check(_prompts._bar.visible, "a legend for a controller")
	var entries: Array = _prompts.current()
	_check(entries.any(func(e): return e[0] == "tabs") and entries.any(func(e): return e[0] == "ui_cancel"), "the map lists its tabs and Back")
	_pad.use("keys")
	_prompts.update()
	_check(_prompts._bar.visible, "and for the keyboard")
	await _open("res://scenes/main.tscn")
	_pad.use("pad")
	_prompts.update()
	_check(not _prompts.current().any(func(e): return e[0] == "ui_cancel"), "on the home screen, no Back (B does nothing there)")


## The backpack lists Turn by its button, not by an action: it stays in the
## strip, with Back last.
func _backpack_turn() -> void:
	await _open("res://scenes/backpack_test.tscn")
	for kind in ["pad", "keys"]:
		_pad.use(kind)
		var view: Control = current_scene.find_children("*", "", true, false).filter(func(n): return n is BackpackView)[0]
		_pad.go_to(view)
		await process_frame
		_prompts.update()
		var words: Array = _prompts.shown.map(func(e): return e[1])
		_check(words.has("Turn"), "the backpack's Turn is in the strip (%s: %s)" % [kind, words])
		_check(_prompts.shown[-1][0] is String and _prompts.shown[-1][0] == "ui_cancel", "and Back is last (%s)" % kind)


## Back buttons and close buttons: the Back glyph in place of the arrow or X.
func _back_buttons() -> void:
	_pad.use("touch")
	await _open("res://scenes/journal.tscn")
	var back: Button = get_nodes_in_group("back_button").filter(func(b): return current_scene.is_ancestor_of(b))[0]
	var touch_text := back.text
	_check(touch_text.begins_with("<") and back.icon == null, "for touch the Back button reads \"< Back\"")
	_pad.use("pad")
	await process_frame
	_check(back.icon != null and not back.text.begins_with("<"), "for a controller it shows B and its word")
	_pad.use("touch")
	await process_frame
	_check(back.text == touch_text and back.icon == null, "and goes back to how it was for touch")
	var x := Button.new()
	x.text = "X"
	x.add_to_group("close_button")
	current_scene.add_child(x)
	_pad.use("pad")
	await process_frame
	_check(x.text == "" and x.icon != null, "a close button's X becomes the Back glyph")


## The journal's pages switch with L1 and R1, and show them, for a controller.
func _tabs() -> void:
	_pad.use("pad")
	await _open("res://scenes/journal.tscn")
	var pages: SegmentSwitch = _find_switch(current_scene)
	_check(pages != null and pages.shoulders, "the journal's pages take the shoulders")
	var r1 := InputEventJoypadButton.new()
	r1.button_index = JOY_BUTTON_RIGHT_SHOULDER
	r1.pressed = true
	pages._input(r1)
	_check(pages.selected == 1, "R1 goes to Merchants")
	var l1 := InputEventJoypadButton.new()
	l1.button_index = JOY_BUTTON_LEFT_SHOULDER
	l1.pressed = true
	pages._input(l1)
	_check(pages.selected == 0, "L1 back to Fish")
	_check(pages._inset() > 0.0, "room is kept for the L1 and R1 glyphs")
	_pad.use("touch")
	pages._input(r1)
	_check(pages.selected == 0 and pages._inset() == 0.0, "for touch, no glyphs and the shoulders do nothing")
	var plain := SegmentSwitch.new([{"text": "a"}, {"text": "b"}], 0)
	current_scene.add_child(plain)
	_pad.use("pad")
	plain._input(r1)
	_check(plain.selected == 0, "a switch that doesn't take the shoulders ignores them")
	_check(plain.has_meta("pad_focus"), "and a controller can still reach it")


## Y on something that explains itself opens what holding it does for touch
## (issue #538), and the legend says so.
func _explain() -> void:
	_pad.use("touch")
	await _open("res://scenes/play_map.tscn")
	current_scene.finish_zoom()
	for i in 4:
		await process_frame
	var target := _find_explained(current_scene)
	_check(target != null, "the map has something that explains itself")
	if target == null:
		return
	_pad.use("pad")
	await process_frame
	_check(target.focus_mode == Control.FOCUS_ALL, "a controller can reach it")
	target.grab_focus()
	_prompts._key = ""
	_prompts.update()
	_check(_legend_has("ui_explain"), "the legend says Y What's this? on it")
	var y := InputEventJoypadButton.new()
	y.button_index = JOY_BUTTON_Y
	y.pressed = true
	Input.parse_input_event(y)
	Input.flush_buffered_events()
	for i in 3:
		await process_frame
	_check(not _dialogs().is_empty(), "Y opens its explainer")
	for d in _dialogs():
		d.queue_free()
	await process_frame
	var plain := Button.new()
	current_scene.add_child(plain)
	plain.grab_focus()
	_prompts._key = ""
	_prompts.update()
	_check(not _legend_has("ui_explain"), "a button that doesn't explain itself gets no Y")


func _find_explained(node: Node) -> Control:
	for child in node.get_children():
		if child is Control and child.has_meta(Explain.META) and (child as Control).is_visible_in_tree():
			return child
		var deeper := _find_explained(child)
		if deeper != null:
			return deeper
	return null


func _legend_has(what: String) -> bool:
	return _prompts.shown.any(func(e): return e[0] == what)


func _dialogs() -> Array:
	var out := []
	for n in root.find_children("*", "ExplainDialog", true, false):
		out.append(n)
	return out


## The legend fits a 180-wide phone in every language.
func _fits() -> void:
	root.size = Vector2i(180, 320)
	_pad.use("pad")
	await _open("res://scenes/play_map.tscn")
	current_scene.finish_zoom()
	var languages := root.get_node("Languages")
	for code in [""] + languages.LIST.keys():
		languages.choose(code)
		_prompts._key = ""
		_prompts.update()
		for i in 3:
			await process_frame
		var view := root.get_visible_rect().size
		var bar: Rect2 = _prompts._bar.get_global_rect()
		_check(bar.position.x >= 0.0 and bar.end.x <= view.x and bar.position.y >= 0.0, "%s: the map's legend fits the screen (%s in %s)" % [code if code != "" else "en", bar, view])
	languages.choose("")


func _find_switch(node: Node) -> SegmentSwitch:
	for child in node.get_children():
		if child is SegmentSwitch:
			return child
		var deeper := _find_switch(child)
		if deeper != null:
			return deeper
	return null


## A by the focused button (issue #556): beside its words, never on a Back
## button (that one shows B), and only for a controller.
func _select_glyph() -> void:
	await _open("res://scenes/main.tscn")
	_pad.use("pad")
	await process_frame
	var play := _button_named(current_scene, tr("Play"))
	_check(play != null, "the home screen has Play")
	if play == null:
		return
	play.grab_focus()
	for i in 3:
		await process_frame
	var glyph: TextureRect = _prompts._select
	_check(glyph.visible, "A shows by the focused button")
	var r := play.get_global_rect()
	var g := Rect2(glyph.position, glyph.size)
	_check(r.encloses(g), "A sits inside the button (%s in %s)" % [g, r])
	_check(absf(g.get_center().y - r.get_center().y) <= 1.0, "A is level with the words")
	_check(g.end.x < r.get_center().x, "A is before \"Play\", not on its far side")
	_pad.use("touch")
	await process_frame
	_check(not glyph.visible, "no A for touch")
	_pad.use("pad")
	await _open("res://scenes/journal.tscn")
	var back := get_nodes_in_group("back_button").filter(func(b): return (b as Control).is_visible_in_tree())
	if not back.is_empty():
		(back[0] as Control).grab_focus()
		for i in 3:
			await process_frame
		_check(not glyph.visible, "no A on a Back button (it shows B)")


## The d-pad goes to the button that way (issue #556; Deovandski: from
## Achievements, right is the button to its right, down is Play).
func _directions() -> void:
	await _open("res://scenes/main.tscn")
	_pad.use("pad")
	await process_frame
	var trophy := _button_tipped(current_scene, TranslationServer.translate("Achievements"))   # an icon only since #678
	var play := _button_named(current_scene, tr("Play"))
	_check(trophy != null and play != null, "the home screen's buttons are there")
	_check(_button_named(current_scene, tr("Debug")) == null, "no Debug on the home screen: it's Dev Mode in Settings (#620)")
	if trophy == null or play == null:
		return
	_pad._allow_focus(root, true)
	var right: Control = _pad.neighbour(trophy, SIDE_RIGHT)
	_check(right != null and right != play and absf(right.get_global_rect().get_center().y - trophy.get_global_rect().get_center().y) < 4.0, "right from Achievements stays on the top row")
	# Down from Achievements: the Journal under it (#726), the magazine guide
	# under that (#1167), then Play.
	var journal := _button_tipped(current_scene, TranslationServer.translate("Journal"))
	_check(journal != null and _pad.neighbour(trophy, SIDE_BOTTOM) == journal, "down from Achievements is the Journal")
	var magazine := _button_tipped(current_scene, TranslationServer.translate("The magazine guide"))
	_check(magazine != null and _pad.neighbour(journal, SIDE_BOTTOM) == magazine, "down from the Journal is the magazine")
	_check(magazine != null and _pad.neighbour(magazine, SIDE_BOTTOM) == play, "down from the magazine is Play")
	# Up from Play: the magazine or the top row (the trophy and the gear are
	# the same width since #678, so either may be the nearer).
	var up: Control = _pad.neighbour(play, SIDE_TOP)
	_check(up != null and (up == magazine or absf(up.get_global_rect().get_center().y - trophy.get_global_rect().get_center().y) < 4.0), "up from Play is the magazine or the top row")
	_check(_pad.neighbour(trophy, SIDE_LEFT) == null, "nothing left of Achievements: it stays")
	_pad.aim(trophy, "ui_left")
	_check(trophy.get_node_or_null(trophy.focus_neighbor_left) == trophy, "and the focus stays put")


## Debug › Fish games during a fight (issue #558): View opens the screen's
## menus (the picker, with View on it until then), the fingers rest, and B
## goes back to the box without leaving the screen.
func _menu_in_fight() -> void:
	await _open("res://scenes/fish_test.tscn")
	_pad.use("pad")
	for i in 20:
		await process_frame
	_check(_pad.fight_running(), "a fight runs on Debug › Fish games")
	_check(_pad._fighting() and not _pad.in_menu(), "the controller plays the box")
	var picker: Control = _pad.menu_target()
	_check(picker is OptionButton, "View would open the fish picker")
	await process_frame
	_check(_prompts._menu_badge.visible, "View shows on the picker")
	var view := InputEventJoypadButton.new()
	view.button_index = JOY_BUTTON_BACK
	view.pressed = true
	_check(_pad._fight_menu(view), "View opens the menus")
	_check(_pad.in_menu() and root.gui_get_focus_owner() == picker, "the picker has the focus")
	_check(not _pad._fighting(), "the fingers rest")
	var b := InputEventAction.new()
	b.action = "ui_cancel"
	b.pressed = true
	_check(_pad._fight_menu(b), "B goes back to the box")
	_check(not _pad.in_menu() and _pad._fighting(), "the box plays again")
	_check(current_scene.scene_file_path.ends_with("fish_test.tscn"), "and B didn't leave the screen")
	_pad.close_menu()
	# Quit game in Settings (#569) on a computer build, not a phone or the web.
	_check(SettingsPanel.shows_quit(true, false), "Quit game on a computer")
	_check(not SettingsPanel.shows_quit(false, false) and not SettingsPanel.shows_quit(true, true), "no Quit game on a phone or the web")


## Support us as a carousel (issue #572): one page at a time, the arrows and
## L2/R2 turn it (every carousel's, #836), the ends loop, and Arabic turns the other way.
func _carousel() -> void:
	await _open("res://scenes/support.tscn")
	var c: Carousel = current_scene._carousel
	_check(c.page_count() == 3, "Support us has three pages")
	_check(c.index == 0, "it opens on the series")
	_check(not c._prev.disabled and not c._next.disabled, "both arrows work on the first page")
	c._prev.pressed.emit()
	_check(c.index == 2, "‹ on the first page loops to the last")
	c._next.pressed.emit()
	_check(c.index == 0, "› on the last page loops to the first")
	c._next.pressed.emit()
	_check(c.index == 1, "› goes on a page")
	c.go(9)
	_check(c.index == 2 and not c._next.disabled, "the last page, with › still on")
	_pad.use("pad")
	await process_frame
	var l2 := InputEventJoypadMotion.new()
	l2.axis = JOY_AXIS_TRIGGER_LEFT
	l2.axis_value = 1.0
	var let_go := InputEventJoypadMotion.new()
	let_go.axis = JOY_AXIS_TRIGGER_LEFT
	c._input(l2)
	_check(c.index == 1, "L2 goes back a page")
	c._input(l2)
	_check(c.index == 1, "one page a pull, however long it's held")
	c._input(let_go)
	_check(c._prev.icon != null and c._prev.text == "", "‹ shows L2 for a controller")
	c.layout_direction = Control.LAYOUT_DIRECTION_RTL
	c._input(l2)
	_check(c.index == 2, "in Arabic L2 (on the left) goes on a page")
	c._input(let_go)
	c.layout_direction = Control.LAYOUT_DIRECTION_INHERITED
	_pad.use("touch")


## The visible button whose tooltip is `tip` (an icon-only button).
func _button_tipped(node: Node, tip: String) -> Button:
	if node is Button and (node as Button).tooltip_text == tip and (node as Button).is_visible_in_tree():
		return node
	for child in node.get_children():
		var found := _button_tipped(child, tip)
		if found != null:
			return found
	return null


func _button_named(node: Node, text: String) -> Button:
	if node is Button and (node as Button).text == text and (node as Button).is_visible_in_tree():
		return node
	for child in node.get_children():
		var found := _button_named(child, text)
		if found != null:
			return found
	return null


## Dev Mode (#620): Settings offers it at its top right on the home screen,
## not elsewhere, and it opens with Deo's hammock and the GitHub link.
func _dev_mode() -> void:
	await _open("res://scenes/main.tscn")
	var panel := SettingsPanel.show_for(current_scene)
	await process_frame
	var dev := _button_named(panel, tr("Dev Mode"))
	_check(dev != null, "Settings on the home screen has Dev Mode")
	if dev != null:
		dev.pressed.emit()
		for i in 6:
			await process_frame
		_check(current_scene.scene_file_path == "res://scenes/debug.tscn", "Dev Mode opens the test screens")
		_check(not current_scene.find_children("*", "DevModeHeader", true, false).is_empty(), "Dev Mode opens with Deo's hammock")
		_check(_button_named(current_scene, tr("GitHub")) != null, "Dev Mode links the GitHub repo")
	await _open("res://scenes/touch_test.tscn")
	var elsewhere := SettingsPanel.show_for(current_scene)
	await process_frame
	_check(_button_named(elsewhere, tr("Dev Mode")) == null, "no Dev Mode in Settings away from the home screen")
	elsewhere.close()


func _open(path: String) -> void:
	change_scene_to_file(path)
	for i in 4:
		await process_frame


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)
