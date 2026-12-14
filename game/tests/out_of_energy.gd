extends Node
## The out-of-energy card (issues #802, #818). Run with the autoloads on:
##   godot --headless --path game res://tests/out_of_energy.tscn
## and look for OUT OF ENERGY OK.
## - the card has an X; snacks are eaten one tap at a time and the card stays;
## - with energy, the X puts him back on the line;
## - with none, the X makes him stand by: the clock moves, no energy is spent,
##   and the button over the box brings the card back.

var _failures := 0


func _ready() -> void:
	await get_tree().process_frame
	var sm := get_node("/root/SaveManager")
	sm.save_path = "user://out_of_energy_test.json"
	var save: Dictionary = sm.data
	save.location = "Sanbi"
	save.pearls = 100
	save.play.journey = {}
	save.play.energy = 5
	var bag := Bags.backpack(save.play)
	for p in bag.pieces.duplicate():   # whatever food an earlier session left
		if str(p.item).begins_with(Food.PREFIX):
			bag.remove(p)
	for i in 2:
		var p := bag.add_to_hand(Food.PREFIX + "fried_fish_balls", 0, {"left": 1})
		bag.place(p, bag.first_fit(p))
	save.play.backpack = bag.to_dict()
	var started := Trip.start(save, "Sanbi", Travel.fishing("Sanbi")[0])
	_check(bool(started.get("ok", false)), "the trip starts (%s)" % str(started.get("reason", "")))
	save.play.energy = 0
	var trip: Node = load("res://scenes/trip.tscn").instantiate()
	get_tree().root.add_child(trip)
	get_tree().current_scene = trip
	await _frames(20)
	trip._trip_over()
	await _frames(5)
	var dialog: CatchDialog = trip._dialog
	_check(dialog.visible and dialog.has_x(), "out of energy: the card shows, with its X")
	var reel := _reel(dialog)
	_check(reel != null and reel.tap_chooses, "the snacks are on a reel, eaten with a tap")
	_check(dialog.find_children("*", "Button", true, false).all(func(b): return b.text != "Eat and keep fishing"), "no Eat and keep fishing button")
	# Two snacks, one tap each; the card stays.
	reel.chosen.emit(reel.index)
	await _frames(3)
	var after_one := int(save.play.energy)
	_check(after_one > 0 and dialog.visible and dialog.has_x(), "one snack: energy %d, the card stays" % after_one)
	reel = _reel(dialog)
	_check(reel != null, "the second snack is still on the reel")
	if reel != null:
		reel.chosen.emit(reel.index)
		await _frames(3)
	_check(int(save.play.energy) > after_one and dialog.visible, "a second snack: energy %d, the card stays" % int(save.play.energy))
	_check(Food.snack_kinds(Bags.backpack(save.play)).is_empty(), "both snacks are gone from the backpack")
	# With energy, the X puts him back on the line.
	dialog.close_x()
	await _frames(3)
	_check(not trip._over and not trip._standing_by and not dialog.visible, "with energy, the X goes back to fishing")
	# Out again, with nothing to eat: the X stands him by.
	save.play.energy = 0
	trip._over = false
	trip._trip_over()
	await _frames(3)
	_check(dialog.has_x() and _reel(dialog) == null, "out again with no snacks: the card, no reel")
	dialog.close_x()
	await _frames(2)
	_check(trip._standing_by and not dialog.visible and trip._stand_button.visible, "with no energy, the X: he stands by, a button over the box")
	var clock := float(save.play.clock)
	await _frames(30)
	_check(fposmod(float(save.play.clock) - clock, TimeKeeper.DAY) > 0.0, "standing by, the clock moves (%.1f to %.1f)" % [clock, float(save.play.clock)])
	_check(int(save.play.energy) == 0 and Trip.active(save), "standing by spends nothing, and the trip goes on")
	trip._stand_button.pressed.emit()
	await _frames(3)
	_check(dialog.visible and dialog.has_x(), "the button brings the card back")
	clock = float(save.play.clock)
	await _frames(20)
	_check(is_equal_approx(float(save.play.clock), clock), "while the card shows, the clock waits")
	# B is the X.
	trip.go_back()
	await _frames(2)
	_check(not dialog.visible and trip._standing_by, "B on the card is its X")
	trip.queue_free()
	if _failures == 0:
		print("OUT OF ENERGY OK")
	get_tree().quit(1 if _failures > 0 else 0)


func _reel(dialog: CatchDialog) -> ReelPicker:
	for c in dialog.extra().find_children("*", "ReelPicker", true, false):
		if not c.is_queued_for_deletion():
			return c
	return null


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		_failures += 1
		print("  FAIL ", what)
