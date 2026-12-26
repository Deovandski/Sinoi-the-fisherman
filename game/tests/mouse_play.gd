extends Node
## A mouse in the menus, and Settings from anywhere (the controls proposal,
## 2026-12-22; white paper chapter 15): resting on something says what it is,
## the right button says it all or turns a carried piece (so does the wheel),
## the side button is Back, and Menu (or P) opens Settings over any screen,
## which waits behind it, a fight included.
##   godot --headless --path game res://tests/mouse_play.tscn      # look for MOUSE PLAY OK

var _failures := 0
var _pad: Node
var _saves: Node


func _ready() -> void:
	await get_tree().process_frame
	_pad = get_node("/root/PadInput")
	_saves = get_node("/root/SaveManager")
	_saves.save_path = "user://mouse_play_save.json"   # never touch a real save
	get_window().size = Vector2i(1280, 800)
	await _market()
	await _settings_over_a_screen()
	await _settings_over_a_fight()
	await _typing()
	_pad.use("touch")
	for p in _saves.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("MOUSE PLAY OK")
	get_tree().quit(1 if _failures > 0 else 0)


## Pointing, the right button and the wheel, on the market's backpack.
func _market() -> void:
	var scene := await _open("market")
	var view: BackpackView
	for v in scene.find_children("*", "", true, false):
		if v is BackpackView and v.bag != null and not v.bag.pieces.is_empty():
			view = v
	_check(view != null, "the market shows his backpack")
	if view == null:
		return
	var card: HoverCard = _pad.find_children("*", "", false, false).filter(func(n): return n is HoverCard)[0]
	var at := _piece_at(view)
	_pad.use("pad")
	_move(at)
	await _frames(2)
	_check(_pad.kind == "pad", "a nudge of the desk doesn't take it from the controller")
	for i in 5:
		_move(at)
		await _frames(1)
	_check(_pad.kind == "mouse", "moving the mouse makes it the mouse's turn")
	await _frames(4)
	_check(is_zero_approx((scene as Control).offset_bottom), "the button strip's line goes at once")
	at = _piece_at(view)   # the button strip went, so the backpack has moved
	_move(at)
	await _frames(2)
	_check(not card.showing(), "nothing shows at once")
	await get_tree().create_timer(HoverCard.WAIT + 0.4).timeout
	_check(card.showing(), "resting on a fish says what it is")
	_check(get_viewport().get_visible_rect().encloses(card._card.get_global_rect()), "the card stays on the screen")
	_move(Vector2(3, 3))
	await _frames(3)
	_check(not card.showing(), "moving off puts it away")
	# The right button.
	_move(at)
	await _frames(2)
	var told := [0]
	view.held.connect(func(_p): told[0] += 1)
	_click(at, MOUSE_BUTTON_RIGHT)
	await _frames(4)
	_check(told[0] == 1 or not view.explains, "the right button says all about it")
	for i in 3:   # whatever it opened, the side button closes
		if TopPanel.find(get_tree()) != null:
			_click(at, MOUSE_BUTTON_XBUTTON1)
			await _frames(4)
	_check(TopPanel.find(get_tree()) == null and get_tree().current_scene == scene, "the side button closes what was opened, not the screen")
	# A carried piece turns with the wheel and the right button.
	_press(at, MOUSE_BUTTON_LEFT, true)
	for i in 6:
		_move(at + Vector2(i * 3, 0), MOUSE_BUTTON_MASK_LEFT)
		await _frames(1)
	_check(not view._drag.is_empty(), "a piece is carried")
	if not view._drag.is_empty():
		var rot := int(view._drag.rot)
		_click(at + Vector2(15, 0), MOUSE_BUTTON_WHEEL_UP)
		await _frames(1)
		_check(int(view._drag.rot) == posmod(rot + 1, 4), "the wheel turns it")
		_click(at + Vector2(15, 0), MOUSE_BUTTON_RIGHT)
		await _frames(1)
		_check(int(view._drag.rot) == posmod(rot + 2, 4), "so does the right button")
	_press(at, MOUSE_BUTTON_LEFT, false)
	await _frames(2)
	_close(scene)


## Menu on the tavern: Settings, with the screen waiting behind it; again closes it.
func _settings_over_a_screen() -> void:
	var scene := await _open("tavern")
	_pad.use("pad")
	_menu()
	await _frames(4)
	_check(TopPanel.find(get_tree()) is SettingsPanel, "Menu opens Settings")
	_check(get_tree().paused, "the game waits behind it")
	var focus := get_viewport().gui_get_focus_owner()
	_check(focus != null and TopPanel.find(get_tree()).is_ancestor_of(focus), "the focus is in Settings")
	_menu()
	await _frames(4)
	_check(not TopPanel.find(get_tree()) is SettingsPanel, "Menu again closes it")
	_check(not get_tree().paused, "the game goes on")
	_close(scene)


