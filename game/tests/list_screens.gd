extends Node
## The list and story shapes (white paper chapter 16), played with a
## controller's own events. Run with the autoloads on:
##   godot --headless --path game res://tests/list_screens.tscn   # look for LIST SCREENS OK
## - on a wide screen the selection starts on the first row (the calendar on
##   today), moving it explains the row beside the list at once, A goes to
##   what can be pressed there, and back lands on the same row;
## - L1/R1 turn the Journal's pages and the achievements' groups, onto the
##   first row;
## - upright every row is its whole explanation, with nothing beside it;
## - turning the screen keeps the list;
## - a story's words and its way on never cover each other or the picture;
## - B has to be held to skip a story: a tap does nothing.

var _failures := 0
var _pad: Node
var _sm: Node


func _ready() -> void:
	await get_tree().process_frame
	_pad = get_node("/root/PadInput")
	_sm = get_node("/root/SaveManager")
	_sm.save_path = "user://list_screens_save.json"
	_size(true)
	_pad.use("pad")
	await _skills()
	await _journal()
	await _achievements()
	await _calendar()
	await _upright()
	for wide in [true, false]:
		_size(wide)
		await _stories(wide)
	_size(true)
	await _hold_to_skip()
	_pad.use("touch")
	for p in _sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("LIST SCREENS OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _size(wide: bool) -> void:
	get_tree().root.size = Vector2i(1280, 800) if wide else Vector2i(540, 960)


func _fresh() -> void:
	_sm.data = _sm.default_data()
	var save: Dictionary = _sm.data
	save.location = "Sanbi"
	save.play.intro_seen = true
	save.play.day = 11
	save.play.energy = 3
	for i in 6:
		var entry := {"fish": ["sanbi", "karkoi"][i % 2], "pearls": 6 + i, "quality": i % 3, "size_cm": 30.0 + i, "streak": 0, "caught_at": "2026-12-05T09:00:00", "day": 4 + i, "place": "Sanbi", "night": false}
		CatchLog.add(save, entry)
		Journal.record(save.journal, entry)
	JournalBack.scene = "res://scenes/play_map.tscn"
	JournalBack.fish = ""


func _scene(path: String) -> Node:
	var s: Node = load(path).instantiate()
	get_tree().root.add_child(s)
	get_tree().current_scene = s
	await _frames(6)
	return s


func _close(s: Node) -> void:
	if is_instance_valid(s):
		s.queue_free()
	await _frames(3)


func _skills() -> void:
	_fresh()
	Skills.progress(_sm.data).points = 3
	var s: Node = await _scene("res://scenes/sinoi.tscn")
	var list: ListPair = s._list
	_check(list.wide() and _focus() == list.row_at() and list.at == "energy", "skills: starts on the first one (%s)" % _focus())
	await _press(JOY_BUTTON_DPAD_DOWN)
	_check(list.at == "barter" and _focus() == list.row_at(), "down: the next skill, explained at once (%s)" % list.at)
	_check(_inside(list), "with its card beside the list")
	if Skills.can_spend(_sm.data, "barter"):
		var had := Skills.level(_sm.data, "barter")
		await _press(JOY_BUTTON_A)
		_check(list._detail.is_ancestor_of(_focus()) and Skills.level(_sm.data, "barter") == had, "A goes to its +, spending nothing yet")
		await _press(JOY_BUTTON_A)
		_check(Skills.level(_sm.data, "barter") == had + 1, "A again spends the point")
		_check(list.at == "barter", "and the skill stays picked")
	else:
		_check(false, "the made-up save has points to spend")
	if list._detail.is_ancestor_of(_focus()):
		await _press(JOY_BUTTON_DPAD_LEFT)
	_check(_focus() == list.row_at() and list.at == "barter", "left: back on its row (%s)" % list.at)
	await _close(s)


func _journal() -> void:
	_fresh()
	var s: Node = await _scene("res://scenes/journal.tscn")
	_check(s._quests != null and _focus().is_in_group(ListPair.PICKED), "journal: starts on the first quest (%s)" % _focus())
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	var list: ListPair = s._list
	_check(s._quests == null and list.visible and list.at == "map" and _focus() == list.row_at(), "R1: the fish, on the first row (%s)" % list.at)
	for i in 3:
		await _press(JOY_BUTTON_DPAD_DOWN)
	_check(list.at != "map" and _focus() == list.row_at() and _inside(list), "down the fish: each explained beside it (%s)" % list.at)
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check(list.at == "map" and _focus() == list.row_at(), "R1: the merchants, on the first row (%s)" % list.at)
	await _close(s)
	JournalBack.fish = "sanbi"
	s = await _scene("res://scenes/journal.tscn")
	_check(s._list.at == "sanbi", "opened at a fish: on its row (%s)" % s._list.at)
	await _close(s)


func _achievements() -> void:
	_fresh()
	var s: Node = await _scene("res://scenes/achievements.tscn")
	var list: ListPair = s._list
	var first := list.at
	_check(_focus() == list.row_at() and first != "", "achievements: starts on the first one")
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check(list.at != first and _focus() == list.row_at() and s._tabs[1].button_pressed, "R1: the next group, on its first one")
	await _press(JOY_BUTTON_LEFT_SHOULDER)
	_check(list.at == first, "L1 back")
	await _close(s)


func _calendar() -> void:
	_fresh()
	var s: Node = await _scene("res://scenes/calendar.tscn")
	_check(_focus() is CalendarDay and _focus().today and s._explained == 11, "calendar: starts on today, explained beside the month")
	await _press(JOY_BUTTON_DPAD_LEFT)
	_check(s._explained == 10 and s._about.get_child_count() > 1, "left: the day before (%d)" % s._explained)
	_check(s._scroll.get_global_rect().end.x <= s._side.get_global_rect().position.x, "the two sides don't touch")
	await _close(s)


func _upright() -> void:
	_fresh()
	var s: Node = await _scene("res://scenes/sinoi.tscn")
	var list: ListPair = s._list
	list.pick("sense")
	_size(false)
	await _frames(6)
	_check(not list.wide() and not list._side.visible and list.rows.get_child_count() >= 5 and list._buttons.is_empty(), "turned upright: the whole skills in one list")
	_size(true)
	await _frames(6)
	_check(list.wide() and list.at == "sense", "turned back: the same skill is picked (%s)" % list.at)
	await _close(s)


func _stories(wide: bool) -> void:
	var how := "wide" if wide else "upright"
	_fresh()
	for story in [["winga_mail", "yes"], ["winga_mail", "no"], ["itanema", "threat"]]:
		StoryPreview.active = true
		StoryPreview.mode = story[1]
		var s: Node = await _scene("res://scenes/%s.tscn" % story[0])
		for i in 8:
			s.advance()
			await _frames(1)
		for i in 300:   # its fade
			if not s._go.visible:
				await _frames(1)
		await _frames(4)
		var words: Control = s._words if story[0] == "winga_mail" else s._warning
		_check(s._go.visible and not words.get_global_rect().intersects(s._go.get_global_rect()), "%s %s, %s: the way on is clear of the words" % [story[0], story[1], how])
		_check(Rect2(Vector2.ZERO, s.size).encloses(s._go.get_global_rect()) and Rect2(Vector2.ZERO, s.size).encloses(words.get_global_rect()), "and both are on the screen")
		StoryPreview.active = false
		await _close(s)
	_fresh()
	for path in ["game_over", "good_ending"]:
		var s: Node = await _scene("res://scenes/%s.tscn" % path)
		var frame: StoryFrame = s.find_children("*", "StoryFrame", true, false)[0]
		if wide:
			_check(frame._picture.get_global_rect().end.x <= frame._scroll.get_global_rect().position.x + 1.0, "%s, wide: the picture on the left of the words" % path)
			_check(Rect2(Vector2.ZERO, frame.size).encloses(frame._picture.get_global_rect()), "and all of it on the screen")
		else:
			_check(frame._picture.get_global_rect().end.y <= frame.words.get_global_rect().position.y + 1.0, "%s, upright: the picture above the words" % path)
		await _close(s)


func _hold_to_skip() -> void:
	_fresh()
	_pad.use("pad")
	var s: Node = await _scene("res://scenes/true_king.tscn")
	await _press(JOY_BUTTON_B)
	await get_tree().create_timer(0.8).timeout
	_check(not s._done, "a tap on B leaves the story be")
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_B
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().create_timer(0.25).timeout
	_check(_pad.held_back() > 0.0, "held, the strip fills")
	await get_tree().create_timer(0.7).timeout
	var up := e.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(3)
	_check(not is_instance_valid(s) or s._done, "held long enough, it skips")
	if is_instance_valid(s):
		await _close(s)


## The explanation stands beside the rows, inside the list.
func _inside(list: ListPair) -> bool:
	var a := list._list.get_global_rect()
	var b := list._side.get_global_rect()
	return list._detail.get_child_count() > 0 and a.end.x <= b.position.x and b.end.x <= list.get_global_rect().end.x + 0.5


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _press(button: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)
	await _frames(3)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("ok   " + what)
	else:
		_failures += 1
		push_error("FAIL: " + what)
