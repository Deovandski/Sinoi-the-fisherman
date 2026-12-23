extends Node
## A controller on the cards and scenes that take over a screen. Run with the
## autoloads on:
##   godot --headless --path game res://tests/pad_cards.tscn   # look for PAD CARDS OK
## - a road event or a catch card takes the focus from the buttons behind it,
##   and gives it back when it closes;
## - A hooks a bite even while a button has the focus;
## - reading the water, the stick moves the cursor, never the focus, and A picks;
## - A (or the game's own button) starts a fight from its intro card, but not
##   while it's still held from the screen before, nor during the first-time hold;
## - A turns the opening story's pages, never Skip.

var _failures := 0
var _pad: Node


func _ready() -> void:
	await get_tree().process_frame
	_pad = get_node("/root/PadInput")
	get_node("/root/SaveManager").save_path = "user://pad_cards_save.json"   # never touch a real save
	await _cards_take_the_focus()
	await _bite_takes_a()
	await _water_read_keeps_the_stick()
	await _fight_card_starts()
	await _story_pages()
	_pad.use("touch")
	for p in get_node("/root/SaveManager").local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("PAD CARDS OK")
	get_tree().quit(1 if _failures > 0 else 0)


## A screen of its own with one button on it.
func _screen() -> Dictionary:
	var screen := Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().root.add_child(screen)
	get_tree().current_scene = screen
	var pressed := [0]
	var b := Button.new()
	b.text = "Behind"
	b.pressed.connect(func(): pressed[0] += 1)
	screen.add_child(b)
	await _frames(2)
	_pad.use("pad")
	b.focus_mode = Control.FOCUS_ALL
	b.grab_focus()
	return {"screen": screen, "button": b, "pressed": pressed}


func _cards_take_the_focus() -> void:
	for kind in ["road event", "catch card"]:
		var s: Dictionary = await _screen()
		var card: Control
		var chosen := [0]
		if kind == "road event":
			card = RoadEventCard.new()
			s.screen.add_child(card)
			card.show_event(RoadEvents.config().events[0], [{"text": "Go on"}])
			card.chosen.connect(func(_c): chosen[0] += 1)
		else:
			card = CatchDialog.new()
			s.screen.add_child(card)
			card.open(null, "Caught", ["A fish"], ["Keep"])
			card.chosen.connect(func(_i): chosen[0] += 1)
		await _frames(3)
		_check(get_viewport().gui_get_focus_owner() != s.button, "%s: the button behind it lets the focus go" % kind)
		await _press(JOY_BUTTON_A)
		_check(chosen[0] == 0 and s.pressed[0] == 0, "%s: a press meant for the fight does nothing in its first moment" % kind)
		await get_tree().create_timer(_pad.CARD_GUARD + 0.1).timeout
		await _press(JOY_BUTTON_A)
		_check(s.pressed[0] == 0, "%s: A never presses the button behind it" % kind)
		_check(chosen[0] == 1, "%s: then the first A answers the card" % kind)
		card.queue_free()
		await _frames(3)
		_check(get_viewport().gui_get_focus_owner() == s.button, "%s: closed, the focus is back where it was" % kind)
		s.screen.queue_free()
		await _frames(2)


func _bite_takes_a() -> void:
	var s: Dictionary = await _screen()
	var w := BiteWatch.new()
	w.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.screen.add_child(w)
	var hooked := [0]
	w.hooked.connect(func(_t): hooked[0] += 1)
	w.start_wait()
	w.bite(4.0)
	s.button.grab_focus()
	await _press(JOY_BUTTON_A)
	_check(hooked[0] == 1 and s.pressed[0] == 0, "a bite: A hooks the fish though a button has the focus")
	s.screen.queue_free()
	await _frames(2)


func _water_read_keeps_the_stick() -> void:
	var s: Dictionary = await _screen()
	var read := WaterRead.new()
	read.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.screen.add_child(read)
	await _frames(1)
	read.start("1|Sanbi|shore|sanbi_docks|", 0.2)
	await _frames(1)
	await _press(JOY_BUTTON_DPAD_DOWN)
	_check(get_viewport().gui_get_focus_owner() == s.button, "reading the water: a direction doesn't move the focus (%s)" % get_viewport().gui_get_focus_owner())
	await _press(JOY_BUTTON_A)
	_check(read.picked != Vector2.INF and s.pressed[0] == 0, "and A picks a spot")
	s.screen.queue_free()
	await _frames(2)


func _fight_card_starts() -> void:
	for id in ["slide_guide", "beat_notes", "shadow_taps", "tempt_fish", "coral_spiral"]:
		var s: Dictionary = await _screen()
		var stage := FightStage.new()
		stage.size = Vector2(180, 260)
		s.screen.add_child(stage)
		await _frames(1)
		await _hold(JOY_BUTTON_A, true)   # the A that hooked the fish
		stage.play(FightCatalog.create(id, stage.pad_side(), {"seed": 1}, 0.3), {"title": "Karkoi", "hold": 0.3})
		await _frames(3)
		_check(stage.intro_showing(), "%s's card: an A still held from before doesn't start it" % id)
		await _hold(JOY_BUTTON_A, false)
		var before: int = s.pressed[0]   # the button behind had that first A
		await _press(JOY_BUTTON_A)
		_check(stage.intro_showing(), "%s's card: nor a press during the first-time hold" % id)
		while stage.holding():
			await _frames(1)
		await _frames(2)
		_check(stage.intro_showing(), "%s's card: it waits once the hold is over" % id)
		var own := _start_button(stage)
		if own == JOY_BUTTON_A:
			await _press(own)
		else:
			# Read straight from the controller, and none is connected here.
			_pad.fake["button%d" % own] = true
			await _frames(2)
			_pad.fake.erase("button%d" % own)
		_check(not stage.intro_showing(), "%s's card: then a press starts the fight" % id)
		_check(s.pressed[0] == before, "%s's card: and presses nothing behind it" % id)
		s.screen.queue_free()
		await _frames(2)


## A game's own button where it has one, else A.
func _start_button(stage: FightStage) -> int:
	var own := stage.mode.pad_buttons()
	return JOY_BUTTON_A if own.is_empty() else own[0]


func _hold(button: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = down
	Input.parse_input_event(e)
	await _frames(2)


func _story_pages() -> void:
	var intro: Node = load("res://scenes/intro.tscn").instantiate()
	get_tree().root.add_child(intro)
	get_tree().current_scene = intro
	await _frames(2)
	_pad.use("pad")
	await _press(JOY_BUTTON_DPAD_DOWN)
	for i in 2:
		await _press(JOY_BUTTON_A)
	_check(is_instance_valid(intro) and get_tree().current_scene == intro, "the opening story: A never skips it")
	_check(intro.shown() > 0 or intro.now() > 0.0, "A turns its pages")
	intro.queue_free()
	await _frames(2)


func _press(button: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("ok   " + what)
	else:
		_failures += 1
		push_error("FAIL: " + what)
