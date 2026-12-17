extends Node
## The Journal's pages (issue #878). Run with the autoloads on:
##   godot --headless --path game res://tests/journal_pages.tscn
## and look for JOURNAL PAGES OK.
## - from the home screen it has only Fish and Merchants (they carry over from
##   game to game; quests belong to one game), and opens on Fish;
## - from the world map it has Quests, Fish and Merchants, and opens on Quests;
## - a new game's quests start over.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _ready() -> void:
	await get_tree().process_frame
	await _test_home()
	await _test_map()
	_test_new_game()
	JournalBack.scene = "res://scenes/debug.tscn"
	if _failures == 0:
		print("JOURNAL PAGES OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _open(from: String) -> Control:
	JournalBack.scene = from
	var journal: Control = load("res://scenes/journal.tscn").instantiate()
	add_child(journal)
	await get_tree().process_frame
	return journal


func _switch(journal: Control) -> SegmentSwitch:
	return journal.find_children("*", "SegmentSwitch", true, false)[0]


func _test_home() -> void:
	var journal := await _open("res://scenes/main.tscn")
	var pages := _switch(journal)
	var words: Array = pages.options.map(func(o): return str(o.text))
	_check(words == [tr("Fish"), tr("Merchants")], "from the home screen: Fish and Merchants only (%s)" % [words])
	_check(journal.find_children("*", "QuestsList", true, false).is_empty(), "and no quests on it")
	pages.changed.emit(1)
	await get_tree().process_frame
	_check(journal.find_children("*", "QuestsList", true, false).is_empty(), "its second page is Merchants, not Quests")
	journal.queue_free()


func _test_map() -> void:
	var journal := await _open("res://scenes/play_map.tscn")
	var words: Array = _switch(journal).options.map(func(o): return str(o.text))
	_check(words == [tr("Quests"), tr("Fish"), tr("Merchants")], "from the world map: Quests, Fish and Merchants (%s)" % [words])
	_check(not journal.find_children("*", "QuestsList", true, false).is_empty(), "and it opens on Quests")
	journal.queue_free()


func _test_new_game() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	Trip.begin_game(save)
	Quests.refresh(save)
	Quests.add_achievement(save, str(Quests.achievements_open(save)[0].id))
	var had := Quests.list(save).size()
	Trip.start_over(save)
	Quests.refresh(save)
	var steps := Quests.list(save)
	_check(had == 4 and steps.size() == IntroQuests.stages()[0].steps.size() and steps.all(func(q): return str(q.kind) == IntroQuests.KIND and str(q.state) == Quests.OPEN), "a new game's quests start over: just the first steps, open (%d, then %d)" % [had, steps.size()])


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures += 1
