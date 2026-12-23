extends Node
## Closing the game on the road skips nothing: a circle's event comes back if
## it wasn't over, and so does its night (the journey's "step"). Run with the
## autoloads on:
##   godot --headless --path game res://tests/road_resume.tscn   # look for ROAD RESUME OK

var _failures := 0
var _sm: Node


func _ready() -> void:
	await get_tree().process_frame
	_sm = get_node("/root/SaveManager")
	_sm.save_path = "user://road_resume_save.json"   # never touch a real save
	await _event_comes_back()
	await _night_comes_back()
	for p in _sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("ROAD RESUME OK")
	get_tree().quit(1 if _failures > 0 else 0)


## A day whose first circle out of Forway brings an encounter with choices.
func _event_day() -> int:
	var trip := Travel.find("Forway", "Sanbi")
	for day in range(1, 400):
		var roll := RoadEvents.roll(day, trip, 0, 0.0, false)
		if str(roll.get("kind", "")) == "encounter" and not RoadEvents.is_good(RoadEvents.event(str(roll.id))):
			return day
	return 0


func _new_road(day: int, step: String, extra := 0) -> Dictionary:
	_sm.data = _sm.default_data()
	var save: Dictionary = _sm.data
	save.play.intro_seen = true
	save.play.day = day
	save.pearls = 200
	save.location = "Forway"
	save.play.journey = {"from": "Forway", "to": "Sanbi", "day": day, "at": 1, "slips": 0, "nights": 0, "back": false, "walked": 1, "sleep": "", "camp": "", "way": "walk", "slept": {}, "step": step, "extra": extra}
	# As it comes back from the file.
	_sm.data = JSON.parse_string(JSON.stringify(save))
	return _sm.data


func _open() -> JourneyScreen:
	var j: JourneyScreen = load("res://scenes/journey.tscn").instantiate()
	get_tree().root.add_child(j)
	for i in 6:
		await get_tree().process_frame
	return j


func _event_comes_back() -> void:
	var day := _event_day()
	_check(day > 0, "a day with trouble on the first circle (day %d)" % day)
	var save := _new_road(day, "event")
	var before := int(Achievements.record(save).stats.get("encounters", 0))
	var j := await _open()
	var cards := j.get_children().filter(func(c): return c is RoadEventCard)
	_check(cards.size() == 1, "closed at an event: the event is back")
	_check(int(Achievements.record(save).stats.get("encounters", 0)) == before, "and isn't counted twice")
	_check(int(save.play.journey.walked) == 1 and int(save.play.journey.at) == 1, "he's still on the same circle")
	j.queue_free()
	await get_tree().process_frame


func _night_comes_back() -> void:
	var save := _new_road(3, "night", 1)
	var j := await _open()
	# On foot with no camp there's one way to spend it, so it passes by itself.
	var cards := j.get_children().filter(func(c): return c is RoadEventCard)
	_check(int(save.play.day) > 3 or cards.size() == 1, "closed before the night was over: the night is back")
	if cards.size() == 1:
		j._sleep({"id": "campfire", "price": 0}, 0, 1)
	_check(int(save.play.day) == 5 and str(save.play.journey.get("step", "x")) == "", "the night and the one his trouble cost both pass (day %d), and the circle is over" % int(save.play.day))
	j.queue_free()
	await get_tree().process_frame
	save = _new_road(3, "")
	j = await _open()
	_check(j.get_children().filter(func(c): return c is RoadEventCard).is_empty() and not j._busy, "a circle already over isn't played again")
	j.queue_free()
	await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("ok   " + what)
	else:
		_failures += 1
		push_error("FAIL: " + what)