## Menu in a fight: its clock stands still until Settings closes with B.
func _settings_over_a_fight() -> void:
	var scene := await _open("tavern")
	var stage := FightStage.new()
	stage.size = Vector2(160, 200)
	scene.add_child(stage)
	stage.play(FightCatalog.create("wake_trail", stage.pad_side(), {"seed": 1}, 0.5))
	_pad.use("pad")
	await _frames(6)
	_menu()
	await _frames(3)
	_check(TopPanel.find(get_tree()) is SettingsPanel, "Menu opens Settings over a fight")
	_check(get_tree().paused and not stage.can_process(), "the fight stands still")
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_B
	b.pressed = true
	Input.parse_input_event(b)
	await _frames(4)
	_check(not get_tree().paused and stage.can_process(), "B closes it and the fight goes on")
	_check(get_tree().current_scene == scene, "and nothing left the screen")
	_close(scene)


## Letters typed in a bug report are words, never shortcuts (P is Settings).
func _typing() -> void:
	var scene := await _open("tavern")
	var line := LineEdit.new()
	scene.add_child(line)
	line.grab_focus()
	line.edit()
	for c in [KEY_P, KEY_SPACE, KEY_X, KEY_I]:
		var k := InputEventKey.new()
		k.keycode = c
		k.physical_keycode = c
		k.unicode = c + 32 if c != KEY_SPACE else c
		k.pressed = true
		Input.parse_input_event(k)
		await _frames(2)
	_check(line.text == "p xi", "what's typed lands in the words (%s)" % line.text)
	_check(TopPanel.find(get_tree()) == null and not get_tree().paused, "and opens nothing")
	_close(scene)


# --- Helpers ----------------------------------------------------------------------------

func _open(id: String) -> Node:
	_saves.data = _saves.default_data()
	var save: Dictionary = _saves.data
	save.play.intro_seen = true
	save.pearls = 182
	save.location = "Sanbi"
	save.play.day = 11
	Awake.slept(save)
	var bag := Bags.backpack(save.play)
	var piece := bag.add_to_hand("sanbi", 0, {"fish": "sanbi", "value": 20, "quality": 1, "size_cm": 52.0, "caught_at": "test"})
	bag.place(piece, bag.first_fit(piece))
	save.play.backpack = bag.to_dict()
	var scene: Node = load("res://scenes/%s.tscn" % id).instantiate()
	get_tree().root.add_child(scene)
	get_tree().current_scene = scene
	for panel in get_tree().get_nodes_in_group("closes_on_back"):
		if panel is ReportPanel:
			panel.queue_free()
	await _frames(10)
	return scene


func _close(scene: Node) -> void:
	if is_instance_valid(scene):
		scene.queue_free()


## The middle of one of the cells its first fish takes, on the screen.
func _piece_at(view: BackpackView) -> Vector2:
	for y in range(2, int(view.size.y), 4):
		for x in range(2, int(view.size.x), 4):
			var piece := view.piece_under(Vector2(x, y))
			if not piece.is_empty() and str(piece.get("item", "")) == "sanbi" or str(piece.get("data", {}).get("fish", "")) == "sanbi":
				return view.get_global_transform() * Vector2(x + 2, y + 2)
	return view.get_global_rect().get_center()


## Input events come in window pixels.
func _to_window(at: Vector2) -> Vector2:
	return get_viewport().get_screen_transform() * at


func _move(at: Vector2, mask := 0) -> void:
	var m := InputEventMouseMotion.new()
	m.position = _to_window(at)
	m.global_position = m.position
	m.relative = Vector2(12, 0)
	m.button_mask = mask
	Input.parse_input_event(m)


func _press(at: Vector2, button: int, down: bool) -> void:
	var b := InputEventMouseButton.new()
	b.position = _to_window(at)
	b.global_position = b.position
	b.button_index = button
	b.pressed = down
	Input.parse_input_event(b)


func _click(at: Vector2, button: int) -> void:
	_press(at, button, true)
	_press(at, button, false)


func _menu() -> void:
	for down in [true, false]:
		var b := InputEventJoypadButton.new()
		b.button_index = JOY_BUTTON_START
		b.pressed = down
		Input.parse_input_event(b)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		push_error("FAIL: " + what)
