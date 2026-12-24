extends Node
## A fish bites and the fight starts (issue #867: since the Steen shake of
## #700 the trip set the shake on the fight, which has none, and Godot stopped
## there, so no mini-game ever started). Run with the autoloads on:
##   godot --headless --path game res://tests/first_bite.tscn
## and look for FIRST BITE OK.
## - a bite starts a mini-game in the fight box (after a snapped line, the
##   next one: a fish too heavy for the rod starts none);
## - craving Steen, the box shakes (and the fight still starts).

var _failures := 0


func _ready() -> void:
	await get_tree().process_frame
	var sm := get_node("/root/SaveManager")
	sm.save_path = "user://first_bite_test.json"
	sm.data = sm.default_data()
	var save: Dictionary = sm.data
	save.location = "Sanbi"
	save.play.intro_seen = true
	save.play.energy = 5
	get_node("/root/PadInput").use("pad")
	for craving in [false, true]:
		save.play.steen = {"sticks": 5, "without": 5 if craving else 0}
		var started := Trip.start(save, "Sanbi", Travel.fishing("Sanbi")[0])
		_check(bool(started.get("ok", false)), "the trip starts (%s)" % str(started.get("reason", "")))
		save.play.energy = 5
		var trip: Node = load("res://scenes/trip.tscn").instantiate()
		get_tree().root.add_child(trip)
		get_tree().current_scene = trip
		await _frames(10)
		# A fish too heavy for the rod snaps the line and no fight starts; the
		# next bite is always one the rod can land, so bite again (CI flake).
		for attempt in 3:
			trip._wait_left = 0.0
			trip._bite()
			await _frames(5)
			if trip._stage.mode != null:
				break
		var what := "craving" if craving else "calm"
		_check(trip._fight != null and trip._stage.mode != null, "%s: a bite starts a mini-game in the box" % what)
		_check(get_node("/root/PadInput").buzzed.has("bite"), "%s: and rumbles a controller" % what)
		get_node("/root/PadInput").buzzed.clear()
		_check(trip._stage.shake == (Steen.shake(save) if craving else 0) and (not craving or trip._stage.shake > 0), "%s: the box shakes only while he craves (%d)" % [what, trip._stage.shake])
		trip.queue_free()
		await _frames(2)
	if _failures == 0:
		print("FIRST BITE OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
