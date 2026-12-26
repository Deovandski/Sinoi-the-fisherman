extends Node
## The quest pin (issue #830). Run with the autoloads on:
##   godot --headless --path game res://tests/quest_pin.tscn
## and look for QUEST PIN OK.
## - an open quest's card has a pin; pressing it tracks the quest, and again stops;
## - a tap on the card itself does nothing, and lets a drag through to the list;
## - the pin under a request of Forway's scientist makes it a quest and tracks
##   it, with a controller, a mouse and a finger, and stops when pressed again.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _ready() -> void:
	await get_tree().process_frame
	var save: Dictionary = SaveManagerScript.default_data()
	save.play.quests.intro = {"stage": IntroQuests.stages().size(), "end": true}   # just one quest on the page: the intro line (#887) aside
	var id := Quests.add_achievement(save, str(Quests.achievements_open(save)[0].id))
	Quests.track(save, id, false)
	var list := QuestsList.new(save, true)   # Dev Mode's: leaves the device's save alone
	add_child(list)
	var pins := _pins(list)
	_check(pins.size() == 1, "an open quest has a pin (%d)" % pins.size())
	var card: Control = list.find_children("*", "PanelContainer", true, false)[0]
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = false
	card.gui_input.emit(tap)
	_check(not bool(Quests.find(save, id).tracked), "a tap on the card doesn't track it")
	_check(card.mouse_filter == Control.MOUSE_FILTER_PASS, "the card lets a drag through to the list")
	pins[0].pressed.emit()
	_check(bool(Quests.find(save, id).tracked), "the pin tracks it")
	pins = _pins(list)
	_check(pins.size() == 1 and pins[0].icon == HudIcons.icon("pushpin"), "a tracked quest's pin is the gold one")
	pins[0].pressed.emit()
	_check(not bool(Quests.find(save, id).tracked), "pressed again, it stops")
	_check(_pins(list)[0].icon == HudIcons.icon("pushpin_off"), "and its pin is grey again")
	list.queue_free()
	await _scientist()
	if _failures == 0:
		print("QUEST PIN OK")
	get_tree().quit(1 if _failures > 0 else 0)


## The scientist's requests, on her panel, with each kind of input.
func _scientist() -> void:
	var saves := get_node("/root/SaveManager")
	var pad := get_node("/root/PadInput")
	saves.save_path = "user://quest_pin_save.json"   # never touch a real save
	for size in [Vector2i(1280, 800), Vector2i(540, 960)]:
		get_window().size = size
		saves.data = saves.default_data()
		var save: Dictionary = saves.data
		save.play.quests.intro = {"stage": IntroQuests.stages().size(), "end": true}
		save.play.day = 30
		var requests := Science.requests(save)
		pad.use("pad")
		var lab := ScientistPanel.open(self)
		await _frames(30)
		var focus := get_viewport().gui_get_focus_owner()
		_check(focus != null and str(focus.get_meta("quest_pin", "")) == str(requests[0].id), "a controller starts on the first request's pin, not on the way out")
		await _pad_a()
		var q := Science.quest_of(save, requests[0])
		_check(not q.is_empty() and bool(q.tracked), "A makes it a quest, tracked")
		_check(get_viewport().gui_get_focus_owner() == focus and (focus as Button).icon == HudIcons.icon("pushpin"), "the selection stays on the pin, now gold")
		await _pad_a()
		_check(not bool(q.tracked) and Quests.list(save).size() == 1, "A again stops tracking it, and it stays in the Journal")
		var second := _scientist_pin(lab, str(requests[1].id))
		await _click(second)
		_check(bool(Science.quest_of(save, requests[1]).get("tracked", false)), "a mouse pins the second")
		var third := _scientist_pin(lab, str(requests[2].id))
		await _tap(third)
		_check(bool(Science.quest_of(save, requests[2]).get("tracked", false)), "a finger pins the third")
		for a in Quests.achievements_open(save).slice(0, 5):
			Quests.add_achievement(save, str(a.id))
		await _tap(_scientist_pin(lab, str(requests[0].id)))
		_check(not bool(q.tracked) and lab.find_child("PinNote", true, false) != null, "with five tracked, it says so and stays untracked")
		lab.close()
		await _frames(3)
	pad.use("touch")
	for p in saves.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _scientist_pin(lab: Node, id: String) -> Button:
	return _pins(lab).filter(func(b): return str(b.get_meta("quest_pin")) == id)[0]


func _pad_a() -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_A
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(4)


## Scrolls to `b` and gives where its middle is on the window.
func _middle(b: Button) -> Vector2:
	var n := b.get_parent()
	while not n is ScrollContainer:
		n = n.get_parent()
	(n as ScrollContainer).ensure_control_visible(b)
	await _frames(3)
	return get_viewport().get_screen_transform() * b.get_global_rect().get_center()


func _click(b: Button) -> void:
	var at: Vector2 = await _middle(b)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(4)


func _tap(b: Button) -> void:
	var at: Vector2 = await _middle(b)
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = at
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(4)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _pins(list: Node) -> Array:
	return list.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("quest_pin"))


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures += 1
