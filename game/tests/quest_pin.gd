extends Node
## The quest pin (issue #830). Run with the autoloads on:
##   godot --headless --path game res://tests/quest_pin.tscn
## and look for QUEST PIN OK.
## - an open quest's card has a pin; pressing it tracks the quest, and again stops;
## - a tap on the card itself does nothing, and lets a drag through to the list.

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
	if _failures == 0:
		print("QUEST PIN OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _pins(list: Node) -> Array:
	return list.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("quest_pin"))


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures += 1
