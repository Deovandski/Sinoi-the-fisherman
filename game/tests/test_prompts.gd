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
	await _back_buttons()
	await _tabs()
	await _explain()
	await _fits()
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


func _open(path: String) -> void:
	change_scene_to_file(path)
	for i in 4:
		await process_frame


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)
