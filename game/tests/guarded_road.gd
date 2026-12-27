extends Node
## Trouble on a protected trip, on the journey screen (issue #1140): guards
## who hold are a line and the trip goes on; when they don't, a card says
## what it cost; on the guild's boat the card asks, and the crew can take it;
## on the Shared Boat it only asks (issue #1162).
##   godot --headless --path game res://tests/guarded_road.tscn   # look for GUARDED ROAD OK

var _failures := 0
var _sm: Node


func _ready() -> void:
	await get_tree().process_frame
	get_tree().root.size = Vector2i(540, 960)
	_sm = get_node("/root/SaveManager")
	_sm.save_path = "user://guarded_road_save.json"   # never touch a real save
	await _guards_hold()
	await _guards_fail()
	await _crew(true)
	await _crew(false)
	await _no_crew()
	for p in _sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("GUARDED ROAD OK")
	get_tree().quit(1 if _failures > 0 else 0)


## The first day and circle on the way where trouble `fits(e, day, leg)`.
func _find(way: String, fits: Callable) -> Dictionary:
	var trip := Travel.trip_for("Sanbi", "Tastyleaf", way)
	var cut := Travel.encounter_cut(_sm.data, way)
	for day in range(1, 4000):
		for i in range(0, int(trip.circles) - 1):
			var roll := RoadEvents.roll(day, trip, i, cut, false)
			if str(roll.get("kind", "")) != "encounter":
				continue
			var e := RoadEvents.event(str(roll.id))
			if RoadGuards.is_trouble(e) and fits.call(e, day, RoadEvents.leg_at(trip, i)):
				return {"day": day, "i": i, "e": e}
	return {}


## The journey just as he reaches that circle.
func _open(way: String, at: Dictionary) -> JourneyScreen:
	_sm.data = _sm.default_data()
	var save: Dictionary = _sm.data
	save.play.intro_seen = true
	save.play.day = int(at.day)
	save.pearls = 200
	save.location = "Tastyleaf"
	save.play.journey = {"from": "Sanbi", "to": "Tastyleaf", "day": int(at.day) - int(at.i), "at": int(at.i) + 1, "slips": 0, "nights": int(at.i), "back": false, "walked": int(at.i) + 1, "sleep": "", "camp": "", "way": way, "slept": {}, "step": "event", "extra": 0}
	var j: JourneyScreen = load("res://scenes/journey.tscn").instantiate()
	get_tree().root.add_child(j)
	get_tree().current_scene = j
	for n in 6:
		await get_tree().process_frame
	return j


func _card(j: JourneyScreen) -> RoadEventCard:
	for c in j.get_children():
		if c is RoadEventCard and not c.is_queued_for_deletion():
			return c
	return null


func _button(card: Node, words: String) -> Button:
	for b in card.find_children("*", "Button", true, false):
		if str(b.text).contains(words):
			return b
	return null


func _close(j: JourneyScreen) -> void:
	get_tree().current_scene = self
	j.queue_free()
	await get_tree().process_frame


func _guards_hold() -> void:
	_sm.data = _sm.default_data()
	_sm.data.pearls = 200
	var at := _find("private", func(e, day, leg): return RoadGuards.holds(_sm.data, "private", e, day, leg))
	var j := await _open("private", at)
	_check(_card(j) == null, "%s: the guards deal with it, no card" % at.e.id)
	# The night's own cost: what Itanema at home needs a day.
	_check(int(_sm.data.pearls) == 200 - int(ItanemaCare.config().daily_pearls), "nothing lost but the day's care (%d)" % int(_sm.data.pearls))
	_check(str(_sm.data.play.journey.get("step", "x")) == "", "and the night passes by itself: the trip goes on")
	await _shot("hold")
	await _close(j)


func _guards_fail() -> void:
	_sm.data = _sm.default_data()
	_sm.data.pearls = 200
	var at := _find("private", func(e, day, leg): return str(e.kind) == "bandits" and not RoadGuards.holds(_sm.data, "private", e, day, leg))
	_check(not at.is_empty(), "a day the guards don't hold")
	if at.is_empty():
		return
	var j := await _open("private", at)
	var card := _card(j)
	_check(card != null and int(_sm.data.pearls) == 0, "%s: a card, and his balls are gone (%d)" % [at.e.id, int(_sm.data.pearls)])
	_check(card.find_children("*", "Button", true, false).size() == 1, "nothing to choose, only Go on")
	await _shot("fail")
	var go := card.find_children("*", "Button", true, false)[0] as Button
	go.pressed.emit()
	await get_tree().process_frame
	_check(str(_sm.data.play.journey.get("step", "x")) == "", "then the trip goes on")
	await _close(j)


func _crew(holds: bool) -> void:
	_sm.data = _sm.default_data()
	_sm.data.pearls = 200
	var at := _find("half_cruro", func(e, day, leg): return RoadGuards.alone(e).has("pearls_pct") and str(e.kind) == "bandits" and RoadGuards.crew_holds(day, leg) == holds)
	_check(not at.is_empty(), "bandits on a day the crew %s" % ("holds" if holds else "doesn't hold"))
	if at.is_empty():
		return
	var j := await _open("half_cruro", at)
	var card := _card(j)
	_check(card != null, "on the guild's boat the card asks")
	var crew := _button(card, "crew")
	_check(crew != null and _button(card, "escort") == null, "with the crew, and no escort")
	if holds:
		await _shot("crew")
	crew.pressed.emit()
	await get_tree().process_frame
	_check((int(_sm.data.pearls) == 200) == holds, "left to them: %d of 200 balls" % int(_sm.data.pearls))
	_check(int(_sm.data.pearls) > 0, "and never his whole purse")
	if not holds:
		await _shot("crew_fail")
	await _close(j)


func _no_crew() -> void:
	_sm.data = _sm.default_data()
	var at := _find("shared", func(e, _day, _leg): return str(e.id) == "smugglers")
	var j := await _open("shared", at)
	var card := _card(j)
	_check(card != null and _button(card, "crew") == null and _button(card, "escort") == null, "on the Shared Boat he's on his own")
	await _shot("shared")
	await _close(j)


## A picture of the screen, when run with `-- shots=<folder>`.
func _shot(what: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			get_node("/root/AchievementToasts").visible = false
			for n in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("shots=").path_join(what + ".png"))


func _check(ok: bool, what: String) -> void:
	if ok:
		print("ok   " + what)
	else:
		_failures += 1
		push_error("FAIL: " + what)
